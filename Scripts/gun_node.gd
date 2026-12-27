extends Node3D

@warning_ignore("unused_signal")
signal stat_change

#key nodes
@onready var main: Node = get_tree().root.get_child(0)
@onready var bullet_manager: Node3D = $"../../../BulletManager"

@onready var objpool:Array = main.objpool
var character: CharacterBody3D
@onready var gunanimate2: Node = $GunAnimate/Gun
@onready var gunmodel:Node3D = $GunAnimate/Gun/GunModel
@onready var aimposnode:Marker3D = $GunAnimate/Gun/AimPosition
@onready var animplayer:AnimationPlayer = $AnimationPlayer

@export var actual_name: String
@export var gun_type: String

@export var gunscene: PackedScene

@export var damage: float
@export var damagemin: float

@export var firerate: float
@export var fullauto: bool
@export var accuracy: float
var trueacc: float = 45.0
@export var pellets: int
@export var velocity: float
@export var aimspeed: float
@export var zoom: float

@export var ammo_type: String
@export var ammo: int
@export var capacity: int

@export var cam_recoil_power: float
@export var gun_recoil_power: float
@export var aim_recoil: float
@export var recoil_frequency: float

@export var bullet_mesh: PackedScene

@export var melee_damage: float = 35.0
@export var melee_cooldown: float = 0.8

var camrotation: = Vector3.ZERO
var camdiff: = Vector3.ZERO
var reload_cancel:bool = false

var swayosc: Vector2 = Vector2(0,1)

var gunoff:Vector3 = Vector3(0,0,0)
var sway:float = 0.0
var walksway:float = 0.0

@export var sprintoff:float = 0.0
@export var sprintvel:float = 0.0
var charvely:float = 0.0

var fired: int = 0
var lastfire:float = 0.0
var lastmelee:float = 0.0
var firing:bool = false
var reset:bool = false

var casingscene:PackedScene = preload("res://Scenes/casing.tscn")

#node references

#vertical gun recoil spring
var recoilpos:float = 0.0
@export var recoilvel:float  = 0.0

#horizontal gun recoil spring
var recoilposh:float = 0.0
@export var recoilvelh:float = 0.0

#forward/backward gun recoil spring
var recoilposz: float = 0.0
@export var recoilvelz:float = 0.0

#gun rotational spring
var rotrecoilpos: Vector3 = Vector3()
var rotrecoilvel: Vector3 = Vector3()

#camera recoil spring
var crecoilpos:Vector3 = Vector3()
var crecoilvel:Vector3 = Vector3()

var noise:FastNoiseLite = FastNoiseLite.new()
var swaynoise:FastNoiseLite = FastNoiseLite.new()

@onready var unaimpos:Vector3 = gunanimate2.position
@onready var aimpos:Vector3 = -Vector3(aimposnode.position.x,aimposnode.position.z,-aimposnode.position.y)
@onready var aimdist:float = unaimpos.distance_to(aimpos)

