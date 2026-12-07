extends Node3D

@export var projectilescene: PackedScene

@export var actual_name: String
@export var fuse_type: String = "Time"

@export var throw_speed: float
@export var explode_damage: float
@export var maxdist: float
@export var fusetime: float
@export var deletetime: float = 10

@onready var main: Node = get_tree().root.get_child(0)
var lastthrow: float = 3.0
var camrotation := Vector3()

var recoilpos:Vector2 = Vector2(0,0)
var recoilvel:Vector2 = Vector2(0,0)

var gravity: float = 9.8
var num_points: int = 50
var arc_color: Color = Color(1, 1, 1, 1) # White

var thrown_projectiles: Array[RigidBody3D] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if has_node("ProjectileModel") == false:
		var pscene:Node3D = projectilescene.instantiate()
		add_child(pscene, true)
		pscene.name = "ProjectileModel"
		pscene.position = Vector3(0.3,-0.6,-0.4)
		pscene.rotation = Vector3(0,deg_to_rad(90),0)
		#gunmodel = gscene

func _input(event: InputEvent) -> void:
	if get_parent().name == "Character":
		if event.is_action_released("fire") and lastthrow > 0.5:
			lastthrow = 0
			
			#play sound
			get_node("../ThrowSound").play(0.1)
			
			#hide the tool
			visible = false
			
			#throw
			var cam:Camera3D = get_parent().get_node("Camera3D")
			var projectile:RigidBody3D = load("res://Scenes/projectile.tscn").instantiate()
			main.add_child(projectile, true)
			var model_dup = get_node("ProjectileModel").duplicate()
			model_dup.scale = Vector3.ONE
			model_dup.position = Vector3.ZERO
			projectile.add_child(model_dup)
			projectile.position = cam.global_position + -cam.global_basis.z
			projectile.linear_velocity = -cam.global_basis.z * throw_speed
			projectile.angular_velocity = Vector3(randf(),randf(),randf()) * 30 - Vector3.ONE * 15
			
			projectile.fuse_type = fuse_type
			
			projectile.explode_damage = explode_damage
			projectile.maxdist = maxdist
			projectile.fusetime = fusetime
			projectile.deletetime = deletetime

			thrown_projectiles.append(projectile)
		
		elif fuse_type == "Manual" and event.is_action("aim"):
			for projectile in thrown_projectiles:
				projectile.fusetime = 0.0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	lastthrow += delta
	if visible == false and lastthrow > 0.5:
		visible = true
	
	if get_parent().name == "Character":
		var cam:Camera3D = get_parent().get_node("Camera3D")
		
		#main logic
		var camdiff:Vector3 = Vector3()
		
		if camrotation != Vector3.ZERO:
			camdiff = cam.rotation - camrotation
		camrotation = cam.rotation
		
		recoilvel.y -= camdiff.x * 1.5
		recoilvel.x -= camdiff.y * 1.5
		
		rotation = camrotation + Vector3(deg_to_rad(recoilpos.y), deg_to_rad(recoilpos.x), 0)
		recoilpos += recoilvel
		var recoilinc:Vector2 = -recoilpos * 0.02
		recoilvel += recoilinc
		recoilvel *= 1-delta*5
