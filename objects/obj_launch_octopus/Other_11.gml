enum OCTOPUS {
	MISSILE,
	JUMP_MISSILE,
	JUMP_WHIRLPOOL,
	WHIRLPOOL,
	PIRANHA,
	ENERGY_DRAIN,
	TENTACLE_GRAB,
	TENTACLE_DRAIN
}
switch (state) {
	#region Jump before Whirlpool Attack
	case OCTOPUS.JUMP_WHIRLPOOL:
		if (t == 0) {
			animation_play("fall");
			v_speed = -jump_strength;
			grav = gravity_default;
			look_at_player();
			h_speed = (distance_x) / (abs(v_speed / grav)) * dir;
		}
		if (v_speed >= 0) {
			state_set(OCTOPUS.WHIRLPOOL);
			var whirlpool_inst = instance_create_depth(x - 32, y, layer_get_depth(layer_get_id("Camera")) + 10, obj_launch_octopus_tornado);
			whirlpool_inst.owner = id;
			h_speed = 0;
			grav = 0;
		}
		break;
	#endregion
	#region Jump to Attack with Missile
	case OCTOPUS.JUMP_MISSILE:
		if (t == 0) {
			look_at_player();
			for (var i = 0; i < 3; i++) {
				var inst = instance_create_depth(x, y, depth - 5, obj_launch_octopus_missile);
				inst.h_speed = (inst.abs_hspeed - (i - 1) * 0.1) * dir;
				if (i == 0) {
					inst.v_speed = -0.25;
				} else if (i == 1) {
					inst.v_speed = -0.6;
				} else {
					inst.v_speed = 0.6;	
				}
				inst.v_speed *= missile_speed_multiplier.vsp;
				inst.h_speed *= missile_speed_multiplier.hsp;
				inst.dir = dir;
				inst.xscale = -dir;
				audio_play(snd_octopus_missile);
			}
		}
		if (substates[0] == 0) {
			if (t == 0) {
				animation_play("missile_1");
				v_speed = -jump_strength * 3/4;
				grav = gravity_default;
				h_speed = (64) / (abs(v_speed / grav)) * dir;
			}
			if (v_speed >= 0) {
				animation_play("missile_2");
				state_set(state, 0, [1]);
			}
		} else {
			if (t == 18) {
				animation_play("missile_3");	
			}
		}
		if (substates[0] && is_on_floor()) {
			state_set(boss_states.idle, 0, [1]);
			h_speed = 0;
			v_speed = 0;
			grav = 0;
		}
		break;
	#endregion
	#region Whirlpool (Spin attack)
	case OCTOPUS.WHIRLPOOL:
		animation_play("whirlpool");
		if (substates[0] == 0) {
			grab_player = true;
			grav = 0;
			v_speed = 0;
			if (t < whirlpool_length / 2) {
				move_y(whirlpool_speed)
			} else {
				move_y(-whirlpool_speed);
			}
			if (grabbing_player) {
				state_set(OCTOPUS.ENERGY_DRAIN);
				grab_player_inst.locked = true;
				move_y(grab_player_inst.y - y);
				move_y(-grab_player_inst.energy_drain_y);
				dir = grab_player_inst.dir;
				if (place_meeting(x - 4, y, obj_block_parent)) {
					move_x(-4);
					move_x(8);
				} else if (place_meeting(x + 4, y, obj_block_parent)) {
					move_x(4);
					move_x(-8);
				}
				grab_player_inst.y = y + grab_player_inst.energy_drain_y;
				grab_player_inst.x = x + grab_player_inst.energy_drain_x*grab_player_inst.dir;
				with (grab_player_inst) {
					player_charge_reset();
					player_saber_reset();
					using_special_weapon = false;
					if (instance_exists(special_inst)) {
						instance_destroy(special_inst);
						special_inst = noone;
					}
					charge_enabled = false;
					saber_enabled = false;
					shoot_enabled = false;
				}
				v_speed = 0;
				h_speed = 0;
				break;
			}
		
			if (t >= whirlpool_length) {
				v_speed = 0;
				grav = gravity_default;
				state_set(state, 0, [1]);
				grabbing_player = false;
				grab_player = false;
				grab_player_inst = noone;
			}
		} else {
			grav = 0;
			v_speed = 0;
			move_y(-whirlpool_speed);
			if (is_on_ceil()) {
				state_set(boss_states.fall, 0, [0]);
				look_at_player();
				grav = gravity_default;
			}
		}
		break;
	#endregion
	#region Energy Drain
	case OCTOPUS.ENERGY_DRAIN:
		grav = 0;
		v_speed = 0;
		h_speed = 0;
		animation_play("energy_drain");
		with (grab_player_inst) {
			animation_play("energy_drain");	
		}
		grab_player_inst.grab_wait = -1;
		if (t mod 32 == 31) {
			grab_player_inst.hp--;
			// Can overheal past the 32 the fight starts at, up to max_hp (64).
			hp = min(max_hp, hp + 1);
			audio_play(snd_octopus_drain);
		}
		if (grab_player_inst.hp == 0 || grab_player_inst.grab_count > grab_move_limit) {
			state_set(OCTOPUS.WHIRLPOOL, 0, [1]);
			if (grab_player_inst.hp > 0) {
				move_y(-16 - (19 - grab_player_inst.energy_drain_y));	
			}
			with (grab_player_inst) {
				grab_count = 0;
				if (hp <= 0) {
					state_set(states.death);
				} else {
					player_check_fall();
					player_check_idle();
					charge_enabled = true;
					locked = false;
					saber_enabled = true;
					shoot_enabled = true;
				}
			}
			grabbing_player = false;
			grab_player = false;
			grab_player_inst = noone;
			grav = gravity_default;
		}
		break;
	#endregion
	#region
	case OCTOPUS.PIRANHA:
		if (t == 0) {
			animation_play("piranha");	
		}
		if (t == 35) {
			var pos = [{x: 56, y: -10}, {x: 40, y: 6}, {x: -40, y: 6}, {x: -56, y: -10}];
			for (var i = 0; i < 4; i++) {
				var inst = instance_create_depth(x + pos[i].x*dir, y + pos[i].y, depth - 5, obj_launch_octopus_piranha);
				inst.dir = (i < 2) ? dir : -dir;
				inst.xscale = -inst.dir;
				audio_play(snd_octopus_missile);
			}
		}
		if (animation_on_end()) {
			state_set(boss_states.idle);	
		}
		break;
	#endregion
	#region Tentacle Grab
	case OCTOPUS.TENTACLE_GRAB:
		h_speed = 0;
		if (!is_on_floor()) {
			grav = gravity_default;
		} else {
			grav = 0;
			v_speed = 0;
		}

		var cur_range = desperate ? tentacle_range_desperate : tentacle_range;
		var cur_pull_speed = desperate ? tentacle_pull_speed_desperate : tentacle_pull_speed;
		var cur_hold_time = desperate ? tentacle_hold_time_desperate : tentacle_hold_time;
		var cur_extend_speed = tentacle_extend_speed + (desperate ? 1.5 : 0);

		// Transition into Energy Drain if a player made contact with Launch Octopus's body while tentacles are out
		if ((substates[0] == 1 || substates[0] == 2) && grabbing_player && instance_exists(grab_player_inst)) {
			tentacle_active = false;
			tentacle_target = noone;
			grab_player = false;
			if (tentacle_invuln) {
				tentacle_invuln = false;
				if (instance_exists(nearest_player) && !nearest_player.dead && nearest_player.hp > 0) {
					damageable = true;
				}
			}
			state_set(OCTOPUS.ENERGY_DRAIN);
			grab_player_inst.locked = true;
			move_y(grab_player_inst.y - y);
			move_y(-grab_player_inst.energy_drain_y);
			dir = grab_player_inst.dir;
			if (place_meeting(x - 4, y, obj_block_parent)) {
				move_x(-4);
				move_x(8);
			} else if (place_meeting(x + 4, y, obj_block_parent)) {
				move_x(4);
				move_x(-8);
			}
			grab_player_inst.y = y + grab_player_inst.energy_drain_y;
			grab_player_inst.x = x + grab_player_inst.energy_drain_x * grab_player_inst.dir;
			with (grab_player_inst) {
				player_charge_reset();
				player_saber_reset();
				using_special_weapon = false;
				if (instance_exists(special_inst)) {
					instance_destroy(special_inst);
					special_inst = noone;
				}
				charge_enabled = false;
				saber_enabled = false;
				shoot_enabled = false;
			}
			v_speed = 0;
			h_speed = 0;
			break;
		}

		tentacle_wave_t++;

		switch (substates[0]) {
			// Phase 0: Windup (stationary on ground, face player, telegraph)
			case 0:
				if (t == 0) {
					look_at_player();
					animation_play("tentacle_windup", 0);
					tentacle_active = false;
					tentacle_target = noone;
					tentacle_hold_timer = 0;
					tentacle_miss_pause = 0;
					grab_player = false;
					grabbing_player = false;
					grab_player_inst = noone;
				}
				if (t >= tentacle_windup_time && is_on_floor()) {
					look_at_player();
					animation_play("tentacle_extend", 0);
					audio_play(snd_octopus_missile);
					var base_angle = (dir == 1) ? 0 : 180;
					var min_diff = (dir == 1) ? -tentacle_max_angle_down : -tentacle_max_angle_up;
					var max_diff = (dir == 1) ? tentacle_max_angle_up : tentacle_max_angle_down;
					for (var i = 0; i < 2; i++) {
						var tt = tentacles[i];
						var ax = x + tt.ox * dir;
						var ay = y + tt.oy;
						var target_angle = base_angle;
						if (instance_exists(nearest_player)) {
							var aim_dx = max(16, (nearest_player.x - ax) * dir) * dir;
							var aim_dy = (nearest_player.y + tt.target_oy) - ay;
							var raw_angle = point_direction(0, 0, aim_dx, aim_dy);
							var diff = clamp(angle_difference(raw_angle, base_angle), min_diff, max_diff);
							target_angle = base_angle + diff;
						}
						tt.angle = target_angle;
						tt.len = 0;
						tt.blocked = false;
						tt.tip_x = ax;
						tt.tip_y = ay;
					}
					tentacle_active = true;
					tentacle_invuln = true;
					damageable = false;
					grab_player = true;
					substates[0] = 1;
				}
				break;

			// Phase 1: Extending forward toward the player
			case 1:
				animation_play("tentacle_extend");
				grab_player = true;
				var all_maxed = true;
				var caught_player = noone;

				for (var i = 0; i < 2; i++) {
					var tt = tentacles[i];
					var ax = x + tt.ox * dir;
					var ay = y + tt.oy;
					if (!tt.blocked && tt.len < cur_range) {
						var next_len = min(cur_range, tt.len + cur_extend_speed);
						var next_x = ax + lengthdir_x(next_len, tt.angle);
						var next_y = ay + lengthdir_y(next_len, tt.angle);
						if (collision_point(next_x, next_y, obj_block_parent, false, true) != noone) {
							tt.blocked = true;
						} else {
							tt.len = next_len;
						}
					}
					if (!tt.blocked && tt.len < cur_range) {
						all_maxed = false;
					}
					tt.tip_x = ax + lengthdir_x(tt.len, tt.angle);
					tt.tip_y = ay + lengthdir_y(tt.len, tt.angle);

					// Check if this tentacle touched any valid player along its extended reach
					if (caught_player == noone && tt.len > 4) {
						var p_count = instance_number(obj_player_parent);
						for (var p = 0; p < p_count; p++) {
							var pl = instance_find(obj_player_parent, p);
							if (!pl.dead && !pl.immortal && !pl.immunity && pl.hp > 0
								&& pl.state != states.dolor
								&& pl.state != states.grabbed
								&& pl.state != states.death
								&& pl.state != states.teleport_dash
								&& pl.state != states.ride) {
								var hit = (collision_line(ax, ay, tt.tip_x, tt.tip_y, pl, false, false) == pl)
									|| (collision_circle(tt.tip_x, tt.tip_y, 7, pl, false, false) == pl);
								if (hit) {
									caught_player = pl;
									break;
								}
							}
						}
					}
				}

				if (caught_player != noone) {
					tentacle_target = caught_player;
					tentacle_hold_timer = 0;
					audio_play(snd_octopus_drain);
					substates[0] = 2;
				} else if (all_maxed) {
					tentacle_miss_pause++;
					if (tentacle_miss_pause >= 10) {
						grab_player = false;
						substates[0] = 3;
					}
				}
				break;

			// Phase 2: Latched onto player, pulling them toward Launch Octopus
			case 2:
				animation_play("tentacle_extend");
				grab_player = true;
				tentacle_hold_timer++;

				// Validate latched player
				if (!instance_exists(tentacle_target) || tentacle_target.dead || tentacle_target.hp <= 0
					|| tentacle_target.immunity
					|| tentacle_target.state == states.dolor
					|| tentacle_target.state == states.death
					|| tentacle_target.state == states.teleport_dash
					|| tentacle_target.state == states.ride) {
					tentacle_target = noone;
					grab_player = false;
					if (tentacle_invuln) {
						tentacle_invuln = false;
						if (instance_exists(nearest_player) && !nearest_player.dead && nearest_player.hp > 0) {
							damageable = true;
						}
					}
					substates[0] = 3;
					break;
				}

				// Pull player toward Launch Octopus's body
				var pull_dest_x = x + 10 * dir;
				var pull_dest_y = y - 2;
				var dx_pull = pull_dest_x - tentacle_target.x;
				var dy_pull = pull_dest_y - tentacle_target.y;
				var dist_pull = point_distance(tentacle_target.x, tentacle_target.y, pull_dest_x, pull_dest_y);
				if (dist_pull > 0) {
					var pull_x = (dx_pull / dist_pull) * cur_pull_speed;
					var pull_y = (abs(dy_pull) > 6) ? ((dy_pull / dist_pull) * cur_pull_speed * 0.65) : 0;
					with (tentacle_target) {
						if (!dead && state != states.grabbed && state != states.teleport_dash) {
							move_x(pull_x);
							if (pull_y != 0) {
								move_y(pull_y);
							}
						}
					}
				}

				// Update both tentacle tips to stay latched onto the player's torso after pull
				var max_stretch = 0;
				for (var i = 0; i < 2; i++) {
					var tt = tentacles[i];
					var ax = x + tt.ox * dir;
					var ay = y + tt.oy;
					tt.tip_x = tentacle_target.x;
					tt.tip_y = tentacle_target.y + tt.target_oy;
					tt.angle = point_direction(ax, ay, tt.tip_x, tt.tip_y);
					tt.len = point_distance(ax, ay, tt.tip_x, tt.tip_y);
					if (tt.len > max_stretch) {
						max_stretch = tt.len;
					}
				}

				// Check direct body contact to transition into Energy Drain
				if (place_meeting(x, y, tentacle_target) && !tentacle_target.immortal && !tentacle_target.immunity && tentacle_target.state != states.dolor) {
					grabbing_player = true;
					grab_player_inst = tentacle_target;
					grab_player = false;
					tentacle_active = false;
					tentacle_target = noone;
					if (tentacle_invuln) {
						tentacle_invuln = false;
						if (instance_exists(nearest_player) && !nearest_player.dead && nearest_player.hp > 0) {
							damageable = true;
						}
					}
					with (grab_player_inst) {
						state_set(states.grabbed, 0, [0, 0, 0, 0, 0]);
						locked = true;
						player_charge_reset();
						player_saber_reset();
						using_special_weapon = false;
						if (instance_exists(special_inst)) {
							instance_destroy(special_inst);
							special_inst = noone;
						}
						charge_enabled = false;
						saber_enabled = false;
						shoot_enabled = false;
					}
					state_set(OCTOPUS.ENERGY_DRAIN);
					move_y(grab_player_inst.y - y);
					move_y(-grab_player_inst.energy_drain_y);
					dir = grab_player_inst.dir;
					if (place_meeting(x - 4, y, obj_block_parent)) {
						move_x(-4);
						move_x(8);
					} else if (place_meeting(x + 4, y, obj_block_parent)) {
						move_x(4);
						move_x(-8);
					}
					grab_player_inst.y = y + grab_player_inst.energy_drain_y;
					grab_player_inst.x = x + grab_player_inst.energy_drain_x * grab_player_inst.dir;
					v_speed = 0;
					h_speed = 0;
					break;
				}

				// Release and retract if hold time expires, player stretches past max range, or gets behind Octopus
				var escaped_range = (max_stretch > cur_range + 28);
				var behind_boss = (sign(tentacle_target.x - x) == -dir && abs(tentacle_target.x - x) > 20);
				if (tentacle_hold_timer >= cur_hold_time || escaped_range || behind_boss) {
					tentacle_target = noone;
					grab_player = false;
					if (tentacle_invuln) {
						tentacle_invuln = false;
						if (instance_exists(nearest_player) && !nearest_player.dead && nearest_player.hp > 0) {
							damageable = true;
						}
					}
					substates[0] = 3;
				}
				break;

			// Phase 3: Retracting tentacles back to forward arms
			case 3:
				grab_player = false;
				var all_retracted = true;
				for (var i = 0; i < 2; i++) {
					var tt = tentacles[i];
					var ax = x + tt.ox * dir;
					var ay = y + tt.oy;
					tt.len = max(0, tt.len - tentacle_retract_speed);
					tt.tip_x = ax + lengthdir_x(tt.len, tt.angle);
					tt.tip_y = ay + lengthdir_y(tt.len, tt.angle);
					if (tt.len > 0) {
						all_retracted = false;
					}
				}
				if (all_retracted) {
					tentacle_active = false;
					if (tentacle_invuln) {
						tentacle_invuln = false;
						if (instance_exists(nearest_player) && !nearest_player.dead && nearest_player.hp > 0) {
							damageable = true;
						}
					}
					animation_play("tentacle_retract", 0);
					substates[0] = 4;
				}
				break;

			// Phase 4: Recovery pose back to idle
			case 4:
				if (animation_on_end()) {
					state_set(boss_states.idle, 0, [0]);
				}
				break;
		}
		break;
	#endregion
	#region Tentacle Drain (Long-Range 4-Stage 5-Tentacle Tether)
	case OCTOPUS.TENTACLE_DRAIN:
		h_speed = 0;
		if (!is_on_floor()) {
			grav = gravity_default;
		} else {
			grav = 0;
			v_speed = 0;
		}

		tentacle_wave_t++;
		if (drain_pulse_flash > 0) drain_pulse_flash--;

		var cur_drain_extend_speed = drain_extend_speed + (desperate ? 1.5 : 0);
		var cur_drain_track_speed = drain_track_speed + (desperate ? 1.2 : 0);
		var cur_drain_rear_speed = drain_rear_speed + (desperate ? 1.5 : 0);
		var cur_second_delay = desperate ? drain_second_delay_desperate : drain_second_delay;
		var cur_third_delay = desperate ? drain_third_delay_desperate : drain_third_delay;
		var cur_rear_delay = desperate ? drain_rear_delay_desperate : drain_rear_delay;

		switch (substates[0]) {
			// Phase 0: Windup & choose 1st tentacle (top if player airborne, bottom if grounded)
			case 0:
				if (t == 0) {
					look_at_player();
					animation_play("tentacle_windup", 0);
					drain_active = false;
					drain_target = noone;
					drain_stage_timer = 0;
					drain_miss_pause = 0;
					drain_tick_timer = 0;
					drain_pulse_flash = 0;
					drain_orbs = [];
					grab_player = false;
					grabbing_player = false;
					grab_player_inst = noone;
					for (var i = 0; i < 6; i++) {
						drain_tentacles[i].state = 0;
						drain_tentacles[i].len = 0;
						drain_tentacles[i].progress = 0;
						drain_tentacles[i].blocked = false;
					}
				}
				if (t >= tentacle_windup_time && is_on_floor()) {
					look_at_player();
					animation_play("tentacle_extend", 0);
					audio_play(snd_octopus_missile);

					var player_in_air = false;
					if (instance_exists(nearest_player)) {
						with (nearest_player) {
							player_in_air = !is_on_floor();
						}
					}
					drain_first_idx = player_in_air ? 0 : 1;
					drain_second_idx = 1 - drain_first_idx;
					drain_third_idx = 2;

					var tt = drain_tentacles[drain_first_idx];
					var ax = x + tt.ox * dir;
					var ay = y + tt.oy;
					var base_angle = (dir == 1) ? 0 : 180;
					var min_diff = (dir == 1) ? -10 : -60;
					var max_diff = (dir == 1) ? 60 : 10;
					var target_angle = base_angle;
					if (instance_exists(nearest_player)) {
						var aim_dx = max(16, (nearest_player.x - ax) * dir) * dir;
						var aim_dy = (nearest_player.y + tt.target_oy) - ay;
						var raw_angle = point_direction(0, 0, aim_dx, aim_dy);
						var diff = clamp(angle_difference(raw_angle, base_angle), min_diff, max_diff);
						target_angle = base_angle + diff;
					}
					tt.angle = target_angle;
					tt.len = 0;
					tt.blocked = false;
					tt.state = 1;
					tt.tip_x = ax;
					tt.tip_y = ay;
					tt.tip_dx = ax - x;
					tt.tip_dy = ay - y;

					drain_active = true;
					substates[0] = 1;
				}
				break;

			// Phase 1: Extending 1st front tentacle at long range
			case 1:
				animation_play("tentacle_extend");
				var tt = drain_tentacles[drain_first_idx];
				var ax = x + tt.ox * dir;
				var ay = y + tt.oy;

				if (!tt.blocked && tt.len < drain_range) {
					var next_len = min(drain_range, tt.len + cur_drain_extend_speed);
					var next_x = ax + lengthdir_x(next_len, tt.angle);
					var next_y = ay + lengthdir_y(next_len, tt.angle);
					if (collision_point(next_x, next_y, obj_block_parent, false, true) != noone) {
						tt.blocked = true;
					} else {
						tt.len = next_len;
					}
				}
				tt.tip_x = ax + lengthdir_x(tt.len, tt.angle);
				tt.tip_y = ay + lengthdir_y(tt.len, tt.angle);
				tt.tip_dx = tt.tip_x - x;
				tt.tip_dy = tt.tip_y - y;

				var caught_player = noone;
				if (tt.len > 4) {
					var p_count = instance_number(obj_player_parent);
					for (var p = 0; p < p_count; p++) {
						var pl = instance_find(obj_player_parent, p);
						if (!pl.dead && !pl.immortal && !pl.immunity && pl.hp > 0
							&& pl.state != states.dolor
							&& pl.state != states.grabbed
							&& pl.state != states.death
							&& pl.state != states.teleport_dash
							&& pl.state != states.ride) {
							var hit = (collision_line(ax, ay, tt.tip_x, tt.tip_y, pl, false, false) == pl)
								|| (collision_circle(tt.tip_x, tt.tip_y, 8, pl, false, false) == pl);
							if (hit) {
								caught_player = pl;
								break;
							}
						}
					}
				}

				if (caught_player != noone) {
					drain_target = caught_player;
					grab_player_inst = caught_player;
					tt.state = 2;
					drain_stage_timer = 0;
					audio_play(snd_octopus_drain);
					// Stage 1: Does NOT disable player actions or movement — only initializes shake-off tracking
					with (drain_target) {
						grab_count = 0;
						grab_last_dir = 0;
					}
					substates[0] = 2;
				} else if (tt.blocked || tt.len >= drain_range) {
					drain_miss_pause++;
					if (drain_miss_pause >= 10) {
						substates[0] = 6;
					}
				}
				break;

			// Phase 2: Stage 1 — 1st front tentacle latched (full actions & mobility kept, shake to break, 2nd front tentacle tracks)
			case 2:
				animation_play("tentacle_extend");
				if (!instance_exists(drain_target) || drain_target.dead || drain_target.hp <= 0
					|| drain_target.state == states.death || drain_target.state == states.ride) {
					if (instance_exists(drain_target)) {
						drain_target.grab_count = 0;
					}
					drain_target = noone;
					grab_player_inst = noone;
					substates[0] = 6;
					break;
				}

				// Keep 1st tentacle latched onto the player
				var tt1 = drain_tentacles[drain_first_idx];
				var ax1 = x + tt1.ox * dir;
				var ay1 = y + tt1.oy;
				tt1.tip_x = drain_target.x;
				tt1.tip_y = drain_target.y + tt1.target_oy;
				tt1.tip_dx = tt1.tip_x - x;
				tt1.tip_dy = tt1.tip_y - y;
				tt1.angle = point_direction(ax1, ay1, tt1.tip_x, tt1.tip_y);
				tt1.len = point_distance(ax1, ay1, tt1.tip_x, tt1.tip_y);

				// Shake-off check using the same grab_move_limit as Energy Drain
				var move_p = drain_target.key_p_right - drain_target.key_p_left;
				if (move_p != 0 && move_p != drain_target.grab_last_dir) {
					drain_target.grab_last_dir = move_p;
					drain_target.grab_count++;
				}
				if (drain_target.grab_count > grab_move_limit) {
					drain_target.grab_count = 0;
					drain_target = noone;
					grab_player_inst = noone;
					substates[0] = 6;
					break;
				}

				// Escalate: after delay, launch the 2nd front tentacle to track down the player
				drain_stage_timer++;
				var tt2 = drain_tentacles[drain_second_idx];
				var ax2 = x + tt2.ox * dir;
				var ay2 = y + tt2.oy;
				if (drain_stage_timer >= cur_second_delay && tt2.state == 0) {
					tt2.state = 1;
					tt2.tip_x = ax2;
					tt2.tip_y = ay2;
					tt2.tip_dx = ax2 - x;
					tt2.tip_dy = ay2 - y;
					tt2.len = 0;
					audio_play(snd_octopus_missile);
				}

				if (tt2.state == 1) {
					var dest_x2 = drain_target.x;
					var dest_y2 = drain_target.y + tt2.target_oy;
					var dist_to_pl = point_distance(tt2.tip_x, tt2.tip_y, dest_x2, dest_y2);
					if (dist_to_pl <= cur_drain_track_speed + 8 && !drain_target.immunity && drain_target.state != states.teleport_dash) {
						// 2nd front tentacle connected — Stage 2: disable weapons & EX/ultimates while keeping mobility!
						tt2.tip_x = dest_x2;
						tt2.tip_y = dest_y2;
						tt2.tip_dx = tt2.tip_x - x;
						tt2.tip_dy = tt2.tip_y - y;
						tt2.angle = point_direction(ax2, ay2, tt2.tip_x, tt2.tip_y);
						tt2.len = point_distance(ax2, ay2, tt2.tip_x, tt2.tip_y);
						tt2.state = 2;
						audio_play(snd_octopus_drain);
						with (drain_target) {
							var was_special = using_special_weapon;
							weapons_disabled = true;
							shoot_enabled = false;
							charge_enabled = false;
							saber_enabled = false;
							player_charge_reset();
							player_saber_reset();
							player_disable_speed_gear();
							audio_stop(nova_strike_sound);
							using_special_weapon = false;
							if (instance_exists(special_inst)) {
								instance_destroy(special_inst);
								special_inst = noone;
							}
							if (was_special) {
								player_check_fall();
								player_check_idle();
							}
						}
						drain_stage_timer = 0;
						substates[0] = 3;
					} else {
						var track_ang = point_direction(tt2.tip_x, tt2.tip_y, dest_x2, dest_y2);
						tt2.tip_x += lengthdir_x(cur_drain_track_speed, track_ang);
						tt2.tip_y += lengthdir_y(cur_drain_track_speed, track_ang);
						tt2.tip_dx = tt2.tip_x - x;
						tt2.tip_dy = tt2.tip_y - y;
						tt2.angle = point_direction(ax2, ay2, tt2.tip_x, tt2.tip_y);
						tt2.len = point_distance(ax2, ay2, tt2.tip_x, tt2.tip_y);
					}
				}
				break;

			// Phase 3: Stage 2 — 2 front tentacles latched (weapons & EX disabled, mobility kept, shake to break, 3rd front tentacle tracks)
			case 3:
				animation_play("tentacle_extend");
				if (!instance_exists(drain_target) || drain_target.dead || drain_target.hp <= 0
					|| drain_target.state == states.death || drain_target.state == states.ride) {
					if (instance_exists(drain_target)) {
						with (drain_target) {
							weapons_disabled = false;
							shoot_enabled = true;
							charge_enabled = true;
							saber_enabled = true;
							grab_count = 0;
						}
					}
					drain_target = noone;
					grab_player_inst = noone;
					substates[0] = 6;
					break;
				}

				// Keep weapons & EX abilities disabled while player maintains mobility
				with (drain_target) {
					weapons_disabled = true;
					shoot_enabled = false;
					charge_enabled = false;
					saber_enabled = false;
				}

				// Keep first 2 front tentacles latched onto the mobile player
				for (var i = 0; i < 2; i++) {
					var tt = drain_tentacles[i];
					var ax = x + tt.ox * dir;
					var ay = y + tt.oy;
					tt.tip_x = drain_target.x;
					tt.tip_y = drain_target.y + tt.target_oy;
					tt.tip_dx = tt.tip_x - x;
					tt.tip_dy = tt.tip_y - y;
					tt.angle = point_direction(ax, ay, tt.tip_x, tt.tip_y);
					tt.len = point_distance(ax, ay, tt.tip_x, tt.tip_y);
				}

				// Shake-off check (carries progress from Stage 1)
				var move_p2 = drain_target.key_p_right - drain_target.key_p_left;
				if (move_p2 != 0 && move_p2 != drain_target.grab_last_dir) {
					drain_target.grab_last_dir = move_p2;
					drain_target.grab_count++;
				}
				if (drain_target.grab_count > grab_move_limit) {
					with (drain_target) {
						grab_count = 0;
						weapons_disabled = false;
						shoot_enabled = true;
						charge_enabled = true;
						saber_enabled = true;
					}
					drain_target = noone;
					grab_player_inst = noone;
					substates[0] = 6;
					break;
				}

				// Escalate: after delay, launch the 3rd front tentacle to lock onto the player
				drain_stage_timer++;
				var tt3 = drain_tentacles[drain_third_idx];
				var ax3 = x + tt3.ox * dir;
				var ay3 = y + tt3.oy;
				if (drain_stage_timer >= cur_third_delay && tt3.state == 0) {
					tt3.state = 1;
					tt3.tip_x = ax3;
					tt3.tip_y = ay3;
					tt3.tip_dx = ax3 - x;
					tt3.tip_dy = ay3 - y;
					tt3.len = 0;
					audio_play(snd_octopus_missile);
				}

				if (tt3.state == 1) {
					var dest_x3 = drain_target.x;
					var dest_y3 = drain_target.y + tt3.target_oy;
					var dist_to_pl3 = point_distance(tt3.tip_x, tt3.tip_y, dest_x3, dest_y3);
					if (dist_to_pl3 <= cur_drain_track_speed + 8) {
						// 3rd front tentacle locked on — Stage 3: disable player mobility in place!
						tt3.tip_x = dest_x3;
						tt3.tip_y = dest_y3;
						tt3.tip_dx = tt3.tip_x - x;
						tt3.tip_dy = tt3.tip_y - y;
						tt3.angle = point_direction(ax3, ay3, tt3.tip_x, tt3.tip_y);
						tt3.len = point_distance(ax3, ay3, tt3.tip_x, tt3.tip_y);
						tt3.state = 2;
						audio_play(snd_octopus_drain);
						with (drain_target) {
							var saved_count = grab_count;
							var saved_dir = grab_last_dir;
							state_set(states.grabbed, 1, [0, 0, 0, 0, 0]);
							locked = true;
							grab_wait = -1;
							grab_count = saved_count;
							grab_last_dir = saved_dir;
							h_speed = 0;
							v_speed = 0;
							grav = 0;
							player_disable_speed_gear();
							player_charge_reset();
							player_effects_reset();
							player_saber_reset();
							audio_stop(hover_sound);
							animation_play("energy_drain");
						}
						drain_stage_timer = 0;
						substates[0] = 4;
					} else {
						var track_ang3 = point_direction(tt3.tip_x, tt3.tip_y, dest_x3, dest_y3);
						tt3.tip_x += lengthdir_x(cur_drain_track_speed, track_ang3);
						tt3.tip_y += lengthdir_y(cur_drain_track_speed, track_ang3);
						tt3.tip_dx = tt3.tip_x - x;
						tt3.tip_dy = tt3.tip_y - y;
						tt3.angle = point_direction(ax3, ay3, tt3.tip_x, tt3.tip_y);
						tt3.len = point_distance(ax3, ay3, tt3.tip_x, tt3.tip_y);
					}
				}
				break;

			// Phase 4: Stage 3 — All 3 front tentacles latched (mobility & weapons disabled, shake to break, rear 2 tentacles extend)
			case 4:
				animation_play("tentacle_extend");
				if (!instance_exists(drain_target) || drain_target.dead || drain_target.hp <= 0
					|| drain_target.state == states.death) {
					if (instance_exists(drain_target)) {
						with (drain_target) {
							weapons_disabled = false;
							shoot_enabled = true;
							charge_enabled = true;
							saber_enabled = true;
							locked = false;
							grab_count = 0;
						}
					}
					drain_target = noone;
					grab_player_inst = noone;
					substates[0] = 6;
					break;
				}

				with (drain_target) {
					h_speed = 0;
					v_speed = 0;
					grav = 0;
					locked = true;
					grab_wait = -1;
					weapons_disabled = true;
					shoot_enabled = false;
					charge_enabled = false;
					saber_enabled = false;
					animation_play("energy_drain");
				}

				// Keep all 3 front tentacles attached
				for (var i = 0; i < 3; i++) {
					var tt = drain_tentacles[i];
					var ax = x + tt.ox * dir;
					var ay = y + tt.oy;
					tt.tip_x = drain_target.x;
					tt.tip_y = drain_target.y + tt.target_oy;
					tt.tip_dx = tt.tip_x - x;
					tt.tip_dy = tt.tip_y - y;
					tt.angle = point_direction(ax, ay, tt.tip_x, tt.tip_y);
					tt.len = point_distance(ax, ay, tt.tip_x, tt.tip_y);
				}

				// Player can still shake free before rear tentacles connect
				if (drain_target.grab_count > grab_move_limit) {
					with (drain_target) {
						grab_count = 0;
						weapons_disabled = false;
						shoot_enabled = true;
						charge_enabled = true;
						saber_enabled = true;
						locked = false;
						player_check_fall();
						player_check_idle();
					}
					drain_target = noone;
					grab_player_inst = noone;
					substates[0] = 6;
					break;
				}

				// After delay, extend all 3 rear tentacles in an arch toward the player
				drain_stage_timer++;
				if (drain_stage_timer >= cur_rear_delay && drain_tentacles[3].state == 0) {
					audio_play(snd_octopus_missile);
					for (var i = 3; i < 6; i++) {
						var rt = drain_tentacles[i];
						rt.state = 1;
						rt.progress = 0;
						rt.tip_x = drain_target.x;
						rt.tip_y = drain_target.y + rt.target_oy;
						rt.tip_dx = rt.tip_x - x;
						rt.tip_dy = rt.tip_y - y;
					}
				}

				if (drain_tentacles[3].state == 1) {
					var rear_connected = true;
					for (var i = 3; i < 6; i++) {
						var rt = drain_tentacles[i];
						var ax = x + rt.ox * dir;
						var ay = y + rt.oy;
						rt.tip_x = drain_target.x;
						rt.tip_y = drain_target.y + rt.target_oy;
						rt.tip_dx = rt.tip_x - x;
						rt.tip_dy = rt.tip_y - y;
						var approx_len = max(80, point_distance(ax, ay, rt.tip_x, rt.tip_y) + rt.arc_h);
						rt.progress = min(1, rt.progress + cur_drain_rear_speed / approx_len);
						if (rt.progress < 1) {
							rear_connected = false;
						}
					}
					if (rear_connected) {
						drain_tentacles[3].state = 2;
						drain_tentacles[4].state = 2;
						drain_tentacles[5].state = 2;
						audio_play(snd_octopus_drain);
						// Reset break counter upon entering Long-Range Energy Drain
						drain_target.grab_count = 0;
						drain_target.grab_last_dir = 0;
						drain_tick_timer = 0;
						drain_pulse_flash = 0;
						drain_orbs = [];
						substates[0] = 5;
					}
				}
				break;

			// Phase 5: Stage 4 — Long-Range Energy Drain (all 6 tentacles, locked in place, orbs flow to boss, 2 DMG / 2 HP per tick)
			case 5:
				animation_play("tentacle_extend");
				if (!instance_exists(drain_target) || drain_target.dead || drain_target.state == states.death) {
					if (instance_exists(drain_target)) {
						with (drain_target) {
							weapons_disabled = false;
							shoot_enabled = true;
							charge_enabled = true;
							saber_enabled = true;
							locked = false;
							grab_count = 0;
						}
					}
					drain_target = noone;
					grab_player_inst = noone;
					drain_orbs = [];
					substates[0] = 6;
					break;
				}

				with (drain_target) {
					h_speed = 0;
					v_speed = 0;
					grav = 0;
					locked = true;
					grab_wait = -1;
					weapons_disabled = true;
					shoot_enabled = false;
					charge_enabled = false;
					saber_enabled = false;
					animation_play("energy_drain");
				}

				// Keep all 6 tentacles synced between Launch Octopus and the locked player
				for (var i = 0; i < 6; i++) {
					var tt = drain_tentacles[i];
					var ax = x + tt.ox * dir;
					var ay = y + tt.oy;
					tt.tip_x = drain_target.x;
					tt.tip_y = drain_target.y + tt.target_oy;
					tt.tip_dx = tt.tip_x - x;
					tt.tip_dy = tt.tip_y - y;
					tt.angle = point_direction(ax, ay, tt.tip_x, tt.tip_y);
					tt.len = point_distance(ax, ay, tt.tip_x, tt.tip_y);
					tt.progress = 1;
				}

				// Spawn a staggered wave of energy orbs flowing from player (u=1) through all 6 tentacles into Launch Octopus (u=0)
				drain_tick_timer++;
				var orb_travel_frames = max(20, drain_tick_interval - 16);
				var orb_spd = 1 / orb_travel_frames;
				if (drain_tick_timer == 1 || drain_tick_timer == 4 || drain_tick_timer == 7 || drain_tick_timer == 10 || drain_tick_timer == 13 || drain_tick_timer == 16) {
					var orb_idx = (drain_tick_timer - 1) div 3;
					array_push(drain_orbs, { idx: orb_idx, u: 1.0, spd: orb_spd });
				}

				// Advance active orbs along the tentacles
				var next_orbs = [];
				for (var o = 0; o < array_length(drain_orbs); o++) {
					var orb = drain_orbs[o];
					orb.u -= orb.spd;
					if (orb.u > 0) {
						array_push(next_orbs, orb);
					}
				}
				drain_orbs = next_orbs;

				// Slower tick rate synced to orb arrival: 2 damage to player, 2 HP heal to boss
				if (drain_tick_timer >= drain_tick_interval) {
					drain_tick_timer = 0;
					drain_pulse_flash = 10;
					drain_target.hp = max(0, drain_target.hp - 2);
					hp = min(max_hp, hp + 2);
					audio_play(snd_octopus_drain);
				}

				// End if player is defeated or shakes free after the reset break count
				if (drain_target.hp <= 0 || drain_target.grab_count > grab_move_limit) {
					with (drain_target) {
						grab_count = 0;
						weapons_disabled = false;
						shoot_enabled = true;
						charge_enabled = true;
						saber_enabled = true;
						locked = false;
						if (hp <= 0) {
							state_set(states.death);
						} else {
							player_check_fall();
							player_check_idle();
						}
					}
					drain_target = noone;
					grab_player_inst = noone;
					drain_orbs = [];
					drain_pulse_flash = 0;
					substates[0] = 6;
				}
				break;

			// Phase 6: Retract all extended tentacles smoothly
			case 6:
				var all_retracted = true;
				for (var i = 0; i < 6; i++) {
					var tt = drain_tentacles[i];
					if (tt.state == 0) continue;
					if (!tt.rear) {
						var ax = x + tt.ox * dir;
						var ay = y + tt.oy;
						tt.len = max(0, tt.len - tentacle_retract_speed);
						tt.tip_x = ax + lengthdir_x(tt.len, tt.angle);
						tt.tip_y = ay + lengthdir_y(tt.len, tt.angle);
						tt.tip_dx = tt.tip_x - x;
						tt.tip_dy = tt.tip_y - y;
						if (tt.len <= 0) {
							tt.state = 0;
						} else {
							all_retracted = false;
						}
					} else {
						tt.progress = max(0, tt.progress - 0.08);
						if (tt.progress <= 0) {
							tt.state = 0;
						} else {
							all_retracted = false;
						}
					}
				}
				if (all_retracted) {
					drain_active = false;
					drain_orbs = [];
					animation_play("tentacle_retract", 0);
					substates[0] = 7;
				}
				break;

			// Phase 7: Recovery pose back to idle
			case 7:
				if (animation_on_end()) {
					state_set(boss_states.idle, 0, [0]);
				}
				break;
		}
		break;
	#endregion
}