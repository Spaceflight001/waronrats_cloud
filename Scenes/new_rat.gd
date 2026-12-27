extends Node3D

#node ref
@onready var main:Node = get_tree().root.get_child(0)
@onready var squeaksound:AudioStreamPlayer3D = $SqueakSound
@onready var character: CharacterBody3D = main.find_child("Character")
@onready var camera: Camera3D = character.find_child("Camera3D")
@onready var head: MeshInstance3D = $RatModel/Armature/Head


#stats
@export var health: float = 100.0
@export var armor: float = 0.0
@export var rat_type: String = "Thrower"

@export var kill_credit: Node
@export var add_head_rot: Vector3 = Vector3(0,0,0)
@export var velocity: Vector3 = Vector3.ZERO

@export var target: Node3D = null
@export var target_position: Vector3 = Vector3(0,0,0)
@export var add_target_position: Vector3 = Vector3(0,0,0)

@export var last_action: float = 0.0
@export var see_target: bool = false

const head_og_rot = Vector3(0,deg_to_rad(-90),0)

#func move_rat(delta: float) -> void:
	#look_at(character.position)
	#rotation.x = 0
	#rotation.z = 0
	
	#position += -global_basis.z*5*delta + velocity

#
func _ready() -> void:
	#squeak_cooldown = 5 + randf()*175
	$RatModel/AnimationPlayer.play("Run")
	$RatModel/AnimationPlayer.speed_scale = 3
	$RatCollider/PlayerDetector.add_exception($RatHead)
	$RatCollider/PlayerDetector.add_exception($RatCollider)
	add_target_position = Vector3(0,0,randf()*20).rotated(Vector3.UP, randf()*TAU)
#
func _physics_process(delta: float) -> void:
	last_action += delta
	head.rotation = head_og_rot + add_head_rot
	add_head_rot *= 0.98
	##squeak_cooldown -= delta
	##if squeak_cooldown < 0:
		##squeak_cooldown = 30 + randf()*150
		##squeaksound.play()
	#velocity = velocity.move_toward(Vector3.ZERO, delta*10)
	#move_rat(delta)
