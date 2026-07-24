extends RigidBody3D

@onready var collray:RayCast3D = $CollisionRay
@onready var jumpray:RayCast3D = $JumpRaycast
@onready var main:Node = get_tree().root.get_child(0)
@onready var squeaksound:AudioStreamPlayer3D = $SqueakSound

#states
enum States { IDLE, WAIT, MOVE }
var state:States = States.IDLE

var dead = false
var playersee: bool = false
@export var lastability: float = 10.0
@export var abilitydelay: float = 0.0

@export var rattype: String = "Normal"
@export var health: float = 0.0
@export var armor: float = 0.0

var deathtime: float = 0.0
var lastjump: float = 5.0
var lastcheck: int = 0
var lastdamage: float = 0.0
#@onready var nav_agent:NavigationAgent3D = $NavigationAgent

var boxtemp = preload("res://Scenes/ammo_crate.tscn")

var isonfloor: bool = true

var killcolor:Color = Color(0.8,0,0)

var floornormal: Vector3 = Vector3.ZERO

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	get_node("rat_legged/AnimationPlayer").play("Run")

#calls when idle
func _on_idle():
	pass

#throwing direction calculation function
func get_3d_launch_angles(start_pos: Vector3, target_pos: Vector3, velocity: float) -> Array:
	var g = -ProjectSettings.get_setting("physics/3d/default_gravity")
	
	# Horizontal distance (X/Z distance)
	var diff = target_pos - start_pos
	var x = Vector2(diff.x, diff.z).length()
	
	# Vertical distance (Height difference)
	var y = diff.y
	
	var v2 = velocity * velocity
	var v4 = v2 * v2
	
	# Calculate the value under the square root (discriminant)
	var root_val = v4 - g * (g * (x * x) + 2 * y * v2)
	
	if root_val < 0:
		push_warning("Target is out of reach at this velocity.")
		return []
	
	var root = sqrt(root_val)
	
	# Two possible solutions (high arc and low arc)
	var angle_low = atan((v2 - root) / (g * x))
	var angle_high = atan((v2 + root) / (g * x))
	
	return [angle_low, angle_high]


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	lastcheck += 1
	lastjump += delta
	lastdamage += delta
	lastability += delta
	
	if dead == false:
		var playerpos = get_tree().root.get_child(0).find_child("Character").position + get_tree().root.get_child(0).find_child("Character").velocity
		
		if collray.is_colliding():
			linear_velocity.y += -9.8 * delta
		else:
			linear_velocity.y += -9.8 * 3 * delta
		
		
		if jumpray.get_collider() != null:
			if lastjump > 2.0:
				lastjump = 0.0
				linear_velocity.y += 10
		
		var flatspeed = linear_velocity
		flatspeed.y = 0
		if lastcheck > 5:
			var speedscale = (flatspeed.length_squared() / 6) / ($Sizer.scale.x * 2)
			get_node("rat_legged/AnimationPlayer").speed_scale = speedscale
		
		#state machine
		#match state:
			#States.IDLE:
				#_on_idle()
		
		#move the rat forward
		if lastcheck > 5:
			linear_velocity.x *= 0.9-delta
			linear_velocity.z *= 0.9-delta
			linear_velocity += -global_basis.z * 80 * delta
			if rattype == "Pursuit":
				if lastdamage > 5:
					if $PursuitSound.playing == false:
						$PursuitSound.play()
					linear_velocity += -global_basis.z * 100 * delta
					$PursuitSound.pitch_scale = 1 + linear_velocity.length_squared() * 0.01
				else:
					$PursuitSound.stop()
		
		#delete if fall
		if global_position.y < -100:
			main.rats -= 1
			if main.rats == 0:
				main.get_node("ClearedRats").play()
				main.feed.emit("CLEARED RATS", Color(0.5,1,0.5), 500)
			queue_free()
		
		#death logic
		if health <= 0.0 and dead == false:
			dead = true
			main.feed.emit("KILLED RAT", killcolor, 100)
			main.get_node("Killmarker").play()
			main.rats -= 1
			
			$rat_legged/AnimationPlayer.stop()
			physics_material_override.friction = 0.75
			mass = 0.01
			set_collision_mask_value(1, false)
			#set_collision_layer_value(3, false)
			gravity_scale = 3
			angular_velocity += Vector3(randf()+2,randf()-0.5,randf()+2)*15
			angular_damp = 0
			linear_velocity.y += 8
			
			var box = boxtemp.instantiate()
			main.add_child(box)
			box.position = position
			box.linear_velocity += Vector3(0,1,0)
			box.angular_velocity += Vector3(randf()-0.5,randf()-0.5,randf()-0.5) * 10
			
			if main.rats == 0:
				main.get_node("ClearedRats").play()
				main.feed.emit("CLEARED RATS", Color(0.5,1,0.5), 500)
				main.get_node("Character").health += 10
			
		
		#look at player
		var lookat = global_transform.looking_at(playerpos, Vector3.UP)
		global_transform = global_transform.interpolate_with(lookat, 6 * delta)
		#if rattype == "Pursuit":
			#global_transform = global_transform.interpolate_with(lookat, 6 * delta)
		rotation.x = 0
		rotation.z = 0
		
		#deal damage if player touches rat
		var colliders:Array[Node3D] = get_colliding_bodies()
		for collider in colliders:
			#if it hit a barricade
			if collider.name.begins_with("Plank"):
				if lastdamage > 1:
					lastdamage = 0
					if collider.has_node("../Plank1") and collider.has_node("../Plank2"):
						var plank1 = collider.get_node("../Plank1")
						var plank2 = collider.get_node("../Plank2")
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
			
			#if it hit the player
			if collider.name == "Character" and lastdamage > 1:
				if collider.health <= 0:
					queue_free()
				else:
					lastdamage = 0.0
					collider.health = move_toward(collider.health, 0, 15)
					var mult: float = collider.health / 100
					main.get_node("Buttons/Sideblack").modulate.a = 1
					squeaksound.play()
					$BiteSound.play(0.35)
					var dir = (collider.position - position).normalized()
					collider.velocity += dir * 20
					
					var choose = randi_range(1,2)
					if choose == 1:
						collider.say.emit("Hurt 1")
					elif choose == 2:
						collider.say.emit("Hurt 2")
					
					#knockback abilty
					if rattype == "Armored":
						collider.velocity += dir * 40
					
					main.get_node("Character").camvel += Vector3(mult * (randf() - randf()),mult * (randf() - randf()),0)
					main.get_node("Character").camshake += 3
					#main.get_node("Character/GunNode").recoilvel += randf() - randf()
					#main.get_node("Character/GunNode").recoilvelh += randf() - randf()
		
		if collray.is_colliding() and lastcheck > 5:
			var target_basis = Basis()
			target_basis.y = collray.get_collision_normal()
			target_basis.x = target_basis.y.cross(global_transform.basis.z).normalized()
			target_basis.z = target_basis.x.cross(target_basis.y).normalized()
			
			global_transform.basis = target_basis.scaled(scale)
		
		#IF RAT IS A TENNIS RAT, PARRY PROJECTILES
		if rattype == "Tennis":
			#abilty
			var parts = main.get_children(true)
			for part in parts:
				if part.name.begins_with("projectile") and part.freeze == false:
					var dist = part.position.distance_to(position)
					if dist < 8 and lastability > 5:
						lastability = 0
						get_node("rat_legged/AnimationPlayer").stop()
						get_node("rat_legged/AnimationPlayer").play("Parry")
						$ParrySound.play(0.1)
						part.linear_velocity = (playerpos - position).normalized() * 15
		
		#IF RAT IS A THROWER RAT, THROW THINGS
		if rattype == "Thrower":
			#scan for player
			$PlayerDetector.target_position = to_local(playerpos)
			if $PlayerDetector.get_collider() != null and $PlayerDetector.get_collider().name == "Character":
				playersee = true
			else:
				playersee = false
			
			#
			if lastability > 5:
				lastability = 0
				var dir = position.direction_to(playerpos)
				#dir.y = 0.0
				var angle = get_3d_launch_angles(position + dir.normalized() * 3, playerpos + Vector3(0,2,0), 40)
				if angle != []:
					var projectile = load("res://Scenes/projectile.tscn").instantiate()
					main.add_child(projectile, true)
					projectile.position = position + dir.normalized() * 3
					var axis = Vector3.UP.cross(dir).normalized()
					var launch_velocity = dir.rotated(axis, angle[0]) * 40
					projectile.linear_velocity = launch_velocity
		
		#IF RAT IS A SPRING RAT, LUNGE TOWARDS PLAYER
		if rattype == "Spring":
			
			#scan for player
			$PlayerDetector.target_position = to_local(playerpos)
			if $PlayerDetector.get_collider() != null and $PlayerDetector.get_collider().name == "Character":
				playersee = true
				if lastability > 5:
					abilitydelay += delta
				elif lastability > 0:
					abilitydelay = 0
			else:
				if abilitydelay > 0:
					abilitydelay = 0
				playersee = false
			
			if abilitydelay > 1 and lastability > 5 and playersee == true:
				var dir = position.direction_to(playerpos)
				#var dot = dir.dot(-global_basis.z)
				#if dot > 0.8:
				lastability = 0
				var angle = get_3d_launch_angles(position + dir.normalized() * 3, playerpos + Vector3(0,2,0), 150)
				if angle != []:
					var axis = Vector3.UP.cross(dir).normalized()
					var launch_velocity = dir.rotated(axis, angle[0]) * 150
					linear_velocity = launch_velocity
					$SpringSound.play(0.1)
		
		#reset lastcheck
		if lastcheck > 6:
			lastcheck = 0
	else:
		
		deathtime += delta
		if deathtime > 5:
			queue_free()
