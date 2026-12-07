extends Node3D

@onready var main:Node = get_tree().root.get_child(0)
@onready var effpool:Array = main.effpool

@export var material: Material

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#$Shards.draw_pass_1.set_material(material)
	await create_tween().tween_interval(2).finished
	hide()
	effpool.append(self)
	set_process(false)
