enum OCTOPUS {
	MISSILE,
	JUMP_MISSILE,
	SUCCUBUS_PURSUE,
	SUCCUBUS_KISS,
	PIRANHA,
	CUPID_KISS
}
switch (state) {
	#region Succubus Kiss Pursuit (Pursue & Grab)
	case OCTOPUS.SUCCUBUS_PURSUE:
		if (t == 0) {
			animation_play("whirlpool");
			grab_player = true;
			grav = 0;
			v_speed = 0;
			h_speed = 0;
		}
		if (grabbing_player && instance_exists(grab_player_inst)) {
			var already_infatuated = (grab_player_inst.infatuated_timer > 0) ? 1 : 0;
			state_set(OCTOPUS.SUCCUBUS_KISS, 0, [already_infatuated, 0, 0, 0, 0]);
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
				charge_enabled = false;
				saber_enabled = false;
				shoot_enabled = false;
			}
			v_speed = 0;
			h_speed = 0;
			break;
		}
		if (instance_exists(nearest_player)) {
			var pursue_spd = desperate ? (succubus_pursue_speed * 1.2) : succubus_pursue_speed;
			var ang = point_direction(x, y, nearest_player.x, nearest_player.y - 16);
			move_x(lengthdir_x(pursue_spd, ang));
			move_y(lengthdir_y(pursue_spd, ang));
			look_at_player();
		}
		if (t >= succubus_pursue_length) {
			grab_player = false;
			grabbing_player = false;
			grab_player_inst = noone;
			h_speed = 0;
			v_speed = 0;
			grav = gravity_default;
			state_set(boss_states.fall, 0, [0]);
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
	#region Succubus Kiss (Grab Drain + Gradual Charm Fill)
	case OCTOPUS.SUCCUBUS_KISS:
		if (!instance_exists(grab_player_inst)) {
			grabbing_player = false;
			grab_player = false;
			grav = gravity_default;
			state_set(boss_states.fall, 0, [0]);
			break;
		}
		grav = 0;
		v_speed = 0;
		h_speed = 0;
		animation_play("succubus_kiss");
		with (grab_player_inst) {
			animation_play("energy_drain");
		}
		grab_player_inst.grab_wait = -1;
		// Kissing SFX on initial lock and every 60-frame drain beat
		if (t == 1) {
			audio_play(snd_succubus_kiss);
		}
		if (t > 0 && t mod 60 == 0) {
			grab_player_inst.hp = max(0, grab_player_inst.hp - 1);
			hp = min(max_hp, hp + 1);
			audio_play(snd_succubus_kiss);
		}
		// Gradually fill charm meter (4 seconds = 240 frames from 0% to 100%) while not infatuated
		if (substates[0] == 0) {
			with (grab_player_inst) {
				player_add_charm(100 / 240, false);
			}
			if (grab_player_inst.infatuated_timer > 0) {
				substates[0] = 1;
			}
		}
		// Release conditions:
		// 1) Player died
		// 2) Escaped early via mashing before reaching 100% Infatuation
		// 3) Reached Infatuation (substates[0] == 1) and Infatuation wore off -> fully successful (+50% charm!)
		var escaped_early = (substates[0] == 0 && grab_player_inst.grab_count > grab_move_limit);
		var full_success = (substates[0] == 1 && grab_player_inst.infatuated_timer <= 0);
		if (grab_player_inst.hp <= 0 || escaped_early || full_success) {
			var hop_dir = -dir;
			if (place_meeting(x + hop_dir * 32, y, obj_block_parent)) {
				hop_dir = dir;
			}
			if (grab_player_inst.hp > 0) {
				move_y(-24 - (19 - grab_player_inst.energy_drain_y));
				move_x(hop_dir * 16);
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
					if (full_success) {
						player_add_charm(50, false);
					}
				}
			}
			grabbing_player = false;
			grab_player = false;
			grab_player_inst = noone;
			grav = gravity_default;
			v_speed = -4.5;
			h_speed = hop_dir * 3.0;
			look_at_player();
			state_set(boss_states.fall, 0, [0]);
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
	#region Cupid Kiss
	case OCTOPUS.CUPID_KISS:
		if (t == 0) {
			look_at_player();
			animation_play("cupid_kiss");
		}
		if (t == 14 || (desperate && t == 22)) {
			look_at_player();
			var kiss_inst = instance_create_depth(x + 22 * dir, y - 22, depth - 5, obj_launch_octopus_kiss);
			kiss_inst.owner = id;
			kiss_inst.dir = dir;
			kiss_inst.target = nearest_player;
			if (t == 22) {
				kiss_inst.wave_phase = pi;
			}
		}
		if (animation_on_end()) {
			state_set(boss_states.idle);
		}
		break;
	#endregion
}