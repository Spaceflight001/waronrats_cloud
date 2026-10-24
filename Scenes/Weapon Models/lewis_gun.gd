extends Node3D



func _on_animation_player_animation_started(anim_name: StringName) -> void:
	if anim_name == "Fire":
		$Receiver/Magazine.rotate(Vector3.UP, deg_to_rad(3))
