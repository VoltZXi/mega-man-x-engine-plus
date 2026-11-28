if (ignore_draw) exit;

var drawing_grab = (state == OCTOPUS.TENTACLE_GRAB && tentacle_active);
var drawing_drain = (state == OCTOPUS.TENTACLE_DRAIN && drain_active);

if (!drawing_grab && !drawing_drain) {
	event_inherited();
	exit;
}

// Exact pixel palette sampled from spr_launch_octopus arms
var pal = {
	k: make_color_rgb(49, 48, 49),
	r: make_color_rgb(247, 40, 16),
	d: make_color_rgb(148, 56, 16),
	p: make_color_rgb(247, 150, 214),
	w: make_color_rgb(247, 247, 247)
};
var col_white = pal.w;
var col_orb_outer = make_color_rgb(82, 231, 255);
var col_orb_mid = make_color_rgb(255, 231, 90);

var prev_col = draw_get_color();
var prev_alpha = draw_get_alpha();
draw_set_alpha(1);

// Helper to draw the 12x8 Launch Octopus arm tip capsule
var draw_tentacle_tip = function(_tx, _ty, _pal) {
	var f = -dir;
	var x_a, x_b;
	draw_set_color(_pal.k);
	x_a = _tx - 5 * f; x_b = _tx + 4 * f;
	draw_rectangle(min(x_a, x_b), _ty - 4, max(x_a, x_b), _ty + 3, false);
	x_a = _tx - 6 * f; x_b = _tx + 5 * f;
	draw_rectangle(min(x_a, x_b), _ty - 3, max(x_a, x_b), _ty + 2, false);

	draw_set_color(_pal.d);
	x_a = _tx - 5 * f; x_b = _tx + 4 * f;
	draw_rectangle(min(x_a, x_b), _ty - 3, max(x_a, x_b), _ty + 2, false);

	draw_set_color(_pal.r);
	x_a = _tx - 3 * f; x_b = _tx + 3 * f;
	draw_rectangle(min(x_a, x_b), _ty - 3, max(x_a, x_b), _ty - 3, false);
	x_a = _tx - 4 * f; x_b = _tx + 4 * f;
	draw_rectangle(min(x_a, x_b), _ty - 1, max(x_a, x_b), _ty + 1, false);
	x_a = _tx - 4 * f; x_b = _tx + 3 * f;
	draw_rectangle(min(x_a, x_b), _ty + 2, max(x_a, x_b), _ty + 2, false);

	draw_set_color(_pal.p);
	x_a = _tx - 4 * f; x_b = _tx + 4 * f;
	draw_rectangle(min(x_a, x_b), _ty - 2, max(x_a, x_b), _ty - 2, false);
	draw_set_color(_pal.w);
	x_a = _tx - 3 * f; x_b = _tx + 2 * f;
	draw_rectangle(min(x_a, x_b), _ty - 2, max(x_a, x_b), _ty - 2, false);

	draw_set_color(_pal.k);
	x_a = _tx - 5 * f;
	draw_rectangle(x_a, _ty - 2, x_a, _ty + 1, false);
};

