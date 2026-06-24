extends RigidBody3D

@onready var main = get_tree().root.get_child(0)
var expeff = preload("res://Scenes/explosion.tscn").instantiate()

var lifetime: float = 0.0
var destroy: bool = false

var hitcolor:Color = Color(1,0.5,0.5)
var killcolor:Color = Color(0.8,0,0)

@export var explode_damage: float
@export var maxdist: float
@export var fusetime: float

func get_parts_in_radius(position: Vector3, radius: float, collision_mask: int = 0xFFFFFFFF):
	# 1. Get the direct physics state
	var space_state = get_world_3d().direct_space_state
	
	# 2. Create the sphere shape query
	var shape = SphereShape3D.new()
	shape.radius = radius
	
	# 3. Setup the query parameters
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), position)
	query.collision_mask = collision_mask # Filter layers if needed
	
	# 4. Perform the query
	# Returns an array of dictionaries with 'collider' (the node)
	var result = space_state.intersect_shape(query)
	
	return result
#
func frag():
	if destroy == false:
		var raycast = $Raycast
		var x = deg_to_rad(360 * ((randf() * 2) - 1))
		var y = deg_to_rad(360 * ((randf() * 2) - 1))
		var z = deg_to_rad(360 * ((randf() * 2) - 1))
		var dir = Vector3(0,0,100).rotated(Vector3.UP, y).rotated(Vector3.FORWARD, z).rotated(Vector3.LEFT, x)
		raycast.target_position = dir
		raycast.force_raycast_update()
		if raycast.get_collider() != null and raycast.get_collider().name.begins_with("Rat"):
			raycast.get_collider().health -= 5
		main.feed.emit(str(5), hitcolor)
#
func explode():
	if destroy == false:
		$ExplodeSound.play(0.05)
		var parts = get_parts_in_radius(global_position, maxdist)
		for part in parts:
			#use raycasting to check if it hits
			#var dir = position.direction_to(part.position)
			
			#$Raycast.target_position = position.direction_to(part.position)
			
			if part["collider"].name.begins_with("Rat"):
				var dist: float = part["collider"].position.distance_to(position)
				if dist <= maxdist:
					var reduc: float = (maxdist - dist) / maxdist
					var simple: float = float(roundf(explode_damage * reduc * 10)/10)
					part["collider"].health -= explode_damage * reduc
					main.feed.emit(str(simple), hitcolor)
					var flingvel = Vector3(randf() - 0.5,randf() - 0.5,randf() - 0.5) * 20 * reduc
					part["collider"].angular_velocity = flingvel
					
			elif part["collider"].is_class("RigidBody2D"):
				var dist: float = part["collider"].position.distance_squared_to(position)
				if dist < maxdist:
					var reduc: float = (maxdist - dist) / maxdist
					var flingvel = Vector3(randf() - 0.5,randf() - 0.5,randf() - 0.5) * 20 * reduc
					part["collider"].angular_velocity = flingvel
			
			if part["collider"].name.begins_with("Plank"):
				if part["collider"].has_node("../Plank1") and part["collider"].has_node("../Plank2"):
					var plank1 = part["collider"].get_node("../Plank1")
					var plank2 = part["collider"].get_node("../Plank2")
					plank1.freeze = false
					plank2.freeze = false
					part["collider"].get_node("../Plank1/BreakSound").play()
					part["collider"].get_node("../Plank2/BreakSound").play()
					plank1.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
					plank2.angular_velocity = (Vector3(randf(),randf(),randf()) - Vector3(0.5,0.5,0.5)) * 10
					plank1.set_collision_mask_value(1, false)
					plank2.set_collision_mask_value(1, false)
					plank1.reparent(main)
					plank2.reparent(main)
		destroy = true
		
		var char = main.get_node("Character")
		var cam = char.get_node("Camera3D")
		var camdist = position.distance_to(cam.global_position)
		if camdist <= maxdist * 5:
			var reduc: float = (maxdist * 5- camdist) / (maxdist * 5)
			var x = randf()-randf()
			var y = randf()-randf()
			var z = randf()-randf()
			char.camvel += Vector3(x,y,z) * reduc
			char.camshake += 8 * reduc
			
			#deal damage to player
			if camdist <= maxdist:
				var reduc2: float = (maxdist - camdist) / maxdist
				char.health -= explode_damage * reduc2
		
		set_physics_process(false)
		$CollisionShape3D.disabled = true
		freeze = true
		hide()
		lifetime = 0.0
		
		main.add_child(expeff)
		expeff.position = position
		expeff.scale *= 2
		expeff.get_node("GPUParticles3D").restart()
		expeff.get_node("Smoke").restart()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	lifetime += delta
	
	if lifetime > fusetime:
		explode()
	if destroy == true and lifetime > 5:
		queue_free()



func _on_body_entered(body: Node) -> void:
	if body.name.begins_with("Rat") and linear_velocity.length() > 10:
		if destroy == false:
			body.health -= 10
			main.feed.emit(str(10), hitcolor)
	#explode()
