extends CharacterBody3D

var camrot: Vector3 = Vector3(0,0,0)

@onready var main = get_parent()
@export var health: float = 100.0
@export var progress: float = 0.0
@export var walljump: int = 1
var lastequip = 0.0
var lastjump = 0.0

#camera shake variables
@export var camshake: float = 0.0
var sprintbob := FastNoiseLite.new()
var bobpos := 0.0
var camshakeoff: Vector3 = Vector3.ZERO

var camlookdown = false
var targcamrotx = 0
#firearm recoil camera spring
@export var camvel: Vector3 = Vector3(0,0,0)
@export var freq: float = 1.5
@export var camoff: Vector3 = Vector3(0,0,0)

#movement camera spring
var movcamvel: Vector3 = Vector3(0,0,0)
var movcamoff: Vector3 = Vector3(0,0,0)

var lastpos: Vector3 = Vector3(0,0,0)
var lastinair: bool = false
@export var linear_velocity: Vector3
@export var gun: Node

#items
@export var ammo_counts: Dictionary = {
	#pistol rounds
	".45 ACP" = 0,
	#"9x19mm" = 0,
	
	#rifle rounds
	#".303 Brit" = 0,
	
	#others
	"12 Gauge" = 0,
}

var currtoolname: String = ""
var currtoolindex: int = 0

@export var speed: float = 3.0
@export var speedmult: float = 1.0
const jump_vel: float = 8.5
var accel: float = 30.0
var charvely: float = 0.0

var aimspeed: float = 6
var aimtime: float = 0.0

var camrecoil: float = 0.1
var recoilpos: float = 0.0
var recoilvel: float = 0.0
var recoilmax: float = 40.0

var sensitivity: float = 1.0

var unaimpos = Vector3(0.3,-0.3,-0.9)
@onready var aimpos = Vector3(0,0,0)

##camera shake/tremor function
#func cam_shake(max_rot: float, duration: float):
	#var timeleft := duration
	#var startrot: Vector3 = $Camera3D.rotation
	#var max_rot_rad := deg_to_rad(max_rot)
	#
	#while timeleft > 0:
		#var offx = randf_range(-max_rot, max_rot)
		#var offy = randf_range(-max_rot, max_rot)
		#var offz = randf_range(-max_rot, max_rot)
		#
		#$Camera3D.rotation.x = startrot + offx
		#$Camera3D.rotation.y = startrot + offy
		#$Camera3D.rotation.z = startrot + offz
		#
		#timeleft -= get_process_delta_time()
		#await get_tree().process_frame
	#
	#$Camera3D.rotation = startrot

#camera recoil function
func fire():
	camoff.x = randf_range(-10,10)/500
	camoff.y = randf_range(-10,10)/500
	camrot.x += deg_to_rad(0.2)

func unequip():
	if has_node("GunNode"):
		var stool = $GunNode
		stool.reparent($Backpack, false)
		$Backpack.move_child(stool, currtoolindex)
		stool.name = currtoolname
		$".."/Buttons.currenttool = null

func equip(index):
	if has_node("GunNode"):
		if currtoolindex == index:
			var stool = $GunNode
			stool.reparent($Backpack, false)
			$Backpack.move_child(stool, currtoolindex)
			stool.name = currtoolname
			$".."/Buttons.currenttool = null
		else:
			var stool = $GunNode
			stool.reparent($Backpack, false)
			$Backpack.move_child(stool, currtoolindex)
			stool.name = currtoolname
			
			var tool = $Backpack.get_child(index)
			tool.reparent(self, false)
			currtoolname = tool.name
			tool.name = "GunNode"
			currtoolindex = index
			$".."/Buttons.currenttool = tool
			tool.position.y = 0.5
	else:
		var tool = $Backpack.get_child(index)
		tool.reparent(self, false)
		currtoolname = tool.name
		tool.name = "GunNode"
		currtoolindex = index
		$".."/Buttons.currenttool = tool
		tool.position.y = 0.5


func _input(event: InputEvent) -> void:
	
	#move camera logic
	if event is InputEventMouseMotion:
		if camlookdown == false:
			if Input.is_action_pressed("aim"):
				camrot.y -= event.relative.x * (0.00005 * main.Settings["Sensitivity"]) * main.Settings["AimSensMult"]
				camrot.x -= event.relative.y * (0.00005 * main.Settings["Sensitivity"]) * main.Settings["AimSensMult"]
			else:
				camrot.y -= event.relative.x * (0.00005 * main.Settings["Sensitivity"])
				camrot.x -= event.relative.y * (0.00005 * main.Settings["Sensitivity"])
			movcamvel.z += event.relative.x * 0.0002
	
	if event.is_action("aim"):
		aimtime = 0.0
		speed = 6
	
	#open inventory logic
	if event.is_action_pressed("inventory"):
		if axis_lock_linear_y == false:
			camlookdown = not camlookdown
			if camlookdown == true:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	#equip logic
	if lastequip > 0.2:
		if Input.is_action_pressed("equip_1"):
			lastequip = 0
			equip(0)
		
		if Input.is_action_pressed("equip_2"):
			lastequip = 0
			equip(1)
		
		if Input.is_action_pressed("equip_3"):
			lastequip = 0
			equip(2)
		
		if Input.is_action_pressed("equip_4"):
			lastequip = 0
			equip(3)
	
	#flash logic
	if Input.is_action_pressed("flash"):
		$Camera3D/SpotLight3D.light_energy = 150


