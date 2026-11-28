event_inherited();
// Fight starts at 32. Energy drain can overheal up to 64.
max_hp = 64;
intro_hp = 32;
idle_time_to_turn = 5;
intro_limit = 102;
jump_wait = 5;
#region Animations
animation_add("idle", [
	0, 0
], 0);
animation_add("intro",
[
	0, 11,
	4, 15,
	8, 20,
	12, 7,
	28, 20,
	32, 15,
	36, 0,
	38, 2,
	44, 3,
	50, 2,
	56, 3,
	62, 2,
	78, 1,
	82, 0,
	98, 1,
	100, 5,
	102, 4
], 102);
animation_add("death", [
	0, 34
], 0);
animation_add("death_chop", [
	0, 46,
	5, 47,
	9, 48,
	14, 49,
	18, 50,
	22, 51,
	27, 52,
	30, 53
], 30);
animation_add("energy_drain",
[
	0, 35,
	8, 36,
	16, 37,
	24, 36,
	31, 36
], 0, 31);
animation_add("fall", keyframes_generate(8, 1/8,, 26));
animation_add_loop("fall");
animation_add("whirlpool", keyframes_generate(8, 1/8,, 38));
animation_add_loop("whirlpool");
animation_add("missile_1", [0, 24], 0);
animation_add("missile_2", [0, 25], 0);
animation_add("missile_3", [0, 26], 0);
animation_add("piranha", [
	0, 6,
	1, 20,
	5, 7,
	11, 20,
	15, 6,
	19, 19,
	23, 21,
	27, 18,
	31, 23,
	35, 17,
	39, 10,
	43, 8,
	47, 22,
	50, 22
]);
animation_add("tentacle_windup", [
	0, 6,
	4, 20,
	8, 7,
	13, 18,
	17, 17
], 17);
animation_add("tentacle_extend", [
	0, 17
], 0);
animation_add("tentacle_retract", [
	0, 18,
	4, 6,
	8, 0
]);
#endregion
#region Difficulty
damage_set(3, 5, 7);
switch (global.difficulty) {
	case diff_modes.easy:
		idle_limit = 40;
		idle_desperate_limit = 30;
		hp_desperate = 16;
		whirlpool_length = 130;
		whirlpool_speed = 2;
		grab_move_limit = 6;
		missile_speed_multiplier = { hsp: 0.75, vsp: 0.75 };
		tentacle_range = 60;
		tentacle_range_desperate = 80;
		tentacle_pull_speed = 2.5;
		tentacle_pull_speed_desperate = 3;
		tentacle_hold_time = 150;
		tentacle_hold_time_desperate = 150;
		tentacle_extend_speed = 6.0;
		tentacle_retract_speed = 8.0;
		drain_extend_speed = 7.5;
		drain_track_speed = 5.5;
		drain_rear_speed = 7.0;
		drain_second_delay = 65;
		drain_second_delay_desperate = 50;
		drain_third_delay = 65;
		drain_third_delay_desperate = 50;
		drain_rear_delay = 55;
		drain_rear_delay_desperate = 45;
		drain_tick_interval = 56;
		break;
	case diff_modes.normal:
		idle_limit = 20;
		idle_desperate_limit = 10;
		hp_desperate = 24;
		whirlpool_length = 130;
		whirlpool_speed = 2;
		grab_move_limit = 12;
		missile_speed_multiplier = { hsp: 1, vsp: 1 };
		tentacle_range = 60;
		tentacle_range_desperate = 80;
		tentacle_pull_speed = 2.5;
		tentacle_pull_speed_desperate = 3;
		tentacle_hold_time = 150;
		tentacle_hold_time_desperate = 150;
		tentacle_extend_speed = 7.0;
		tentacle_retract_speed = 8.5;
		drain_extend_speed = 9.0;
		drain_track_speed = 6.8;
		drain_rear_speed = 8.5;
		drain_second_delay = 48;
		drain_second_delay_desperate = 38;
		drain_third_delay = 48;
		drain_third_delay_desperate = 38;
		drain_rear_delay = 40;
		drain_rear_delay_desperate = 30;
		drain_tick_interval = 52;
		break;
	case diff_modes.hard:
		idle_limit = 10;
		idle_desperate_limit = 5;
		hp_desperate = 32;
		whirlpool_length = 130;
		whirlpool_speed = 2;
		grab_move_limit = 18;
		missile_speed_multiplier = { hsp: 1.25, vsp: 1.25 };
		tentacle_range = 60;
		tentacle_range_desperate = 80;
		tentacle_pull_speed = 3;
		tentacle_pull_speed_desperate = 3.5;
		tentacle_hold_time = 150;
		tentacle_hold_time_desperate = 150;
		tentacle_extend_speed = 8.0;
		tentacle_retract_speed = 9.5;
		drain_extend_speed = 10.5;
		drain_track_speed = 8.0;
		drain_rear_speed = 10.0;
		drain_second_delay = 36;
		drain_second_delay_desperate = 26;
		drain_third_delay = 36;
		drain_third_delay_desperate = 26;
		drain_rear_delay = 30;
		drain_rear_delay_desperate = 22;
		drain_tick_interval = 48;
		break;
}
#endregion
// Specific attacks
ds_list_clear(attacks_list);
// Attack Settings
attack_properties[? boss_states.jump] = [2, 0];
attack_properties[? boss_states.dash] = [2, 0];
attack_properties[? OCTOPUS.JUMP_WHIRLPOOL] = [1/2, 1/3];
attack_properties[? OCTOPUS.JUMP_MISSILE] = [1/3, 1/3];
attack_properties[? OCTOPUS.PIRANHA] = [1/2, 1/2];
attack_properties[? OCTOPUS.TENTACLE_GRAB] = [1/2, 1/3];
attack_condition[? OCTOPUS.TENTACLE_GRAB] = function() {
	if (!is_on_floor() || !instance_exists(nearest_player) || nearest_player.dead || nearest_player.hp <= 0)
		return false;
	var cur_range = desperate ? tentacle_range_desperate : tentacle_range;
	var dx = abs(nearest_player.x - x);
	var dy_above = (y - 2) - nearest_player.y;
	var max_up_dy = max(24, dx * dtan(tentacle_max_angle_up) + 16);
	var max_down_dy = max(24, dx * dtan(tentacle_max_angle_down) + 16);
	var angle_ok = (dy_above >= 0) ? (dy_above <= max_up_dy) : (-dy_above <= max_down_dy);
	var look_dir = (nearest_player.x >= x) ? 1 : -1;
	var radial_dist = point_distance(x + 40 * look_dir, y - 2, nearest_player.x, nearest_player.y);
	return (dx <= 49 + cur_range) && (radial_dist <= cur_range + 12) && angle_ok;
};
attack_properties[? OCTOPUS.TENTACLE_DRAIN] = [1/2, 1/3];
attack_condition[? OCTOPUS.TENTACLE_DRAIN] = function() {
	if (!is_on_floor() || !instance_exists(nearest_player) || nearest_player.dead || nearest_player.hp <= 0)
		return false;
	var cur_grab_range = desperate ? tentacle_range_desperate : tentacle_range;
	var dx = abs(nearest_player.x - x);
	// Long-range attack: only used when player is outside Tentacle Grab's reach
	return (dx > 49 + cur_grab_range);
};
// Desperate attacks [state, chances]
ds_list_add(desperate_attacks, [OCTOPUS.TENTACLE_GRAB, [1/2, 1/2]]);
ds_list_add(desperate_attacks, [OCTOPUS.TENTACLE_DRAIN, [1/2, 1/2]]);
shielded_states[? OCTOPUS.WHIRLPOOL] = 0;
face_x = false;
activate_collision_limit = 150;
state_set(boss_states.fall);
animation_play("fall");
grav = 0;
v_speed = 1;
jump_strength = 6.5;

