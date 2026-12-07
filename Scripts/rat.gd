extends RigidBody3D

@onready var collray:RayCast3D = $CollisionRay
@onready var jumpray:RayCast3D = $JumpRaycast
@onready var main:Node = get_tree().root.get_child(0)
@onready var squeaksound:AudioStreamPlayer3D = $SqueakSound
@onready var character: CharacterBody3D = main.find_child("Character")
@onready var camera: Camera3D = character.find_child("Camera3D")
@onready var player_detector: RayCast3D = $PlayerDetector
@onready var rat_legged: Node3D = $rat_legged
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent

var expeff:Node3D = preload("res://Scenes/explosion.tscn").instantiate()


#states
enum States { IDLE, WAIT, MOVE, COVER, ATTACK }
var state:States = States.IDLE

#@export var cowardice : float = clampf(0,0,1)

#who to follow
@export var following:Node3D = null

var dead: bool = false
var playersee: bool = false
var seenbyplayer: bool = true
var coverpos: Vector3 = Vector3.ZERO

@export var lastability: float = 10.0
@export var abilitydelay: float = 0.0
@export var stun: float = 0.0

@export var rattype: String = "Normal"
@export var health: float = 0.0
@export var armor: float = 0.0

@export var bullet_scene: PackedScene

@export var add_head_rot: Vector3 = Vector3(0,0,0)

var min_active_dist: float = 10.0
var max_active_dist: float = 20.0

var deathtime: float = 0.0
var lastjump: float = 5.0
var lastcheck: int = 0
var lastdamage: float = 0.0

var covertime: float = 0.0
var chargetime: float = 100.0

var targeted: Node = null

var chardir:Vector3
var movetarget: Vector3
var playerpos:Vector3

var boxtemp:PackedScene = preload("res://Scenes/ammo_crate.tscn")

var isonfloor: bool = true

var killcolor:Color = Color(0.8,0,0)

var floornormal: Vector3 = Vector3.ZERO

func anim_finished(anim: StringName) -> void:
	get_node("rat_legged/AnimationPlayer").play("Run")
	if anim == "Parry":
		get_node("rat_legged/Armature/Skeleton3D/LowerArm_R/Racket").hide()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	get_node("rat_legged/AnimationPlayer").animation_finished.connect(anim_finished)
	get_node("rat_legged/AnimationPlayer").play("Run")
	#$RatWalk.play()

#calls when idle
func _on_idle() -> void:
	pass

@export var explode_damage: float
@export var maxdist: float
@export var fusetime: float
var have_exploded: bool = false

var positionseq: Array[Vector3] = [
	Vector3(0,0,0),
	Vector3(0,1,0),
	Vector3(0,-1,0),
	Vector3(1,0,0),
	Vector3(-1,0,0),
	Vector3(0,0,1),
	Vector3(0,0,-1),
	Vector3(0,0.5,0),
	Vector3(0,-0.5,0),
]

func get_parts_in_bounds(radius: float, pos: Vector3) -> Variant:
	var dss:PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	
	var sphere:SphereShape3D = SphereShape3D.new()
	sphere.radius = radius
	
	var params:PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	params.shape = sphere
	params.transform = Transform3D(Basis(), pos)
	
	var result:Array[Dictionary] = dss.intersect_shape(params, 1000)
	return result
	

var mesh: BoxMesh = BoxMesh.new()


func frag() -> Node3D:
	mesh.size = Vector3.ONE * 0.1
	if true:
		var raycast:RayCast3D = $Raycast
		var x:float = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		var y:float = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		var z:float = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		var dir:Vector3 = Vector3(0,0,maxdist).rotated(Vector3.LEFT, x).rotated(Vector3.UP, y).rotated(Vector3.BACK, z)
		raycast.enabled = true
		raycast.position = Vector3.ZERO
		raycast.target_position = dir
		raycast.force_raycast_update()
		if raycast.is_colliding():
			#if raycast.get_collider().has_node("AmmoCrateCollider"):
				#raycast.add_exception(raycast.get_collider())
			return raycast.get_collider()
		else:
			return null
	return null
