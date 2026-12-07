extends RigidBody3D

@export var bullet_scene: PackedScene

@onready var main: = get_tree().root.get_node("Main")
@onready var camstick: = $CameraStick
@onready var cam: = $CameraStick/Camera
@onready var character: = get_tree().root.get_node("Main/Character")

var camrot = Vector3.ZERO
var camshake = 1.0
var camshakeoff = Vector3.ZERO

var firing: = false
var reset: = false
var lastfire: = 0.0

func mount():
	cam.global_transform = character.get_node("Camera3D").global_transform
	create_tween().tween_property(cam, "transform", Transform3D(), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	cam.current = true
	character.process_mode = Node.PROCESS_MODE_DISABLED

func dismount():
	character.get_node("Camera3D").current = true
	character.process_mode = Node.PROCESS_MODE_PAUSABLE

func _input(event: InputEvent) -> void:
	if event.is_action("fire"):
		if event.is_action_pressed("fire"):
			firing = true
		else:
			firing = false
	
	if event.is_action_pressed("interact"):
		if cam.current == false:
			var coll = character.get_node("Camera3D/MeleeRaycast").get_collider()
			if coll != null and coll == self:
				mount()
		else:
			dismount()

	if event is InputEventMouseMotion:
		if Input.is_action_pressed("aim"):
			camrot.y -= event.relative.x * (0.00005 * main.Settings["Sensitivity"]) * main.Settings["AimSensMult"]
			camrot.x -= event.relative.y * (0.00005 * main.Settings["Sensitivity"]) * main.Settings["AimSensMult"]
		else:
			camrot.y -= event.relative.x * (0.00005 * main.Settings["Sensitivity"])
			camrot.x -= event.relative.y * (0.00005 * main.Settings["Sensitivity"])

func _process(delta: float) -> void:
	if cam.current == true:
		lastfire += delta
		camstick.rotation = camrot + camshakeoff
		
		#rotate the turret
		var lookat = camstick.global_transform
		$Turret.global_transform = $Turret.global_transform.interpolate_with(lookat, 3 * delta)
		$Turret.global_transform = $Turret.global_transform.orthonormalized()
		$Turret.position.y = 0.9
		if $Turret.rotation != camrot:
			if $TurretCrank.playing == false:
				$TurretCrank.play()
		else:
			$TurretCrank.stop()
		
		#shake the camera
		camshake *= 1-delta*6
		var shakex = deg_to_rad(randf_range(-camshake, camshake))
		var shakey = deg_to_rad(randf_range(-camshake, camshake))
		var shakez = deg_to_rad(randf_range(-camshake, camshake))
		camshakeoff = Vector3(shakex, shakey, shakez)
		
		#fire
		if firing == true and lastfire > 2.0:
			$ShootSound.play(0.08)
			lastfire = 0.0
			camshake += 2
			var projectile: Node3D = bullet_scene.instantiate()
			main.add_child(projectile, true)
			projectile.fuse_type = "Impact"
			projectile.explode_damage = 200
			projectile.maxdist = 24.0
			projectile.scale *= 0.8
			projectile.position = $Turret/MeshInstance3D.global_position
			projectile.linear_velocity = -$Turret.global_basis.z * 120
			projectile.angular_velocity = Vector3(randf(),randf(),randf()) * 30 - Vector3.ONE * 15