// Helper to draw a single segmented pixel-art front tentacle (straight/waving)
var draw_tentacle_curve = function(_pts_x, _pts_y, _steps, _use_local_tangent, _bridge_sx, _bridge_sy, _ax, _ay, _tx, _ty, _pal) {
	var seg_len = 8;

	// Compute per-point orientation and true arc-length so bends stay 6px thick with uniform 8px links
	var is_h = array_create(_steps + 1, true);
	var arc_d = array_create(_steps + 1, 0);
	var fallback_h = (abs(_tx - _ax) >= abs(_ty - _ay));
	for (var s = 0; s <= _steps; s++) {
		if (s > 0) {
			arc_d[s] = arc_d[s - 1] + point_distance(_pts_x[s - 1], _pts_y[s - 1], _pts_x[s], _pts_y[s]);
		}
		if (_use_local_tangent) {
			var s0 = max(0, s - 2);
			var s1 = min(_steps, s + 2);
			is_h[s] = (abs(_pts_x[s1] - _pts_x[s0]) >= abs(_pts_y[s1] - _pts_y[s0]));
		} else {
			is_h[s] = fallback_h;
		}
	}

	// Pass 1: Continuous 1px dark outline
	draw_set_color(_pal.k);
	if (_bridge_sx != noone) {
		for (var k = 0; k <= 6; k++) {
			var ku = k / 6;
			var kx = floor(lerp(_bridge_sx, _ax, ku));
			var ky = floor(lerp(_bridge_sy, _ay, ku));
			draw_rectangle(kx - 1, ky - 2, kx + 1, ky + 2, false);
		}
	}
	for (var s = 0; s <= _steps; s++) {
		var px = _pts_x[s];
		var py = _pts_y[s];
		if (is_h[s]) {
			draw_rectangle(px - 1, py - 3, px + 1, py + 2, false);
		} else {
			draw_rectangle(px - 3, py - 1, px + 2, py + 1, false);
		}
	}

	// Pass 2: 4px striped interior (red top, pink specular stripe, red body, dark red-brown bottom)
	if (_bridge_sx != noone) {
		for (var k = 0; k <= 6; k++) {
			var ku = k / 6;
			var kx = floor(lerp(_bridge_sx, _ax, ku));
			var ky = floor(lerp(_bridge_sy, _ay, ku));
			draw_set_color(_pal.r);
			draw_rectangle(kx, ky - 1, kx, ky - 1, false);
			draw_set_color(_pal.p);
			draw_rectangle(kx, ky, kx, ky, false);
			draw_set_color(_pal.d);
			draw_rectangle(kx, ky + 1, kx, ky + 1, false);
		}
	}
	for (var s = 0; s <= _steps; s++) {
		var px = _pts_x[s];
		var py = _pts_y[s];
		var seg = floor(arc_d[s]) mod seg_len;
		var body_col = (seg == seg_len - 1) ? _pal.d : _pal.r;
		if (is_h[s]) {
			draw_set_color(body_col);
			draw_rectangle(px, py - 2, px, py - 2, false);
			draw_set_color(_pal.p);
			draw_rectangle(px, py - 1, px, py - 1, false);
			draw_set_color(body_col);
			draw_rectangle(px, py, px, py, false);
			draw_set_color(_pal.d);
			draw_rectangle(px, py + 1, px, py + 1, false);
		} else {
			draw_set_color(body_col);
			draw_rectangle(px - 2, py, px - 2, py, false);
			draw_set_color(_pal.p);
			draw_rectangle(px - 1, py, px - 1, py, false);
			draw_set_color(body_col);
			draw_rectangle(px, py, px, py, false);
			draw_set_color(_pal.d);
			draw_rectangle(px + 1, py, px + 1, py, false);
		}
	}

	// Pass 3: Crisp 1px dark joint dividers spaced evenly every 8px along true arc length
	draw_set_color(_pal.k);
	var total_arc = arc_d[_steps];
	var last_joint = 0;
	for (var s = 1; s < _steps; s++) {
		if (arc_d[s] >= total_arc - 4) break;
		var j = floor(arc_d[s] / seg_len);
		if (j > last_joint) {
			last_joint = j;
			var px = _pts_x[s];
			var py = _pts_y[s];
			if (is_h[s]) {
				draw_rectangle(px, py - 2, px, py + 1, false);
			} else {
				draw_rectangle(px - 2, py, px + 1, py, false);
			}
		}
	}
};

