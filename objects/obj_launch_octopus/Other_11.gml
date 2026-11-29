enum OCTOPUS {
	MISSILE,
	JUMP_MISSILE,
	TENTACLE_TETHER,
	PIRANHA,
	ENERGY_DRAIN
}
switch (state) {
	#region Tentacle Tether (Escalating Energy Drain)
	case OCTOPUS.TENTACLE_TETHER:
		h_speed = 0;

		// Substate 0: Transition into the piranha spread stance (Frame 17), glint on nozzle #0, then launch.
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
				for (var i = 0; i < tether_max_tentacles; i++) {
					tether_tentacles[i] = noone;
				}
			}

			if (animation == "tether_start") {
				look_at_player();
				if (animation_on_end("tether_start")) {
					animation_play("tether_hold");
					var sock = tether_sockets[0];
					var att = tether_attach_offsets[0];
					var inst = instance_create_depth(x + sock.x * dir, y + sock.y, depth + sock.depth_off, obj_launch_octopus_tentacle);
					inst.owner = id;
					inst.slot_index = 0;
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
					inst.arc_track_speed = tether_arc_track_speed;
					inst.state = TENTACLE_STATE.TELEGRAPH;
					inst.telegraph_timer = tether_telegraph_time;
					tether_tentacles[0] = inst;
				}
			} else {
				animation_play("tether_hold");
				var first_t = tether_tentacles[0];
				if (instance_exists(first_t)) {
					if (first_t.state == TENTACLE_STATE.TELEGRAPH) {
						look_at_player();
					} else {
						substates[0] = 1;
					}
				} else {
					tether_tentacles[0] = noone;
					animation_play("tether_end");
					substates[0] = 4;
				}
			}
		}
		// Substate 1: Wait for the first tentacle to latch or miss.
		else if (substates[0] == 1) {
			animation_play("tether_hold");
			var first_t = tether_tentacles[0];
			if (instance_exists(first_t)) {
				if (first_t.state == TENTACLE_STATE.LATCHED) {
					tether_target = first_t.target;
					tether_drain_timer = 0;
					tether_latched_count = 1;
					tether_tension = 0;
					tether_cooldown = desperate ? max(20, floor(tether_followup_delay * 0.75)) : tether_followup_delay;
					substates[0] = 2;
				} else if (first_t.state == TENTACLE_STATE.RETRACTING) {
					// First tentacle missed: retract and stop the attack.
					substates[0] = 3;
				}
			} else {
				tether_tentacles[0] = noone;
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
				tether_target.weapons_disabled = false;
				tether_target.grab_count = 0;
				tether_target = noone;
				tether_latched_count = 0;
				tether_tension = 0;
				substates[0] = 3;
				break;
			}

			tether_latched_count = latched_count;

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
					substates[0] = 3;
					break;
				}
			}

			// Shared left/right spam break counter; extra tentacles raise the threshold.
			var move_p = tether_target.key_p_right - tether_target.key_p_left;
			if (move_p != 0 && move_p != tether_target.grab_last_dir) {
				tether_target.grab_last_dir = move_p;
				tether_target.grab_count++;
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
					grab_count = 0;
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
					inst.max_range = tether_range + tether_followup_range_bonus;
					inst.turn_rate = tether_turn_rate;
					inst.arc_track_speed = tether_arc_track_speed;

					var tx = (tether_target.bbox_left + tether_target.bbox_right) * 0.5 + att.x * dir;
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