// Tentacle Grab runtime state
tentacle_active = false;
tentacle_invuln = false;
tentacle_target = noone;
tentacle_hold_timer = 0;
tentacle_miss_pause = 0;
tentacle_windup_time = 18;
tentacle_wave_t = 0;
tentacle_max_angle_up = 30;
tentacle_max_angle_down = 5;
tentacles = [
	{ ox: 48, oy: -9, angle: 180, len: 0, tip_x: 0, tip_y: 0, target_oy: -6, phase: 0, blocked: false },
	{ ox: 31, oy: 6, angle: 180, len: 0, tip_x: 0, tip_y: 0, target_oy: 6, phase: pi, blocked: false }
];

// Tentacle Drain (long-range 6-tentacle tether) runtime state
drain_active = false;
drain_target = noone;
drain_first_idx = 0;
drain_second_idx = 1;
drain_third_idx = 2;
drain_stage_timer = 0;
drain_miss_pause = 0;
drain_tick_timer = 0;
drain_range = 300;
drain_pulse_flash = 0;
drain_orbs = [];
// 0: front top, 1: front mid, 2: front lower, 3: rear top (inner arch), 4: rear mid (middle arch), 5: rear lower (outer arch)
drain_tentacles = [
	{ ox: 48, oy: -9, angle: 180, len: 0, tip_x: 0, tip_y: 0, tip_dx: 0, tip_dy: 0, target_oy: 1, phase: 0, blocked: false, rear: false, state: 0, progress: 0, arc_h: 0, p1_ox: 0, p1_oy: 0, p2_ox: 0 },
	{ ox: 31, oy: 6, angle: 180, len: 0, tip_x: 0, tip_y: 0, tip_dx: 0, tip_dy: 0, target_oy: 6, phase: pi, blocked: false, rear: false, state: 0, progress: 0, arc_h: 0, p1_ox: 0, p1_oy: 0, p2_ox: 0 },
	{ ox: 16, oy: 12, angle: 180, len: 0, tip_x: 0, tip_y: 0, tip_dx: 0, tip_dy: 0, target_oy: 11, phase: 2.1, blocked: false, rear: false, state: 0, progress: 0, arc_h: 0, p1_ox: 0, p1_oy: 0, p2_ox: 0 },
	{ ox: -46, oy: -9, angle: 180, len: 0, tip_x: 0, tip_y: 0, tip_dx: 0, tip_dy: 0, target_oy: -3, phase: 1.1, blocked: false, rear: true, state: 0, progress: 0, arc_h: 58, p1_ox: -56, p1_oy: -28, p2_ox: -36 },
	{ ox: -27, oy: 5, angle: 180, len: 0, tip_x: 0, tip_y: 0, tip_dx: 0, tip_dy: 0, target_oy: -8, phase: 4.2, blocked: false, rear: true, state: 0, progress: 0, arc_h: 94, p1_ox: -79, p1_oy: 6, p2_ox: -68 },
	{ ox: -15, oy: 13, angle: 180, len: 0, tip_x: 0, tip_y: 0, tip_dx: 0, tip_dy: 0, target_oy: -13, phase: 5.3, blocked: false, rear: true, state: 0, progress: 0, arc_h: 132, p1_ox: -104, p1_oy: 21, p2_ox: -100 }
];