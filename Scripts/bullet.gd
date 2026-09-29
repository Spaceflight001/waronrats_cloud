extends MeshInstance3D

@onready var main:Node = get_tree().root.get_child(0)
@onready var effpool:Array = main.effpool

@export var damage: float
@export var damage_end: float
@export var damage_dist: float
@export var velocity: Vector3
@export var origin: Vector3
@export var hiteffect: PackedScene
var accel:Vector3 = Vector3(0,-9.8,0)

var lifetime: float = 0.0
var disttravel: float = 0.0
var destroy:bool = false

var hitcolor:Color = Color(1,0.5,0.5)
var armorhitcolor:Color = Color(1,0.8,0.5)
var killcolor:Color = Color(0.8,0,0)

var hits: Array[Node] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	origin = global_position


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	
	if destroy == true and main.objpool.has(self) == false:
		destroy = false
		$Raycast.clear_exceptions()
		hide()
		set_process(false)
		set_physics_process(false)
		origin = Vector3(0,-100,0)
		velocity = Vector3.ZERO
		position = Vector3(0,-100,0)
		rotation = Vector3.ZERO
		main.objpool.append(self)
		lifetime = 0.0
	
	var nextx:float = origin.x + velocity.x*lifetime + 0.5*accel.x * lifetime**2
	var nexty:float = origin.y + velocity.y*lifetime + 0.5*accel.y * lifetime**2
	var nextz:float = origin.z + velocity.z*lifetime + 0.5*accel.z * lifetime**2
	
	
	var nextpos:Vector3 = Vector3(nextx,nexty,nextz)
	var dist:float = position.distance_to(nextpos)
	disttravel += dist
	look_at(nextpos, Vector3.UP)
	rotation += Vector3(deg_to_rad(90),0,0)
	scale.y = dist
	$Raycast.force_raycast_update()
	$Raycast.target_position.y = -dist * 1.05
	$Raycast.force_raycast_update()
	
	if $Raycast.is_colliding():
		var collider: Node3D = $Raycast.get_collider()
		if collider.name != "Character":
			position = $Raycast.get_collision_point()
			
			var hit:Node
			if effpool.is_empty():
				hit = hiteffect.instantiate()
				main.add_child(hit)
			else:
				hit = effpool[0]
				effpool.remove_at(0)
			hit.set_process(true)
			
			#if it hit a rat
			if collider.name.begins_with("Rat"):
				$Raycast.add_exception(collider)
				if collider.health > 0:
					var mult:float = (-collider.armor) + 1
					if collider.armor == 0.0 or disttravel < 5:
						main.feed.emit(str(damage), hitcolor)
						
						#create a blood effect
						var look: Vector3 = $Raycast.get_collision_point() + $Raycast.get_collision_normal()
						hit.position = $Raycast.get_collision_point()
						hit.look_at(look)
						hit.get_node("Bloods").restart()
						if collider.health - damage <= 0:
							main.threat_meter += 5
					
						collider.health -= (damage)
					else:
						#create a spark effect
						var look:Vector3 = $Raycast.get_collision_point() + $Raycast.get_collision_normal()
						hit.position = $Raycast.get_collision_point()
						hit.look_at(look)
						hit.get_node("Sparks").restart()
						main.feed.emit(str(damage * mult), armorhitcolor)
						destroy = true
						if collider.health - damage*mult <= 0:
							main.threat_meter += 10
					
						collider.health -= (damage * mult)
				
				#apply impulse
				#var impoff: Vector3 = collider.position - $Raycast.get_collision_point()
				#collider.apply_impulse(-(nextpos - position) * 3, impoff)
			elif collider.get("health") != null:
				$Raycast.add_exception(collider)
				collider.health -= damage
				main.feed.emit(str(damage), hitcolor)
			
			#if it hit a meshinstance or smth
			elif collider.is_class("MeshInstance3D") or collider.is_class("CSGShape3D"):
				
				#create a hit effect
				var look:Vector3 = $Raycast.get_collision_point() + $Raycast.get_collision_normal()
				hit.position = $Raycast.get_collision_point()
				hit.look_at(look)
				if collider.is_class("CSGShape3D"):
					hit.material = $Raycast.get_collider().get_material()
					hit.get_node("Shards").material_override = $Raycast.get_collider().get_material()
				else:
					hit.material = $Raycast.get_collider().mesh.get_material()
					hit.get_node("Shards").material_override = $Raycast.get_collider().mesh.get_material()
				hit.get_node("Shards").restart()
				hit.get_node("Smoke").restart()
				#hit.get_node("HitSound").play()
				destroy = true
			
			#if it hit a destructible plank
			elif collider.name.begins_with("Plank"):
				if collider.has_node("../Plank1") and collider.has_node("../Plank2"):
					var plank1:Node3D = collider.get_node("../Plank1")
					var plank2:Node3D = collider.get_node("../Plank2")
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
					position = nextpos
			
			else:
				destroy = true 
		else:
			collider.health -= damage
			$Raycast.add_exception(collider)
			position = nextpos
	else:
		position = nextpos
	
	lifetime += delta
	var reduce:float = (damage - damage_end)/damage_dist
	#if damage > damage_end:
		#damage -= reduce * dist
	damage = move_toward(damage, damage_end, reduce)
	damage = roundf(damage * 10)/10
	
	if lifetime > 3:
		destroy = true
