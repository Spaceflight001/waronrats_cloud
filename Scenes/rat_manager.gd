extends Node3D

const PROJECTILE = preload("res://Scenes/projectile.tscn")

var thread: Thread

var grid:Array = []
var runframes:int = 0

var current_p: int = 0

const killcolor:Color = Color(0.8,0,0)

@onready var main:Node = get_tree().root.get_child(0)
@onready var character: CharacterBody3D = main.find_child("Character")
@onready var human_manager: Node3D = $"../HumanManager"

func get_3d_launch_angles(low_angle: bool, start_pos: Vector3, target_pos: Vector3, velocity: float, gravmult: float = 1.0) -> Variant:
	#theta = arctan {\left({\frac {v^{2}\pm {\sqrt {v^{4}-g(gx^{2}+2yv^{2})}}}{gx}}\right)}}
	var diff:Vector3 = target_pos - start_pos
	var diffy:float = diff.y
	
	var length:float = Vector3(diff.x,0,diff.z).length()
	var grav:float = ProjectSettings.get_setting("physics/3d/default_gravity")*gravmult
	
	#var form = (velocity^2)
	var root:float = (velocity**4) - grav*(grav * (length**2) + 2*diffy*(velocity**2))
	if root < 0:
		return null
	root = sqrt(root)
	
	var angle:float
	if low_angle == true:
		angle = atan((velocity**2 - root)/(grav * length))
	else:
		angle = atan((velocity**2 + root)/(grav * length))
	
	return angle

func squeak(rat: Node3D) -> void:
	rat.get_node("SqueakSound").play()

func pathfind(rat: Node3D) -> void:
	var closest:Node3D = null
	var closest_dist: float = 100000
	var humans = human_manager.get_children()
	humans.append(character)
	for human in humans:
		var dist: float = rat.position.distance_squared_to(human.position)
		if dist < closest_dist:
			closest = human
			closest_dist = dist
	
	var dist:float = rat.position.distance_squared_to(closest.position)
	#if dist > 2:
	var distmult:float = dist*0.15
	distmult = clampf(distmult, 0, 30)/30
	
	var pathfind_agent:NavigationAgent3D = rat.get_node("NavigationAgent")
	pathfind_agent.target_position = closest.position+(rat.add_target_position)*distmult
	
	rat.target_position = pathfind_agent.get_next_path_position()
	rat.target = closest

func move_rat(rat: Node3D, delta: float) -> void:
	
	rat.transform = rat.transform.interpolate_with(rat.transform.looking_at(rat.target_position), 0.25)
	
	rat.rotation.x = 0
	rat.rotation.z = 0
	
	
	if rat.last_action > 1:
		rat.position += -rat.global_basis.z*15*delta

func detect(rat: Node3D) -> void:
	if rat.target != null:
		var raycast:RayCast3D = rat.get_node("RatCollider/PlayerDetector")
		raycast.target_position = rat.to_local(rat.target.global_position)*50
		#raycast.target_position = to_local(rat.target.position + Vector3(0,0,randf()*0.15).rotated(Vector3.UP, TAU*randf()))
		raycast.force_raycast_update()
		var coll:Object = raycast.get_collider()
		if coll:
			if coll == rat.target:
				rat.see_target = true
			else:
				rat.see_target = false

func check_death(rat: Node3D) -> void:
	if rat.health <= 0:
		if rat.kill_credit == character:
			main.feed.emit("KILLED RAT", killcolor, 100)
			main.get_node("Killmarker").play()
		
		#rat.queue_free()
		rat.health = 100
		rat.position = Vector3(-160,-0.8,17)
		rat.rat_type = main.rat_types.pick_random()

func check_collider(rat: Node3D) -> void:
	var fd:RayCast3D = rat.get_node("FrontDetector")
	var collider:Node = fd.get_collider()
	if collider:
		if collider.name == "Character":
				
			rat_bite(collider, rat)
		elif collider.name.begins_with("Human"):
			
			collider.health -= 10
			rat.get_node("BiteSound").play(0.35)
		else:
			rat.position += rat.global_basis.z*(1.0 - fd.get_collision_point().distance_to(rat.position))
			rat.rotate(Vector3.UP, randf()-0.5*TAU)
			
			if collider.name.begins_with("Door") and rat.last_action > 1:
				rat.last_action = 0
				collider.damage.emit(2)
				collider.apply_impulse(position, position.direction_to(collider.position)*20)

