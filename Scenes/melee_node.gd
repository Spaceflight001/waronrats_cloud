extends Node3D

@export var actual_name: String
@export var melee_damage: float
@export var hiteffect: PackedScene

@onready var main: Node = get_tree().root.get_child(0)
@onready var effpool = main.effpool

var lastuse: float = 3.0
var camrotation := Vector3()

var release: = false
var finished: = true

var recoilpos = Vector2(0,0)
var recoilvel = Vector2(0,0)
var meleeoff:Vector3 = Vector3(0,0,0)
@export var sprintoff:float = 0.0
@export var sprintvel:float = 0.0
var sway:float = 0.0
var walksway:float = 0.0
var swayosc: Vector2 = Vector2(0,1)

func anim_finished(anim):
	if release == true:
		if anim == "Swing" and finished == false:
		
			$sledgehammer.get_node("AnimationPlayer").play("SwingRelease")
			await create_tween().tween_interval(0.04).finished
			$SwingSound.play()
			await create_tween().tween_interval(0.15).finished
			
			if get_parent().name == "Character" and get_parent().health > 0:
				raycast()
	if anim == "SwingRelease":
		finished = true

func raycast():
	get_parent().camvel += Vector3(0.2,0.3,0)
	
	#var parts = main.get_children(true)
	#for part in parts:
		
		#parry projectiles
		#if part.name.begins_with("projectile"):
			#var dist = part.position.distance_to(global_position)
			#if dist < 20:
				#$ParrySound.play(0.1)
				#part.linear_velocity += (-get_node("../Camera3D").global_basis.z).normalized() * 65
	#
	#melee rats
	
	
	var dmg = melee_damage
	
	var hit
	if effpool.is_empty():
		hit = hiteffect.instantiate()
		main.add_child(hit)
	else:
		hit = effpool[0]
		effpool.remove_at(0)
	hit.set_process(true)
	
	var ray = get_node("MeleeRaycast")
	var collid = ray.get_collider()
	if collid != null:
		#if melee rat
		if collid.name.begins_with("Rat"):
			collid.health -= dmg
			collid.stun += 5.0
			get_node("..").camshake += 2
			main.feed.emit(str(dmg), Color(1,0.5,0.5))
			var dir = (collid.position - get_node("../Camera3D").global_position).normalized() * 8
			collid.linear_velocity += dir
			collid.lastability = 0.0
			
			if collid.rattype == "Armored":
				if collid.armor > 0:
					collid.get_node("ArmorBreakSound").play()
				else:
					collid.get_node("rat_legged/Armature/Head/HeadArmor").visible = false
					collid.get_node("rat_legged/Armature/Head/Helmet").visible = false
					collid.get_node("rat_legged/Armature/Skeleton3D/Torso/Armor").visible = false
				collid.armor = move_toward(collid.armor, 0, 0.5)
		
		#if melee plank barricade
		elif collid.name.begins_with("Plank"):
			if collid.has_node("../Plank1") and collid.has_node("../Plank2"):
				var plank1 = collid.get_node("../Plank1")
				var plank2 = collid.get_node("../Plank2")
				plank1.freeze = false
				plank2.freeze = false
				collid.get_node("../Plank1/BreakSound").play()
				collid.get_node("../Plank2/BreakSound").play()
				plank1.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
				plank2.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
				plank1.set_collision_mask_value(1, false)
				plank2.set_collision_mask_value(1, false)
				plank1.reparent(main)
				plank2.reparent(main)
		
		#if melee buildable
		elif collid.has_node("Buildable"):
			collid.health -= melee_damage
		else:
			var look = ray.get_collision_point() + ray.get_collision_normal()
			hit.position = ray.get_collision_point()
			hit.look_at(look)
			hit.get_node("Smoke").restart()
			AudioPlayer.play_sound(position)

func _input(event: InputEvent) -> void:
	if get_parent().name == "Character":
		if event.is_action_pressed("fire"):
			if lastuse > 1.5 and finished == true:
				release = false
				finished = false
				#$sledgehammer/AnimationPlayer.speed_scale = 1.5
				
				#connect finished state
				if $sledgehammer/AnimationPlayer.is_connected("animation_finished", anim_finished) == false:
					$sledgehammer/AnimationPlayer.animation_finished.connect(anim_finished)
				
				if $sledgehammer.get_node("AnimationPlayer").current_animation == "":
					lastuse = 0.0
					$sledgehammer.get_node("AnimationPlayer").play("Swing")
		
		elif event.is_action_released("fire") and finished == false:
			release = true
			if $sledgehammer.get_node("AnimationPlayer").current_animation == "":
				
				$sledgehammer.get_node("AnimationPlayer").play("SwingRelease")
				await create_tween().tween_interval(0.04).finished
				$SwingSound.play()
				await create_tween().tween_interval(0.15).finished
				
				if get_parent().name == "Character" and get_parent().health > 0:
					raycast()

func _process(delta: float) -> void:
	lastuse += delta
	
	if get_parent().name == "Character":
		var parent:Node = get_parent()
		var cam = get_parent().get_node("Camera3D")
		
		#main logic
		var camdiff = Vector3()
		
		if camrotation != Vector3.ZERO:
			camdiff = cam.rotation - camrotation
		camrotation = cam.rotation
		
		recoilvel.y -= camdiff.x * 1.5
		recoilvel.x -= camdiff.y * 1.5
		
		if meleeoff.y > 0:
			meleeoff.x = (-meleeoff.y ** 2)
		else:
			meleeoff.x = (-meleeoff.y ** 2)
		
		#apply rotations
		rotation = camrotation + Vector3(meleeoff.x, meleeoff.y * sway,0) + Vector3(deg_to_rad(recoilpos.y)- 0.2 * sprintoff, deg_to_rad(recoilpos.x)- 0.3 * sprintoff, 0)
		recoilpos += recoilvel
		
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
					walksway = move_toward(walksway, 0.2, delta * 2)
				else:
					sway = move_toward(sway, 0.1, delta * 0.5)
					walksway = move_toward(walksway, 0.2, delta * 0.5)
		else:
			walksway = move_toward(walksway, 0, delta / 4)
			if Input.is_action_pressed("aim"):
				sway = move_toward(sway, 0.0, delta)
			else:
				sway = move_toward(sway, 0.0, delta / 1.25)
		
		var horvel = Vector3(parent.velocity.x,0,parent.velocity.z) / 3.3
		swayosc = swayosc.rotated(deg_to_rad(delta* 2 + 360.0 * delta * horvel.length()))
		meleeoff.y = swayosc.x * walksway * 0.6
		
		var recoilinc = -recoilpos * 0.02
		recoilvel += recoilinc
		recoilvel *= 1-delta*5
		
		var sprintinc = -sprintoff * 0.03
		sprintvel += sprintinc
		sprintvel *= 1-delta*3
		sprintoff *= 1-delta*4
		if sprintvel < 0:
			sprintvel *= 1-delta*3
