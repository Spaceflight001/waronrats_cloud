extends Area3D

@onready var main: Node = get_tree().root.get_child(0)

func _on_body_entered(body: Node3D) -> void:
	if body.name == "Character":
		main.get_node("Buttons").hide()
		main.get_node("VictoryButtons").show()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		
	elif body.name.begins_with("Vehicle"):
		if body.controller.name == "Character":
			main.get_node("Buttons").hide()
			main.get_node("VictoryButtons").show()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
