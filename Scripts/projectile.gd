extends RigidBody3D

@onready var main: Node = get_tree().root.get_child(0)
var expeff:Node3D = preload("res://Scenes/explosion.tscn").instantiate()

var lifetime: float = 0.0
var destroy: bool = false

var hitcolor:Color = Color(1,0.5,0.5)
var killcolor:Color = Color(0.8,0,0)

@export var fuse_type: String
@export var explode_damage: float
@export var maxdist: float
@export var fusetime: float
@export var deletetime: float = 10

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

func get_parts_in_bounds(detect_position: Vector3, radius: float) -> Array[Dictionary]:
	var dirss:PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	
	var shape = SphereShape3D.new()
	shape.radius = radius
	
	var quer = PhysicsShapeQueryParameters3D.new()
	quer.collide_with_areas = true
	quer.shape = shape
	quer.transform = Transform3D(Basis(), detect_position)
	
	var hits = dirss.intersect_shape(quer, 1000)
	return hits
	

#
#func frag():
	#mesh.size = Vector3.ONE * 0.1
	#if true:
		#var raycast = $Raycast
		#var x = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		#var y = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		#var z = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		#var dir = Vector3(0,0,maxdist).rotated(Vector3.LEFT, x).rotated(Vector3.UP, y).rotated(Vector3.BACK, z)
		#raycast.target_position = dir
		#raycast.force_raycast_update()
		#if raycast.is_colliding():
			#var mark = MeshInstance3D.new()
			#mark.global_position = raycast.get_collision_point()
			#mark.mesh = mesh
			#mark.reparent(main)
			#
			#if raycast.get_collider().has_node("AmmoCrateCollider"):
				#raycast.add_exception(raycast.get_collider())
			#return raycast.get_collider()
		#else:
			#return null
	#return null
#
func explode():
	if destroy == false:
		main.add_child(expeff)
		expeff.position = position
		expeff.scale *= 2
		expeff.get_node("GPUParticles3D").restart()
		expeff.get_node("Smoke").restart()
		destroy = true
		
		#$ExplodeSound.play(0.05)
		
		var character = main.get_node("Character")
		var cam = character.get_node("Camera3D")
		var camdist = position.distance_to(get_viewport().get_camera_3d().global_position)
		
		#var parts = get_parts_in_bounds(maxdist, global_position)
		var parts: Array
		
		var hits = get_parts_in_bounds(global_position, maxdist)
		for hit in hits:
			parts.append(hit.collider)
		#print_debug(parts)
		
		for part in parts:
			var dist = part.global_position.distance_to(position)
			var dir = part.global_position.direction_to(position)
			if part.name == "RatCollider":
				if dist <= maxdist:
					var reduc: float = (maxdist - dist) / maxdist
					var simple: float = float(roundf(explode_damage * reduc * 10)/10)
					part.get_parent().health -= explode_damage * reduc
					main.feed.emit(str(simple), hitcolor)
					#var flingvel = Vector3(randf() - 0.5,randf() - 0.5,randf() - 0.5) * 20 * reduc
					#part.angular_velocity = flingvel
					
			elif part.is_class("RigidBody2D"):
				if dist < maxdist:
					var reduc: float = (maxdist - dist) / maxdist
					var flingvel = Vector3(randf() - 0.5,randf() - 0.5,randf() - 0.5) * 20 * reduc
					part.angular_velocity = flingvel
				
			if part.name.begins_with("Plank"):
					if part.has_node("../Plank1") and part.has_node("../Plank2"):
						var plank1 = part.get_node("../Plank1")
						var plank2 = part.get_node("../Plank2")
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
			
			elif part.name.begins_with("Glass"):
				part.on_zero_health.emit()
			
			if part.has_node("Buildable"):
				part.health = 0
			
			if part.name == "Character":
					#deal damage to player
					if camdist <= maxdist:
						var reduc2: float = (maxdist - camdist) / maxdist
						character.health -= explode_damage * reduc2
						character.linear_velocity -= dir * reduc2 * 50
		
		destroy = true
		
		if camdist <= maxdist * 5:
			var reduc: float = (maxdist * 5- camdist) / (maxdist * 5)
			var x = randf()-randf()
			var y = randf()-randf()
			var z = randf()-randf()
			character.camvel += Vector3(x,y,z) * reduc
			character.camshake += 8 * reduc
		
		#set_physics_process(false)
		#$CollisionShape3D.disabled = true
		#freeze = true
		##hide()
		#lifetime = 0.0
		
		#main.add_child(expeff)
		#expeff.position = position
		#expeff.scale *= 2
		#expeff.get_node("GPUParticles3D").restart()
		#expeff.get_node("Smoke").restart()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	lifetime += delta
	
	if lifetime > fusetime:
		#for i in 40:
			#frag()
		explode()
		set_deferred("physics_interpolation_mode", PhysicsInterpolationMode.PHYSICS_INTERPOLATION_MODE_OFF)
		$CollisionShape3D.disabled = true
		freeze = true
		hide()
		lifetime = 0.0
	if lifetime > deletetime:
		queue_free()

	if destroy == true and lifetime > 5:
		queue_free()



func _on_body_entered(body: Node) -> void:
	#if body.name.begins_with("Rat") and linear_velocity.length() > 10:
		#if destroy == false:
			#body.health -= 1
			#main.feed.emit(str(1), hitcolor)
	if body.name.begins_with("Glass"):
		body.on_zero_health.emit()
	if fuse_type == "Impact":
		explode()
		set_physics_process(false)
		$CollisionShape3D.disabled = true
		freeze = true
		hide()
		lifetime = 0.0
