PAUSE;
if (instance_exists(owner) && owner.state == boss_states.death) {
	instance_destroy();
	exit;
}

local_game_speed_update();
if (!local_game_run_step) exit;

if (timer == 0) {
	base_y = y;
	if (target == noone || !instance_exists(target)) {
		target = instance_nearest(x, y, obj_player_parent);
	}
	if (instance_exists(target)) {
		var aim_angle = point_direction(x, y, target.x, target.y - 12);
		h_speed = lengthdir_x(move_speed, aim_angle);
		v_speed = lengthdir_y(move_speed, aim_angle);
	} else {
		h_speed = dir * move_speed;
		v_speed = 0;
	}
}

timer++;
x += h_speed;
base_y += v_speed;
y = base_y + sin(timer * wave_freq + wave_phase) * wave_amp;
image_index = (timer div 8) mod image_number;

// Dodge-only, 0-damage charm hit check (does not inherit par_enemy so player shots pass through)
var p = instance_place(x, y, obj_player_parent);
if (instance_exists(p) && !p.dead && p.state != states.death && p.state != states.grabbed && p.state != states.teleport_dash && !p.immortal) {
	var add_charm = charm_amount;
	with (p) {
		player_add_charm(add_charm, false);
	}
	instance_destroy();
	exit;
}

if (timer >= timer_limit || (timer > 20 && !is_inside_view())) {
	instance_destroy();
}
