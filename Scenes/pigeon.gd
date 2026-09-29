extends RigidBody3D

@onready var main = get_tree().root.get_child(0)
@onready var player: CharacterBody3D = main.get_node("Character")

@export var health: float = 10.0
var killcolor:Color = Color(0.8,0,0)

enum States { IDLE, FLYING, DEAD }
var state: States = States.IDLE

var idletime: float = 0.0
var flytime: float = 0.0
var flyspeed: float = 0.0

var lastturnhead: float = 0.0

var velocity: Vector3 = Vector3.ZERO

var targetpos: Vector3

func _physics_process(delta: float) -> void:
	
	lastturnhead += delta
	
	if health > 0:
		var kinmatic: KinematicCollision3D = move_and_collide(-global_basis.z * delta * 8 * flyspeed)
		#if kinmatic != null:
			
		
		match state:
			
			States.IDLE:
				idletime += delta
				
				if flyspeed != 0:
					flyspeed = move_toward(flyspeed, 0, delta)
				
				
				$GroundRaycast.target_position.y = -0.3
				if $GroundRaycast.is_colliding() == false:
					position.y -= delta * 3 - (flyspeed * delta * 3)
				else:
					if $pigeon/AnimationPlayer.is_playing() == true:
						$pigeon/Wing_L.hide()
						$pigeon/Wing_R.hide()
						$pigeon/AnimationPlayer.stop()
					
					if lastturnhead > 0:
						lastturnhead = -randf()-1
						#$pigeon/Armature/Skeleton3D/LookAt.target_node = "../../../LTNode"
						create_tween().tween_property($pigeon/LTNode, "position", Vector3(randf()-0.5,0,randf()-0.5), 0.3)
				
				if idletime > 15:
					state = States.FLYING
					idletime = 0.0
					$PigeonSound.play()
				
				if player.global_position.distance_squared_to(position) < 20:
					#rotate(Vector3.UP,position.signed_angle_to(player.position,Vector3.DOWN))
					#var newbasis = Basis.looking_at(player.position,Vector3.UP)
					#basis.slerp(newbasis, 5*delta)
					targetpos = Vector3.ZERO
					state = States.FLYING
					idletime = 0.0
					$PigeonSound.play()
			
			States.FLYING:
				
				flytime += delta
				
				$pigeon/LTNode.position = Vector3(0,1.1,2.4)
				if $pigeon/AnimationPlayer.is_playing() == false:
					$pigeon/Wing_L.show()
					$pigeon/Wing_R.show()
					$pigeon/AnimationPlayer.play("Fly")
				
				#if flying for too long, start looking for ground
				if flytime > 5:
					$TargetRaycast.position = Vector3(randf()-0.5,0,randf()-0.5)*50
					if $TargetRaycast.is_colliding() and targetpos == Vector3.ZERO:
						targetpos = $TargetRaycast.get_collision_point()
					if flytime > 10:
						state = States.IDLE
						flytime = 0.0
				
				if flyspeed < 1:
					flyspeed += delta
				
				#stop flying if above target position
				
				#change direction if detect something at front
				if $FrontRaycast.is_colliding():
					targetpos = -global_basis.z.reflect($FrontRaycast.get_collision_normal()) * 10
				
				
				$GroundRaycast.target_position.y = -5
				if $GroundRaycast.is_colliding():
					position.y += delta * flyspeed
				
				if player.global_position.distance_squared_to(position) < 20:
					var newbasis = global_basis.looking_at(position-player.position,Vector3.UP)
					global_basis = global_basis.slerp(newbasis, 5*delta)
					flytime -= delta/2
				elif targetpos != Vector3.ZERO:
					var newbasis = global_basis.looking_at(targetpos-position,Vector3.UP)
					global_basis = global_basis.slerp(newbasis, 10*delta)
					var dir = position.direction_to(targetpos)
					dir.y = 0
					if dir.length_squared()<2:
						state = States.IDLE
						flytime = 0.0
	
	else:
		if state != States.DEAD:
			state = States.DEAD
			set_collision_layer_value(3, false)
			main.feed.emit("KILLED PIGEON", killcolor)
			freeze = false