func _ready() -> void:
	sprintbob.noise_type = FastNoiseLite.TYPE_PERLIN
	sprintbob.frequency = 1

func _physics_process(delta: float) -> void:
	bobpos += delta
	aimtime += delta
	lastequip += delta
	lastjump += delta
	
	
	#reduce light energy over time
	var spotlight = $Camera3D/SpotLight3D
	if spotlight.light_energy > 0:
		spotlight.light_energy = move_toward(spotlight.light_energy,0,delta * 400)

	#handle camera
	camoff += camvel * delta
	movcamoff += movcamvel * delta
	movcamvel.x -= velocity.y / 60
	$Camera3D.rotation = camrot + camoff + movcamoff + camshakeoff + Vector3(targcamrotx,0,0)
	
	#if camlookdown is true, turn the camera down
	if camlookdown == true:
		var t = deg_to_rad(-80) - camrot.x
		targcamrotx = move_toward(targcamrotx, t, delta * 5 * abs(targcamrotx - t))
		main.get_node("Inventory/Background").modulate.a = move_toward(main.get_node("Inventory/Background").modulate.a, 1, delta*5)
		if main.get_node("Inventory/Panel").visible == false:
			main.get_node("Inventory/Panel").visible = true
	else:
		targcamrotx = move_toward(targcamrotx, 0, delta * 5 * abs(targcamrotx))
		main.get_node("Inventory/Background").modulate.a = move_toward(main.get_node("Inventory/Background").modulate.a, 0, delta*5)
		if main.get_node("Inventory/Panel").visible == true:
			main.get_node("Inventory/Panel").visible = false
	
	
	#shake the camera
	camshake *= 1-delta*6
	var shakex = deg_to_rad(randf_range(-camshake, camshake))
	var shakey = deg_to_rad(randf_range(-camshake, camshake))
	var shakez = deg_to_rad(randf_range(-camshake, camshake))
	camshakeoff = Vector3(shakex, shakey, shakez)
	
	
	#add gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta * 2
	else:
		velocity.y = 0.0
		walljump = 1
	
	#if player falls, reset
	if position.y < -100:
		health = 0
	
	
	# Handle jump.
	if Input.is_action_pressed("jump") and lastjump > 0.3:
		if is_on_floor():
			if axis_lock_linear_y == false:
				lastjump = 0
				velocity.y += jump_vel
				$JumpSound.play(0.2)
		elif is_on_wall() and walljump > 0:
			if axis_lock_linear_y == false:
				lastjump = 0
				walljump -= 1
				velocity.y += jump_vel
				$JumpSound.play(0.2)
	
	# handle sprinting
	if Input.is_action_pressed("sprint") and Input.is_action_pressed("move_forward"):
		movcamvel.z += (sprintbob.get_noise_1d(bobpos)) * 0.1
		$Footsteps.pitch_scale = 1.5
		if Input.is_action_pressed("fire") == false:
			if speed < 10:
				speed += accel * delta
			elif speed != 10:
				speed = 10
				accel = 60.0
	else:
		$Footsteps.pitch_scale = 1.2
		if speed > 3:
			speed -= accel * delta
		elif speed != 3:
			speed = 3
	
	#handle aiming
	if Input.is_action_pressed("aim"):
		sensitivity = 0.5
	else:
		sensitivity = 1
	
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("move_left","move_right", "move_forward", "move_backward").rotated(-$Camera3D.global_rotation.y)
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var maxspeed = direction * speed * speedmult
	if direction:
		if $Footsteps.playing == false:
			$Footsteps.playing = true
		velocity.x += direction.x * accel * delta
		velocity.z += direction.z * accel * delta
		velocity *= speedmult
		if Vector3(velocity.x,0,velocity.z).length_squared() / 5 > speed:
			velocity.x -= velocity.x * 10 * delta
			velocity.z -= velocity.z * 10 * delta
	else:
		$Footsteps.playing = false
		velocity.x -= velocity.x * (delta * accel * 0.25)
		velocity.z -= velocity.z * (delta * accel * 0.25)
	
	if has_node("GunNode") and $GunNode.has_node("GunAnimate"):
		pass
	
	#camera recoil spring logic
	var caminc = -camoff * freq
	camvel += caminc
	camvel *= 1-delta*3
	
	var movcaminc = -movcamoff * 0.75
	movcamvel += movcaminc
	movcamvel *= 1-delta*5
	
	lastpos = global_position
	move_and_slide()
	if is_on_floor() == false:
		if $Footsteps.playing == true:
			$Footsteps.playing = false
	
	#death logic
	if health <= 0:
		#clear objects
		for object in get_tree().root.get_node("Main").get_children():
			if object.name.begins_with("Rat"):
				object.queue_free()
		unequip()
		
		axis_lock_linear_y = true
		position = Vector3(0,-200,0)
		get_tree().root.get_node("Main/Orbit/MenuCamera").current = true
		get_tree().root.get_node("Main/MenuButtons").visible = true
		get_tree().root.get_node("Main/Buttons").visible = false
		get_tree().root.get_node("Main/WaveTimer").stop()
		get_tree().root.get_node("Main").wave = 0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if get_tree().root.get_node("Main/MainMenu").playing == false:
			get_tree().root.get_node("Main/MainMenu").play()
		get_tree().root.get_node("Main").feed.emit("CLEAR FEED")
	
	#health regen logic
	#if health < 100:
		#health += 1*delta
