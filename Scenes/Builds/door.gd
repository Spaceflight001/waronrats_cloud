extends RigidBody3D

var closed: bool = true
var integrity: float = 60.0

signal interact
signal damage

func _on_interact() -> void:
	if integrity > 0:
		if closed == true:
			closed = false
			$"../HingeJoint3D".set("angular_limit/lower", deg_to_rad(-90))
			$"../HingeJoint3D".set("angular_limit/upper", deg_to_rad(90))
			$OpenDoor.play()
			linear_velocity -= global_basis.z*3
		else:
			linear_velocity += global_basis.z*8

func _physics_process(delta: float) -> void:
	if integrity > 0:
		if global_basis.x.z > 0.0 and closed == false:
			closed = true
			$"../HingeJoint3D".set("angular_limit/lower", deg_to_rad(-0.1))
			$"../HingeJoint3D".set("angular_limit/upper", deg_to_rad(0.1))
			$CloseDoor.play(0.1)
	else:
		apply_torque_impulse(Vector3(randf()-0.5,randf()-0.5,randf()-0.5)*4)


func _on_damage(damage: float) -> void:
	if integrity > 0:
		integrity -= damage
		if integrity <= 0:
			#$BloodSound.play(0.2)
			get_node("../HingeJoint3D").queue_free()
			$BreakDoor.play()
			$BreakDoor2.play(0.1)
		get_node("SlamDoor").play()
	
