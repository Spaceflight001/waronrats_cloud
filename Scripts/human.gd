extends RigidBody3D

var lastfire:float = randf()
var lastscan: float = 0.0
var shooting:bool = false
var reloading: bool = false
var ammo: int = 50

@onready var scan_raycast: RayCast3D = $ScanRaycast

signal say

enum States {IDLE, ENGAGING, RELOADING}

#voices
const MORE_RATS = preload("res://Sounds/Voicelines/British Soldiers/more_rats.ogg")
const GRENADE = preload("res://Sounds/Voicelines/British Soldiers/grenade.ogg")



#key nodes
@onready var main: Node = get_tree().root.get_child(0)
@onready var rat_manager: Node3D = main.get_node("RatManager")
@onready var character: CharacterBody3D = main.get_node("Character")
@onready var objpool:Array = main.objpool

@export var bullet_mesh:PackedScene

@export var friendly: bool = true
@export var health: float = 100.0

@onready var right_arm_node: Node3D = $NPCGunNode/Thompson/Receiver/RightArm
@onready var left_arm_node:Node3D = $NPCGunNode/Thompson/Receiver/LeftArm

var thread: Thread

var runframes: int = randi_range(-2,0)

var trueacc: float = 100

var bullet_velocity: float = 150.0
var damage:float = 40.0

var target_rat:Node3D = null

func scan() -> void:
	var rats:Array[Node] = []
	var bestdist: float = 100.0
	var targrat:Node = null
	
	for node in rat_manager.get_children():
		rats.append(node)
	
	for rat in rats:
		if position.distance_squared_to(rat.position) < bestdist**2:
			scan_raycast.target_position = to_local(rat.position)
			scan_raycast.force_raycast_update()
			if scan_raycast.get_collider().get_parent() == rat:
				bestdist = position.distance_to(rat.position)
				targrat = rat
	
	target_rat = targrat

func fire() -> void:
	#get_node("..").freq = recoil_frequency
	
	var parent:Node = get_parent()
	
	#pellets
	if true:
		var bullet: Node3D
		var findbullet:int = objpool.find(bullet_mesh.instantiate())
		
		if findbullet == -1:
			bullet = bullet_mesh.instantiate()
			main.add_child(bullet)
		else:
			bullet = objpool[findbullet]
			objpool.remove_at(findbullet)
		
		var spread: float = atan(1/trueacc)
		
		var rand_roll: float = randf()*TAU
		var rand_pitch: float = randf()*spread
		
		var spreaded: Basis = Basis().rotated(Vector3.UP, rand_roll) * Basis().rotated(Vector3.FORWARD, rand_pitch)
		
		bullet.get_node("Raycast").add_exception(parent)
		bullet.global_basis = $NPCGunNode/Thompson/Origin.global_basis * spreaded
		bullet.global_position = $NPCGunNode/Thompson/Origin.global_position
		bullet.origin = $NPCGunNode/Thompson/Origin.global_position
		bullet.velocity = $NPCGunNode/Thompson/Origin.global_basis * -spreaded.y * bullet_velocity
		bullet.damage = damage
		bullet.damage_end = damage
		bullet.show()
		bullet.set_process(true)
		bullet.set_physics_process(true)
		
		$NPCGunNode/ShootSound.play()

func anim_finished(animname:StringName) -> void:
	if character != null:
		if animname == "Reload":
			reloading = false
			ammo = 50
		
		if animname == "StartReload":
			$GunAnimate/Gun/GunModel/AnimationPlayer.play("MidReload")
		
		elif animname == "MidReload":
			if ammo < 50:
				ammo += 1
				if ammo < 50:
					$GunAnimate/Gun/GunModel/AnimationPlayer.play("MidReload")
				else:
					$GunAnimate/Gun/GunModel/AnimationPlayer.play("FinishReload")
			else:
				$GunAnimate/Gun/GunModel/AnimationPlayer.play("FinishReload")
		
		elif animname == "FinishReload":
			reloading = false

