if (global.paused && global.pause_type != pause_types.boss_death) exit;

// Clean up immediately if Launch Octopus is gone or dying.
if (!instance_exists(owner) || owner.dead || owner.state == boss_states.death) {
	instance_destroy();
	exit;
}

local_game_speed_update();
if (!local_game_run_step) exit;

// Anchor the tentacle base to its exact nozzle on Launch Octopus's Frame 17 sprite.
base_x = owner.x + base_off_x * owner.dir;
base_y = owner.y + base_off_y;

anim_t++;
if (mash_flash > 0) mash_flash--;

// Camera bounds so overhead & underfloor sweeping arcs always stay cleanly framed.
var vx = 0, vy = 0, vw = global.view_width, vh = global.view_height;
if (instance_exists(obj_camera_rds)) {
	var v_id = obj_camera_rds.view_id;
	vx = __view_get(e__VW.XView, v_id);
	vy = __view_get(e__VW.YView, v_id);
	vw = __view_get(e__VW.WView, v_id);
	vh = __view_get(e__VW.HView, v_id);
}

switch (state) {
	case TENTACLE_STATE.TELEGRAPH:
		x = base_x;
		y = base_y;
		draw_u_max = 0;
		telegraph_timer--;
		if (telegraph_timer <= 0) {
			var aim_inst = (required_target != noone && instance_exists(required_target)) ? required_target : owner.nearest_player;
			if (instance_exists(aim_inst)) {
				var aim_x = (aim_inst.bbox_left + aim_inst.bbox_right) * 0.5 + attach_off_x * owner.dir;
				var aim_y = (aim_inst.bbox_top + aim_inst.bbox_bottom) * 0.5 + attach_off_y;
				dir_angle = point_direction(x, y, aim_x, aim_y);
			} else {
				dir_angle = (owner.dir == 1) ? 0 : 180;
			}
			audio_play(snd_octopus_missile);
			state = TENTACLE_STATE.EXTENDING;
		}
		break;

	case TENTACLE_STATE.EXTENDING:
		extend_timer++;
		var prev_x = x;
		var prev_y = y;

		var track_inst = noone;
		if (required_target != noone && instance_exists(required_target)) {
			track_inst = required_target;
		} else if (instance_exists(owner.nearest_player)) {
			track_inst = owner.nearest_player;
		}

		if (arc_mode != 0) {
			// Sweeping overhead / underfloor arc flight with slight tracking & limited reach.
			if (instance_exists(track_inst) && !track_inst.dead && track_inst.hp > 0) {
				var tx = (track_inst.bbox_left + track_inst.bbox_right) * 0.5 + attach_off_x * owner.dir;
				var ty = (track_inst.bbox_top + track_inst.bbox_bottom) * 0.5 + attach_off_y;
				var dg = point_distance(goal_x, goal_y, tx, ty);
				if (dg > 0.5) {
					var ag = point_direction(goal_x, goal_y, tx, ty);
					var step_g = min(dg, arc_track_speed);
					goal_x += lengthdir_x(step_g, ag);
					goal_y += lengthdir_y(step_g, ag);
				}
				// Respect limited range from Launch Octopus's body.
				var d_boss = point_distance(owner.x, owner.y, goal_x, goal_y);
				if (d_boss > max_range) {
					var a_boss = point_direction(owner.x, owner.y, goal_x, goal_y);
					goal_x = owner.x + lengthdir_x(max_range, a_boss);
					goal_y = owner.y + lengthdir_y(max_range, a_boss);
				}
			}

			update_bezier(goal_x, goal_y, vx, vy, vw, vh);
			var arc_len = bezier_len();
			arc_progress = min(1, arc_progress + extend_speed / arc_len);
			draw_u_max = arc_progress;
			var tip_pt = eval_bezier(arc_progress);
			x = tip_pt[0];
			y = tip_pt[1];
		} else {
			// Front tentacles: straight flight with slight angular tracking & limited range.
			if (instance_exists(track_inst) && !track_inst.dead && track_inst.hp > 0) {
				var track_x = (track_inst.bbox_left + track_inst.bbox_right) * 0.5 + attach_off_x * owner.dir;
				var track_y = (track_inst.bbox_top + track_inst.bbox_bottom) * 0.5 + attach_off_y;
				var desired_dir = point_direction(x, y, track_x, track_y);
				var diff = angle_difference(desired_dir, dir_angle);
				dir_angle += clamp(diff, -turn_rate, turn_rate);
			}
			x += lengthdir_x(extend_speed, dir_angle);
			y += lengthdir_y(extend_speed, dir_angle);
			draw_u_max = 1;
			update_bezier(x, y, vx, vy, vw, vh);
		}

		// Swept collision check against the player.
		var check_obj = (required_target != noone && instance_exists(required_target)) ? required_target : obj_player_parent;
		var hit_player = collision_circle(x, y, tip_radius, check_obj, false, true);
		if (hit_player == noone) {
			hit_player = collision_line(prev_x, prev_y, x, y, check_obj, false, true);
		}

		if (instance_exists(hit_player)
			&& !hit_player.dead
			&& hit_player.hp > 0
			&& !hit_player.immortal
			&& !hit_player.immunity
			&& !hit_player.weapon_demo
			&& hit_player.state != states.death
			&& hit_player.state != states.grabbed
			&& hit_player.state != states.teleport_dash) {

			state = TENTACLE_STATE.LATCHED;
			target = hit_player;
			arc_progress = 1;
			draw_u_max = 1;

			// Disable base + special weapons while keeping movement/jumping free.
			if (is_primary) {
				with (target) {
					weapons_disabled = true;
					player_charge_reset();
					player_disable_speed_gear();
					if (saber_state != noone) {
						player_saber_reset();
						player_check_fall();
						player_check_idle();
					}
					grab_count = 0;
					grab_last_dir = 0;
				}
			} else {
				target.weapons_disabled = true;
			}

			x = (target.bbox_left + target.bbox_right) * 0.5 + attach_off_x * owner.dir;
			y = (target.bbox_top + target.bbox_bottom) * 0.5 + attach_off_y;
			goal_x = x;
			goal_y = y;
			update_bezier(x, y, vx, vy, vw, vh);
			audio_play(snd_octopus_drain);
			break;
		}

		// Miss condition: reached end of arc or limited range.
		if (arc_mode != 0) {
			if (arc_progress >= 1) {
				state = TENTACLE_STATE.RETRACTING;
			}
		} else {
			var max_steps = ceil(max_range / max(1, extend_speed)) + 12;
			if (point_distance(base_x, base_y, x, y) >= max_range || extend_timer >= max_steps) {
				state = TENTACLE_STATE.RETRACTING;
			}
		}
		break;

	case TENTACLE_STATE.LATCHED:
		if (!instance_exists(target) || target.dead || target.hp <= 0 || target.state == states.death) {
			target = noone;
			state = TENTACLE_STATE.RETRACTING;
			break;
		}

		target.weapons_disabled = true;
		x = (target.bbox_left + target.bbox_right) * 0.5 + attach_off_x * owner.dir;
		y = (target.bbox_top + target.bbox_bottom) * 0.5 + attach_off_y;
		goal_x = x;
		goal_y = y;
		arc_progress = 1;
		draw_u_max = 1;
		update_bezier(x, y, vx, vy, vw, vh);

		// Energy pulse speed scales with how many tentacles are latched.
		var latched_n = max(1, owner.tether_latched_count);
		pulse_t = frac(pulse_t + 0.016 + latched_n * 0.006);
		break;

	case TENTACLE_STATE.RETRACTING:
		if (snapped) snap_timer++;

		if (arc_mode != 0) {
			update_bezier(goal_x, goal_y, vx, vy, vw, vh);
			var arc_len = bezier_len();
			arc_progress -= retract_speed / arc_len;
			if (arc_progress <= 0) {
				instance_destroy();
				exit;
			}
			draw_u_max = arc_progress;
			var ret_pt = eval_bezier(arc_progress);
			x = ret_pt[0];
			y = ret_pt[1];
		} else {
			var dist = point_distance(x, y, base_x, base_y);
			if (dist <= retract_speed) {
				instance_destroy();
				exit;
			}
			var back_dir = point_direction(x, y, base_x, base_y);
			x += lengthdir_x(retract_speed, back_dir);
			y += lengthdir_y(retract_speed, back_dir);
			draw_u_max = 1;
			update_bezier(x, y, vx, vy, vw, vh);
		}
		break;
}
