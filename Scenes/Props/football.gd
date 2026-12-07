extends RigidBody3D

@onready var char:Node = get_tree().root.get_node("Main/Character")

var last_control_time: float = 0.0
var controlling: Node = null
var last_controller: Node = null

func _input(event: InputEvent) -> void:
	
	if event.is_action_pressed("interact"):
		if position.distance_to(char.position) < 3 and controlling == char:
			controlling = null
			last_control_time = 0.0
			linear_velocity += -char.get_node("Camera3D").global_basis.z*25
			linear_velocity.y *= 0.5
			linear_velocity.y += 2

func _physics_process(delta: float) -> void:
	if position.distance_to(char.position) < 3:
		if last_control_time > 1:
			controlling = char
			last_controller = char
	if controlling == char:
		var targpos = char.position-char.get_node("Camera3D").global_basis.z
		apply_central_force(position.direction_to(targpos)*(position.distance_to(targpos)*5)**3)
	else:
		last_control_time += delta