#
func explode() -> void:
	if have_exploded == false:
		have_exploded = true
		main.add_child(expeff)
		expeff.position = position
		expeff.scale *= 2
		expeff.get_node("GPUParticles3D").restart()
		expeff.get_node("Smoke").restart()
		
		#$ExplodeSound.play(0.05)
		
		var _cam:Camera3D = character.get_node("Camera3D")
		var camdist: float = position.distance_to(get_viewport().get_camera_3d().global_position)
		
		#var parts = get_parts_in_bounds(maxdist, global_position)
		var parts2: Array
		
		for i in 2000:
			var part:Node3D = frag()
			if part != null:
				if parts2.has(part) == false:
					parts2.append(part)
		
		for part:Node3D in parts2:
			var dist:float = part.position.distance_to(position)
			var dir:Vector3 = part.position.direction_to(position)
			if part.name.begins_with("Rat"):
				if dist <= maxdist:
					var reduc: float = (maxdist - dist) / maxdist
					#var simple: float = float(roundf(explode_damage * reduc * 10)/10)
					part.health -= explode_damage * reduc
					var flingvel:Vector3 = Vector3(randf() - 0.5,randf() - 0.5,randf() - 0.5) * 20 * reduc
					part.angular_velocity = flingvel
					
			elif part.is_class("RigidBody2D"):
				if dist < maxdist:
					var reduc: float = (maxdist - dist) / maxdist
					var flingvel:Vector3 = Vector3(randf() - 0.5,randf() - 0.5,randf() - 0.5) * 20 * reduc
					part.angular_velocity = flingvel
				
			if part.name.begins_with("Plank"):
					if part.has_node("../Plank1") and part.has_node("../Plank2"):
						var plank1:Node3D = part.get_node("../Plank1")
						var plank2:Node3D = part.get_node("../Plank2")
						plank1.freeze = false
						plank2.freeze = false
						part.get_node("../Plank1/BreakSound").play()
						part.get_node("../Plank2/BreakSound").play()
						plank1.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
						plank2.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
						plank1.set_collision_mask_value(1, false)
						plank2.set_collision_mask_value(1, false)
						plank1.reparent(main)
						plank2.reparent(main)
			
			if part.has_node("Buildable"):
				part.health = 0
			
			if part.name == "Character":
					#deal damage to player
					if camdist <= maxdist:
						var reduc2: float = (maxdist - camdist) / maxdist
						character.health -= explode_damage * reduc2
						character.linear_velocity -= dir * reduc2 * 50
		
		
		if camdist <= maxdist * 5:
			var reduc: float = (maxdist * 5- camdist) / (maxdist * 5)
			var x:float = randf()-randf()
			var y:float = randf()-randf()
			var z:float = randf()-randf()
			character.camvel += Vector3(x,y,z) * reduc
			character.camshake += 8 * reduc
		health = 0
		queue_free()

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

func look_for_target() -> void:
	var target_candidates = main.active_entities
	
	var closest = null
	
	for targ_can in target_candidates:
		if targ_can.name == "Character" or targ_can.name.begins_with("Human"):
			if closest == null:
				closest = targ_can
			elif targ_can.position.distance_to(position) < closest.position.distance_to(position):
				closest = targ_can
	
	targeted = closest

func change_anim_speed() -> void:
	var flatspeed:Vector3 = linear_velocity
	flatspeed.y = 0
	if lastcheck > 5 and get_node("rat_legged/AnimationPlayer").current_animation == "Run":
		var speedscale:float = (flatspeed.length_squared() / 8) / ($Sizer.scale.x * 2)
		get_node("rat_legged/AnimationPlayer").speed_scale = speedscale
		#$RatWalk.pitch_scale = clampf(linear_velocity.length_squared() * 0.03 ** 0.9 / $Sizer.scale.x, 0, 5)

