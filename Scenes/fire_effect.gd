extends GPUParticles3D

@onready var main = get_tree().root.get_child(0)
@onready var rat = get_parent()
var duration: = 0.0
var lastdamage: = 0.0

func _physics_process(delta: float) -> void:
	if emitting == true and rat.health > 0:
		lastdamage += delta
		if duration > 0:
			duration -= delta
		else:
			emitting = false
		
		if lastdamage > 0.2 and duration > 0:
			lastdamage = 0
			rat.health -= 5
			main.feed.emit(str(5), Color(1,0.5,0.5))
	
	if duration > 0 and emitting == false:
		emitting = true
	
	if duration <= 0 and emitting == true:
		emitting = false
