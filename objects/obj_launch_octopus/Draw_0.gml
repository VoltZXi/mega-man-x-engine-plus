if (ignore_draw) exit;

event_inherited();

if (state == OCTOPUS.TENTACLE_GRAB && tentacle_active) {
	// Exact pixel palette sampled from spr_launch_octopus arms
	var col_outline = make_color_rgb(49, 48, 49);
	var col_red = make_color_rgb(247, 40, 16);
	var col_shadow = make_color_rgb(148, 56, 16);
	var col_pink = make_color_rgb(247, 150, 214);
	var col_white = make_color_rgb(247, 247, 247);

	var prev_col = draw_get_color();
	var prev_alpha = draw_get_alpha();
	draw_set_alpha(1);

	var is_latched = (substates[0] == 2 && instance_exists(tentacle_target));
	var wave_amp = is_latched ? 2.0 : 3.5;
	var wave_freq = is_latched ? 0.55 : 0.28;
	var seg_len = 8;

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
		var horizontal_major = (abs(tx - ax) >= abs(ty - ay));

		// Precompute integer-snapped curve points so outline, fill, and seams align pixel-for-pixel
		var pts_x = array_create(steps + 1);
		var pts_y = array_create(steps + 1);
		for (var s = 0; s <= steps; s++) {
			var u = s / steps;
			var env = sin(u * pi);
			var wave = sin(u * pi * 2.0 - tentacle_wave_t * wave_freq + tt.phase) * wave_amp * env;
			pts_x[s] = floor(lerp(ax, tx, u) + perp_x * wave);
			pts_y[s] = floor(lerp(ay, ty, u) + perp_y * wave);
		}

		// Pass 1: Continuous 1px dark outline (6px-thick tube flush with Launch Octopus's arm nozzle)
		draw_set_color(col_outline);
		// Smoothly bridge the lower arm's downward-slanted sprite end (25*dir, +3) into the tentacle root
		if (i == 1) {
			var sx = floor(x + 25 * dir);
			var sy = floor(y + 3);
			for (var k = 0; k <= 6; k++) {
				var ku = k / 6;
				var kx = floor(lerp(sx, ax, ku));
				var ky = floor(lerp(sy, ay, ku));
				draw_rectangle(kx - 1, ky - 2, kx + 1, ky + 2, false);
			}
		}
		if (horizontal_major) {
			for (var s = 0; s <= steps; s++) {
				var px = pts_x[s];
				var py = pts_y[s];
				draw_rectangle(px - 1, py - 3, px + 1, py + 2, false);
			}
		} else {
			for (var s = 0; s <= steps; s++) {
				var px = pts_x[s];
				var py = pts_y[s];
				draw_rectangle(px - 3, py - 1, px + 2, py + 1, false);
			}
		}

		// Pass 2: 4px striped interior (red top, pink specular stripe, red body, dark red-brown bottom)
		if (i == 1) {
			var sx = floor(x + 25 * dir);
			var sy = floor(y + 3);
			for (var k = 0; k <= 6; k++) {
				var ku = k / 6;
				var kx = floor(lerp(sx, ax, ku));
				var ky = floor(lerp(sy, ay, ku));
				draw_set_color(col_red);
				draw_rectangle(kx, ky - 1, kx, ky - 1, false);
				draw_set_color(col_pink);
				draw_rectangle(kx, ky, kx, ky, false);
				draw_set_color(col_shadow);
				draw_rectangle(kx, ky + 1, kx, ky + 1, false);
			}
		}
		if (horizontal_major) {
			for (var s = 0; s <= steps; s++) {
				var px = pts_x[s];
				var py = pts_y[s];
				var seg = s mod seg_len;
				var body_col = (seg == seg_len - 1) ? col_shadow : col_red;
				draw_set_color(body_col);
				draw_rectangle(px, py - 2, px, py - 2, false);
				draw_set_color(col_pink);
				draw_rectangle(px, py - 1, px, py - 1, false);
				draw_set_color(body_col);
				draw_rectangle(px, py, px, py, false);
				draw_set_color(col_shadow);
				draw_rectangle(px, py + 1, px, py + 1, false);
			}
		} else {
			for (var s = 0; s <= steps; s++) {
				var px = pts_x[s];
				var py = pts_y[s];
				var seg = s mod seg_len;
				var body_col = (seg == seg_len - 1) ? col_shadow : col_red;
				draw_set_color(body_col);
				draw_rectangle(px - 2, py, px - 2, py, false);
				draw_set_color(col_pink);
				draw_rectangle(px - 1, py, px - 1, py, false);
				draw_set_color(body_col);
				draw_rectangle(px, py, px, py, false);
				draw_set_color(col_shadow);
				draw_rectangle(px + 1, py, px + 1, py, false);
			}
		}

		// Pass 3: Crisp 1px dark joint dividers every 8px along the tentacle
		draw_set_color(col_outline);
		if (horizontal_major) {
			for (var s = seg_len; s < steps - 4; s += seg_len) {
				var px = pts_x[s];
				var py = pts_y[s];
				draw_rectangle(px, py - 2, px, py + 1, false);
			}
		} else {
			for (var s = seg_len; s < steps - 4; s += seg_len) {
				var px = pts_x[s];
				var py = pts_y[s];
				draw_rectangle(px - 2, py, px + 1, py, false);
			}
		}

		// Pass 4: Larger 12x8 Launch Octopus arm tip capsule (mirrored cleanly for dir)
		var f = -dir; // +1 facing left (matches raw sprite), -1 facing right
		var x_a, x_b;

		// Capsule outline
		draw_set_color(col_outline);
		x_a = tx - 5 * f; x_b = tx + 4 * f;
		draw_rectangle(min(x_a, x_b), ty - 4, max(x_a, x_b), ty + 3, false);
		x_a = tx - 6 * f; x_b = tx + 5 * f;
		draw_rectangle(min(x_a, x_b), ty - 3, max(x_a, x_b), ty + 2, false);

		// Dark red-brown rim base
		draw_set_color(col_shadow);
		x_a = tx - 5 * f; x_b = tx + 4 * f;
		draw_rectangle(min(x_a, x_b), ty - 3, max(x_a, x_b), ty + 2, false);

		// Bright red body
		draw_set_color(col_red);
		x_a = tx - 3 * f; x_b = tx + 3 * f;
		draw_rectangle(min(x_a, x_b), ty - 3, max(x_a, x_b), ty - 3, false);
		x_a = tx - 4 * f; x_b = tx + 4 * f;
		draw_rectangle(min(x_a, x_b), ty - 1, max(x_a, x_b), ty + 1, false);
		x_a = tx - 4 * f; x_b = tx + 3 * f;
		draw_rectangle(min(x_a, x_b), ty + 2, max(x_a, x_b), ty + 2, false);

		// Pink specular edge + pure white center highlight bar
		draw_set_color(col_pink);
		x_a = tx - 4 * f; x_b = tx + 4 * f;
		draw_rectangle(min(x_a, x_b), ty - 2, max(x_a, x_b), ty - 2, false);
		draw_set_color(col_white);
		x_a = tx - 3 * f; x_b = tx + 2 * f;
		draw_rectangle(min(x_a, x_b), ty - 2, max(x_a, x_b), ty - 2, false);

		// Dark beveled front nozzle crease
		draw_set_color(col_outline);
		x_a = tx - 5 * f;
		draw_rectangle(x_a, ty - 2, x_a, ty + 1, false);
	}

	draw_set_color(prev_col);
	draw_set_alpha(prev_alpha);
}