func move_rat(delta: float) -> void:
	#only walk if touching ground
	var threat_bonus:float = 1 + main.threat_meter/200
	if collray.is_colliding() == true:
		linear_velocity.x *= 0.9-delta/(threat_bonus**2)
		linear_velocity.z *= 0.9-delta/(threat_bonus**2)
	
		if get_node("rat_legged/AnimationPlayer").current_animation == "Run":
			if stun > 0:
				linear_velocity += -global_basis.z * 60 * delta
			else:
				linear_velocity += -global_basis.z * 100 * delta * threat_bonus
		
		if rattype == "Pursuit":
			if lastdamage > 5:
				linear_velocity += -global_basis.z * 20 * delta
		
		elif rattype == "Armored":
			linear_velocity += global_basis.z * 20 * delta

func find_cover() -> void:
	chargetime = 0.0
	if coverpos == Vector3.ZERO:
		var raycast:RayCast3D = $Raycast
		raycast.position = to_local(playerpos)
		#var x:float = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		var y:float = deg_to_rad(36 * ((randf()) - 0.5)) * 2
		#var z:float = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		var randpos:Vector3 = position + (playerpos-position*randf()).rotated(Vector3.UP, y)
		var dir:Vector3 = randpos-playerpos
		raycast.target_position = dir
		raycast.force_raycast_update()
		if raycast.get_collider() == self:
			$NavigationAgent.target_position = randpos
			coverpos = randpos
			movetarget = $NavigationAgent.get_next_path_position()
	else:
		#$NavigationAgent.target_position = coverpos
		var raycast:RayCast3D = $Raycast
		raycast.position = to_local(playerpos)

		var y:float = deg_to_rad(60 * ((randf()) - 0.5)) * 2

		var randpos:Vector3 = position + (playerpos-position*randf()).rotated(Vector3.UP, y)
		var dir:Vector3 = randpos-playerpos
		raycast.target_position = dir
		raycast.force_raycast_update()
		if raycast.get_collider() == self:
			if randpos.distance_to(playerpos) < coverpos.distance_to(playerpos):
				$NavigationAgent.target_position = randpos
				coverpos = randpos
				movetarget = $NavigationAgent.get_next_path_position()
	
	

func check_death() -> void:
	if health <= 0.0 and dead == false:
		dead = true
		$RatWalk.stop()
		$BloodSound.play(0.4)
		main.feed.emit("KILLED RAT", killcolor, 100)
		main.get_node("Killmarker").play()
		main.rats -= 1
		
		$rat_legged/AnimationPlayer.stop()
		$rat_legged/Armature/Head/Eyes.hide()
		$rat_legged/Armature/Head/DeadEyes.show()
		physics_material_override.friction = 0.75
		mass = 0.01
		$rat_legged.hide()
		$BloodExplode.restart()
		set_collision_mask_value(1, false)
		set_collision_layer_value(3, false)
		gravity_scale = 3
		angular_velocity += Vector3(randf()+2,randf()-0.5,randf()+2)*15
		angular_damp = 0
		linear_velocity.y += 8
		
		#if rat is a bomber rat
		if rattype == "Bomber":
			$FuseSound.stop()
			$"rat_legged/Armature/BombRig/Light".light_energy = 0
			$"rat_legged/Armature/BombRig".material_overlay.emission_energy_multiplier = 0
		
		var box:Node = boxtemp.instantiate()
		main.add_child(box)
		box.position = position
		box.linear_velocity += Vector3(0,1,0)
		box.angular_velocity += Vector3(randf()-0.5,randf()-0.5,randf()-0.5) * 10
		
		if main.rats == 0:
			main.get_node("ClearedRats").play()
			main.feed.emit("CLEARED RATS", Color(0.5,1,0.5), 500)
			main.get_node("Character").health += 10

