event_inherited();
if (state == OCTOPUS.SUCCUBUS_KISS && instance_exists(grab_player_inst)) {
	var beat = t mod 60;
	if (beat < 26) {
		var u = beat / 26;
		var kx = floor(x + sin(u * pi * 2) * 5);
		var ky = floor(y - 10 - u * 18);
		var a = 1 - u;
		var s = 0.8 + u * 0.4;
		draw_sprite_ext(spr_launch_octopus_kiss, (beat div 6) mod 2, kx, ky, s, s, 0, c_white, a);
	}
}