#func rat_attack(target)
func knock_player(collider: Node, dir: Vector3) -> void:
	collider.knocked = true
	collider.linear_velocity += dir * 10
	collider.camshake = 0.5
	collider.camvel += Vector3(1,0,0)

func damage(target: Node, rat: Node) -> void:
	target.health -= 10
	rat.get_node("BiteSound").play(0.35)
	main.get_node("Buttons/Sideblack").modulate.a = 1
	var choose:int = randi_range(1,2)
	if choose == 1:
		target.say.emit("Hurt 1")
	elif choose == 2:
		target.say.emit("Hurt 2")

func rat_ability(rat: Node3D) -> void:
	match rat.rat_type:
		
		#IF RAT IS A SOLDIER RAT, SHOOT MACHINE GUN
		#"Soldier":
			#if playersee == true:
				#abilitydelay = move_toward(abilitydelay, 2, delta)
				#change_anim("Sit")
			#else:
				#abilitydelay = move_toward(abilitydelay, 0, delta)
				#change_anim("Run")
			#
			#if abilitydelay > 1:
				#chardir = global_position.direction_to(playerpos)
			#
				#if lastability > 0.1 and chardir.dot(-global_basis.z) > 0.7:
					#lastability = 0.0
					#
					#$ShootSound.play()
					#
					##var spread: float = atan(2)
					##
					##var rand_roll: float = randf()*TAU
					##var rand_pitch: float = randf() 
					##
					##var spreaded: Basis = $GunAnimate/Gun.global_basis.orthonormalized().rotated(Vector3.UP, deg_to_rad(rand_roll)).rotated(Vector3.FORWARD, deg_to_rad(rand_pitch))
					#
					#var bullet:Node3D = bullet_scene.instantiate()
					#main.add_child(bullet)
					#bullet.global_position = global_position
					#bullet.origin = global_position
					#bullet.velocity = -global_basis.z * 250
					#bullet.damage = 6
					#bullet.damage_end = 3
					#bullet.show()
					#bullet.set_process(true)
					#bullet.set_physics_process(true)
					#bullet.get_node("Raycast").add_exception(self)
					#bullet.get_node("Raycast").set_collision_mask_value(1, true)
					##bullet.global_basis = spreaded
					#bullet.scale *= 2
	#
		##IF RAT IS A TENNIS RAT, PARRY PROJECTILES
		#"Tennis":
			##abilty
			#var parts:Array[Node] = main.get_children(true)
			#for part:Node in parts:
				#if part.name.begins_with("projectile") and part.freeze == false:
					#var dist:float = part.position.distance_to(position)
					#if dist < 7 and lastability > 5 and part.linear_velocity.length_squared() < 40:
						#lastability = 0
						#get_node("rat_legged/AnimationPlayer").stop()
						#get_node("rat_legged/AnimationPlayer").speed_scale = 1
						#get_node("rat_legged/AnimationPlayer").play("Parry")
						#get_node("rat_legged/Armature/Skeleton3D/LowerArm_R/Racket").show()
						#$ParrySound.play(0.1)
						#part.linear_velocity = (playerpos - position).normalized() * 20
		#
		##IF RAT IS A THROWER RAT, THROW THINGS
		"Thrower":
			print(str(rat.see_target) + " and " + str(rat.last_action))
			if rat.see_target == true and rat.last_action > 8:
				print("throw")
				rat.last_action = 7.5
				var dir:Vector3 = rat.position.direction_to(rat.target.position)
				##dir.y = 0.0
				var angle:float = get_3d_launch_angles(true, rat.position + dir.normalized() * 3, rat.target.position, 40, 1.0)
				if angle != null:
					rat.last_action = 0
					var projectile:RigidBody3D = PROJECTILE.instantiate()
					main.add_child(projectile, true)
					projectile.position = rat.position + dir.normalized() * 3
					projectile.fuse_type = "Fuse"
					projectile.explode_damage = 20
					projectile.maxdist = 10
					projectile.fusetime = 5
					projectile.deletetime = 10
					projectile.get_node("mills bomb").show()
					#
					var yangle:float = Vector3(0,0,-1).signed_angle_to(dir, Vector3.UP)
					#
					var launch_velocity:Vector3 = Vector3(0,0,-40).rotated(Vector3.RIGHT, angle).rotated(Vector3.UP, yangle)
					#
					projectile.linear_velocity = launch_velocity
					#$ThrowPreview.target_position = to_local(launch_velocity)
		#
		##IF RAT IS A SPRING RAT, LUNGE TOWARDS PLAYER
		#"Spring":
			#
			##scan for player
			#if playersee == true:
				#if lastability > 5:
					#abilitydelay += delta
				#elif lastability > 0:
					#abilitydelay = 0
			#else:
				#if abilitydelay > 0:
					#abilitydelay = 0
			#
			#if abilitydelay > 0.5 and lastability > 5 and playersee == true:
				#var dir:Vector3 = position.direction_to(camera.global_position)
				##var dot = dir.dot(-global_basis.z)
				##if dot > 0.8:
				#lastability = 0
				#var angle:float = get_3d_launch_angles(true, position + dir.normalized() * 3, playerpos + Vector3(0,1.2,0), 100, 3.0)
				#if angle != null:
					##var axis = Vector3.UP.cross(dir).normalized()
					##var launch_velocity = dir.rotated(axis, angle) * 150
					##linear_velocity = launch_velocity
					##var axis = Vector3.UP.cross(dir).normalized()
					#var yangle:float = Vector3(0,0,-1).signed_angle_to(dir, Vector3.UP)
					#
					#var launch_velocity:Vector3 = Vector3(0,0,-100).rotated(Vector3.RIGHT, angle).rotated(Vector3.UP, yangle)
					#linear_velocity = launch_velocity
					#$SpringSound.play(0.1)
		#
		#"Bomber":
			#$PlayerDetector.target_position = to_local(playerpos)
			#if playersee == true and position.distance_squared_to(camera.global_position) < 15 or abilitydelay > 0:
				#if abilitydelay == 0:
					#$FuseSound.play(0.5)
					##create_tween().tween_property($"rat_legged/Armature/Head/Flat Cap", "material_overlay/emission_energy_multiplier", 1,5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
				#abilitydelay += delta
				#$"rat_legged/Armature/BombRig/Light".light_energy += delta
				#$"rat_legged/Armature/BombRig".material_overlay.emission_energy_multiplier += delta * ((abilitydelay/3)**5)
			#
			##EXPLODE AFTER 5 SECONDS
			#if abilitydelay > 5:
				#explode()

