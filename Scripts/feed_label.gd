extends Label

var lifetime: float = 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if name != "FeedLabel":
		await create_tween().tween_interval(3).finished
		create_tween().tween_property(self, "modulate", Color(0,0,0,0), 2)


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta: float) -> void:
	#pass
		#lifetime += delta
	#if lifetime > 5:
		#modulate.a -= 0.5*delta
		#if modulate.a <= 0:
			#free()
