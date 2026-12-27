extends VehicleBody3D

@export var controller: Node = null

signal interact

@onready var engine_sound: AudioStreamPlayer3D = $EngineSound
@onready var cam: Camera3D = $CameraStick2/Camera3D
@onready var character: = get_tree().root.get_node("Main/Character")

const steer_basis = Basis(Vector3(0.8,0,0),Vector3(0,0,0.8),Vector3(0,0.8,0))

var max_rpm: float = 2600.0
var max_torque: float = 500.0
var turn_speed: float = 3
var turn_amount: float = 0.3



var camrot:Vector3 = Vector3(0,0,0)
var freecamrot:Vector3 = Vector3(0,0,0)
var shakerot:Vector3 = Vector3(0,0,0)

var shake: float = 0.0
var last_velocity: float = 0.0
var velocity_interval: float = 0.0

func mount() -> void:
	print_debug("mount")
	if controller == null:
		cam.global_transform = character.get_node("Camera3D").global_transform
		create_tween().tween_property(cam, "transform", Transform3D(Basis(),Vector3(0.24,0.66,0.08)), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		cam.current = true
		character.process_mode = Node.PROCESS_MODE_DISABLED
		controller = character

func dismount() -> void:
	await create_tween().tween_interval(0.1).finished
	character.process_mode = Node.PROCESS_MODE_PAUSABLE
	character.position = $CarExit.global_position
	controller = null
	character.get_node("Camera3D").current = true

func _input(event: InputEvent) -> void:
	if cam.current == true:
		if event is InputEventMouseMotion:
			
			camrot.y -= event.relative.x / 100
			camrot.x -= event.relative.y / 100
			
		
		if event.is_action_pressed("reset"):
			position.y += 5
			rotation.x = 0
			rotation.z = 0
		
		elif event.is_action_pressed("interact"):
			dismount()
		
		elif event.is_action_pressed("jump"):
			brake = 15
		elif event.is_action_released("jump"):
			brake = 0
			#var coll = character.get_node("Camera3D/MeleeRaycast").get_collider()
			#if coll != null and coll == self:
				#mount()
		#else:
			#dismount()

func _physics_process(delta: float) -> void:
	if controller:
		character.position = position
		
		if controller.health == 0:
			controller == null
			return
		
		var colliders:Array[Dictionary] = check_colliders()
		print(colliders)
		for collider in colliders:
			if collider.collider.name == "RatCollider":
				collider.collider.get_parent().kill_credit = character
				collider.collider.get_parent().health -= 100
		
		if engine_sound.playing == false:
			engine_sound.play()
		
		velocity_interval = abs(linear_velocity.length() - last_velocity)
		if velocity_interval > 5:
			shake += (velocity_interval - 1)*0.1
			$CrashSound.play()
		shake *= 1-delta*2
		
		$CameraStick.global_rotation = Vector3.ZERO + camrot + freecamrot + shakerot
		cam.rotation = camrot + freecamrot + shakerot
		#$automobile/SteeringWheel.rotation.y = 0
		$automobile/SteeringWheel.basis = steer_basis.rotated(Vector3.FORWARD, steering*10)
		
		#var interpolation:Basis = ($Turret.basis * $CameraStick.basis).orthonormalized()
		#$Turret.basis = interpolation
		#if Input.get_axis("move_backward", "move_forward") != 0:
			#$EngineSound.pitch_scale = move_toward($EngineSound.pitch_scale, 1.5, delta)
			#$EngineSound.pitch_scale = move_toward($EngineSound.pitch_scale, 0.8, delta)
		
		var dir:float = Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")
		var steer_dir:float = Input.get_action_strength("move_left")-Input.get_action_strength("move_right")
		
		var rpm_left: float = abs($WheelBackLeft.get_rpm())
		var rpm_right: float = abs($WheelBackRight.get_rpm())
		var rpm:float = (rpm_left + rpm_right)/2
		
		var torque:float = dir * max_torque*(1.0 - rpm / max_rpm)
		$EngineSound.pitch_scale = 1+rpm*3/max_rpm
		engine_force = torque
		steering = lerp(steering, steer_dir*turn_amount, turn_speed*delta)
		
		last_velocity = linear_velocity.length()
		
		
		var shakex:float = randf()-0.5
		var shakey:float = randf()-0.5
		var shakez:float = randf()-0.5
		shakerot = Vector3(shakex, shakey, shakez)*shake
	else:
		engine_sound.stop()
	
	#var turretlerp = $Turret.transform.interpolate_with($CameraStick.transform, 0.02)
	#var barrellerp = $Turret/Barrel.transform.interpolate_with($CameraStick.transform, 0.05)
	#$Turret.basis = turretlerp.basis
	#$Turret/Barrel.basis = barrellerp.basis
	#
	#$Turret.rotation.x = 0
	#$Turret.rotation.z = 0
	#$Turret/Barrel.rotation.y = 0
	#$Turret/Barrel.rotation.z = 0

func check_colliders() -> Array[Dictionary]:
	var dirss:PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	
	var shape = BoxShape3D.new()
	shape.size = Vector3(1.4,0.6,3.2)
	
	var quer = PhysicsShapeQueryParameters3D.new()
	quer.collide_with_areas = true
	quer.shape = shape
	quer.transform = transform
	
	var hits = dirss.intersect_shape(quer, 10)
	return hits
