extends StaticBody3D


signal on_zero_health
var hit: bool = false


func _on_on_zero_health() -> void:
	if hit == false:
		hit = true
		$AudioStreamPlayer3D.pitch_scale = 0.8+randf()*0.4
		$AudioStreamPlayer3D.play(0.07)
		$GPUParticles3D.restart()
		$CollisionShape3D.disabled = true
		for i in get_children():
			if i.name != "GPUParticles3D":
				i.hide()
		if find_child("Light"):
			get_node("Light").queue_free()
		await create_tween().tween_interval(3).finished
		queue_free()