// Rotationally smooth layered renderer for curved rear tentacles (no 45-degree orientation flicker)
var draw_rear_tentacle_smooth = function(_pts_x, _pts_y, _nx, _ny, _arc_d, _steps, _bridge_sx, _bridge_sy, _ax, _ay, _pal) {
	var seg_len = 8;
	var total_arc = _arc_d[_steps];

	// Pass 1: Continuous 6px rounded octagon outline (uniform thickness at all angles)
	draw_set_color(_pal.k);
	if (_bridge_sx != noone) {
		for (var k = 0; k <= 6; k++) {
			var ku = k / 6;
			var kx = floor(lerp(_bridge_sx, _ax, ku));
			var ky = floor(lerp(_bridge_sy, _ay, ku));
			draw_rectangle(kx - 1, ky - 2, kx + 1, ky + 2, false);
		}
	}
	var last_px = -999999;
	var last_py = -999999;
	for (var s = 0; s <= _steps; s++) {
		var px = _pts_x[s];
		var py = _pts_y[s];
		if (px == last_px && py == last_py) continue;
		last_px = px;
		last_py = py;
		draw_rectangle(px - 2, py - 3, px + 1, py + 2, false);
		draw_rectangle(px - 3, py - 2, px + 2, py + 1, false);
	}

	// Pass 2: Continuous 4x4 dark red-brown shadow base
	draw_set_color(_pal.d);
	last_px = -999999;
	last_py = -999999;
	for (var s = 0; s <= _steps; s++) {
		var px = _pts_x[s];
		var py = _pts_y[s];
		if (px == last_px && py == last_py) continue;
		last_px = px;
		last_py = py;
		draw_rectangle(px - 2, py - 2, px + 1, py + 1, false);
	}

	// Pass 3: Lit 3x3 bright red body shifted strictly inside the 4x4 interior toward outer normal
	draw_set_color(_pal.r);
	var last_rx = -999999;
	var last_ry = -999999;
	for (var s = 0; s <= _steps; s++) {
		var rx = floor(_pts_x[s] + _nx[s] * 0.5);
		var ry = floor(_pts_y[s] + _ny[s] * 0.5);
		if (rx == last_rx && ry == last_ry) continue;
		last_rx = rx;
		last_ry = ry;
		draw_rectangle(rx - 1, ry - 1, rx + 1, ry + 1, false);
	}

	// Lit root bridge matching sprite arm shading so mid/lower rear roots blend seamlessly
	if (_bridge_sx != noone) {
		for (var k = 0; k <= 6; k++) {
			var ku = k / 6;
			var kx = floor(lerp(_bridge_sx, _ax, ku));
			var ky = floor(lerp(_bridge_sy, _ay, ku));
			draw_set_color(_pal.r);
			draw_rectangle(kx, ky - 1, kx, ky - 1, false);
			draw_set_color(_pal.p);
			draw_rectangle(kx, ky, kx, ky, false);
			draw_set_color(_pal.d);
			draw_rectangle(kx, ky + 1, kx, ky + 1, false);
		}
	}

	// Pass 4: Subtle 1px dark red-brown bevel right before each 8px link joint
	draw_set_color(_pal.d);
	var last_bevel = 0;
	for (var s = 1; s < _steps; s++) {
		if (_arc_d[s] >= total_arc - 4) break;
		var jb = floor((_arc_d[s] + 1) / seg_len);
		if (jb > last_bevel) {
			last_bevel = jb;
			var px = _pts_x[s];
			var py = _pts_y[s];
			var bnx = _nx[s];
			var bny = _ny[s];
			for (var d = -1.5; d <= 1.55; d += 0.5) {
				var jx = floor(px + bnx * d);
				var jy = floor(py + bny * d);
				draw_rectangle(jx, jy, jx, jy, false);
			}
		}
	}

	// Pass 5: Continuous 1px pink specular highlight stripe centered in the lit red band
	draw_set_color(_pal.p);
	last_rx = -999999;
	last_ry = -999999;
	for (var s = 0; s <= _steps; s++) {
		var rx = floor(_pts_x[s] + _nx[s] * 0.5);
		var ry = floor(_pts_y[s] + _ny[s] * 0.5);
		if (rx == last_rx && ry == last_ry) continue;
		last_rx = rx;
		last_ry = ry;
		draw_rectangle(rx, ry, rx, ry, false);
	}

	// Pass 6: Crisp 1px perpendicular dark joint dividers spaced evenly every 8px along true arc length
	draw_set_color(_pal.k);
	var last_joint = 0;
	for (var s = 1; s < _steps; s++) {
		if (_arc_d[s] >= total_arc - 4) break;
		var j = floor(_arc_d[s] / seg_len);
		if (j > last_joint) {
			last_joint = j;
			var px = _pts_x[s];
			var py = _pts_y[s];
			var jnx = _nx[s];
			var jny = _ny[s];
			for (var d = -1.5; d <= 1.55; d += 0.5) {
				var jx = floor(px + jnx * d);
				var jy = floor(py + jny * d);
				draw_rectangle(jx, jy, jx, jy, false);
			}
		}
	}
};

