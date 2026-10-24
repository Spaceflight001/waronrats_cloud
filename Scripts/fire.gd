extends Node3D

@onready var main:Node = get_tree().root.get_child(0)

@export var damage: float
@export var damage_end: float
@export var damage_dist: float
@export var velocity: Vector3
@export var origin: Vector3
var sticking:bool = false

var lifetime: float = 0.0
var disttravel: float = 0.0
var destroy:bool = false
var stick:bool = false

var burncolor:Color = Color(1,0.5,0.5)
var killcolor:Color = Color(0.8,0,0)

var accel:Vector3 = Vector3(0,-9.8,0)

func _physics_process(delta: float) -> void:
	$MeshInstance3D.mesh.size += Vector2.ONE * delta
	$MeshInstance3D.mesh.material.emission_energy_multiplier =- 3*delta
	
	if destroy == true and main.objpool.has(self) == false:
		stick = false
		destroy = false
		$Raycast.clear_exceptions()
		hide()
		$MeshInstance3D.show()
		set_process(false)
		set_physics_process(false)
		origin = Vector3(0,-100,0)
		velocity = Vector3.ZERO
		position = Vector3(0,-100,0)
		rotation = Vector3.ZERO
		main.objpool.append(self)
		lifetime = 0.0
		$MeshInstance3D.mesh.size = Vector2(0.3,0.3)
		$MeshInstance3D.mesh.material.emission_energy_multiplier = 10
		#$FireEffect.emitting = false
	
	var nextx:float = origin.x + velocity.x*lifetime + 0.5*accel.x * lifetime**2
	var nexty:float = origin.y + velocity.y*lifetime + 0.5*accel.y * lifetime**2
	var nextz:float = origin.z + velocity.z*lifetime + 0.5*accel.z * lifetime**2
	
	var nextpos:Vector3 = Vector3(nextx,nexty,nextz)
	if stick == false:
		var dist:float = position.distance_to(nextpos)
		disttravel += dist
		look_at(nextpos, Vector3.UP)
		rotation += Vector3(deg_to_rad(90),0,0)
		scale.y = dist
		$Raycast.target_position.y = -dist * 2
		$Raycast.force_raycast_update()
	
	if $Raycast.is_colliding():
		if stick == false:
			var collider:Object = $Raycast.get_collider()
			if collider.name != "Character":
				position = $Raycast.get_collision_point()
				
				#if it hit a rat
				if collider.name.begins_with("Rat"):
					
					
					$Raycast.add_exception(collider)
					main.feed.emit(str(damage), burncolor)
					if collider.health - damage <= 0:
						main.threat_meter += 8
					collider.health -= (damage)
					collider.get_node("FireEffect").duration = 10
				else:
					#$MeshInstance3D.hide()
					#$Raycast.add_exception(collider)
					##lifetime = 0.0
					#stick = true
					#$FireEffect.emitting = true
					#position += $Raycast.get_collision_normal() / 20
					destroy = true
	else:
		if stick == false:
			position = nextpos
	
	lifetime += delta
	var reduce:float = (damage - damage_end)/damage_dist
	#if damage > damage_end:
		#damage -= reduce * dist
	damage = move_toward(damage, damage_end, reduce)
	damage = float(roundf(damage * 10)/10)
	
	if stick == false:
		if lifetime > 2.4:
			destroy = true
	else:
		if lifetime > 10:
			#$FireEffect.emitting = false
			if lifetime > 12:
				destroy = true
