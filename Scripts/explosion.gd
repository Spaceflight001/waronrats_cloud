extends Node3D

var lifetime: float = 3.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass
	#var parts = get_parts_in_bounds(10, position)
	#for part in parts:
		#if part["collider"].name.begins_with("Rat"):
			#part["collider"].queue_free()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if lifetime < 0:
		queue_free()
	lifetime -= delta
