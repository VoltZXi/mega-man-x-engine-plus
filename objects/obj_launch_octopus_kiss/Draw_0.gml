var pulse = 1 + sin(timer * 0.25) * 0.12;
draw_sprite_ext(sprite_index, image_index, floor(x), floor(y), pulse * 1.25, pulse * 1.25, 0, c_fuchsia, 0.35);
draw_sprite_ext(sprite_index, image_index, floor(x), floor(y), pulse, pulse, 0, c_white, 1);
