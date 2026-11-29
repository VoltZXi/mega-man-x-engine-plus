// Ensure weapons are never left disabled if a latched tentacle is destroyed unexpectedly.
if (state == TENTACLE_STATE.LATCHED && instance_exists(target)) {
	var still_latched = false;
	var my_id = id;
	var my_target = target;
	with (obj_launch_octopus_tentacle) {
		if (id != my_id && state == TENTACLE_STATE.LATCHED && target == my_target) {
			still_latched = true;
		}
	}
	if (!still_latched) {
		target.weapons_disabled = false;
	}
}
