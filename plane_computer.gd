extends RigidBody3D

var throttle: float = 1.0
const thrust: float = 26
var rotinc: Vector3 = Vector3(0,0,0)

var lastlook = Vector3.ZERO
var lastfire: float = 0.0
var deadtime: float = 0.0

var killcolor:Color = Color(0.8,0,0)

enum States {FLIGHT, ATTACK, PULLUP, DEAD}
var state: States = States.ATTACK

@export var bullet_scene: PackedScene
@export var health: float = 1.0

@onready var main = get_tree().root.get_node("Main")
@onready var character = get_tree().root.get_node("Main/Character")

func _physics_process(delta: float) -> void:
	lastfire += delta
	
	var charpos: Vector3 = character.position + character.velocity
	
	if health > 0:
		linear_velocity = -global_basis.z * thrust
		basis = basis.orthonormalized()
		
		rotate_object_local(Vector3.RIGHT, rotinc.x * delta)
		rotate_object_local(Vector3.UP, rotinc.y * delta)
		rotate_object_local(Vector3.BACK, rotinc.z * delta)
	$Sign.global_position = global_position - global_basis.z * 25
	
	
	
	match state:
		States.ATTACK:
			
			#make sure the character is in the plane's sight
			var chardir:Vector3 = global_position.direction_to(charpos)
			if chardir.dot(-global_basis.z) > 0.3:
				
				if lastfire > 0.07:
					lastfire = 0.0
					$ShootSound.play()
					
					var spread_amount = deg_to_rad(15)
					var random_roll = randf() * TAU
					var random_pitch = randf() * spread_amount
					
					var spread_rot = Basis().rotated(Vector3.UP, random_roll) * Basis().rotated(Vector3.RIGHT, random_pitch)
					
					var spreaded = global_basis * spread_rot
					
					var bullet = bullet_scene.instantiate()
					main.add_child(bullet)
					bullet.global_position = global_position
					bullet.origin = global_position
					bullet.velocity = -global_basis.z * 250
					bullet.damage = 40
					bullet.damage_end = 20
					bullet.show()
					bullet.set_process(true)
					bullet.set_physics_process(true)
					bullet.get_node("Raycast").add_exception(self)
					bullet.get_node("Raycast").set_collision_mask_value(1, true)
					bullet.global_basis = spreaded
					bullet.scale *= 2
			
			#if high enough, proceed with attack
			if position.y > 16:
				var randpos = Vector3(0.5-randf(),1.0-randf(),0.5-randf())
				var lookat = global_transform.looking_at(charpos + randpos, Vector3.UP)
				lastlook = lookat
				global_transform = global_transform.interpolate_with(lookat, 0.3)
				
				
				pass
			else:
				state = States.PULLUP

		States.PULLUP:
			if position.y < 50:
				#var front:Vector3 = global_basis.z * 10
				#front.y = 10
				#var lookat:Transform3D = global_transform.looking_at((position + front + Vector3(0,16,0)), Vector3.UP)
				#global_transform = global_transform.interpolate_with(lookat, 2 * delta)
				
				#if basis.x < Vector3(0.2,0,0):
					#rotate_object_local(Vector3(1, 0, 0), 0.075)
				
				if rotation_degrees.x < 18 and rotinc.x < 0.8:
					rotinc.x += 5 * delta
					#constant_torque = Vector3(0.2,0,0)
				else:
					rotinc.x = move_toward(rotinc.x, 0, 5 * delta)
				
				pass
			else:
				state = States.ATTACK
		
		States.DEAD:
			deadtime += delta
			$Smoke.emitting = true
			$EngineSound.pitch_scale *= 1-delta
			gravity_scale = 1.0
			rotate_object_local(Vector3.FORWARD, delta)
			if deadtime > 5:
				queue_free()
	
	if health <= 0 and state != States.DEAD:
		main.feed.emit("SHOTDOWN PLANE", killcolor)
		state = States.DEAD
	
	#global_position += -global_basis.z * delta * thrust