// Draw Launch Octopus body first (with damage flash shader via par_enemy) so all 6 non-crossing tentacles overlay seamlessly on his arm tips
draw_set_color(prev_col);
draw_set_alpha(prev_alpha);
event_inherited();

draw_set_alpha(1);

// Track sampled paths for all 6 tentacles during Tentacle Drain so Stage 4 energy orbs follow each curve
var drain_pts_x = array_create(6, noone);
var drain_pts_y = array_create(6, noone);
var drain_steps = array_create(6, 0);

// Draw all 3 rear tentacles (nested planar arches with zero crossings: 3=inner, 4=mid, 5=outer)
if (drawing_drain) {
	var rear_draining = (substates[0] == 5);
	var rear_wave_amp = rear_draining ? 2.6 : 3.6;
	var rear_wave_freq = rear_draining ? 0.45 : 0.30;

	for (var i = 3; i < 6; i++) {
		var rt = drain_tentacles[i];
		if (rt.state == 0 || rt.progress <= 0.01) continue;

		var ax = floor(x + rt.ox * dir);
		var ay = floor(y + rt.oy);
		var end_x = floor(x + rt.tip_dx);
		var end_y = floor(y + rt.tip_dy);
		// Nested planar cubic Bezier: lower rear arms sweep underneath & outside upper rear arms so no tentacles cross
		var c1x = floor(x + rt.p1_ox * dir);
		var c1y = floor(y + rt.p1_oy);
		var c2x = floor(x + rt.p2_ox * dir);
		var c2y = floor(min(y - 12, end_y) - rt.arc_h);

		var approx_len = point_distance(ax, ay, c1x, c1y) + point_distance(c1x, c1y, c2x, c2y) + point_distance(c2x, c2y, end_x, end_y);
		var full_steps = max(4, ceil(approx_len * 1.5));
		var draw_steps = clamp(floor(full_steps * rt.progress), 2, full_steps);

		var pts_x = array_create(draw_steps + 1);
		var pts_y = array_create(draw_steps + 1);
		var nrm_x = array_create(draw_steps + 1);
		var nrm_y = array_create(draw_steps + 1);
		var arc_d = array_create(draw_steps + 1, 0);
		var prev_fx = ax;
		var prev_fy = ay;
		for (var s = 0; s <= draw_steps; s++) {
			var u = (s / full_steps);
			var inv = 1 - u;
			var inv2 = inv * inv;
			var u2 = u * u;
			var base_fx = (inv2 * inv) * ax + (3 * inv2 * u) * c1x + (3 * inv * u2) * c2x + (u2 * u) * end_x;
			var base_fy = (inv2 * inv) * ay + (3 * inv2 * u) * c1y + (3 * inv * u2) * c2y + (u2 * u) * end_y;

			// Analytical cubic Bezier derivative for smooth outward unit normal (lit on outer/top edge)
			var bdx = 3 * inv2 * (c1x - ax) + 6 * inv * u * (c2x - c1x) + 3 * u2 * (end_x - c2x);
			var bdy = 3 * inv2 * (c1y - ay) + 6 * inv * u * (c2y - c1y) + 3 * u2 * (end_y - c2y);
			var bdl = point_distance(0, 0, bdx, bdy);
			if (bdl < 0.0001) bdl = 1;
			var bnx = (bdy / bdl) * dir;
			var bny = -(bdx / bdl) * dir;
			nrm_x[s] = bnx;
			nrm_y[s] = bny;

			// Traveling sinusoidal wiggle with sin^2 envelope so both arm exit (u=0) and player attach (u=1) stay clamped
			var rear_env = sin(u * pi);
			rear_env = rear_env * rear_env;
			var rear_wave = sin(u * pi * 3.0 - tentacle_wave_t * rear_wave_freq + rt.phase) * rear_wave_amp * rear_env;
			var cur_fx = base_fx + bnx * rear_wave;
			var cur_fy = base_fy + bny * rear_wave;
			pts_x[s] = floor(cur_fx);
			pts_y[s] = floor(cur_fy);

			if (s > 0) {
				arc_d[s] = arc_d[s - 1] + point_distance(prev_fx, prev_fy, cur_fx, cur_fy);
			}
			prev_fx = cur_fx;
			prev_fy = cur_fy;
		}
		var tip_px = pts_x[draw_steps];
		var tip_py = pts_y[draw_steps];
		var bridge_sx = noone;
		var bridge_sy = noone;
		if (i == 4) {
			bridge_sx = floor(x - 23 * dir);
			bridge_sy = floor(y + 3);
		} else if (i == 5) {
			bridge_sx = floor(x - 12 * dir);
			bridge_sy = floor(y + 11);
		}

		draw_rear_tentacle_smooth(pts_x, pts_y, nrm_x, nrm_y, arc_d, draw_steps, bridge_sx, bridge_sy, ax, ay, pal);
		// Only draw the horizontal tip capsule while extending/retracting so it does not poke past the player's head when latched
		if (rt.progress < 0.99) {
			draw_tentacle_tip(tip_px, tip_py, pal);
		}
		drain_pts_x[i] = pts_x;
		drain_pts_y[i] = pts_y;
		drain_steps[i] = draw_steps;
	}
}

