extends RigidBody3D

@export var tool: PackedScene
@onready var main:Node = get_tree().root.get_child(0)

func _ready() -> void:
	if has_node("GunNode/GunAnimate"):
		get_node("GunNode/GunAnimate/Gun/Smoke").hide()
		#get_node("GunNode/GunAnimate/Gun").find_child("GunModel2",true).hide()
		get_node("GunNode/GunAnimate/Gun/GunModel").find_child("LeftArm",true).hide()
		get_node("GunNode/GunAnimate/Gun/GunModel").find_child("RightArm",true).hide()

func _on_body_entered(body: Node) -> void:
	if body.name == "Character":
		get_node("GunNode/GunAnimate/Gun/GunModel").find_child("LeftArm",true).show()
		get_node("GunNode/GunAnimate/Gun/GunModel").find_child("RightArm",true).show()
		var copy = $GunNode.duplicate()
		main.get_node("Character/Storage").add_child(copy)
		main.get_node("CrateBreak").play()
		main.get_node("Character").say.emit("Foundtool 1")
		queue_free()
