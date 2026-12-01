local_game_speed_init();
owner = noone;
target = noone;
dir = -1;
move_speed = array_get([2.2, 2.6, 3.0], global.difficulty);
h_speed = 0;
v_speed = 0;
base_y = y;
wave_amp = 10;
wave_freq = 0.12;
wave_phase = 0;
timer = 0;
timer_limit = 240;
charm_amount = 30; // +30% charm meter on hit
image_speed = 0;
image_index = 0;
