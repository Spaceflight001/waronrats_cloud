extends Node3D

@onready var main = self

#func get_3d_launch_angles(low_angle: bool, start_pos: Vector3, target_pos: Vector3, velocity: float):
	##theta = arctan {\left({\frac {v^{2}\pm {\sqrt {v^{4}-g(gx^{2}+2yv^{2})}}}{gx}}\right)}}
	#var diff:Vector3 = target_pos - start_pos
	#var diffy:float = diff.y
	#
	#var length:float = Vector3(diff.x,0,diff.z).length()
	#var grav:float = ProjectSettings.get_setting("physics/3d/default_gravity")
	#
	##var form = (velocity^2)
	#var root = (velocity**4) - grav*(grav * (length**2) + 2*diffy*(velocity**2))
	#if root < 0:
		#return null
	#root = sqrt(root)
	#
	#var angle
	#if low_angle == true:
		#angle = atan((velocity**2 - root)/(grav * length))
	#else:
		#angle = atan((velocity**2 + root)/(grav * length))
	#
	#return angle
#
#func _physics_process(delta: float) -> void:
	#var input_dir := Input.get_vector("move_left","move_right", "move_forward", "move_backward")
	#$Point2.position += Vector3(input_dir.x, 0, input_dir.y) * delta * 10
	#
	#var dir = $Point1.position.direction_to($Point2.position)
	#var angle = get_3d_launch_angles(true, $Point1.position, $Point2.position, 40)
	#if angle != null:
		#var projectile = $RigidBody3D.duplicate()
		#main.add_child(projectile, true)
		#projectile.freeze = false
		#projectile.position = $Point1.position
		##var axis = Vector3.UP.cross(dir).normalized()
		#var yangle:float = Vector3(0,0,-1).signed_angle_to(dir, Vector3.UP)
		#$Point1.rotation.y = yangle
		#
		#var launch_velocity = Vector3(0,0,-40).rotated(Vector3.RIGHT, angle).rotated(Vector3.UP, yangle)
		#projectile.linear_velocity = launch_velocity

var lastdir:Vector3 = Vector3(0,0,0)

func shootball() -> void:
	var projectile:Node = $RigidBody3D.duplicate()
	main.add_child(projectile, true)
	projectile.freeze = false
	projectile.position = $Point1.position
	
	#generate a launch direction
	var launchdir:Vector3
	if lastdir != Vector3.ZERO:
		lastdir.reflect(lastdir)
	else:
		var x:float = 360.0*randf()
		var y:float = 360.0*randf()
		var z:float = 360.0*randf()
		launchdir = Vector3(0,0,-3).rotated(Vector3.UP,y).rotated(Vector3.LEFT,x).rotated(Vector3.BACK,z)
	
	projectile.linear_velocity = launchdir

func _ready() -> void:
	for num in 2:
		shootball()
