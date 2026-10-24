extends Node3D

signal on_zero_health

func _on_on_zero_health() -> void:
	var main = get_tree().root.get_child(0)
	if has_node("Plank1") and has_node("Plank2"):
		var plank1:Node3D = get_node("Plank1")
		var plank2:Node3D = get_node("Plank2")
		plank1.freeze = false
		plank2.freeze = false
		get_node("Plank1/BreakSound").play()
		get_node("Plank2/BreakSound").play()
		plank1.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
		plank2.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
		plank1.set_collision_mask_value(1, false)
		plank2.set_collision_mask_value(1, false)
		#plank1.reparent(main)
		#plank2.reparent(main)
