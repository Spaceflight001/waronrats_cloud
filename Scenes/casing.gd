extends Node3D

@export var angular_velocity: Vector3 = Vector3()
@export var linear_velocity: Vector3 = Vector3()
var bounced:bool = false
var rolling: bool = false
var lifetime: float = 0.0


func bounce(normal: Vector3) -> void:
	#if linear_velocity.length() > 5:
	if bounced == false:
		$BounceSound.play()
	bounced = true
	position += normal*0.02
	
	linear_velocity = linear_velocity.bounce(normal)*0.3
	angular_velocity *= 0.1
	
	if linear_velocity.length() < 1.5 and normal == Vector3.UP:
		rolling = true
		linear_velocity.y = 0
		look_at(position + linear_velocity)
		rotate(Vector3.UP, PI/2)
	

func _physics_process(delta: float) -> void:
	lifetime += delta
	
	if rolling == false:
		linear_velocity.y += -9.8*delta
	else:
		linear_velocity *= 1-delta
	
	position += linear_velocity*delta
	rotation += angular_velocity*delta
	
	$RayCast3D.target_position = linear_velocity*delta
	$RayCast3D.basis = basis.inverse()
	if $RayCast3D.get_collider():
		bounce($RayCast3D.get_collision_normal())
	
	if lifetime > 5:
		free()
