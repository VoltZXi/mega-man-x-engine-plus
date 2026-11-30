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
animation_add("tentacle_rain", [
	0, 45
], 0);
#endregion
#region Difficulty
damage_set(3, 5, 7);
switch (global.difficulty) {
	case diff_modes.easy:
		idle_limit = 40;
		idle_desperate_limit = 60;
		hp_desperate = 16;
		tether_telegraph_time = 45;
		tether_range = 160;
		tether_speed = 3.0;
		tether_retract_speed = 9.0;
		tether_turn_rate = 1.1;
		tether_followup_turn_rate = 2.5;
		tether_arc_track_speed = 2.0;
		tether_followup_delay = 60;
		tether_drain_intervals = [60, 45, 30, 15];
		tether_break_base = 6;
		tether_break_per_extra = 3;
		rain_speed = 10.0;
		rain_range = 165;
		rain_drain_interval = 15;
		rain_break_limit = 15;
		constrict_telegraph_time = 45;
		constrict_speed = 3;
		constrict_range = 50;
		constrict_crunch_interval = 24;
		constrict_crunch_damage = 2;
		constrict_break_limit = 6;
		constrict_whiff_recovery = 26;
		missile_speed_multiplier = { hsp: 0.75, vsp: 0.75 };
		break;
	case diff_modes.normal:
		idle_limit = 20;
		idle_desperate_limit = 30;
		hp_desperate = 24;
		tether_telegraph_time = 30;
		tether_range = 200;
		tether_speed = 4.0;
		tether_retract_speed = 10.0;
		tether_turn_rate = 1.5;
		tether_followup_turn_rate = 3.5;
		tether_arc_track_speed = 2.8;
		tether_followup_delay = 45;
		tether_drain_intervals = [60, 45, 30, 15];
		tether_break_base = 8;
		tether_break_per_extra = 4;
		rain_speed = 12.5;
		rain_range = 175;
		rain_drain_interval = 15;
		rain_break_limit = 20;
		constrict_telegraph_time = 30;
		constrict_speed = 4;
		constrict_range = 50;
		constrict_crunch_interval = 22;
		constrict_crunch_damage = 2;
		constrict_break_limit = 8;
		constrict_whiff_recovery = 22;
		missile_speed_multiplier = { hsp: 1, vsp: 1 };
		break;
	case diff_modes.hard:
		idle_limit = 10;
		idle_desperate_limit = 15;
		hp_desperate = 32;
		tether_telegraph_time = 15;
		tether_range = 300;
		tether_speed = 5.0;
		tether_retract_speed = 11.0;
		tether_turn_rate = 2.0;
		tether_followup_turn_rate = 4.5;
		tether_arc_track_speed = 3.6;
		tether_followup_delay = 30;
		tether_drain_intervals = [60, 45, 30, 15];
		tether_break_base = 10;
		tether_break_per_extra = 5;
		rain_speed = 15.0;
		rain_range = 185;
		rain_drain_interval = 15;
		rain_break_limit = 25;
		constrict_telegraph_time = 15;
		constrict_speed = 5;
		constrict_range = 50;
		constrict_crunch_interval = 20;
		constrict_crunch_damage = 3;
		constrict_break_limit = 10;
		constrict_whiff_recovery = 18;
		missile_speed_multiplier = { hsp: 1.25, vsp: 1.25 };
		break;
}
#endregion
// Tentacle Tether runtime state (4 main tentacles aligned to Frame 17's 4 outstretched nozzles)
tether_max_tentacles = 4;
tether_followup_range = global.view_width + global.view_height; // Full-arena reach for follow-up tentacles (#2-4) once #1 latches
tether_sockets = [
	{ x: -49, y: -9, out_x: -1.00, out_y:  0.00, depth_off:  5, arc_mode:  1 }, // #1 Rear upper -> overhead arc to Player Back
	{ x:  48, y: -9, out_x:  1.00, out_y:  0.00, depth_off:  1, arc_mode:  0 }, // #2 Front upper -> Player Hands
	{ x: -30, y:  6, out_x: -0.90, out_y:  0.44, depth_off:  5, arc_mode: -1 }, // #3 Rear lower -> underfloor arc to Player Crotch/Bottom
	{ x:  29, y:  6, out_x:  0.90, out_y:  0.44, depth_off:  1, arc_mode:  0 }  // #4 Front lower -> Player Feet
];
// Body-part attach offsets relative to player hitbox center (+x = player front, -x = player back, +y = down)
tether_attach_offsets = [
	{ x: -4, y: -11 }, // #1 Rear Top -> Player Head / Upper Body
	{ x:  6, y:   0 }, // #2 Front Top -> Player Hands
	{ x: -2, y:  12 }, // #3 Rear Bottom -> Player Back Foot / Lower Body
	{ x:  7, y:  10 }  // #4 Front Bottom -> Player Front Foot
];
tether_tentacles = array_create(tether_max_tentacles, noone);
tether_primary_slot = 0;
tether_target = noone;
tether_drain_timer = 0;
tether_cooldown = 0;
tether_latched_count = 0;
tether_tension = 0;
tether_prev_grab_count = 0;
tether_lift_started = false;
tether_lift_remaining = 0;
tether_lift_height = 10; // Pixels to lift a grounded player once all 4 tentacles latch
tether_lift_speed = 1.5; // Pixels per frame while lifting
tether_pull_dist = 100;   // Target distance in front of Launch Octopus (safely outside his 32px hitbox)
tether_pull_speed = 1.5; // Pixels per frame while pulling the player in front of the boss
// Tentacle Rain sockets aligned to Frame 45's 4 downward-pointing nozzles
rain_sockets = [
	{ x: -36, y: -2, out_x: 0.0, out_y: 1.0, depth_off: 1 }, // Outer rear
	{ x:  40, y:  0, out_x: 0.0, out_y: 1.0, depth_off: 1 }, // Outer front
	{ x: -24, y:  2, out_x: 0.0, out_y: 1.0, depth_off: 1 }, // Inner rear
	{ x:  25, y:  3, out_x: 0.0, out_y: 1.0, depth_off: 1 }  // Inner front
];
// Tentacle Rain attach offsets on the player (upper shoulders/arms so tentacles clamp from above
// without passing under the player sprite; x is mirrored by target.dir = -owner.dir)
rain_attach_offsets = [
	{ x:  10, y:  -4 }, // Outer rear -> outer side arm/shoulder
	{ x: -10, y:  -4 }, // Outer front -> opposite outer arm/shoulder
	{ x:   5, y: -11 }, // Inner rear -> upper shoulder/collar
	{ x:  -5, y: -11 }  // Inner front -> opposite upper shoulder/collar
];
// Tentacle Rain downward angle offsets from straight down (270 deg), matched to rain_sockets 0..3.
// Slightly angled inward so all 4 condense into a tight downward curtain beneath him.
rain_fan_offsets = [4, -4, 10, -10];
rain_hold_y_offset = 68; // Vertical offset below Launch Octopus where captured player is suspended
rain_pull_speed = 2.5;   // Pixels per frame while pulling captured player centered beneath him
// Constrict Crush (close-range non-healing grab) settings
constrict_trigger_range = 125; // Only trigger when player is within close range
constrict_crunch_max = 3;      // Number of crush pulses before tossing player back
constrict_crunch_count = 0;
constrict_crunch_timer = 0;
constrict_shake_timer = 0;
constrict_whiff_timer = 0;

// Specific attacks
ds_list_clear(attacks_list);
// Attack Settings
attack_properties[? boss_states.jump] = [2, 0];
attack_properties[? boss_states.dash] = [2, 0];
attack_properties[? OCTOPUS.TENTACLE_TETHER] = [1/2, 1/3];
attack_properties[? OCTOPUS.CONSTRICT_CRUSH] = [1/2, 1/3];
attack_properties[? OCTOPUS.JUMP_MISSILE] = [1/3, 1/3];
attack_properties[? OCTOPUS.PIRANHA] = [1/2, 1/2];
// Desperate attacks [state, [cost, recover_rate]]
ds_list_add(desperate_attacks, [OCTOPUS.TENTACLE_RAIN, [1/2, 1/3]]);
face_x = false;
activate_collision_limit = 150;
state_set(boss_states.fall);
animation_play("fall");
grav = 0;
v_speed = 1;
jump_strength = 6.5;