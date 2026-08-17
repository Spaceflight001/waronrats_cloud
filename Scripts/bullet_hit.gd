extends Node3D

@onready var main = get_tree().root.get_child(0)
@onready var effpool = main.effpool

@export var material: Material

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#$Shards.draw_pass_1.set_material(material)
	await create_tween().tween_interval(2).finished
	set_process(false)
	effpool.append(self)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