// Draw front tentacles IN FRONT of Launch Octopus
if (drawing_grab) {
	var is_latched = (substates[0] == 2 && instance_exists(tentacle_target));
	var wave_amp = is_latched ? 2.0 : 3.5;
	var wave_freq = is_latched ? 0.55 : 0.28;

	for (var i = 0; i < 2; i++) {
		var tt = tentacles[i];
		if (tt.len <= 1) continue;

		var ax = floor(x + tt.ox * dir);
		var ay = floor(y + tt.oy);
		var tx = floor(ax + lengthdir_x(tt.len, tt.angle));
		var ty = floor(ay + lengthdir_y(tt.len, tt.angle));

		var dist = point_distance(ax, ay, tx, ty);
		if (dist <= 1) continue;

		var steps = max(2, ceil(dist));
		var perp_x = -(ty - ay) / dist;
		var perp_y = (tx - ax) / dist;
		var horiz = (abs(tx - ax) >= abs(ty - ay));

		var pts_x = array_create(steps + 1);
		var pts_y = array_create(steps + 1);
		for (var s = 0; s <= steps; s++) {
			var u = s / steps;
			var env = sin(u * pi);
			var wave = sin(u * pi * 2.0 - tentacle_wave_t * wave_freq + tt.phase) * wave_amp * env;
			pts_x[s] = floor(lerp(ax, tx, u) + perp_x * wave);
			pts_y[s] = floor(lerp(ay, ty, u) + perp_y * wave);
		}

		var bridge_sx = (i == 1) ? floor(x + 25 * dir) : noone;
		var bridge_sy = (i == 1) ? floor(y + 3) : noone;
		draw_tentacle_curve(pts_x, pts_y, steps, false, bridge_sx, bridge_sy, ax, ay, tx, ty, pal);
		draw_tentacle_tip(tx, ty, pal);
	}
}

