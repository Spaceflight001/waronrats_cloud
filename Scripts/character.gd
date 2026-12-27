extends CharacterBody3D

var camrot: Vector3 = Vector3(0,0,0)

var has_said: Array[String] = []

#voices
const CALL_MEDIC = preload("res://Sounds/Voicelines/James Smithwack/call_medic.ogg")
const DEATH = preload("res://Sounds/Voicelines/James Smithwack/death.mp3")
const FOUND_TOOL = preload("res://Sounds/Voicelines/James Smithwack/found_tool.mp3")
const HURT_1 = preload("res://Sounds/Voicelines/James Smithwack/hurt_1.mp3")
const HURT_2 = preload("res://Sounds/Voicelines/James Smithwack/hurt_2.ogg")


@warning_ignore("unused_signal")
signal say
@onready var tween: = create_tween()

#references
@onready var main:Node = get_parent()
@onready var backpack:Node3D = $Backpack
@onready var footsteps: = $Footsteps
@onready var footsteps_2: AudioStreamPlayer3D = $Footsteps2

@onready var camera: = $Camera3D


@export var health: float = 100.0
@export var energy: float = 10.0
@export var armor: float = 100.0

@export var speed: float = 10.0
@export var speedmult: float = 1.0
@export var progress: float = 0.0
@export var walljump: int = 1

var lastequip:float = 0.0
var lastjump:float = 0.0
var lastmelee:float = 0.0

var tinnitus_level: float = 0.0

@export var knocked: bool = false
@export var crouching: bool = false

#camera shake variables
@export var camshake: float = 0.0
var sprintbob := FastNoiseLite.new()
var bobpos := 0.0
var camshakeoff: Vector3 = Vector3.ZERO

var camlookdown: bool = false
var targcamrotx: float = 0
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
	"Fuel" = 0,
}

@export var currtoolname: String = ""
@export var currtoolindex: int = 0

const jump_vel: float = 8.5
var accel: float = 60.0
var charvely: float = 0.0

var aimspeed: float = 6
var aimtime: float = 0.0

var camrecoil: float = 0.1
var recoilpos: float = 0.0
var recoilvel: float = 0.0
var recoilmax: float = 40.0

var sensitivity: float = 1.0

var unaimpos:Vector3 = Vector3(0.3,-0.3,-0.9)
@onready var aimpos:Vector3 = Vector3(0,0,0)

#camera recoil function
func fire() -> void:
	camoff.x = randf_range(-10,10)/500
	camoff.y = randf_range(-10,10)/500
	camrot.x += deg_to_rad(0.2)

func unequip() -> void:
	if has_node("GunNode"):
		var stool:Node3D = $GunNode
		stool.reparent(backpack, false)
		backpack.move_child(stool, currtoolindex)
		stool.name = currtoolname
		$".."/Buttons.currenttool = null
		
		if stool.has_node("GunAnimate/Gun/GunModel/StreamSound"):
			stool.get_node("GunAnimate/Gun/GunModel/StreamSound").playing = false

func equip(index: int) -> void:
	if main.get_node("Inventory/Panel").visible == false:
		if has_node("GunNode"):
			if currtoolindex == index:
				#stool = store tool / tool to be stored
				var stool: Node3D = $GunNode
				stool.reparent(backpack, false)
				backpack.move_child(stool, currtoolindex)
				stool.name = currtoolname
				$".."/Buttons.currenttool = null
				
				
				if stool.has_node("GunAnimate/Gun/GunModel/StreamSound"):
					stool.get_node("GunAnimate/Gun/GunModel/StreamSound").playing = false
			else:
				#stool = store tool / tool to be stored
				var stool:Node3D = $GunNode
				stool.reparent(backpack, false)
				backpack.move_child(stool, currtoolindex)
				stool.name = currtoolname
				
				
				if stool.has_node("GunAnimate/Gun/GunModel/StreamSound"):
					stool.get_node("GunAnimate/Gun/GunModel/StreamSound").playing = false
				
				#if the slot has a tool:
				if backpack.get_child(index) and backpack.get_child(index).name != "None":
					var tool:Node3D = backpack.get_child(index)
					tool.reparent(self, false)
					currtoolname = tool.name
					tool.name = "GunNode"
					currtoolindex = index
					$".."/Buttons.currenttool = tool
					tool.position.y = 0.5
					tool.process_mode = Node.PROCESS_MODE_INHERIT
					
					
					#give equip anim
					if tool.find_child("GunAnimate") or tool.find_child("MeleeAnimate"):
						tool.sprintoff = 3
						tool.sprintvel = -0.1
				else:
					main.feed.emit("There is no equipped item in this slot", Color(1,1,1))
					unequip()
					$".."/Buttons.currenttool = null
		else:
			#if the slot has a tool:
			if backpack.get_child(index) and backpack.get_child(index).name != "None":
				var tool:Node3D = backpack.get_child(index)
				tool.reparent(self, false)
				currtoolname = tool.name
				tool.name = "GunNode"
				currtoolindex = index
				$".."/Buttons.currenttool = tool
				tool.position.y = 0.5
				tool.process_mode = Node.PROCESS_MODE_INHERIT
				
				
				#give equip anim
				if tool.find_child("GunAnimate") or tool.find_child("MeleeAnimate"):
					tool.sprintoff = 3
					tool.sprintvel = -0.1
			else:
				main.feed.emit("There is no equipped item in this slot", Color(1,1,1))
				unequip()
				$".."/Buttons.currenttool = null