func melee() -> void:
	
	var parent:Node = get_parent()
	if parent.name == "Character":
		
		var has_bayonet:bool = false
		#does it have bayonet?
		if has_node("GunAnimate/Gun/GunModel/Receiver/Bayonet") and $GunAnimate/Gun/GunModel/Receiver/Bayonet.visible == true:
			has_bayonet = true
			#$"../../Camera3D/MeleeRaycast".target_position.z = -4.0
			#$"../../Camera3D/MeleeRaycast".force_raycast_update()
		#else:
			#$"../../Camera3D/MeleeRaycast".target_position.z = -3.0
			#$"../../Camera3D/MeleeRaycast".force_raycast_update()
		
		if lastmelee > melee_cooldown and  $GunAnimate/Gun/GunModel/AnimationPlayer.current_animation == "":
			lastmelee = 0
			lastfire = -1 + firerate
			
			if has_bayonet == false:
				animplayer.stop()
				animplayer.play("Melee")
				parent.camvel += Vector3(0.4,0.6,0)
				parent.energy -= 0.3
			else:
				recoilvelz += 8
				parent.camvel += Vector3(0.1,0.1,0.3)
				parent.energy -= 0.2
			
			
			$SwingSound.play(0.1)
			
			
			var parts:Array[Node] = main.get_children(true)
			for part:Node in parts:
				
				#parry projectiles
				if part.name.begins_with("projectile"):
					var dist:float = part.position.distance_to(global_position)
					if dist < 20:
						$ParrySound.play(0.13)
						part.linear_velocity += (-parent.get_node("Camera3D").global_basis.z).normalized() * 25
			
			#melee rats
			
			
			var dmg:float = melee_damage
			
			var ray:RayCast3D = get_node("../Camera3D/MeleeRaycast")
			var collid:Object = ray.get_collider()
			if collid != null:
				
				
				#if melee rat
				var rat:Object = collid.get_parent()
				if rat.name.begins_with("Rat"):
					rat.health -= dmg
					rat.last_action = 0
					rat.add_head_rot += Vector3(randf()-0.5,randf()-0.5,0)*4
					#collid.stun = 1
					get_node("..").camshake += 1
					main.feed.emit(str(dmg), Color(1,0.5,0.5))
					#var dir:Vector3 = (collid.position - get_node("../Camera3D").global_position).normalized() * 8
					#rat.linear_velocity += dir + dir * parent.energy * 0.1
					#rat.last_ability = 0.0
					
					#if rat is lunging, insta death
					#if collid.linear_velocity.length() > 20:
						#if collid.position.direction_to(character.position).dot(collid.linear_velocity.normalized()) > 0.5:
							#collid.health = 0
					
					#if collid.rattype == "Armored":
						##if collid.armor > 0:
							#collid.get_node("ArmorBreakSound").play()
						#collid.armor = 0
						#collid.get_node("rat_legged/Armature/Head/HeadArmor").visible = false
						#collid.get_node("rat_legged/Armature/Head/Helmet").visible = false
						#collid.get_node("rat_legged/Armature/Skeleton3D/Torso/Armor").visible = false
				
				#if melee plank barricade
				elif collid.name.begins_with("Plank"):
					collid.get_parent().on_zero_health.emit()
				elif collid.name.begins_with("Glass"):
					collid.on_zero_health.emit()
				elif collid.name.begins_with("Door"):
					if Input.is_action_pressed("sprint"):
						collid.damage.emit(100)
					else:
						collid.damage.emit(10)
				
				#if melee buildable
				if collid.has_node("Buildable"):
					collid.health -= melee_damage

func _input(event: InputEvent) -> void:
	
	var parent:Node = get_parent()
	
	#reload logic
	if event.is_action_pressed("reload"):
		reload_cancel = false
		if $GunAnimate/Gun/GunModel/AnimationPlayer.is_connected("animation_finished", anim_finished) == false:
			$GunAnimate/Gun/GunModel/AnimationPlayer.animation_finished.connect(anim_finished)
		if parent.name == "Character":
			var ammotype:int = parent.ammo_counts[ammo_type]
			#var fillamount:int = capacity - ammo
			if ammo < capacity and ammotype > 0:
				
				if $GunAnimate/Gun/GunModel/AnimationPlayer.has_animation("Reload") or $GunAnimate/Gun/GunModel/AnimationPlayer.has_animation("MidReload"):
					pass
				else:
					anim_finished("Reload")
				
				if $AnimationPlayer.current_animation == "" and $GunAnimate/Gun/GunModel/AnimationPlayer.current_animation == "":
					if $GunAnimate/Gun/GunModel/AnimationPlayer.has_animation("Reload"):
						$GunAnimate/Gun/GunModel/AnimationPlayer.play("Reload")
					else:
						$GunAnimate/Gun/GunModel/AnimationPlayer.play("StartReload")
	
	elif event.is_action_pressed("fire"):
		reload_cancel = true
		firing = true
		if gunmodel.has_node("StartSound") and parent.name == "Character":
			$GunAnimate/Gun/GunModel/StartSound.play()
	
	if event.is_action_released("fire"):
		firing = false
		reset = false
		if gunmodel.has_node("StopSound") and parent.name == "Character":
			if ammo > 0:
				$GunAnimate/Gun/GunModel/StopSound.play()
				$GunAnimate/Gun/GunModel/StreamSound.stop()
	
	#melee logic
	if event.is_action_pressed("melee"):
		melee()
	elif event.is_action_pressed("crouch"):
		recoilvel += 1

