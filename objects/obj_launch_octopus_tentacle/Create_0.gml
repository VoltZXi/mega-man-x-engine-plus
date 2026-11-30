enum TENTACLE_STATE {
	TELEGRAPH,
	EXTENDING,
	LATCHED,
	RETRACTING
}

local_game_speed_init();

owner = noone;
target = noone;
required_target = noone; // Set for follow-up tentacles (#2-4) so they target the tethered player

slot_index = 0;
is_primary = true;
rain_mode = false;      // True when fired as part of Tentacle Rain downward fan
constrict_mode = false; // True when fired as part of close-range Constrict Crush (no healing)
constrict_pulse = 0;    // Crunch flash/tighten countdown on each squeeze pulse
state = TENTACLE_STATE.EXTENDING;

base_off_x = 48;
base_off_y = -9;
out_x = 1.0;
out_y = 0.0;
arc_mode = 0; // 0 = front direct, 1 = back upper round overhead arc, -1 = back lower underfloor arc
base_x = x;
base_y = y;

attach_off_x = -2;
attach_off_y = -6;

telegraph_timer = 0;
extend_speed = 6.5;
retract_speed = 9.5;
max_range = 175;
turn_rate = 1.5;
arc_track_speed = 1.2;
tip_radius = 8;

dir_angle = 180;
extend_timer = 0;

// Arc flight & shared curve control points (updated in Step, drawn in Draw)
goal_x = x;
goal_y = y;
arc_progress = 0;
draw_u_max = 1;
cp1_x = x;
cp1_y = y;
cp2_x = x;
cp2_y = y;
cp3_x = x;
cp3_y = y;

// 2-segment C1-smooth rounded elbow points for arc_mode == 1 (back upper)
elbow_split = 0.28;
a1_x = x; a1_y = y;
a2_x = x; a2_y = y;
a3_x = x; a3_y = y;
b1_x = x; b1_y = y;

anim_t = 0;
pulse_t = 0;
snapped = false;
snap_timer = 0;
mash_flash = 0;

// Update curve control points for endpoint (_ex, _ey) within camera bounds.
update_bezier = function(_ex, _ey, _vx, _vy, _vw, _vh) {
	cp3_x = _ex;
	cp3_y = _ey;

	var tension = (state == TENTACLE_STATE.LATCHED) ? owner.tether_tension : 0;
	var vib = (mash_flash > 0) ? ((((anim_t mod 2) * 2) - 1) * 2) : 0;
	var dir_f = owner.dir;

	if (arc_mode == 1) {
		// Back upper tentacle: leaves the horizontal nozzle at 0 deg into a smooth rounded
		// semicircular bend, then joins C1-continuously into the overhead arch.
		var lift = 1 - tension * 0.16;
		var sway = sin(anim_t * 0.12 + slot_index) * 3 * (1 - tension * 0.65);

		var avail_back = (dir_f == -1) ? ((_vx + _vw - 5) - base_x) : (base_x - (_vx + 5));
		var r_out = clamp(avail_back, 10, 24);
		var r_up = 34 * lift;

		// Segment A: smooth rounded elbow from horizontal nozzle -> turning up & over.
		a1_x = base_x - r_out * dir_f;
		a1_y = base_y; // Exact horizontal exit: 0-degree seam with the sprite nozzle
		a2_x = a1_x;
		a2_y = base_y - r_up * 0.65;
		a3_x = base_x - r_out * 0.35 * dir_f;
		a3_y = base_y - r_up;

		// Segment B: exact C1 tangent continuation from a2->a3 into the high overhead dome.
		var k_c1 = 2.4;
		b1_x = a3_x + (a3_x - a2_x) * k_c1;
		b1_y = max(_vy + 22, a3_y + (a3_y - a2_y) * k_c1);

		var top_y = max(_vy + 24, min(base_y, _ey) - 94 * lift);
		cp2_x = clamp(_ex + 44 * dir_f, _vx + 16, _vx + _vw - 16);
		cp2_y = top_y + sway + vib;
	} else if (arc_mode == -1) {
		// Back lower tentacle: sweeps low along the floor rim and hooks up onto the player from below.
		var dip = 1 - tension * 0.18;
		var sway = sin(anim_t * 0.12 + slot_index) * 2.5 * (1 - tension * 0.65);
		var bot_y = min(_vy + _vh - 10, max(base_y, _ey) + 34 * dip);
		cp1_x = clamp(base_x - 24 * dir_f, _vx + 16, _vx + _vw - 16);
		cp1_y = min(_vy + _vh - 12, base_y + 28 * dip);
		cp2_x = clamp(_ex + 38 * dir_f, _vx + 16, _vx + _vw - 16);
		cp2_y = bot_y + sway + vib;
	} else {
		// Front tentacles & Tentacle Rain: stay tangent out of each nozzle.
		var dist = max(1, point_distance(base_x, base_y, _ex, _ey));
		var h1 = rain_mode ? min(12, dist * 0.18) : min(32, dist * 0.38);
		cp1_x = base_x + out_x * dir_f * h1;
		cp1_y = base_y + out_y * h1;

		var arch_dir = (base_off_y < 0) ? -1 : 1; // Front upper arches gently UP, front lower curves gently DOWN
		var arch_amp = rain_mode ? 0 : ((state == TENTACLE_STATE.LATCHED) ? (10 * (1 - tension * 0.72) * arch_dir) : (3 * arch_dir));
		var sway = sin(anim_t * 0.14 + slot_index * 1.6) * ((state == TENTACLE_STATE.LATCHED) ? (2.5 * (1 - tension * 0.70)) : 1.2);
		cp2_x = lerp(base_x, _ex, 0.65);
		cp2_y = lerp(base_y, _ey, 0.65) + arch_amp + sway + vib;
	}
};