func get_colliders() -> void:
	var colliders:Array[Node3D] = get_colliding_bodies()
	for collider in colliders:
		
		if collider.name.begins_with("Plank"):
			if lastdamage > 1 and stun == 0:
				lastdamage = 0
				if collider.has_node("../Plank1") and collider.has_node("../Plank2"):
					var plank1:Node = collider.get_node("../Plank1")
					var plank2:Node = collider.get_node("../Plank2")
					plank1.freeze = false
					plank2.freeze = false
					collider.get_node("../Plank1/BreakSound").play()
					collider.get_node("../Plank2/BreakSound").play()
					plank1.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
					plank2.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
					plank1.set_collision_mask_value(1, false)
					plank2.set_collision_mask_value(1, false)
					plank1.reparent(main)
					plank2.reparent(main)
		
		#if it hit a door
		elif collider.name.begins_with("Door") and lastdamage > 1:
			lastdamage = 0
			collider.damage.emit(10)
			collider.apply_impulse(position, position.direction_to(collider.position)*20)
			#linear_velocity += position.direction_to(collider.position)*30
		
		#if it hit the player
		if lastdamage > 1:
			if collider.name == "Character":
				if collider.health <= 0:
					queue_free()
				else:
					
					
					lastdamage = 0.0
					
					linear_velocity.x = 0
					linear_velocity.z = 0
					
					collider.health = move_toward(collider.health, 0, 15)
					main.get_node("Buttons/Sideblack").modulate.a = 1
					squeaksound.play()
					$BiteSound.play(0.35)
					var dir:Vector3 = (collider.position - position).normalized()
					dir.y = 0
					collider.velocity += dir * 40
					
					
					if rattype == "Spring" and collray.get_collider() == null:
						collider.knocked = true
						collider.linear_velocity += dir * 20 * $Sizer.scale.x
						collider.camshake = 0.5
						collider.camvel += Vector3(1,0,0)
					
					#if player is hurt while aiming, is worse
					#if seenbyplayer == false
					if Input.is_action_pressed("aim"):
						
						#collider.health = 0
						collider.knocked = true
						collider.linear_velocity += dir * 20 * $Sizer.scale.x
						collider.camshake = 0.5
						collider.camvel += Vector3(1,0,0)
					
					var choose:int = randi_range(1,2)
					if choose == 1:
						collider.say.emit("Hurt 1")
					elif choose == 2:
						collider.say.emit("Hurt 2")
					
					#knockback abilty
					if rattype == "Armored":
						collider.velocity += dir * 40
					
					main.get_node("Character").camvel += Vector3((randf() - randf()),(randf() - randf()),0)
					main.get_node("Character").camshake += 5
					#main.get_node("Character/GunNode").recoilvel += randf() - randf()
					#main.get_node("Character/GunNode").recoilvelh += randf() - randf()
			
			elif collider.name.begins_with("Human"):
				lastdamage = 0.0
					
				linear_velocity.x = 0
				linear_velocity.z = 0
				
				collider.health = move_toward(collider.health, 0, 15)
				
				squeaksound.play()
				$BiteSound.play(0.35)
				var dir:Vector3 = (collider.position - position).normalized()
				dir.y = 0
				collider.linear_velocity += dir * 40
		
		
		if lastcheck > 5 and collray.is_colliding():
			var target_basis:Basis = Basis()
			target_basis.y = collray.get_collision_normal()
			target_basis.x = target_basis.y.cross(global_transform.basis.z).normalized()
			target_basis.z = target_basis.x.cross(target_basis.y).normalized()
			
			global_transform.basis = target_basis.scaled(scale)

func pathfind() -> Vector3:
	#covertime = 0.0
	#coverpos = Vector3.ZERO
	##var playerpos:Vector3 = character.position + character.velocity / 16
	#navigation_agent.target_position = playerpos
	#var target: Vector3 = navigation_agent.get_next_path_position()
	#return target
	return playerpos

func change_anim(animation: StringName) -> void:
	if $rat_legged/AnimationPlayer.current_animation != animation:
		$rat_legged/AnimationPlayer.play(animation)

