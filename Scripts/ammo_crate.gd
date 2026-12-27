extends StaticBody3D
@onready var main:Node = get_tree().root.get_child(0)
@onready var character:CharacterBody3D = main.get_node("Character")

var ammo:int = 0
var index:int = 0
@export var keyname:String = ""

signal interact

var colors: Dictionary = {
	".45 ACP" = Color(0.496, 0.419, 0.294, 1.0),
	".303 Brit" = Color(0.168, 0.248, 0.0, 1.0),
	"12 Gauge" = Color(0.193, 0.034, 0.0, 1.0),
	"Fuel" = Color(0.0, 0.167, 0.343, 1.0),
}

var amounts: Dictionary = {
	".45 ACP" = 18,
	".303 Brit" = 10,
	"12 Gauge" = 5,
	"Fuel" = 10,
}



func _ready() -> void:
	index = randi_range(0, character.ammo_counts.size() - 1)
	keyname = character.ammo_counts.keys()[index]
	
	if colors.has(keyname):
		$Cube.material_override.albedo_color = colors[keyname]
	ammo = amounts[keyname]
	#
	#await create_tween().tween_interval(8).finished
	#queue_free()

#func _on_body_entered(body: Node) -> void:
	#if body.name == "Character":
		#var ammotype = character.ammo_counts[keyname]
#
		#body.ammo_counts[keyname] = int(ammotype + ammo)
		#
		#main.feed.emit("(+" + str(int(ammo)) + ") " + str(keyname), Color(0.5,1,0.5))
		#main.get_node("CrateBreak").play()
		#queue_free()


func _on_interact() -> void:
	var ammotype = character.ammo_counts[keyname]

	character.ammo_counts[keyname] = int(ammotype + ammo)
	
	main.feed.emit("(+" + str(int(ammo)) + ") " + str(keyname), Color(0.5,1,0.5))
	main.get_node("CrateBreak").play()
	queue_free()
