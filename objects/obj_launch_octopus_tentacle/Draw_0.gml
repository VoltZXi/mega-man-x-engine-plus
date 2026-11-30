if (!instance_exists(owner)) exit;

// Exact Launch Octopus SNES palette accents for telegraph glint & snap sparks.
var col_pink = make_color_rgb(247, 150, 214);
var col_yellow = make_color_rgb(247, 223, 66);
var col_white = make_color_rgb(247, 247, 247);

// Telegraph: crisp pulsing glint directly on the firing nozzle.
if (state == TENTACLE_STATE.TELEGRAPH) {
	var bx = floor(base_x + out_x * owner.dir * 3);
	var by = floor(base_y + out_y * 3);
	var arm = 3 + ((anim_t div 2) mod 4);
	var glint_col = ((anim_t div 2) mod 2 == 0) ? col_pink : col_yellow;
	draw_set_color(glint_col);
	draw_rectangle(bx - arm, by, bx + arm, by, false);
	draw_rectangle(bx, by - arm, bx, by + arm, false);
	draw_set_color(col_white);
	draw_rectangle(bx - 1, by - 1, bx + 1, by + 1, false);
	draw_set_color(c_white);
	exit;
}

if (draw_u_max <= 0.005) exit;

var tension = (state == TENTACLE_STATE.LATCHED) ? owner.tether_tension : 0;
var is_flashing = (mash_flash > 0) || (constrict_pulse > 0) || (tension > 0.72 && (anim_t mod 4 < 2));

// Sample the curve from u = 0 up to draw_u_max for smooth arc-length rendering.
var samples = 48;
var pts_x = array_create(samples + 1, 0);
var pts_y = array_create(samples + 1, 0);
var cum_len = array_create(samples + 1, 0);

pts_x[0] = base_x;
pts_y[0] = base_y;
for (var i = 1; i <= samples; i++) {
	var u = (i / samples) * draw_u_max;
	var pt = eval_bezier(u);
	pts_x[i] = pt[0];
	pts_y[i] = pt[1];
	cum_len[i] = cum_len[i - 1] + point_distance(pts_x[i - 1], pts_y[i - 1], pts_x[i], pts_y[i]);
}

var total_len = cum_len[samples];
if (total_len < 2) exit;

// Precompute densely-spaced points along the curve (2 px step) for a seamless 5px tube.
var dense_step = 2.0;
var dense_count = max(1, ceil(total_len / dense_step));
var d_x = array_create(dense_count + 1, 0);
var d_y = array_create(dense_count + 1, 0);
var d_ang = array_create(dense_count + 1, 0);
var d_u = array_create(dense_count + 1, 0);

var s_idx = 0;
for (var k = 0; k <= dense_count; k++) {
	var target_d = min(total_len, k * dense_step);
	while (s_idx < samples - 1 && cum_len[s_idx + 1] < target_d) {
		s_idx++;
	}
	var seg_len = max(0.0001, cum_len[s_idx + 1] - cum_len[s_idx]);
	var frac_d = clamp((target_d - cum_len[s_idx]) / seg_len, 0, 1);
	d_x[k] = lerp(pts_x[s_idx], pts_x[s_idx + 1], frac_d);
	d_y[k] = lerp(pts_y[s_idx], pts_y[s_idx + 1], frac_d);
	d_ang[k] = point_direction(pts_x[s_idx], pts_y[s_idx], pts_x[s_idx + 1], pts_y[s_idx + 1]);
	d_u[k] = target_d / total_len;
}

// Pass 1: Continuous 5px charcoal outline (Frame 2) - zero breaks or gaps around bends.
for (var k = 0; k <= dense_count; k++) {
	draw_sprite_ext(spr_launch_octopus_tentacle_seg, 2, floor(d_x[k]), floor(d_y[k]), 1, 1, 0, c_white, 1);
}

// Pass 2: Seamless 3px glossy pink/red/rust interior (Frame 0, or Frame 1 on energy pulse/flash).
var wave_a = 1 - pulse_t;
var wave_b = 1 - frac(pulse_t + 0.5);

