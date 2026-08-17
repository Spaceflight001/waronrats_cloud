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

func get_parts_in_bounds(radius: float, pos: Vector3):
	var dss = get_world_3d().direct_space_state
	
	var sphere = SphereShape3D.new()
	sphere.radius = radius
	
	var params = PhysicsShapeQueryParameters3D.new()
	params.shape = sphere
	params.transform = Transform3D(Basis(), pos)
	
	var result = dss.intersect_shape(params)
	return result
	

var mesh = BoxMesh.new()


func frag():
	mesh.size = Vector3.ONE * 0.1
	if true:
		var raycast = $Raycast
		var x = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		var y = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		var z = deg_to_rad(360 * ((randf()) - 0.5)) * 2
		var dir = Vector3(0,0,maxdist).rotated(Vector3.LEFT, x).rotated(Vector3.UP, y).rotated(Vector3.BACK, z)
		raycast.target_position = dir
		raycast.force_raycast_update()
		if raycast.is_colliding():
			if raycast.get_collider().has_node("AmmoCrateCollider"):
				raycast.add_exception(raycast.get_collider())
			return raycast.get_collider()
		else:
			return null
	return null
#
func explode():
	if destroy == false:
		main.add_child(expeff)
		expeff.position = position
		expeff.scale *= 2
		expeff.get_node("GPUParticles3D").restart()
		expeff.get_node("Smoke").restart()
		destroy = true
		
		$ExplodeSound.play(0.05)
		
		var character = main.get_node("Character")
		var cam = character.get_node("Camera3D")
		var camdist = position.distance_to(get_viewport().get_camera_3d().global_position)
		
		#var parts = get_parts_in_bounds(maxdist, global_position)
		var parts2: Array
		
		#first, raycast for hit objects
		#for part in parts:
			#
			##use raycasting to check if it hits
			#var dir: Vector3 = position.direction_to(part["collider"].position)
			#var dist: float = part["collider"].position.distance_to(position)
			#
			#var mesh = BoxMesh.new()
			#mesh.size = Vector3.ONE * 0.1
			#
			#for i in 9:
				#rotation = Vector3.ZERO
				#$Raycast.force_raycast_update()
				#$Raycast.target_position = dir * dist + positionseq[i]
				#$Raycast.force_raycast_update()
				#print(str($Raycast.get_collider()) + " vs " + str(part["collider"]))
				#
				#if $Raycast.is_colliding():
					#var new = MeshInstance3D.new()
					#main.add_child(new)
					#new.mesh = mesh
					#new.position = $Raycast.get_collision_point()
					#
				#
				##if the raycast hits
				#if $Raycast.get_collider() == part["collider"]:
					#if parts2.has($Raycast.get_collider()) != true:
						#parts2.append($Raycast.get_collider())
		
		for i in 800:
			var part = frag()
			if part != null:
				if parts2.has(part) == false:
					parts2.append(part)
		
		for part in parts2:
			print("FRAG FOUND")
			var dist = part.position.distance_to(position)
			if part.name.begins_with("Rat"):
				if dist <= maxdist:
					var reduc: float = (maxdist - dist) / maxdist
					var simple: float = float(roundf(explode_damage * reduc * 10)/10)
					part.health -= explode_damage * reduc
					main.feed.emit(str(simple), hitcolor)
					var flingvel = Vector3(randf() - 0.5,randf() - 0.5,randf() - 0.5) * 20 * reduc
					part.angular_velocity = flingvel
					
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
			
			if part.has_node("Buildable"):
				part.health = 0
			
			if part.name == "Character":
					#deal damage to player
					if camdist <= maxdist:
						var reduc2: float = (maxdist - camdist) / maxdist
						character.health -= explode_damage * reduc2
		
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
func _process(delta: float) -> void:
	lifetime += delta
	
	if lifetime > fusetime:
		#for i in 40:
			#frag()
		explode()
		set_physics_process(false)
		$CollisionShape3D.disabled = true
		freeze = true
		hide()
		lifetime = 0.0

	if destroy == true and lifetime > 5:
		queue_free()



func _on_body_entered(body: Node) -> void:
	if body.name.begins_with("Rat") and linear_velocity.length() > 10:
		if destroy == false:
			body.health -= 100
			main.feed.emit(str(10), hitcolor)
	#explode()
	#destroy = true
	#set_physics_process(false)
	#$CollisionShape3D.disabled = true
	#freeze = true
	#hide()
	#lifetime = 0.0
