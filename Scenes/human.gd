extends RigidBody3D

var lastfire:float = 0.0
var lastscan: float = 0.0
var shooting:bool = false
var reloading: bool = false
var ammo: int = 50

#key nodes
@onready var main: Node = get_tree().root.get_child(0)
@onready var character: CharacterBody3D = main.get_node("Character")
@onready var objpool:Array = main.objpool

@export var bullet_mesh:PackedScene

@export var friendly: bool = true
@export var health: float = 100.0


var trueacc: float = 1.0

var bullet_velocity: float = 150.0
var damage:float = 40.0

var target_rat:RigidBody3D = null

func scan() -> void:
	var rats:Array[Node] = []
	var bestdist: float = 100.0
	var targrat:Node = null
	
	for node in main.get_children():
		if node.name.begins_with("Rat"):
			rats.append(node)
	
	for rat in rats:
		if position.distance_to(rat.position) < bestdist:
			$ScanRaycast.target_position = to_local(rat.position)
			$ScanRaycast.force_raycast_update()
			if $ScanRaycast.get_collider() == rat:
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
		
		var spread_amount:float = deg_to_rad(trueacc)
		var random_roll:float = randf() * TAU
		var random_pitch:float = randf() * spread_amount
		
		# 2. Create the spread rotation
		var spread_rot:Basis = Basis().rotated(Vector3.UP, random_roll) * Basis().rotated(Vector3.RIGHT, random_pitch)
		
		# 3. Apply it to the gun's current global_basis
		var spreaded:Basis = $NPCGunNode/Thompson/Origin.global_basis.orthonormalized() * spread_rot
		
		# 4. Assign to bullet
		bullet.get_node("Raycast").add_exception(parent)
		bullet.global_basis = spreaded
		bullet.global_position = $NPCGunNode/Thompson/Origin.global_position
		bullet.origin = $NPCGunNode/Thompson/Origin.global_position
		bullet.velocity = -spreaded.y * bullet_velocity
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
			
			print("reach1")
			if $NPCGunNode/Thompson/AnimationPlayer.has_animation("Reload") or $GunAnimate/Gun/GunModel/AnimationPlayer.has_animation("MidReload"):
				pass
			else:
				anim_finished("Reload")
			
			if $NPCGunNode/Thompson/AnimationPlayer.current_animation == "":
				print("reach2")
				if $NPCGunNode/Thompson/AnimationPlayer.has_animation("Reload"):
					print("reach3")
					$NPCGunNode/Thompson/AnimationPlayer.play("Reload")
				else:
					$NPCGunNode/Thompson/AnimationPlayer.play("StartReload")

func _physics_process(delta: float) -> void:
	
	lastfire += delta
	lastscan += delta
	
	var move_position: Vector3 = Vector3.ZERO
	
	linear_velocity.x *= 0.85
	linear_velocity.y *= 0.85
	
	#var addpos = Vector3(0,0,randf()*9)
	#addpos.rotated(Vector3.UP, deg_to_rad(randf()*360))
	var disttoplayer = position.distance_squared_to(character.position)
	
	
	if disttoplayer > 15:
		$NavigationAgent.target_position = character.position
		move_position = $NavigationAgent.get_next_path_position()
	else:
		move_position = Vector3.ZERO
		
	if move_position != Vector3.ZERO and shooting == false:
		look_at(move_position)
		angular_velocity = Vector3.ZERO
		rotation.x = 0
		rotation.z = 0
		linear_velocity += -global_basis.z*delta*200
	
	
	if shooting == true and lastfire > 0.1:
		lastfire = 0
		if ammo > 0:
			ammo -= 1
			fire()
	
	if ammo == 0:
		reload()
	
	if lastscan > 0:
		lastscan = 0.5-randf()
		scan()
	
	if target_rat != null:
		var dir = position.direction_to(target_rat.position)
		$ScanRaycast.target_position = to_local(target_rat.position)
		if $ScanRaycast.get_collider() == target_rat:
			shooting = true
		
		var dir2 = position.direction_to(target_rat.position + target_rat.linear_velocity/2)
		global_basis = global_basis.looking_at(dir2)
		rotation.x = 0
		rotation.z = 0
		$NPCGunNode.global_basis = $NPCGunNode.global_basis.looking_at(dir)
		
		if target_rat.health <= 0:
			shooting = false
		
	else:
		shooting = false
		
		#reload while thres no rats
		if lastfire > 2 and ammo < 50:
			reload()
	
	
	
	