for (var k = 0; k <= dense_count; k++) {
	var ang = d_ang[k];
	var yscale_dir = (abs(angle_difference(ang, 0)) > 90) ? -1 : 1;
	var core_frame = 0;
	if (is_flashing) {
		core_frame = 1;
	} else if (!constrict_mode && state == TENTACLE_STATE.LATCHED) {
		var u_pos = d_u[k];
		if (abs(u_pos - wave_a) < 0.045 || abs(u_pos - wave_b) < 0.045) {
			core_frame = 1;
		}
	}
	draw_sprite_ext(spr_launch_octopus_tentacle_seg, core_frame, floor(d_x[k]), floor(d_y[k]), 1, yscale_dir, ang, c_white, 1);
}

// Pass 3: Subtle 1px mechanical joint rings every 8 px (Frame 3, exact spacing of Frame 17 arms).
var joint_every = 4; // 4 * dense_step (2px) = 8px spacing
for (var k = 4; k <= dense_count - 2; k += joint_every) {
	var ang = d_ang[k];
	var yscale_dir = (abs(angle_difference(ang, 0)) > 90) ? -1 : 1;
	draw_sprite_ext(spr_launch_octopus_tentacle_seg, 3, floor(d_x[k]), floor(d_y[k]), 1, yscale_dir, ang, c_white, 1);
}

// Pass 4: Beveled suction nozzle tip aligned along the end tangent.
var tip_angle = d_ang[dense_count];
var tip_yscale = (abs(angle_difference(tip_angle, 0)) > 90) ? -1 : 1;
var tip_frame = ((!constrict_mode && state == TENTACLE_STATE.LATCHED) || is_flashing) ? 1 : 0;
draw_sprite_ext(spr_launch_octopus_tentacle_tip, tip_frame, floor(x), floor(y), 1, tip_yscale, tip_angle, c_white, 1);

// Constrict Crush: draw 3 tight crimson/gold tentacle coils wrapped across the player's torso.
if (constrict_mode && slot_index == 1 && state == TENTACLE_STATE.LATCHED && instance_exists(target)) {
	var cx = floor((target.bbox_left + target.bbox_right) * 0.5);
	var cy = floor((target.bbox_top + target.bbox_bottom) * 0.5);
	var tighten = (constrict_pulse > 0) ? 2 : 0;
	var half_w = 9 - tighten;
	var coil_frame = (constrict_pulse > 0 || mash_flash > 0) ? 1 : 0;

	for (var r = -1; r <= 1; r++) {
		var ry = cy + r * 6;
		// Outline pass across player torso
		for (var wx = -half_w; wx <= half_w; wx += 2) {
			draw_sprite_ext(spr_launch_octopus_tentacle_seg, 2, cx + wx, ry, 1, 1, 0, c_white, 1);
		}
		// Glossy crimson / flash core pass
		for (var wx = -half_w; wx <= half_w; wx += 2) {
			draw_sprite_ext(spr_launch_octopus_tentacle_seg, coil_frame, cx + wx, ry, 1, 1, 0, c_white, 1);
		}
		// Joint rings on the coil
		draw_sprite_ext(spr_launch_octopus_tentacle_seg, 3, cx - 4, ry, 1, 1, 0, c_white, 1);
		draw_sprite_ext(spr_launch_octopus_tentacle_seg, 3, cx + 4, ry, 1, 1, 0, c_white, 1);
	}

	// Crunch impact sparks on each squeeze pulse
	if (constrict_pulse > 2) {
		draw_set_color(col_yellow);
		draw_rectangle(cx - half_w - 4, cy - 4, cx - half_w + 2, cy - 4, false);
		draw_rectangle(cx - half_w - 1, cy - 7, cx - half_w - 1, cy - 1, false);
		draw_rectangle(cx + half_w - 2, cy + 4, cx + half_w + 4, cy + 4, false);
		draw_rectangle(cx + half_w + 1, cy + 1, cx + half_w + 1, cy + 7, false);
		draw_set_color(col_white);
		draw_rectangle(cx - half_w - 2, cy - 5, cx - half_w, cy - 3, false);
		draw_rectangle(cx + half_w, cy + 3, cx + half_w + 2, cy + 5, false);
	}
}

// Crisp pixel-art snap sparks when the player breaks free.
if (snapped && snap_timer <= 8) {
	var tx = floor(x);
	var ty = floor(y);
	draw_set_color(col_pink);
	draw_rectangle(tx - 5, ty, tx + 5, ty, false);
	draw_rectangle(tx, ty - 5, tx, ty + 5, false);
	draw_set_color(col_white);
	draw_rectangle(tx - 2, ty - 2, tx + 2, ty + 2, false);
}

draw_set_color(c_white);
draw_set_alpha(1);
