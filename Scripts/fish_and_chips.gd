extends RigidBody3D

signal interact
var eaten: bool = false

@onready var main: Node = get_tree().root.get_child(0)

func _on_interact() -> void:
	if eaten == false:
		eaten = true
		main.get_node("Character").energy += 20
		$EatSound.play()
		$"fish and chips/Chips".hide()
		$"fish and chips/Fish".hide()
		$"fish and chips/Peas".hide()
