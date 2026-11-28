enum OCTOPUS {
	MISSILE,
	JUMP_MISSILE,
	JUMP_WHIRLPOOL,
	WHIRLPOOL,
	PIRANHA,
	ENERGY_DRAIN,
	TENTACLE_GRAB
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
}