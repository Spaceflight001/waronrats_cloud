extends Node3D

@export var actual_name: String
@onready var preview = $Preview
@onready var main = get_tree().root.get_child(0)

var snap = false

func _input(event: InputEvent) -> void:
	var parent = get_parent()
	if parent.name != "Backpack":
		if event.is_action_pressed("fire"):
			
			var block = load("res://Scenes/Builds/wooden_block.tscn").instantiate()
			main.add_child(block, true)
			block.position = preview.global_position
			$HammerSound.play()
		
		if event.is_action_pressed("alt"):
			
			snap = not snap
		
		

func _process(_delta: float) -> void:
	var parent = get_parent()
	if parent.name == "Backpack":
		if preview.position != Vector3.ZERO:
			preview.position = Vector3.ZERO
	
	else:
		var ray: RayCast3D= parent.get_node("Camera3D/CenterRaycast")
		if ray.is_colliding() == true:
			if snap == false:
				var addpos = ray.get_collision_normal() * (0.5 * preview.mesh.size.x)
				preview.global_position = ray.get_collision_point() + addpos
			else:
				var addpos = ray.get_collision_normal() * (0.5 * preview.mesh.size.x)
				var snappos = ((ray.get_collision_point()*4).round()) /4
				preview.global_position = snappos + addpos
