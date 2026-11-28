function boss_choose_attack() {
	var tmp_atk_list = ds_list_create(), increase = false, attempts = 0;
	var has_cond_map = ds_exists(attack_condition, ds_type_map);
	do {
		for (var k = ds_map_find_first(attack_properties); !is_undefined(k); k = ds_map_find_next(attack_properties, k)) {
			if (is_undefined(attack_energy[? k]))
				attack_energy[? k] = 1;	
			var p = attack_properties[? k];
			if (increase)
				attack_energy[? k] = min(1, attack_energy[? k] + p[1]);
			// If it contains enough energy and satisfies conditions, add it to the list
			if (attack_energy[? k] >= p[0]) {
				var obj_ok = (!ds_map_exists(attack_object_condition, k) || !instance_exists(attack_object_condition[? k]));
				var cond_ok = true;
				if (has_cond_map && ds_map_exists(attack_condition, k)) {
					var cond = attack_condition[? k];
					if (is_method(cond) && !cond())
						cond_ok = false;
				}
				if (obj_ok && cond_ok)
					ds_list_add(tmp_atk_list, k);
			}
		}
		increase = true;
		attempts++;
		// Do it until the list isn't empty, in other words, when we can use at least 1 attack
	} until (!ds_list_empty(tmp_atk_list) || attempts >= 16);
	if (!ds_list_empty(tmp_atk_list)) {
		var state_index = irandom_range(0, ds_list_size(tmp_atk_list) - 1);
		var new_state = tmp_atk_list[| state_index];
		state_set(new_state, 0, [0, 0, 0, 0, 0]);
	}
	ds_list_destroy(tmp_atk_list);
}
