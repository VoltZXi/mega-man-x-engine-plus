enum OCTOPUS {
	MISSILE,
	JUMP_MISSILE,
	TENTACLE_TETHER,
	TENTACLE_RAIN,
	CONSTRICT_CRUSH,
	PIRANHA,
	ENERGY_DRAIN
}
switch (state) {
	#region Tentacle Tether (Escalating Energy Drain)
	case OCTOPUS.TENTACLE_TETHER:
		h_speed = 0;

		// Substate 0: Transition into the piranha spread stance (Frame 17), then immediately launch a random tentacle.
		if (substates[0] == 0) {
			if (t == 0) {
				v_speed = 0;
				grav = gravity_default;
				look_at_player();
				animation_play("tether_start");
				tether_target = noone;
				tether_drain_timer = 0;
				tether_cooldown = 0;
				tether_latched_count = 0;
				tether_tension = 0;
				tether_prev_grab_count = 0;
				tether_lift_started = false;
				tether_lift_remaining = 0;
				for (var i = 0; i < tether_max_tentacles; i++) {
					tether_tentacles[i] = noone;
				}
			}

			if (animation == "tether_start") {
				look_at_player();
				if (animation_on_end("tether_start")) {
					animation_play("tether_hold");
					// Initial tentacle randomly picks one of the two rear tentacles (0 = Rear Top, 2 = Rear Bottom).
					tether_primary_slot = choose(0, 2);
					var sock = tether_sockets[tether_primary_slot];
					var att = tether_attach_offsets[tether_primary_slot];
					var inst = instance_create_depth(x + sock.x * dir, y + sock.y, depth + sock.depth_off, obj_launch_octopus_tentacle);
					inst.owner = id;
					inst.slot_index = tether_primary_slot;
					inst.is_primary = true;
					inst.required_target = noone;
					inst.base_off_x = sock.x;
					inst.base_off_y = sock.y;
					inst.out_x = sock.out_x;
					inst.out_y = sock.out_y;
					inst.arc_mode = sock.arc_mode;
					inst.attach_off_x = att.x;
					inst.attach_off_y = att.y;
					inst.extend_speed = tether_speed;
					inst.retract_speed = tether_retract_speed;
					inst.max_range = tether_range;
					inst.turn_rate = tether_turn_rate;
					inst.arc_track_speed = tether_arc_track_speed * 0.5;
					inst.state = TENTACLE_STATE.TELEGRAPH;
					inst.telegraph_timer = tether_telegraph_time;
					tether_tentacles[tether_primary_slot] = inst;
				}
			} else {
				animation_play("tether_hold");
				var first_t = tether_tentacles[tether_primary_slot];
				if (instance_exists(first_t)) {
					if (first_t.state == TENTACLE_STATE.TELEGRAPH) {
						look_at_player();
					} else {
						substates[0] = 1;
					}
				} else {
					tether_tentacles[tether_primary_slot] = noone;
					animation_play("tether_end");
					substates[0] = 4;
				}
			}
		}
		// Substate 1: Wait for the first tentacle to latch or miss.
		else if (substates[0] == 1) {
			animation_play("tether_hold");
			var first_t = tether_tentacles[tether_primary_slot];
			if (instance_exists(first_t)) {
				if (first_t.state == TENTACLE_STATE.LATCHED) {
					tether_target = first_t.target;
					tether_drain_timer = 0;
					tether_latched_count = 1;
					tether_tension = 0;
					tether_prev_grab_count = 0;
					tether_lift_started = false;
					tether_lift_remaining = 0;
					tether_cooldown = desperate ? max(20, floor(tether_followup_delay * 0.75)) : tether_followup_delay;
					substates[0] = 2;
				} else if (first_t.state == TENTACLE_STATE.RETRACTING) {
					// First tentacle missed: retract and stop the attack.
					substates[0] = 3;
				}
			} else {
				tether_tentacles[tether_primary_slot] = noone;
				animation_play("tether_end");
				substates[0] = 4;
			}
		}
		// Substate 2: Tethered - drain HP, track L/R break counter, fire tentacles #2-4 one by one.
		else if (substates[0] == 2) {
			animation_play("tether_hold");

			// Release cleanly if the tethered player died or disappeared.
			if (!instance_exists(tether_target) || tether_target.dead || tether_target.hp <= 0 || tether_target.state == states.death) {
				if (instance_exists(tether_target)) {
					with (tether_target) {
						weapons_disabled = false;
						locked = false;
						grab_count = 0;
						if (hp <= 0 && state != states.death) {
							state_set(states.death);
						}
					}
				}
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i])) {
						tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
					}
				}
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				tether_lift_started = false;
				tether_lift_remaining = 0;
				substates[0] = 3;
				break;
			}

			dir = (tether_target.x >= x) ? 1 : -1;

			// Count latched tentacles and find the next free socket.
			var latched_count = 0;
			var any_in_flight = false;
			var next_free_slot = -1;
			for (var i = 0; i < tether_max_tentacles; i++) {
				var inst = tether_tentacles[i];
				if (!instance_exists(inst)) {
					tether_tentacles[i] = noone;
					if (next_free_slot == -1) next_free_slot = i;
				} else {
					if (inst.state == TENTACLE_STATE.LATCHED) {
						latched_count++;
					} else {
						any_in_flight = true;
					}
				}
			}

			if (latched_count == 0) {
				with (tether_target) {
					weapons_disabled = false;
					locked = false;
					grab_count = 0;
					if (state == states.grabbed) {
						player_check_fall();
						player_check_idle();
					}
				}
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				tether_lift_started = false;
				tether_lift_remaining = 0;
				substates[0] = 3;
				break;
			}

			tether_latched_count = latched_count;

			// Once 2+ tentacles latch, fully disable player movement and jumping.
			if (latched_count >= 2) {
				if (tether_target.state != states.grabbed) {
					with (tether_target) {
						var saved_count = grab_count;
						var saved_dir = grab_last_dir;
						// Start at state_timer = 1 so player_state_grabbed preserves grab_count progress.
						state_set(states.grabbed, 1, [0, 0, 0, 0, 0]);
						grab_count = saved_count;
						grab_last_dir = saved_dir;
						grab_wait = -1;
						locked = true;
						dir = -other.dir;
						xscale = dir;
						h_speed = 0;
						v_speed = 0;
						grav = 0;
						player_disable_speed_gear();
						player_charge_reset();
						player_effects_reset();
						shoot_wait = false;
						animation_play("energy_drain");
					}
				} else {
					tether_target.grab_wait = -1;
					tether_target.locked = true;
					with (tether_target) {
						animation_play("energy_drain");
					}
				}
			}

			// Once all 4 tentacles connect, lift the player (if grounded) and pull them in front of Launch Octopus.
			if (latched_count >= tether_max_tentacles) {
				if (!tether_lift_started) {
					tether_lift_started = true;
					var player_grounded = false;
					with (tether_target) {
						player_grounded = is_on_floor();
					}
					if (player_grounded) {
						tether_lift_remaining = tether_lift_height;
					}
				}
				if (tether_lift_remaining > 0) {
					var lift_step = min(tether_lift_speed, tether_lift_remaining);
					with (tether_target) {
						if (!is_on_ceil()) {
							move_y(-lift_step);
						} else {
							other.tether_lift_remaining = 0;
						}
					}
					tether_lift_remaining = max(0, tether_lift_remaining - lift_step);
				}

				// Pull player horizontally in front of Launch Octopus without colliding with his hitbox.
				with (tether_target) {
					var dest_x = other.x + other.dir * other.tether_pull_dist;
					var pull_dx = dest_x - x;
					if (abs(pull_dx) > 0.5) {
						var pull_step = sign(pull_dx) * min(abs(pull_dx), other.tether_pull_speed);
						if (!place_meeting(x + pull_step, y, other)) {
							move_x(pull_step);
						}
					}
				}
			}

			// Drain ticks faster with each additional latched tentacle.
			var drain_idx = clamp(latched_count - 1, 0, array_length(tether_drain_intervals) - 1);
			var drain_interval = tether_drain_intervals[drain_idx];
			tether_drain_timer++;
			if (tether_drain_timer >= drain_interval) {
				tether_drain_timer = 0;
				tether_target.hp = max(0, tether_target.hp - 1);
				// Can overheal past the 32 the fight starts at, up to max_hp (64).
				hp = min(max_hp, hp + 1);
				audio_play(snd_octopus_drain);

				if (tether_target.hp <= 0) {
					with (tether_target) {
						weapons_disabled = false;
						locked = false;
						grab_count = 0;
						state_set(states.death);
					}
					for (var i = 0; i < tether_max_tentacles; i++) {
						if (instance_exists(tether_tentacles[i])) {
							tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
						}
					}
					tether_target = noone;
					tether_latched_count = 0;
					tether_tension = 0;
					tether_lift_started = false;
					tether_lift_remaining = 0;
					substates[0] = 3;
					break;
				}
			}

			// Shared left/right spam break counter; extra tentacles raise the threshold.
			// When in states.grabbed (2+ tentacles), player_state_grabbed already increments grab_count.
			if (tether_target.state != states.grabbed) {
				var move_p = tether_target.key_p_right - tether_target.key_p_left;
				if (move_p != 0 && move_p != tether_target.grab_last_dir) {
					tether_target.grab_last_dir = move_p;
					tether_target.grab_count++;
				}
			}
			if (tether_target.grab_count > tether_prev_grab_count) {
				tether_prev_grab_count = tether_target.grab_count;
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i]) && tether_tentacles[i].state == TENTACLE_STATE.LATCHED) {
						tether_tentacles[i].mash_flash = 4;
					}
				}
			}

			var break_limit = tether_break_base + max(0, latched_count - 1) * tether_break_per_extra;
			tether_tension = clamp(tether_target.grab_count / max(1, break_limit), 0, 1);

			if (tether_target.grab_count >= break_limit) {
				with (tether_target) {
					weapons_disabled = false;
					locked = false;
					grab_count = 0;
					if (state == states.grabbed) {
						player_check_fall();
						player_check_idle();
					}
				}
				audio_play(snd_melee_hit);
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i])) {
						tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
						tether_tentacles[i].snapped = true;
					}
				}
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				tether_lift_started = false;
				tether_lift_remaining = 0;
				substates[0] = 3;
				break;
			}

			// Fire additional tentacles one by one (up to 4 overall) after a short cooldown.
			if (!any_in_flight && next_free_slot != -1) {
				if (tether_cooldown > 0) {
					tether_cooldown--;
				} else {
					var sock = tether_sockets[next_free_slot];
					var att = tether_attach_offsets[next_free_slot];
					var inst = instance_create_depth(x + sock.x * dir, y + sock.y, depth + sock.depth_off, obj_launch_octopus_tentacle);
					inst.owner = id;
					inst.slot_index = next_free_slot;
					inst.is_primary = false;
					inst.required_target = tether_target;
					inst.base_off_x = sock.x;
					inst.base_off_y = sock.y;
					inst.out_x = sock.out_x;
					inst.out_y = sock.out_y;
					inst.arc_mode = sock.arc_mode;
					inst.attach_off_x = att.x;
					inst.attach_off_y = att.y;
					inst.extend_speed = tether_speed;
					inst.retract_speed = tether_retract_speed;
					inst.max_range = tether_followup_range;
					inst.turn_rate = tether_followup_turn_rate;
					inst.arc_track_speed = tether_arc_track_speed;

					var tx = (tether_target.bbox_left + tether_target.bbox_right) * 0.5 + att.x * tether_target.dir;
					var ty = (tether_target.bbox_top + tether_target.bbox_bottom) * 0.5 + att.y;
					if (sock.arc_mode != 0) {
						// Clamp arc endpoint to limited reach from Launch Octopus's body.
						var d_goal = point_distance(x, y, tx, ty);
						if (d_goal > inst.max_range) {
							var a_goal = point_direction(x, y, tx, ty);
							tx = x + lengthdir_x(inst.max_range, a_goal);
							ty = y + lengthdir_y(inst.max_range, a_goal);
						}
						inst.goal_x = tx;
						inst.goal_y = ty;
						inst.arc_progress = 0;
					} else {
						inst.dir_angle = point_direction(inst.x, inst.y, tx, ty);
					}

					tether_tentacles[next_free_slot] = inst;
					audio_play(snd_octopus_missile);
					tether_cooldown = desperate ? max(20, floor(tether_followup_delay * 0.75)) : tether_followup_delay;
				}
			}
		}
		// Substate 3: Wait for retracting tentacles to return into the nozzles, then unwind.
		else if (substates[0] == 3) {
			animation_play("tether_hold");
			var any_alive = false;
			for (var i = 0; i < tether_max_tentacles; i++) {
				if (instance_exists(tether_tentacles[i])) {
					any_alive = true;
				} else {
					tether_tentacles[i] = noone;
				}
			}
			if (!any_alive) {
				tether_latched_count = 0;
				tether_tension = 0;
				animation_play("tether_end");
				substates[0] = 4;
			}
		}
		// Substate 4: Unwind from Frame 17 back into idle stance.
		else {
			if (animation_on_end("tether_end")) {
				state_set(boss_states.idle);
			}
		}
		break;
	#endregion
	#region Tentacle Rain (Desperation Aerial Capture)
	case OCTOPUS.TENTACLE_RAIN:
		// Substate 0: Jump so apex is directly above the player.
		if (substates[0] == 0) {
			if (t == 0) {
				animation_play("fall");
				v_speed = -jump_strength;
				grav = gravity_default;
				look_at_player();
				h_speed = (distance_x) / (abs(v_speed / grav)) * dir;
				tether_target = noone;
				tether_drain_timer = 0;
				tether_latched_count = 0;
				tether_tension = 0;
				tether_prev_grab_count = 0;
				tether_lift_started = false;
				tether_lift_remaining = 0;
				for (var i = 0; i < tether_max_tentacles; i++) {
					tether_tentacles[i] = noone;
				}
			}
			if (v_speed >= 0) {
				h_speed = 0;
				v_speed = 0;
				grav = 0;
				animation_play("tentacle_rain");
				for (var i = 0; i < tether_max_tentacles; i++) {
					var sock = rain_sockets[i];
					var att = rain_attach_offsets[i];
					var inst = instance_create_depth(x + sock.x * dir, y + sock.y, depth + sock.depth_off, obj_launch_octopus_tentacle);
					inst.owner = id;
					inst.slot_index = i;
					inst.is_primary = true;
					inst.rain_mode = true;
					inst.required_target = noone;
					inst.base_off_x = sock.x;
					inst.base_off_y = sock.y;
					inst.out_x = sock.out_x;
					inst.out_y = sock.out_y;
					inst.arc_mode = 0;
					inst.attach_off_x = att.x;
					inst.attach_off_y = att.y;
					inst.extend_speed = rain_speed;
					inst.retract_speed = tether_retract_speed;
					inst.max_range = rain_range;
					inst.turn_rate = 0;
					inst.dir_angle = 270 + rain_fan_offsets[i] * dir;
					inst.state = TENTACLE_STATE.EXTENDING;
					tether_tentacles[i] = inst;
				}
				audio_play(snd_octopus_missile);
				substates[0] = 2;
			}
		}
		// Substate 2: Rain extending - any single hit triggers instant 4-tentacle capture.
		else if (substates[0] == 2) {
			h_speed = 0;
			v_speed = 0;
			grav = 0;
			animation_play("tentacle_rain");

			var any_alive = false;
			var captured_target = noone;
			for (var i = 0; i < tether_max_tentacles; i++) {
				var inst = tether_tentacles[i];
				if (instance_exists(inst)) {
					any_alive = true;
					if (inst.state == TENTACLE_STATE.LATCHED && instance_exists(inst.target)) {
						captured_target = inst.target;
					}
				} else {
					tether_tentacles[i] = noone;
				}
			}

			if (instance_exists(captured_target)) {
				tether_target = captured_target;
				with (tether_target) {
					state_set(states.grabbed, 1, [0, 0, 0, 0, 0]);
					weapons_disabled = true;
					grab_count = 0;
					grab_last_dir = 0;
					grab_wait = -1;
					locked = true;
					dir = -other.dir;
					xscale = dir;
					h_speed = 0;
					v_speed = 0;
					grav = 0;
					player_disable_speed_gear();
					player_charge_reset();
					player_effects_reset();
					shoot_wait = false;
					animation_play("energy_drain");
				}

				// Immediately lock all 4 tentacles onto the captured player's upper shoulders/arms.
				for (var i = 0; i < tether_max_tentacles; i++) {
					var sock = rain_sockets[i];
					var att = rain_attach_offsets[i];
					var inst = tether_tentacles[i];
					if (!instance_exists(inst)) {
						inst = instance_create_depth(x + sock.x * dir, y + sock.y, depth + sock.depth_off, obj_launch_octopus_tentacle);
						inst.owner = id;
						inst.slot_index = i;
						inst.is_primary = true;
						inst.rain_mode = true;
						inst.base_off_x = sock.x;
						inst.base_off_y = sock.y;
						inst.out_x = sock.out_x;
						inst.out_y = sock.out_y;
						inst.arc_mode = 0;
						inst.attach_off_x = att.x;
						inst.attach_off_y = att.y;
						inst.extend_speed = rain_speed;
						inst.retract_speed = tether_retract_speed;
						inst.max_range = rain_range;
						tether_tentacles[i] = inst;
					}
					inst.state = TENTACLE_STATE.LATCHED;
					inst.target = tether_target;
					inst.required_target = tether_target;
					inst.draw_u_max = 1;
					inst.arc_progress = 1;
					inst.x = (tether_target.bbox_left + tether_target.bbox_right) * 0.5 + att.x * tether_target.dir;
					inst.y = (tether_target.bbox_top + tether_target.bbox_bottom) * 0.5 + att.y;
				}

				tether_latched_count = tether_max_tentacles;
				tether_drain_timer = 0;
				tether_tension = 0;
				tether_prev_grab_count = 0;
				audio_play(snd_octopus_drain);
				substates[0] = 3;
			} else if (!any_alive) {
				grav = gravity_default;
				look_at_player();
				state_set(boss_states.fall, 0, [0]);
			}
		}
		// Substate 3: Instant full-capture drain while hovering above the player.
		else if (substates[0] == 3) {
			h_speed = 0;
			v_speed = 0;
			grav = 0;
			animation_play("tentacle_rain");

			if (!instance_exists(tether_target) || tether_target.dead || tether_target.hp <= 0 || tether_target.state == states.death) {
				if (instance_exists(tether_target)) {
					with (tether_target) {
						weapons_disabled = false;
						locked = false;
						grab_count = 0;
						if (hp <= 0 && state != states.death) {
							state_set(states.death);
						}
					}
				}
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i])) {
						tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
					}
				}
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				substates[0] = 4;
				break;
			}

			tether_target.grab_wait = -1;
			tether_target.locked = true;
			with (tether_target) {
				animation_play("energy_drain");
				// Smoothly center and lift the captured player directly beneath Launch Octopus.
				var dest_x = other.x;
				var dest_y = other.y + other.rain_hold_y_offset;
				var pull_dist = point_distance(x, y, dest_x, dest_y);
				if (pull_dist > 0.5) {
					var step = min(pull_dist, other.rain_pull_speed);
					var step_x = ((dest_x - x) / pull_dist) * step;
					var step_y = ((dest_y - y) / pull_dist) * step;
					if (!place_meeting(x + step_x, y, other)) {
						move_x(step_x);
					}
					if (!place_meeting(x, y + step_y, other)) {
						move_y(step_y);
					}
				}
			}

			tether_drain_timer++;
			if (tether_drain_timer >= rain_drain_interval) {
				tether_drain_timer = 0;
				tether_target.hp = max(0, tether_target.hp - 1);
				hp = min(max_hp, hp + 1);
				audio_play(snd_octopus_drain);

				if (tether_target.hp <= 0) {
					with (tether_target) {
						weapons_disabled = false;
						locked = false;
						grab_count = 0;
						state_set(states.death);
					}
					for (var i = 0; i < tether_max_tentacles; i++) {
						if (instance_exists(tether_tentacles[i])) {
							tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
						}
					}
					tether_target = noone;
					tether_latched_count = 0;
					tether_tension = 0;
					substates[0] = 4;
					break;
				}
			}

			if (tether_target.grab_count > tether_prev_grab_count) {
				tether_prev_grab_count = tether_target.grab_count;
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i]) && tether_tentacles[i].state == TENTACLE_STATE.LATCHED) {
						tether_tentacles[i].mash_flash = 4;
					}
				}
			}

			tether_tension = clamp(tether_target.grab_count / max(1, rain_break_limit), 0, 1);

			if (tether_target.grab_count >= rain_break_limit) {
				with (tether_target) {
					weapons_disabled = false;
					locked = false;
					grab_count = 0;
					if (state == states.grabbed) {
						player_check_fall();
						player_check_idle();
					}
				}
				audio_play(snd_melee_hit);
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i])) {
						tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
						tether_tentacles[i].snapped = true;
					}
				}
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				substates[0] = 4;
				break;
			}
		}
		// Substate 4: Wait for retracting tentacles to return into the nozzles, then fall back down.
		else {
			h_speed = 0;
			v_speed = 0;
			grav = 0;
			animation_play("tentacle_rain");
			var any_alive = false;
			for (var i = 0; i < tether_max_tentacles; i++) {
				if (instance_exists(tether_tentacles[i])) {
					any_alive = true;
				} else {
					tether_tentacles[i] = noone;
				}
			}
			if (!any_alive) {
				tether_latched_count = 0;
				tether_tension = 0;
				grav = gravity_default;
				look_at_player();
				state_set(boss_states.fall, 0, [0]);
			}
		}
		break;
	#endregion
	#region Constrict Crush (Close-Range Non-Healing Grab)
	case OCTOPUS.CONSTRICT_CRUSH:
		h_speed = 0;
		if (constrict_shake_timer > 0) {
			constrict_shake_timer--;
			if (constrict_shake_timer == 0) {
				global.camera_shake = false;
			}
		}

		// Substate 0: Close-range check + wind-up into Frame 17 + dual front tentacle glint.
		if (substates[0] == 0) {
			if (t == 0) {
				v_speed = 0;
				grav = gravity_default;
				look_at_player();
				// If the player isn't at close range, hop closer with Jump Missile instead of whiffing air.
				if (distance_x > constrict_trigger_range) {
					state_set(OCTOPUS.JUMP_MISSILE, 0, [0, 0, 0, 0, 0]);
					break;
				}
				animation_play("tether_start");
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				tether_prev_grab_count = 0;
				constrict_crunch_count = 0;
				constrict_crunch_timer = 0;
				constrict_shake_timer = 0;
				constrict_whiff_timer = 0;
				for (var i = 0; i < tether_max_tentacles; i++) {
					tether_tentacles[i] = noone;
				}
			}

			look_at_player();
			if (animation_on_end("tether_start")) {
				animation_play("tether_hold");
				var front_slots = [1, 3]; // Front Upper & Front Lower nozzles
				for (var k = 0; k < 2; k++) {
					var sl = front_slots[k];
					var sock = tether_sockets[sl];
					var inst = instance_create_depth(x + sock.x * dir, y + sock.y, depth + sock.depth_off, obj_launch_octopus_tentacle);
					inst.owner = id;
					inst.slot_index = sl;
					inst.is_primary = true;
					inst.constrict_mode = true;
					inst.required_target = noone;
					inst.base_off_x = sock.x;
					inst.base_off_y = sock.y;
					inst.out_x = sock.out_x;
					inst.out_y = sock.out_y;
					inst.arc_mode = 0;
					inst.attach_off_x = 0;
					inst.attach_off_y = (k == 0) ? -4 : 4;
					inst.extend_speed = constrict_speed;
					inst.retract_speed = tether_retract_speed;
					inst.max_range = constrict_range;
					inst.turn_rate = 0;
					inst.state = TENTACLE_STATE.TELEGRAPH;
					inst.telegraph_timer = constrict_telegraph_time;
					tether_tentacles[sl] = inst;
				}
				substates[0] = 1;
			}
		}
		// Substate 1: Close-range sweep in flight - catch on contact, or whiff punish on miss.
		else if (substates[0] == 1) {
			animation_play("tether_hold");
			var any_alive = false;
			var caught_inst = noone;
			var front_slots = [1, 3];
			for (var k = 0; k < 2; k++) {
				var sl = front_slots[k];
				var inst = tether_tentacles[sl];
				if (instance_exists(inst)) {
					any_alive = true;
					if (inst.state == TENTACLE_STATE.LATCHED && instance_exists(inst.target)) {
						caught_inst = inst.target;
					}
				} else {
					tether_tentacles[sl] = noone;
				}
			}

			if (instance_exists(caught_inst)) {
				tether_target = caught_inst;
				with (tether_target) {
					state_set(states.grabbed, 1, [0, 0, 0, 0, 0]);
					weapons_disabled = true;
					grab_count = 0;
					grab_last_dir = 0;
					grab_wait = -1;
					locked = true;
					dir = -other.dir;
					xscale = dir;
					h_speed = 0;
					v_speed = 0;
					grav = 0;
					player_disable_speed_gear();
					player_charge_reset();
					player_effects_reset();
					shoot_wait = false;
					animation_play("energy_drain");
				}

				// Wrap both front tentacles onto the player (slot 1 in front of player for 3D coil wrap).
				for (var k = 0; k < 2; k++) {
					var sl = front_slots[k];
					var sock = tether_sockets[sl];
					var inst = tether_tentacles[sl];
					if (!instance_exists(inst)) {
						inst = instance_create_depth(x + sock.x * dir, y + sock.y, depth + sock.depth_off, obj_launch_octopus_tentacle);
						inst.owner = id;
						inst.slot_index = sl;
						inst.is_primary = true;
						inst.constrict_mode = true;
						inst.base_off_x = sock.x;
						inst.base_off_y = sock.y;
						inst.out_x = sock.out_x;
						inst.out_y = sock.out_y;
						inst.arc_mode = 0;
						inst.attach_off_x = 0;
						inst.attach_off_y = (k == 0) ? -4 : 4;
						inst.extend_speed = constrict_speed;
						inst.retract_speed = tether_retract_speed;
						inst.max_range = constrict_range;
						tether_tentacles[sl] = inst;
					}
					inst.state = TENTACLE_STATE.LATCHED;
					inst.target = tether_target;
					inst.required_target = tether_target;
					inst.draw_u_max = 1;
					inst.arc_progress = 1;
					inst.depth = (sl == 1) ? (tether_target.depth - 1) : (depth + 1);
					inst.x = (tether_target.bbox_left + tether_target.bbox_right) * 0.5;
					inst.y = (tether_target.bbox_top + tether_target.bbox_bottom) * 0.5 + inst.attach_off_y;
				}

				tether_latched_count = 2;
				constrict_crunch_count = 0;
				constrict_crunch_timer = 0;
				tether_prev_grab_count = 0;
				tether_tension = 0;
				audio_play(snd_melee_hit);
				substates[0] = 2;
			} else if (!any_alive) {
				// Whiffed: brief punish recovery before unwinding.
				constrict_whiff_timer++;
				if (constrict_whiff_timer >= constrict_whiff_recovery) {
					animation_play("tether_end");
					substates[0] = 4;
				}
			}
		}
		// Substate 2: Constrict & deliver 3 heavy crush pulses (NO HEALING), or break free early via L/R mash.
		else if (substates[0] == 2) {
			animation_play("tether_hold");

			if (!instance_exists(tether_target) || tether_target.dead || tether_target.hp <= 0 || tether_target.state == states.death) {
				if (instance_exists(tether_target)) {
					with (tether_target) {
						weapons_disabled = false;
						locked = false;
						grab_count = 0;
						if (hp <= 0 && state != states.death) {
							state_set(states.death);
						}
					}
				}
				global.camera_shake = false;
				constrict_shake_timer = 0;
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i])) {
						tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
					}
				}
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				substates[0] = 3;
				break;
			}

			tether_target.grab_wait = -1;
			tether_target.locked = true;
			with (tether_target) {
				animation_play("energy_drain");
				// Gently hold player ~68 px in front of boss and slightly hoisted (12 px off floor).
				var hold_x = other.x + other.dir * 68;
				var hold_y = other.y - 4;
				var dx = hold_x - x;
				var dy = hold_y - y;
				if (abs(dx) > 0.5) {
					var sx = sign(dx) * min(abs(dx), 2.5);
					if (!place_meeting(x + sx, y, other)) move_x(sx);
				}
				if (abs(dy) > 0.5) {
					var sy = sign(dy) * min(abs(dy), 1.5);
					if (!place_meeting(x, y + sy, other)) move_y(sy);
				}
			}

			// Crunch pulse timer (pure damage, zero boss healing).
			constrict_crunch_timer++;
			if (constrict_crunch_timer >= constrict_crunch_interval) {
				constrict_crunch_timer = 0;
				constrict_crunch_count++;
				tether_target.hp = max(0, tether_target.hp - constrict_crunch_damage);
				audio_play(snd_melee_hit);
				global.camera_shake = true;
				constrict_shake_timer = 6;

				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i]) && tether_tentacles[i].state == TENTACLE_STATE.LATCHED) {
						tether_tentacles[i].constrict_pulse = 8;
					}
				}

				if (tether_target.hp <= 0) {
					with (tether_target) {
						weapons_disabled = false;
						locked = false;
						grab_count = 0;
						state_set(states.death);
					}
					global.camera_shake = false;
					constrict_shake_timer = 0;
					for (var i = 0; i < tether_max_tentacles; i++) {
						if (instance_exists(tether_tentacles[i])) {
							tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
						}
					}
					tether_target = noone;
					tether_latched_count = 0;
					tether_tension = 0;
					substates[0] = 3;
					break;
				}

				// After the final crunch, hurl the player backward to reset spacing!
				if (constrict_crunch_count >= constrict_crunch_max) {
					with (tether_target) {
						weapons_disabled = false;
						locked = false;
						grab_count = 0;
						state_set(states.fall, 0, [0, 0, 0, 0, 0]);
						h_speed = other.dir * 4.0;
						v_speed = -2.5;
						grav = gravity_default;
					}
					for (var i = 0; i < tether_max_tentacles; i++) {
						if (instance_exists(tether_tentacles[i])) {
							tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
							tether_tentacles[i].snapped = true;
						}
					}
					tether_target = noone;
					tether_latched_count = 0;
					tether_tension = 0;
					substates[0] = 3;
					break;
				}
			}

			// Early escape via alternating L/R mash.
			if (tether_target.grab_count > tether_prev_grab_count) {
				tether_prev_grab_count = tether_target.grab_count;
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i]) && tether_tentacles[i].state == TENTACLE_STATE.LATCHED) {
						tether_tentacles[i].mash_flash = 4;
					}
				}
			}

			tether_tension = clamp(tether_target.grab_count / max(1, constrict_break_limit), 0, 1);

			if (tether_target.grab_count >= constrict_break_limit) {
				with (tether_target) {
					weapons_disabled = false;
					locked = false;
					grab_count = 0;
					state_set(states.fall, 0, [0, 0, 0, 0, 0]);
					h_speed = other.dir * 2.5;
					v_speed = -1.8;
					grav = gravity_default;
				}
				global.camera_shake = false;
				constrict_shake_timer = 0;
				audio_play(snd_melee_hit);
				for (var i = 0; i < tether_max_tentacles; i++) {
					if (instance_exists(tether_tentacles[i])) {
						tether_tentacles[i].state = TENTACLE_STATE.RETRACTING;
						tether_tentacles[i].snapped = true;
					}
				}
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				substates[0] = 3;
				break;
			}
		}
		// Substate 3: Wait for retracting tentacles to return.
		else if (substates[0] == 3) {
			animation_play("tether_hold");
			var any_alive = false;
			for (var i = 0; i < tether_max_tentacles; i++) {
				if (instance_exists(tether_tentacles[i])) {
					any_alive = true;
				} else {
					tether_tentacles[i] = noone;
				}
			}
			if (!any_alive) {
				global.camera_shake = false;
				constrict_shake_timer = 0;
				tether_latched_count = 0;
				tether_tension = 0;
				animation_play("tether_end");
				substates[0] = 4;
			}
		}
		// Substate 4: Unwind from Frame 17 back into idle.
		else {
			if (animation_on_end("tether_end")) {
				global.camera_shake = false;
				state_set(boss_states.idle);
			}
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
				// Advance the substate without resetting the state timer.
				// Resetting it re-ran the t == 0 missile volley at the apex
				// and made par_boss charge this attack's energy cost twice.
				substates[0] = 1;
				substates[1] = t; // Apex time
			}
		} else {
			if (t - substates[1] == 18) {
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
}