func interact() -> void:
	var collider:Object = $Camera3D/CenterRaycast.get_collider()
	
	if collider != null:
		if collider.has_signal("interact"):
			collider.interact.emit()
			#collider.linear_velocity += position.direction_to(collider.position)*10

func _input(event: InputEvent) -> void:
	if camera.current == true:
		
	#move camera logic
		if event is InputEventMouseMotion:
			if camlookdown == false and axis_lock_linear_y == false:
				if Input.is_action_pressed("aim"):
					camrot.y -= event.relative.x * (0.00005 * main.Settings["Sensitivity"]) * main.Settings["AimSensMult"]
					camrot.x -= event.relative.y * (0.00005 * main.Settings["Sensitivity"]) * main.Settings["AimSensMult"]
				else:
					camrot.y -= event.relative.x * (0.00005 * main.Settings["Sensitivity"])
					camrot.x -= event.relative.y * (0.00005 * main.Settings["Sensitivity"])
				movcamvel.z += event.relative.x * 0.0001
				camrot.x = clampf(camrot.x, deg_to_rad(-85.0),deg_to_rad(85.0))
				
				#sway helmet torch
				camera.get_node("SpotLight3D").rotation.x += event.relative.y * 0.0005
				camera.get_node("SpotLight3D").rotation.y += event.relative.x * 0.0005
		
		elif event.is_action("aim"):
			aimtime = 0.0
			speed = 6.0 * speedmult
		
		elif event.is_action_pressed("interact"):
			interact()
		
		elif event.is_action_pressed("crouch"):
			if crouching == false:
				crouching = true
				create_tween().tween_property($ColliderNormal, "position", Vector3(0,-0.32-0.2,0), 1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				create_tween().tween_property($Camera3D, "position", Vector3(0,-0.15,0), 1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				crouching = false
				create_tween().tween_property($ColliderNormal, "position", Vector3(0,-0.32,0), 1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				create_tween().tween_property($Camera3D, "position", Vector3(0,0.05,0), 1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		
		#fist logic
		elif event.is_action_pressed("melee") and has_node("GunNode") == false:
			if lastmelee > 0.5:
				lastmelee = 0
				camvel += Vector3(0.2,0,0)
				var miss: bool = true
				
				var rotdir: int = randi_range(0,1)
				if rotdir == 0:
					rotdir = -1
				camvel.z += rotdir * 0.5
				
				var parts:Array[Node] = main.get_children(true)
				for part in parts:
					
					#parry projectiles
					if part.name.begins_with("projectile"):
						var dist:float = part.position.distance_to(global_position)
						if dist < 20:
							$FistSound.play(0.1)
							part.linear_velocity += (-get_node("Camera3D").global_basis.z).normalized() * 25
				
				#melee rats
				var meleedmg: float
				if lastmelee < 1:
					meleedmg = 20.0
				else:
					meleedmg = 15.0
				var dmg: float = meleedmg
				
				var ray:RayCast3D = get_node("Camera3D/MeleeRaycast")
				var collid:Object = ray.get_collider()
				if collid != null:
					#if melee rat
					if collid.name.begins_with("Rat"):
						miss = false
						$FistSound.play()
						collid.health -= dmg
						camshake += 1
						main.feed.emit(str(dmg), Color(1,0.5,0.5))
						var dir:Vector3 = (collid.position - get_node("Camera3D").global_position).normalized() * 8
						collid.linear_velocity += dir
						collid.lastability = 0.0
						
						if collid.rattype == "Armored":
							#if collid.armor > 0:
								#collid.get_node("ArmorBreakSound").play()
							#collid.armor = 0
							collid.get_node("rat_legged/Armature/Head/HeadArmor").visible = false
							collid.get_node("rat_legged/Armature/Head/Helmet").visible = false
							collid.get_node("rat_legged/Armature/Skeleton3D/Torso/Armor").visible = false
					
					#if melee plank barricade
					elif collid.name.begins_with("Plank"):
						collid.get_parent().on_zero_health.emit()
					elif collid.name.begins_with("Glass"):
						collid.on_zero_health.emit()
					elif collid.name.begins_with("Door"):
						collid.damage.emit(60)
					
					#if melee buildable
					if collid.has_node("Buildable"):
						collid.health -= 50
				
				if miss == true:
					$FistSwingSound.play()
		
		#open inventory logic
		elif event.is_action_pressed("inventory"):
			if axis_lock_linear_y == false:
				camlookdown = not camlookdown
				unequip()
				if camlookdown == true:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				else:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					#crouching = true
					#create_tween().tween_property($ColliderNormal, "position", Vector3(0,-0.12-0.6,0), 1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
					#create_tween().tween_property($Camera3D, "position", Vector3(0,-0.1,0), 1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		
		#shut inventory if esc pressed
		elif event.is_action_pressed("escape"):
			if camlookdown == true:
				camlookdown = false
		
		#equip logic
		if lastequip > 0.1:
			if Input.is_action_pressed("equip_1"):
				lastequip = 0
				equip(0)
			
			elif Input.is_action_pressed("equip_2"):
				lastequip = 0
				equip(1)
			
			elif Input.is_action_pressed("equip_3"):
				lastequip = 0
				equip(2)
			
			elif Input.is_action_pressed("equip_4"):
				lastequip = 0
				equip(3)
			
			elif Input.is_action_pressed("equip_5"):
				lastequip = 0
				equip(4)
			
			elif Input.is_action_pressed("equip_6"):
				lastequip = 0
				equip(5)
			
			elif event.is_action("scroll_up"):
				lastequip = 0
				if currtoolindex > 0:
					equip(currtoolindex - 1)
			
			elif event.is_action("scroll_down"):
				lastequip = 0
				if currtoolindex < 3:
					equip(currtoolindex + 1)
			
		
		#flash logic
		if Input.is_action_pressed("flash"):
			if $Camera3D/SpotLight3D.light_energy <= 0:
				$Camera3D/SpotLight3D.light_energy = 6
			else:
				$Camera3D/SpotLight3D.light_energy = 0
	
	


func _ready() -> void:
	sprintbob.noise_type = FastNoiseLite.TYPE_PERLIN
	sprintbob.frequency = 1.2

func _physics_process(delta: float) -> void:
	main.threat_meter = move_toward(main.threat_meter, 0, delta)
	
	bobpos += delta
	aimtime += delta
	lastequip += delta
	lastjump += delta
	lastmelee += delta
	
	if energy < 0:
		energy = 0
	elif energy < 50:
		energy = move_toward(energy, 50, delta)
	
	var threat_bonus:float = clampf(1.0 + main.threat_meter/180,1,2)
	
	move_and_collide(linear_velocity * delta)
	
	if armor > 0 and footsteps_2.playing != footsteps.playing:
		footsteps_2.playing = footsteps.playing
		footsteps_2.pitch_scale = footsteps.pitch_scale
	
	#helmet torch sway
	camera.get_node("SpotLight3D").rotation *= 0.85-delta
	
	#handle knocking
	if knocked == true:
		energy = move_toward(energy, 50, delta)
		camera.position.y = move_toward(camera.position.y, -0.6, delta*5)
		if has_node("GunNode"):
			unequip()
	#else:
		#camera.position.y = 0.5

	#handle camera
	camoff += camvel * delta
	movcamoff += movcamvel * delta
	movcamvel.x -= velocity.y / 600
	camera.rotation = camrot + camoff + movcamoff + camshakeoff + Vector3(targcamrotx,0,0)
	
	#unzoom camera if theres no gun
	if has_node("GunNode") == false:
		camera.fov = move_toward(camera.fov, 75, delta * 6 * abs(75 - camera.fov))
	
	#if camlookdown is true, turn the camera down
	if camlookdown == true:
		main.get_node("Inventory").show()
		var t:float = deg_to_rad(-80) - camrot.x
		targcamrotx = move_toward(targcamrotx, t, delta * 3 * abs(targcamrotx - t))
		main.get_node("Inventory/Background").modulate.a = move_toward(main.get_node("Inventory/Background").modulate.a, 1, delta*5)
		if main.get_node("Inventory/Panel").visible == false:
			main.get_node("Inventory/Panel").visible = true
	else:
		main.get_node("Inventory").hide()
		targcamrotx = move_toward(targcamrotx, 0, delta * 4 * abs(targcamrotx))
		main.get_node("Inventory/Background").modulate.a = move_toward(main.get_node("Inventory/Background").modulate.a, 0, delta*5)
		if main.get_node("Inventory/Panel").visible == true:
			main.get_node("Inventory/Panel").visible = false
	
	
	#shake the camera
	camshake *= 1-delta*6
	var shakex:float = deg_to_rad(randf_range(-camshake, camshake))
	var shakey:float = deg_to_rad(randf_range(-camshake, camshake))
	var shakez:float = deg_to_rad(randf_range(-camshake, camshake))
	camshakeoff = Vector3(shakex, shakey, shakez)
	
	#gun collision
	#if $Camera3D/CollRaycast.is_colliding():
		#var point = $Camera3D/CollRaycast.get_collision_point()
		#if $Camera3D.global_position.distance_to(point) < 2:
			#if has_node("GunNode") and $GunNode.has_node("GunAnimate"):
				#$GunNode.sprintvel += 0.1
	if health < 50:
		if has_said.has("Medic") == false and $Voiceline.playing == false:
			has_said.append("Medic")
			say.emit("Medic")
	
	
	#add gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta * 2
		linear_velocity *= 0.99
	else:
		velocity.y = 0.0
		walljump = 1
		linear_velocity *= 0.9
	
	#if player falls, reset
	if position.y < -100:
		health = 0
	
	
	# Handle jump.
	if Input.is_action_pressed("jump") and lastjump > 0.3 and camlookdown == false:
		if is_on_floor():
			
			if axis_lock_linear_y == false:
				#jump or get up
				
				if knocked == false:
					lastjump = 0
					velocity.y += jump_vel
					$JumpSound.play(0.2)
				else:
					lastjump = -1
					knocked = false
					movcamvel.x -= 5.0
					create_tween().tween_property(camera, "position", Vector3(0,0.5,0), 1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
					
		elif is_on_wall() and walljump > 0:
			if axis_lock_linear_y == false:
				lastjump = 0
				walljump -= 1
				velocity.y += jump_vel
				$JumpSound.play(0.2)
	
	# handle sprinting
	if Input.is_action_pressed("sprint") and Input.is_action_pressed("move_forward"):
		energy -= 3*delta
		
		movcamvel.z += (sprintbob.get_noise_1d(bobpos)) * 0.005
		footsteps.pitch_scale = 1.7*speedmult
		if Input.is_action_pressed("fire") == false:
			if speed < 6 * speedmult:
				speed += accel * delta
			elif speed != 6 * speedmult:
				speed = 6*speedmult
	else:
		footsteps.pitch_scale = 1.3*speedmult
		if speed > 3*speedmult:
			speed -= accel * delta
		elif speed != 3*speedmult:
			speed += 3*speedmult
	
	
	if crouching == true and speed > 1*speedmult*threat_bonus:
		footsteps.pitch_scale = 0.8*speedmult*threat_bonus
		speed = 1
	
	#handle aiming
	if Input.is_action_pressed("aim"):
		sensitivity = 0.5
	else:
		sensitivity = 1
	
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("move_left","move_right", "move_forward", "move_backward").rotated(-$Camera3D.global_rotation.y)
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	
	if direction and camlookdown == false and knocked == false:
		if footsteps.playing == false:
			footsteps.playing = true
		velocity.x += direction.x * accel * delta * speedmult
		velocity.z += direction.z * accel * delta * speedmult
		if Vector3(velocity.x,0,velocity.z).length() > speed*speedmult:
			#velocity.x -= velocity.x * 5 * delta * speedmult
			#velocity.z -= velocity.z * 5 * delta * speedmult
			var chanvel:Vector3 = velocity
			velocity.x = (chanvel.normalized() * speed).x*speedmult
			velocity.z = (chanvel.normalized() * speed).z*speedmult
		
		movcamvel.z +=  Input.get_vector("move_left","move_right", "move_forward", "move_backward").x * -0.02
		
		for i in get_slide_collision_count():
			var collision:KinematicCollision3D = get_slide_collision(i)
			var collider:Object = collision.get_collider()
			if collider is RigidBody3D:
				var dir:Vector3 = position.direction_to(collision.get_position())
				#collider.apply_impulse(dir/collider.mass, -dir)
				#collider.apply_central_impulse(collision.get_normal()*20)
				#position -= dir
	else:
		footsteps.playing = false
		velocity.x -= velocity.x * (delta * accel * 0.25) * speedmult
		velocity.z -= velocity.z * (delta * accel * 0.25) * speedmult
	
	if has_node("GunNode") and $GunNode.has_node("GunAnimate"):
		pass
	
	#camera recoil spring logic
	var caminc:Vector3 = -camoff * freq
	camvel += caminc
	camvel *= 1-delta*7
	
	var movcaminc:Vector3 = -movcamoff * 0.75
	movcamvel += movcaminc
	movcamvel *= 1-delta*5
	
	lastpos = global_position
	move_and_slide()
	if is_on_floor() == false:
		if footsteps.playing == true:
			footsteps.playing = false
	
	#death logic
	if health <= 0:
		if axis_lock_linear_y == false:
			say.emit("Dying")
			main.get_node("Buttons/DeathPanel").self_modulate = Color(2,2,2,2)
		
		axis_lock_linear_y = true
		#position.y = -100
		main.get_node("Buttons/DeathPanel").visible = true
		#main.gamestate = 4
		#for object in get_tree().root.get_node("Main").get_children():
			#if object.name.begins_with("Rat"):
				#object.queue_free()
			#if object.name.begins_with("AmmoCrate"):
				#object.queue_free()
		unequip()
		#
		#clear ammo
		for ammo:StringName in ammo_counts:
			ammo_counts[ammo] = 0
		#
		#axis_lock_linear_y = true
		#position = Vector3(0,-200,0)
		#get_tree().root.get_node("Main/Orbit/MenuCamera").current = true
		#get_tree().root.get_node("Main/MenuButtons").visible = true
		#get_tree().root.get_node("Main/Buttons").visible = false
		#get_tree().root.get_node("Main/WaveTimer").stop()
		#get_tree().root.get_node("Main").wave = 0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		#if get_tree().root.get_node("Main/MainMenu").playing == false:
			#get_tree().root.get_node("Main/MainMenu").play()
		#get_tree().root.get_node("Main").feed.emit("CLEAR FEED")
	
	#health regen logic
	#if health < 100:
		#health += 1*delta
	
	#audio server
	var aei:AudioEffectInstance = AudioServer.get_bus_effect_instance(1,0)
	var level: float = aei.get_magnitude_for_frequency_range(0,10000).length()
	
	tinnitus_level += level
	tinnitus_level *= 0.97
	tinnitus_level = clampf(tinnitus_level, 0, 8)
	AudioServer.get_bus_effect(1,1).cutoff_hz = clampf(20500.0 - tinnitus_level * 2000, 20500, 3000)
	$Tinnitus.volume_db = -80 + tinnitus_level ** 1.9
	

#say voicelines
func _on_voiceline_trigger(voiceline: String) -> void:
	var sublabel: Label = main.get_node("Buttons/SubtitleLabel")
	if voiceline == "":
		tween.kill()
		$Voiceline.stop()
		sublabel.text = ""
	
	#dying voiceline
	if voiceline == "Dying":
		$Voiceline.stop()
		$Voiceline.stream = DEATH
		$Voiceline.play()
	
	#hurt voicelines
	if voiceline == "Hurt 1":
		if $Voiceline.playing == false:
			$Voiceline.stream = HURT_1
			$Voiceline.play()
	
	if voiceline == "Hurt 2":
		if $Voiceline.playing == false:
			$Voiceline.stream = HURT_2
			$Voiceline.play()
	
	if voiceline == "Foundtool 1":
		$Voiceline.stop()
		$Voiceline.stream = FOUND_TOOL
		$Voiceline.play()
		tween = create_tween()
		await tween.tween_interval(0.1).finished
		sublabel.text = "SMITHWACK: *laughter*"
		tween = create_tween()
		await tween.tween_interval(1.1).finished
		sublabel.text = ""
		tween = create_tween()
		await tween.tween_interval(0.5).finished
		sublabel.text = "SMITHWACK: Perfect!"
		tween = create_tween()
		await tween.tween_interval(0.8).finished
		sublabel.text = ""
	
	if voiceline == "Medic":
		$Voiceline.stop()
		$Voiceline.stream = CALL_MEDIC
		$Voiceline.play()
		tween = create_tween()
		await tween.tween_interval(0.1).finished
		sublabel.text = "SMITHWACK: MEDIC!"
		tween = create_tween()
		await tween.tween_interval(0.9).finished
		sublabel.text = ""


func _on_storage_child_entered(node: Node) -> void:
	get_node("../Inventory").newtool.emit(node)