if (drawing_drain) {
	var is_draining = (substates[0] == 5);
	var wave_amp = is_draining ? 1.5 : 2.5;
	var wave_freq = is_draining ? 0.45 : 0.30;

	for (var i = 0; i < 3; i++) {
		var tt = drain_tentacles[i];
		if (tt.state == 0 || tt.len <= 1) continue;

		var ax = floor(x + tt.ox * dir);
		var ay = floor(y + tt.oy);
		var tx = floor(x + tt.tip_dx);
		var ty = floor(y + tt.tip_dy);

		var dist = point_distance(ax, ay, tx, ty);
		if (dist <= 1) continue;

		var steps = max(2, ceil(dist));
		var perp_x = -(ty - ay) / dist;
		var perp_y = (tx - ax) / dist;

		var pts_x = array_create(steps + 1);
		var pts_y = array_create(steps + 1);
		for (var s = 0; s <= steps; s++) {
			var u = s / steps;
			var env = sin(u * pi);
			var wave = sin(u * pi * 2.0 - tentacle_wave_t * wave_freq + tt.phase) * wave_amp * env;
			pts_x[s] = floor(lerp(ax, tx, u) + perp_x * wave);
			pts_y[s] = floor(lerp(ay, ty, u) + perp_y * wave);
		}

		var bridge_sx = noone;
		var bridge_sy = noone;
		if (i == 1) {
			bridge_sx = floor(x + 25 * dir);
			bridge_sy = floor(y + 3);
		} else if (i == 2) {
			bridge_sx = floor(x + 11 * dir);
			bridge_sy = floor(y + 8);
		}
		draw_tentacle_curve(pts_x, pts_y, steps, false, bridge_sx, bridge_sy, ax, ay, tx, ty, pal);
		draw_tentacle_tip(tx, ty, pal);
		drain_pts_x[i] = pts_x;
		drain_pts_y[i] = pts_y;
		drain_steps[i] = steps;
	}

	// Draw glowing energy orbs/pulses flowing from the player through all 6 tentacles into Launch Octopus
	if (is_draining && array_length(drain_orbs) > 0) {
		for (var o = 0; o < array_length(drain_orbs); o++) {
			var orb = drain_orbs[o];
			var ti = orb.idx;
			var px_arr = drain_pts_x[ti];
			var py_arr = drain_pts_y[ti];
			var st = drain_steps[ti];
			if (px_arr == noone || st <= 1) continue;

			var si = clamp(floor(orb.u * st), 0, st);
			var oxp = px_arr[si];
			var oyp = py_arr[si];

			// Trailing energy spark slightly behind the orb (toward the player)
			var trail_u = min(1, orb.u + 0.055);
			var tsi = clamp(floor(trail_u * st), 0, st);
			var txp = px_arr[tsi];
			var typ = py_arr[tsi];
			draw_set_color(col_orb_outer);
			draw_rectangle(txp - 1, typ - 1, txp + 1, typ + 1, false);
			draw_set_color(col_white);
			draw_rectangle(txp, typ, txp, typ, false);

			// Main rounded pixel-art energy orb (cyan outer glow, gold mid ring, white core)
			draw_set_color(col_orb_outer);
			draw_rectangle(oxp - 2, oyp - 3, oxp + 2, oyp + 3, false);
			draw_rectangle(oxp - 3, oyp - 2, oxp + 3, oyp + 2, false);
			draw_set_color(col_orb_mid);
			draw_rectangle(oxp - 2, oyp - 1, oxp + 2, oyp + 1, false);
			draw_rectangle(oxp - 1, oyp - 2, oxp + 1, oyp + 2, false);
			draw_set_color(col_white);
			draw_rectangle(oxp - 1, oyp - 1, oxp + 1, oyp + 1, false);
		}
	}

	// Brief cyan/white energy absorption flash on Launch Octopus's torso when a drain pulse lands
	if (drain_pulse_flash > 0 && (drain_pulse_flash mod 4 < 2)) {
		draw_set_alpha(0.65);
		draw_set_color(col_orb_outer);
		draw_circle(floor(x), floor(y - 2), 10, false);
		draw_set_color(col_white);
		draw_circle(floor(x), floor(y - 2), 5, false);
		draw_set_alpha(1);
	}
}

draw_set_color(prev_col);
draw_set_alpha(prev_alpha);