// Evaluate curve at global parameter _u (0..1).
eval_bezier = function(_u) {
	if (arc_mode == 1) {
		var p0x, p0y, p1x, p1y, p2x, p2y, p3x, p3y, lu;
		if (_u <= elbow_split) {
			lu = _u / elbow_split;
			p0x = base_x; p0y = base_y;
			p1x = a1_x;   p1y = a1_y;
			p2x = a2_x;   p2y = a2_y;
			p3x = a3_x;   p3y = a3_y;
		} else {
			lu = (_u - elbow_split) / (1 - elbow_split);
			p0x = a3_x;  p0y = a3_y;
			p1x = b1_x;  p1y = b1_y;
			p2x = cp2_x; p2y = cp2_y;
			p3x = cp3_x; p3y = cp3_y;
		}
		var iu = 1 - lu;
		var iu2 = iu * iu;
		var u2 = lu * lu;
		var c0 = iu2 * iu;
		var c1 = 3 * iu2 * lu;
		var c2 = 3 * iu * u2;
		var c3 = u2 * lu;
		return [
			c0 * p0x + c1 * p1x + c2 * p2x + c3 * p3x,
			c0 * p0y + c1 * p1y + c2 * p2y + c3 * p3y
		];
	} else {
		var iu = 1 - _u;
		var iu2 = iu * iu;
		var u2 = _u * _u;
		var c0 = iu2 * iu;
		var c1 = 3 * iu2 * _u;
		var c2 = 3 * iu * u2;
		var c3 = u2 * _u;
		return [
			c0 * base_x + c1 * cp1_x + c2 * cp2_x + c3 * cp3_x,
			c0 * base_y + c1 * cp1_y + c2 * cp2_y + c3 * cp3_y
		];
	}
};

// Estimate total arc length of the current curve (16 chords).
bezier_len = function() {
	var total = 0;
	var lx = base_x;
	var ly = base_y;
	for (var i = 1; i <= 16; i++) {
		var pt = eval_bezier(i / 16);
		total += point_distance(lx, ly, pt[0], pt[1]);
		lx = pt[0];
		ly = pt[1];
	}
	return max(20, total);
};