func rat_bite(target: Node, rat: Node3D) -> void:
	if rat.last_action > 1:
		var dir: Vector3 = rat.position.direction_to(target.position)
		rat.last_action = 0
		
		if target.knocked == true:
			var chance:float = randf()
			if chance > 0.5:
				damage(target, rat)
			else:
				target.get_node("ArmorAttackSound").play()
			
		elif target.armor < 10:
			
			damage(target, rat)
			
		else:
			target.get_node("ArmorAttackSound").play()
			
		
		if target.get("energy"):
			target.energy -= 3
			if target.energy <= 0:
				knock_player(target,dir)

func operate(delta: float) -> void:
	
	
	for rat in get_children():
		
		#if grid.has(Vector3i(rat.position)):
			#rat.add_target_position *= 1.1
		#else:
			#rat.add_target_position *= 0.9
		
		#grid.append(Vector3i(rat.position))
		move_rat(rat, delta)
		detect(rat)
		rat_ability(rat)
		check_death(rat)
		check_collider(rat)
	
	#thread.wait_to_finish()

func _ready() -> void:
	thread = Thread.new()

func _process(delta: float) -> void:
	runframes += 1
	
	var to_pathfind: Node3D = get_child(current_p)
	if  to_pathfind:
		#print_debug(current_p)
		pathfind(to_pathfind)
		current_p += 1
	else:
		current_p = 0
	
	#if runframes % 1600:
		#squeak(get_children().pick_random())
	
	#make the rats move away from each other
	if runframes % 2:
		thread.start(_process)
		
		grid.clear()
		operate(delta)
		thread.wait_to_finish()

func _exit_tree() -> void:
	thread.wait_to_finish()
