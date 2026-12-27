extends RigidBody3D

signal interact

@onready var main: Node = get_tree().root.get_child(0)
@onready var character: CharacterBody3D = main.get_node("Character")

func _on_interact() -> void:
	character.armor = 100
	character.get_node("Camera3D/KnightHelmetVisor").show()
	queue_free()