func reload() -> void:
	if reloading == false:
		reloading = true
		if $NPCGunNode/Thompson/AnimationPlayer.is_connected("animation_finished", anim_finished) == false:
			$NPCGunNode/Thompson/AnimationPlayer.animation_finished.connect(anim_finished)
		if ammo < 50:
			
			if $NPCGunNode/Thompson/AnimationPlayer.has_animation("Reload") or $GunAnimate/Gun/GunModel/AnimationPlayer.has_animation("MidReload"):
				pass
			else:
				anim_finished("Reload")
			
			if $NPCGunNode/Thompson/AnimationPlayer.current_animation == "":
				
				if $NPCGunNode/Thompson/AnimationPlayer.has_animation("Reload"):
					
					$NPCGunNode/Thompson/AnimationPlayer.play("Reload")
				else:
					$NPCGunNode/Thompson/AnimationPlayer.play("StartReload")

func _ready() -> void:
	
	$humanoid/Armature/Head/GasMask.hide()
	$NPCGunNode/Thompson/Receiver/RightArm.hide()
	$NPCGunNode/Thompson/Receiver/LeftArm.hide()

func check_death() -> void:
	if health <= 0:
		queue_free()

func _physics_process(delta: float) -> void:
	
	runframes += 1
	lastfire += delta
	lastscan += delta
	
	check_death()
	$humanoid/Armature/RightArm.global_position = right_arm_node.global_position
	$humanoid/Armature/LeftArm.global_position = left_arm_node.global_position
	
	var move_position: Vector3 = Vector3.ZERO
	
	linear_velocity.x *= 0.85
	linear_velocity.y *= 0.85
	
	var disttoplayer:float = position.distance_squared_to(character.position)
	
	if runframes % 3:
		if disttoplayer > 25:
			var addpos:Vector3 = Vector3(0,0,randf()*10).rotated(Vector3.UP, randf()*TAU)
			$NavigationAgent.target_position = character.position + addpos
			move_position = $NavigationAgent.get_next_path_position()
		else:
			move_position = Vector3.ZERO
			
		if move_position != Vector3.ZERO and shooting == false:
			look_at(move_position)
			angular_velocity = Vector3.ZERO
			rotation.x = 0
			rotation.z = 0
			linear_velocity += -global_basis.z*delta*200
		
		if ammo == 0:
			reload()
		
		if lastscan > 0:
			lastscan = 0.5-randf()
			scan()
		
		if target_rat != null:
			var dir:Vector3 = position.direction_to(target_rat.position)
			scan_raycast.target_position = to_local(target_rat.position)
			if scan_raycast.get_collider():
				if scan_raycast.get_collider().get_parent() == target_rat:
					shooting = true
					if $Voiceline.playing == false:
						say.emit("More Rats")
			
			var dir2:Vector3 = position.direction_to(target_rat.position)
			global_basis = global_basis.looking_at(dir2)
			rotation.x = 0
			rotation.z = 0
			$NPCGunNode.global_basis = $NPCGunNode.global_basis.looking_at(dir)
			#$humanoid/Head.global_basis = $humanoid/Head.global_basis.looking_at(dir).scaled(Vector3.ONE * 0.548)
			
			
			if target_rat.health <= 0:
				shooting = false
			
		else:
			shooting = false
			
			#reload while thres no rats
			if lastfire > 2 and ammo < 50:
				reload()
	
	
	if shooting == true and lastfire > 0.1:
		if reloading == false:
			lastfire = 0
			if ammo > 0:
				ammo -= 1
				fire()

func _on_voiceline_trigger(voiceline: String) -> void:
	if voiceline == "":
		$Voiceline.stop()
	
	elif voiceline == "Grenade":
		$Voiceline.stream = GRENADE
		$Voiceline.play()
	
	elif voiceline == "More Rats":
		$Voiceline.stream = MORE_RATS
		$Voiceline.play()
