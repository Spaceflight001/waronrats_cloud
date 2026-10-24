extends Node3D

@export var actual_name: String
@export var fuse_type: String = "Time"

@onready var main: Node = get_tree().root.get_child(0)
var lastthrow: float = 3.0
var camrotation := Vector3()

var recoilpos:Vector2 = Vector2(0,0)
var recoilvel:Vector2 = Vector2(0,0)

var gravity: float = 9.8
var num_points: int = 50
var arc_color: Color = Color(1, 1, 1, 1) # White

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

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
			projectile.position = cam.global_position + -cam.global_basis.z
			projectile.linear_velocity = -cam.global_basis.z * 20
			projectile.angular_velocity = Vector3(randf(),randf(),randf()) * 30 - Vector3.ONE * 15
			
			projectile.fuse_type = fuse_type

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
