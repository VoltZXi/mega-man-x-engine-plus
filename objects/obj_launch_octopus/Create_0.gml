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
animation_add("tether_start", [
	0, 19,
	3, 21,
	6, 18,
	10, 23,
	14, 17
]);
animation_add("tether_hold", [
	0, 17
], 0);
animation_add("tether_end", [
	0, 10,
	4, 8,
	8, 22,
	11, 22
]);
#endregion
#region Difficulty
damage_set(3, 5, 7);
switch (global.difficulty) {
	case diff_modes.easy:
		idle_limit = 40;
		idle_desperate_limit = 30;
		hp_desperate = 16;
		tether_telegraph_time = 12;
		tether_range = 150;
		tether_speed = 3.0;
		tether_retract_speed = 9.0;
		tether_turn_rate = 1.1;
		tether_arc_track_speed = 0.9;
		tether_followup_delay = 60;
		tether_drain_intervals = [50, 36, 24, 15];
		tether_break_base = 6;
		tether_break_per_extra = 3;
		missile_speed_multiplier = { hsp: 0.75, vsp: 0.75 };
		break;
	case diff_modes.normal:
		idle_limit = 20;
		idle_desperate_limit = 10;
		hp_desperate = 24;
		tether_telegraph_time = 9;
		tether_range = 180;
		tether_speed = 6.0;
		tether_retract_speed = 10.0;
		tether_turn_rate = 1.5;
		tether_arc_track_speed = 1.2;
		tether_followup_delay = 45;
		tether_drain_intervals = [40, 28, 18, 11];
		tether_break_base = 8;
		tether_break_per_extra = 4;
		missile_speed_multiplier = { hsp: 1, vsp: 1 };
		break;
	case diff_modes.hard:
		idle_limit = 10;
		idle_desperate_limit = 5;
		hp_desperate = 32;
		tether_telegraph_time = 6;
		tether_range = 210;
		tether_speed = 9.0;
		tether_retract_speed = 11.0;
		tether_turn_rate = 2.0;
		tether_arc_track_speed = 1.6;
		tether_followup_delay = 32;
		tether_drain_intervals = [32, 22, 14, 8];
		tether_break_base = 10;
		tether_break_per_extra = 5;
		missile_speed_multiplier = { hsp: 1.25, vsp: 1.25 };
		break;
}
#endregion
// Tentacle Tether runtime state (4 main tentacles aligned to Frame 17's 4 outstretched nozzles)
tether_max_tentacles = 4;
tether_followup_range_bonus = 150; // Extra reach for follow-up tentacles (#2-4) once #1 latches
tether_sockets = [
	{ x:  48, y: -9, out_x:  1.00, out_y:  0.00, depth_off:  1, arc_mode:  0 }, // Front upper nozzle (horizontal exit)
	{ x:  29, y:  6, out_x:  0.90, out_y:  0.44, depth_off:  1, arc_mode:  0 }, // Front lower nozzle
	{ x: -49, y: -9, out_x: -1.00, out_y:  0.00, depth_off:  5, arc_mode:  1 }, // Back upper -> round horizontal elbow + overhead arc
	{ x: -30, y:  6, out_x: -0.90, out_y:  0.44, depth_off:  5, arc_mode: -1 }  // Back lower -> low underfloor arc
];
// Attach offsets on the player (x is mirrored by owner.dir so back arcs hook from behind)
tether_attach_offsets = [
	{ x: -2, y:  -6 },
	{ x: -2, y:   6 },
	{ x:  4, y: -10 },
	{ x:  4, y:  10 }
];
tether_tentacles = array_create(tether_max_tentacles, noone);
tether_target = noone;
tether_drain_timer = 0;
tether_cooldown = 0;
tether_latched_count = 0;
tether_tension = 0;

// Specific attacks
ds_list_clear(attacks_list);
// Attack Settings
attack_properties[? boss_states.jump] = [2, 0];
attack_properties[? boss_states.dash] = [2, 0];
attack_properties[? OCTOPUS.TENTACLE_TETHER] = [1/2, 1/3];
attack_properties[? OCTOPUS.JUMP_MISSILE] = [1/3, 1/3];
attack_properties[? OCTOPUS.PIRANHA] = [1/2, 1/2];
// Desperate attacks [state, chances]
face_x = false;
activate_collision_limit = 150;
state_set(boss_states.fall);
animation_play("fall");
grav = 0;
v_speed = 1;
jump_strength = 6.5;