func _process(delta: float) -> void:
	if dead == false:
		#delete if fall
		if global_position.y < -100:
			main.rats -= 1
			if main.rats == 0:
				main.get_node("ClearedRats").play()
				main.feed.emit("CLEARED RATS", Color(0.5,1,0.5), 500)
			queue_free()
		
		#death logic
		check_death()
			
		
		#deal damage if player touches rat
		get_colliders()
		
		if lastcheck > 5:
			match rattype:
				
				#IF RAT IS A SOLDIER RAT, SHOOT MACHINE GUN
				"Soldier":
					if playersee == true:
						abilitydelay = move_toward(abilitydelay, 2, delta)
						change_anim("Sit")
					else:
						abilitydelay = move_toward(abilitydelay, 0, delta)
						change_anim("Run")
					
					if abilitydelay > 1:
						chardir = global_position.direction_to(playerpos)
					
						if lastability > 0.1 and chardir.dot(-global_basis.z) > 0.7:
							lastability = 0.0
							
							$ShootSound.play()
							
							#var spread: float = atan(2)
							#
							#var rand_roll: float = randf()*TAU
							#var rand_pitch: float = randf() 
							#
							#var spreaded: Basis = $GunAnimate/Gun.global_basis.orthonormalized().rotated(Vector3.UP, deg_to_rad(rand_roll)).rotated(Vector3.FORWARD, deg_to_rad(rand_pitch))
							
							var bullet:Node3D = bullet_scene.instantiate()
							main.add_child(bullet)
							bullet.global_position = global_position
							bullet.origin = global_position
							bullet.velocity = -global_basis.z * 250
							bullet.damage = 6
							bullet.damage_end = 3
							bullet.show()
							bullet.set_process(true)
							bullet.set_physics_process(true)
							bullet.get_node("Raycast").add_exception(self)
							bullet.get_node("Raycast").set_collision_mask_value(1, true)
							#bullet.global_basis = spreaded
							bullet.scale *= 2
			
				#IF RAT IS A TENNIS RAT, PARRY PROJECTILES
				"Tennis":
					#abilty
					var parts:Array[Node] = main.get_children(true)
					for part:Node in parts:
						if part.name.begins_with("projectile") and part.freeze == false:
							var dist:float = part.position.distance_to(position)
							if dist < 7 and lastability > 5 and part.linear_velocity.length_squared() < 40:
								lastability = 0
								get_node("rat_legged/AnimationPlayer").stop()
								get_node("rat_legged/AnimationPlayer").speed_scale = 1
								get_node("rat_legged/AnimationPlayer").play("Parry")
								get_node("rat_legged/Armature/Skeleton3D/LowerArm_R/Racket").show()
								$ParrySound.play(0.1)
								part.linear_velocity = (playerpos - position).normalized() * 20
				
				#IF RAT IS A THROWER RAT, THROW THINGS
				"Thrower":
					#scan for player
					$PlayerDetector.target_position = to_local(playerpos)
					
					#
					if lastability > 10:
						lastability = 0
						var dir:Vector3 = position.direction_to(camera.global_position)
						#dir.y = 0.0
						var angle:float = get_3d_launch_angles(true, position + dir.normalized() * 3, camera.global_position, 40, 1.0)
						if angle != null:
							var projectile:RigidBody3D = load("res://Scenes/projectile.tscn").instantiate()
							main.add_child(projectile, true)
							projectile.position = position + dir.normalized() * 3
							
							var yangle:float = Vector3(0,0,-1).signed_angle_to(dir, Vector3.UP)
							
							var launch_velocity:Vector3 = Vector3(0,0,-40).rotated(Vector3.RIGHT, angle).rotated(Vector3.UP, yangle)
							
							projectile.linear_velocity = launch_velocity
							$ThrowPreview.target_position = to_local(launch_velocity)
				
				#IF RAT IS A SPRING RAT, LUNGE TOWARDS PLAYER
				"Spring":
					
					#scan for player
					if playersee == true:
						if lastability > 5:
							abilitydelay += delta
						elif lastability > 0:
							abilitydelay = 0
					else:
						if abilitydelay > 0:
							abilitydelay = 0
					
					if abilitydelay > 0.5 and lastability > 5 and playersee == true:
						var dir:Vector3 = position.direction_to(camera.global_position)
						#var dot = dir.dot(-global_basis.z)
						#if dot > 0.8:
						lastability = 0
						var angle:float = get_3d_launch_angles(true, position + dir.normalized() * 3, playerpos + Vector3(0,1.2,0), 100, 3.0)
						if angle != null:
							#var axis = Vector3.UP.cross(dir).normalized()
							#var launch_velocity = dir.rotated(axis, angle) * 150
							#linear_velocity = launch_velocity
							#var axis = Vector3.UP.cross(dir).normalized()
							var yangle:float = Vector3(0,0,-1).signed_angle_to(dir, Vector3.UP)
							
							var launch_velocity:Vector3 = Vector3(0,0,-100).rotated(Vector3.RIGHT, angle).rotated(Vector3.UP, yangle)
							linear_velocity = launch_velocity
							$SpringSound.play(0.1)
				
				"Bomber":
					$PlayerDetector.target_position = to_local(playerpos)
					if playersee == true and position.distance_squared_to(camera.global_position) < 15 or abilitydelay > 0:
						if abilitydelay == 0:
							$FuseSound.play(0.5)
							#create_tween().tween_property($"rat_legged/Armature/Head/Flat Cap", "material_overlay/emission_energy_multiplier", 1,5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
						abilitydelay += delta
						$"rat_legged/Armature/BombRig/Light".light_energy += delta
						$"rat_legged/Armature/BombRig".material_overlay.emission_energy_multiplier += delta * ((abilitydelay/3)**5)
					
					#EXPLODE AFTER 5 SECONDS
					if abilitydelay > 5:
						explode()
			

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	lastcheck += 1
	if stun == 0:
		lastjump += delta
		lastdamage += delta
		lastability += delta
		change_anim("Run")
	
	#var threat_bonus:float = 1 + main.threat_meter/200
	
	#reset stun meter
	elif stun > 0:
		change_anim("Sit")
		stun = move_toward(stun, 0, delta)
	
	if dead == false:
		if lastcheck > 5:
			add_head_rot *= 1-delta*3
			if targeted:
				playerpos = targeted.position
			else:
				playerpos = character.position
			#var movetarget: Vector3 = playerpos
			
			player_detector.target_position = to_local(character.position)*50
			if player_detector.get_collider() != null and player_detector.get_collider().name == "Character":
				playersee = true
				#if position.distance_squared_to(character.position) < 10:
					#movetarget = pathfind()
				#else:
				if chargetime > 1:
					#print_debug("i got spotted, find cover")
					find_cover()
					covertime += delta
			else:
				playersee = false
				#movetarget = pathfind()
			
			#print_debug(str(chargetime) + " chartime, and " + str(covertime))
			if lastcheck > 6:
				look_for_target()
				
				if position.distance_to(character.position) > 20:
					if chargetime > 5:
						print_debug("sneaki sneaki")
						find_cover()
						covertime += delta*6
					elif covertime > 6:
						print_debug("im done waiting, full charge")
						movetarget = pathfind()
						chargetime += delta*6
					else:
						print_debug("hes far, move closer")
						movetarget = pathfind()
						chargetime += delta*6
				else:
					#this one is good
					print_debug("full charge")
					movetarget = pathfind()
					chargetime += delta*6
			
			
			if collray.is_colliding():
				linear_velocity.y += -9.8 * delta
			else:
				linear_velocity.y += -9.8 * 3 * delta
			
			
			if jumpray.get_collider() != null:
				if lastjump > 2.0:
					lastjump = 0.0
					linear_velocity.y += 10
			
			change_anim_speed()
			
			#state machine
			#match state:
				#States.IDLE:
					#_on_idle()
			
			#move the rat forward
			if lastcheck > 6:
				move_rat(delta*2)
			
			#look at player
			
			
			#rotate head
			#if playersee == true:
				#var headdir:Vector3 = playerpos-position
				#if -global_basis.z.dot(headdir)>0.25:
					#$rat_legged/Armature/Head.look_at(character.position)
					#$rat_legged/Armature/Head.rotate(Vector3.UP, deg_to_rad(90))
					#$rat_legged/Armature/Head.rotate(Vector3.BACK, deg_to_rad(-3))
					#$rat_legged/Armature/Head.rotation += add_head_rot
			#elif $rat_legged/Armature/Head.rotation_degrees != Vector3(0,-90,-3):
				#$rat_legged/Armature/Head.rotation_degrees = Vector3(0,-90,-3)

			#reset lastcheck
			if lastcheck > 6:
				lastcheck = 0
	else:
		
		deathtime += delta
		if deathtime > 5:
			queue_free()
		


func _on_visible_notifier_screen_entered() -> void:
	seenbyplayer = true


func _on_visible_notifier_screen_exited() -> void:
	seenbyplayer = false
