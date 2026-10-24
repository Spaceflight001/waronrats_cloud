extends Node3D

@export var actual_name: String

var lastuse: float = 0

var process:float = 0
var using:bool = false

func _input(event: InputEvent) -> void:
	if get_parent().name == "Character":
		if event.is_action_pressed("fire"):
			if using == false:
				using = true
				get_parent().speedmult /= 10
				$HealSound.play()
		if event.is_action_released("fire"):
			if using == true:
				using = false
				get_parent().speedmult *= 10
			
				if lastuse > 0.3:
					$HealSound.stop()

func _process(delta: float) -> void:
	lastuse += delta
	if get_parent().name == "Character":
		rotation = get_parent().get_node("Camera3D").rotation
		
		#is the player using it?
		if using == true:
			process += delta / 6
		elif process > 0:
			process = 0
		
		if process > 1:
			process = 0
			using = false
			get_parent().speedmult *= 10
			get_parent().health += 50
			lastuse = 0
		
		get_parent().progress = process * 100
	elif using == true:
		process = 0
		using = false
		if get_node("../.."):
			get_node("../..").speedmult *= 10
		if lastuse > 0.3:
			$HealSound.stop()
		get_node("../..").progress = process * 100
