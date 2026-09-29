extends Node3D

@onready var omnilight:OmniLight3D = $OmniLight3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	omnilight.light_energy = 10
	$ExplodeSound.play(0.05)
	create_tween().tween_property(omnilight, "light_energy", 0.0 ,1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await create_tween().tween_interval(3).finished
	queue_free()