func anim_finished(animname:StringName) -> void:
	if character != null:
		if animname == "Reload":
			var ammotype:int = character.ammo_counts[ammo_type]
			var fillamount:int = capacity - ammo
			if ammotype >= fillamount:
				character.ammo_counts[ammo_type] = ammotype - fillamount
				ammo += fillamount
			else:
				character.ammo_counts[ammo_type] = 0
				ammo += ammotype
		
		if animname == "StartReload":
			$GunAnimate/Gun/GunModel/AnimationPlayer.play("MidReload")
		
		elif animname == "MidReload":
			var ammotype:int = character.ammo_counts[ammo_type]
			if ammo < capacity and ammotype > 0:
				ammo += 1
				character.ammo_counts[ammo_type] = ammotype - 1
				if ammo < capacity and reload_cancel == false:
					$GunAnimate/Gun/GunModel/AnimationPlayer.play("MidReload")
				else:
					$GunAnimate/Gun/GunModel/AnimationPlayer.play("FinishReload")
			else:
				$GunAnimate/Gun/GunModel/AnimationPlayer.play("FinishReload")

func fire() -> void:
	lastfire = 0.0
	ammo -= 1
	get_node("..").freq = recoil_frequency
	
	var parent:Node = get_parent()
	
	#pellets
	for pellet in pellets:
		var bullet: Node3D
		#var findbullet:int = objpool.size()
		
		if objpool.is_empty():
			print("make new boolet")
			bullet = bullet_mesh.instantiate()
			bullet_manager.add_child(bullet)
		else:
			print("there is " + str(objpool.size()) + " boolets, use em again")
			bullet = objpool.pop_back()
			#bullet = objpool
		
		var spread: float = atan(1.0/accuracy)
		
		var rand_roll: float = randf()*TAU
		var rand_pitch: float = randf()*spread
		
		var spreaded: Basis = Basis().rotated(Vector3.UP, rand_roll) * Basis().rotated(Vector3.FORWARD, rand_pitch)
		
		bullet.get_node("Raycast").add_exception(parent)
		bullet.global_basis = $GunAnimate/Gun.global_basis
		bullet.own = character
		bullet.global_position = $GunAnimate/Gun/Origin.global_position
		bullet.origin = $GunAnimate/Gun/Origin.global_position
		bullet.velocity = $GunAnimate/Gun.global_basis * spreaded.y * velocity + parent.velocity
		bullet.damage = damage / pellets
		bullet.damage_end = damagemin / pellets
		bullet.show()
		bullet.set_process(true)
		bullet.set_physics_process(true)
		bullet.get_node("Raycast").force_raycast_update()
	fired += 1
	
	if gunmodel.has_node("CasingSpawn"):
		#create spent bullet casings
		var casing:Node3D = casingscene.instantiate()
		main.add_child(casing)
		casing.scale *= 0.5
		casing.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5))*10
		casing.linear_velocity = parent.velocity - $GunAnimate/Gun/GunModel/CasingSpawn.global_basis.z * 15
		casing.rotation = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5))*10
		casing.position = $GunAnimate/Gun/GunModel/CasingSpawn.global_position
		#casing.bounced = false
		#casing.process_mode = Node.PROCESS_MODE_PAUSABLE
		
	if fullauto == false:
		reset = true
	
	$GunAnimate/Gun/GunModel/AnimationPlayer.stop()
	$GunAnimate/Gun/GunModel/AnimationPlayer.play("Fire")
	$GunAnimate/Gun/FlashLight.light_energy = 6
	$GunAnimate/Gun/Flash.modulate.a = 1
	
	#apply recoil to gunmodel and camera
	var recoilinc:float = 0
	if Input.is_action_pressed("aim"):
		
		if gun_type == "Machine Gun" and character.get_last_motion() == Vector3.ZERO and character.crouching == true:
			recoilvel += (gun_recoil_power + recoilinc) * aim_recoil/10
			recoilvelh += randf_range(-400,400)/1200*aim_recoil/10 + recoilinc
			recoilvelz -= gun_recoil_power*aim_recoil
			parent.camvel += Vector3(deg_to_rad(cam_recoil_power),0,deg_to_rad(cam_recoil_power)* noise.get_noise_1d(fired)) * aim_recoil / 15
		else:
			recoilvel += (gun_recoil_power + recoilinc) * aim_recoil
			recoilvelh += randf_range(-400,400)/600*aim_recoil + recoilinc
			recoilvelz -= gun_recoil_power*aim_recoil
			parent.camvel += Vector3(deg_to_rad(cam_recoil_power),0,deg_to_rad(cam_recoil_power) * noise.get_noise_1d(fired)) * aim_recoil
		
		parent.freq = recoil_frequency
		parent.camshake += 0.002 * cam_recoil_power
	else:
		recoilvel += gun_recoil_power + recoilinc
		recoilvelh += randf_range(-400,400)/600 + recoilinc
		recoilvelz -= gun_recoil_power
		rotrecoilvel.x += gun_recoil_power
		#gunanimate2.position.z += 0.04
		parent.freq = recoil_frequency
		parent.camvel += Vector3(deg_to_rad(cam_recoil_power),deg_to_rad(cam_recoil_power) * noise.get_noise_1d(fired)/6,deg_to_rad(cam_recoil_power) * noise.get_noise_1d(fired))
		parent.camshake += 0.2
	
	$GunAnimate/Gun/Smoke.emitting = true
	if $GunAnimate/Gun/Smoke.draw_pass_1.material.albedo_color.a < 0.7:
		$GunAnimate/Gun/Smoke.draw_pass_1.material.albedo_color.a += 0.2 * pellets

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	lastfire = 0.0
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.9
	
	swaynoise.noise_type = FastNoiseLite.TYPE_PERLIN
	swaynoise.frequency = 0.1
	
	
	
	if has_node("GunAnimate/Gun/GunModel") == false:
		var gscene:Node3D = gunscene.instantiate()
		get_node("GunAnimate/Gun").add_child(gscene, true)
		gscene.name = "GunModel"
		gscene.position = Vector3(0,-0.4,-0.2)
		gscene.rotation = Vector3(0,deg_to_rad(90),deg_to_rad(90))
		gscene.scale = Vector3.ONE * 0.19
		gunmodel = gscene
		
		var literalpos:Vector3 = gscene.get_node("Origin").global_position
		
		$GunAnimate/Gun/Origin.global_position = literalpos
		$GunAnimate/Gun/FlashLight.global_position = literalpos
		$GunAnimate/Gun/Smoke.global_position = literalpos
		$GunAnimate/Gun/Flash.global_position = literalpos
		aimposnode.global_position = gscene.get_node("AimPosition").global_position
		aimpos = -Vector3(aimposnode.position.x,aimposnode.position.z,-aimposnode.position.y)
	
	var ledge:float = pow((pow(accuracy, 2.0) + 1),0.5)
	var cosangle:float = accuracy/ledge
	trueacc = rad_to_deg(acos(cosangle))


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	#if find_child("GunAnimate/Gun/GunModel"):
	var parent:Node = get_parent()
	
	var spread: float = 5
	
	var rand_roll: float = randf()*TAU
	var rand_pitch: float = randf()*spread
	
	#var spreaded: Basis = Basis().rotated(Vector3.BACK, deg_to_rad(rand_roll)) * Basis().rotated(Vector3.RIGHT, deg_to_rad(rand_pitch))
	var spreaded: Basis = Basis().rotated(Vector3.UP, rand_roll) * Basis().rotated(Vector3.FORWARD, deg_to_rad(rand_pitch))
	
	$GunAnimate/Gun/MeshInstance3D.basis = spreaded
	
	lastfire += delta
	lastmelee += delta
	recoilpos += recoilvel * delta
	recoilposh += recoilvelh * delta
	recoilposz += recoilvelz * delta
	rotrecoilpos += rotrecoilvel * delta
	crecoilpos += crecoilvel * delta
	sprintoff += sprintvel * 12 * delta
	
	swaynoise.offset += Vector3(delta,0,0)
	
	#if main.wave == 0 and ammo < capacity:
		#ammo = capacity
	
	if gunoff.y > 0:
		gunoff.x = (-gunoff.y ** 2) * 2
	else:
		gunoff.x = (-gunoff.y ** 2) * 2
	
	#gun collision
		
	#smoke logic
	var smoke: GPUParticles3D = $GunAnimate/Gun/Smoke
	if smoke.draw_pass_1.material.albedo_color.a > 0:
		smoke.draw_pass_1.material.albedo_color.a -= 0.1*delta*smoke.draw_pass_1.material.albedo_color.a
	if smoke.draw_pass_1.material.albedo_color.a <= 0:
		smoke.emitting = false
		#smoke.draw_pass_1.material.color.a = clampf(smoke.color.a,0,1)
	
	#release aim logic
	if Input.is_action_pressed("aim") == false or parent.name != "Character" or $AnimationPlayer.current_animation != "":
		var dist:float = gunanimate2.position.distance_to(unaimpos)
		gunanimate2.position = gunanimate2.position.move_toward(unaimpos, aimspeed * 1.5 * delta * dist)
	
	$GunAnimate/Gun/Flash.modulate.a -= 25*delta
	if parent.name == "Character":
		
		
		character = parent
		position = main.get_node("Character/Camera3D").position
		main.get_node("Character/Camera3D").fov = 75 - unaimpos.distance_to(gunanimate2.position) * zoom * 40
		
		#handle shooting
		if firing == true and lastfire > (60.0 / firerate):
			if ammo > 0 and reset == false and $AnimationPlayer.current_animation == "":
				if gunmodel.get_node("AnimationPlayer").current_animation == "" or $GunAnimate/Gun/GunModel/AnimationPlayer.current_animation == "Fire":
					fire()
					if gunmodel.has_node("ShootSound"):
						gunmodel.get_node("ShootSound").pitch_scale = 0.96 + randf()*0.08
						gunmodel.get_node("ShootSound").play(0.1)
					#if gunmodel.has_node("CycleSound"):
						#$GunAnimate/Gun/GunModel/CycleSound.play()
					if gunmodel.has_node("StreamSound"):
						if $GunAnimate/Gun/GunModel/StreamSound.playing == false:
							$GunAnimate/Gun/GunModel/StreamSound.playing = true
					
					#if it runs out of ammo
					if ammo == 0:
						if gunmodel.has_node("StopSound") and parent.name == "Character":
							$GunAnimate/Gun/GunModel/StopSound.play()
			else:
				if gunmodel.has_node("StreamSound"):
					$GunAnimate/Gun/GunModel/StreamSound.playing = false
		
		
				
		#handle muzzle flash
		$GunAnimate/Gun/FlashLight.light_energy = move_toward($GunAnimate/Gun/FlashLight.light_energy, 0, delta * 24)
		
		#gunanimate2.rotation.y = 0.3 * sprintoff
		#gunanimate2.rotation.x = -PI/2 + 0.2 * sprintoff
		rotrecoilvel += Vector3(0,0.3,0)*sprintoff
		
		if camrotation != Vector3.ZERO:
			camdiff = (parent.get_node("Camera3D").rotation - camrotation)
		camrotation = parent.get_node("Camera3D").rotation
		
		#make gun move when camera move
		recoilvel -= camdiff.x * 4
		recoilvelh -= camdiff.y * 4
		if Input.is_action_pressed("aim"):
			rotrecoilvel *= 0.5
		else:
			rotrecoilvel += Vector3(camdiff.x, 0, camdiff.y)*2
		
		rotation = camrotation + Vector3(gunoff.x * walksway - charvely + recoilpos - 0.3 * sprintoff, gunoff.y * sway + recoilposh,0)
		$GunAnimate.position.z = -recoilposz
		$GunAnimate/Gun.rotation = Vector3(deg_to_rad(-90),0,0) + rotrecoilpos
		#rotation = camrotation + Vector3(gunoff.x * walksway - charvely + recoilpos - 0.3 * sprintoff, gunoff.y * sway + recoilposh,0)
		
		#handle sway
		var input_dir := Input.get_vector("move_left","move_right", "move_forward", "move_backward")
		var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		
		if direction:
			if Input.is_action_pressed("sprint") and Input.is_action_pressed("move_forward"):
				sway = move_toward(sway, 1, delta)
				walksway = move_toward(walksway, 0.4, delta)
				sprintvel += 0.025
			else:
				if parent.velocity.length_squared() / 5 < 4:
					sway = move_toward(sway, 0.1, delta)
					walksway = move_toward(walksway, 0.2, delta)
				else:
					sway = move_toward(sway, 0.1, delta * 0.5)
					walksway = move_toward(walksway, 0.2, delta * 0.25)
		else:
			walksway *= 1-delta*3
			if Input.is_action_pressed("aim"):
				sway = move_toward(sway, 0.0, delta)
			else:
				sway = move_toward(sway, 0.0, delta / 1.25)
		
		if character.is_on_floor() == false:
			walksway *= 0.6
		
		#rotate camera when strafing
		if Input.is_action_pressed("aim") and $AnimationPlayer.current_animation == "":
			sprintoff *= 1-delta*6
			var dist:float = gunanimate2.position.distance_to(aimpos)
			gunanimate2.position = gunanimate2.position.move_toward(aimpos, aimspeed * 1.5 * delta * dist)
			
			recoilvel *= 1-delta*4
			recoilvelh *= 1-delta*6
		else:
			
			#make gun sway when not aiming
			recoilvel += (swaynoise.get_noise_1d(0)-0.5)*0.1
			recoilvelh += (swaynoise.get_noise_1d(20)-0.5)*0.1
		
		charvely += clampf(parent.velocity.y * delta * 0.1, -3, 2)
		charvely *= 1-delta*10
		
		#make the gun sway
		var horvel:Vector3 = Vector3(parent.velocity.x,0,parent.velocity.z) / 2.4
		swayosc = swayosc.rotated(deg_to_rad(delta* 2 + 360.0 * delta * horvel.length()))
		gunoff.y = swayosc.x * walksway
	else:
		pass
	
	#recoil springs
	var recoilinc:float = -recoilpos * recoil_frequency
	recoilvel += recoilinc
	recoilvel *= 1-delta*9
	
	var recoilinch:float = -recoilposh * recoil_frequency
	recoilvelh += recoilinch
	recoilvelh *= 1-delta*10
	
	var recoilincz:float = -recoilposz * recoil_frequency
	recoilvelz += recoilincz
	recoilvelz *= 1-delta*8
	
	var rotrecoilinc:Vector3 = -rotrecoilpos * recoil_frequency
	rotrecoilvel += rotrecoilinc
	rotrecoilvel *= 1-delta*8
	
	var crecoilinc:Vector3 = -crecoilpos * recoil_frequency
	crecoilvel += crecoilinc
	crecoilvel *= 1-delta*7
		
	var sprintinc:float = -sprintoff * 0.03
	sprintvel += sprintinc
	sprintvel *= 1-delta*3
	sprintoff *= 1-delta*2
	if sprintvel < 0:
		sprintvel *= 1-delta*3
		


func _on_stat_change(stat: String, value: Variant, operation: String) -> void:
	if stat == "Origin":
		position = value
	else:
		if value is float:
			var stat_value:Variant = get(stat)
			if operation == "+":
				set(stat, stat_value + value)
			elif operation == "*":
				set(stat, stat_value * value)
			elif operation == "=":
				set(stat, value)
		else:
			set(stat, value)
		
		#change stat in inventory
		var scontainer:Control = main.get_node("Inventory/Panel/StatList/VSplitContainer")
		if scontainer.has_node(stat.capitalize()):
			scontainer.get_node(stat.capitalize()).get_node("Text2").text = str(get(stat))
			if get(stat) is float:
				scontainer.get_node(stat.capitalize()).get_node("Text2").text = str(snapped(get(stat),0.1))
