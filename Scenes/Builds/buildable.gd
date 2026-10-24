extends RigidBody3D

@onready var collider:Node = $CollisionShape3D

@export var integrity:float = 50.0

var delaydelete:float = 3.0
var over: bool = false

#func _process(delta: float) -> void:
	#if health > 0 == false:
		#if over == false:
			#
			#over = true
			#$DestroySound.play(0.1)
			#hide()
			#$CollisionShape3D.disabled = true
			#
		#delaydelete -= delta
	#if delaydelete < 0:
		#queue_free()
