extends Node3D

func _physics_process(delta: float) -> void:
	position += Vector3(0,0,delta*200)
	if position.z > 5000:
		position = Vector3(randf()*400,250,-5000)
