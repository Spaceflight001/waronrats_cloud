extends Node

signal feed
var timer = 0.0

@export var Settings: Dictionary = {
	"Sensitivity": 15,
	"AimSensMult": 0.5
}

@export var wave: int = 0
@export var rats: int = 0
@export var objpool: Array = []
@export var effpool: Array = []

var RatType: Array[String] = []

@onready var rat = preload("res://Scenes/rat.tscn")

func resize(object: Node, size: float):
	for part in object.get_children():
		if part.is_class("Node3D"):
			part.scale *= size
			part.position *= size
			print("scaled " + part.name)
	#object.health *= size

#spawn rats function
func spawn_random():
	rats += 1
	var ratclone = rat.instantiate()
	add_child(ratclone, true)
	ratclone.health = 100.0
	ratclone.position = Vector3(-80 + randf_range(-4,4),2, randf_range(-4,4))
	
	#decide the rat type
	if RatType.size() > 0:
		var norm = randi_range(1,2)
		if norm == 1:
			var type = RatType[randf_range(0, RatType.size())]
			ratclone.rattype = type
			
			if type == "Pursuit":
				ratclone.get_node("PursuitSound").play()
			
			if type == "Tennis":
				resize(ratclone, 1.5)
				ratclone.get_node("rat_legged/Armature/Head/Helmet").visible = true
			
			if type == "Armored":
				resize(ratclone, 2.0)
				ratclone.armor = 0.9
				ratclone.get_node("rat_legged/Armature/Head/HeadArmor").visible = true
				ratclone.get_node("rat_legged/Armature/Skeleton3D/Torso/Armor").visible = true

func  _input(event: InputEvent) -> void:
	#freemouse
	if event.is_action_pressed("escape"):
		if wave > 0:
			if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_node("Buttons/PausePanel").visible = true
				get_tree().paused = true
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_node("Buttons/PausePanel").visible = false
				get_tree().paused = false

func start_game():
	#start the game
	if wave == 0:
		$Settings.visible = false
		$MainMenu.stop()
		RatType.clear()
		wave = 1
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		$WaveTimer.start(15)
		$Character.axis_lock_linear_y = false
		$Character/Camera3D.rotation = Vector3(0,90,0)
		$Character.health = 100
		$Character.position = Vector3.ZERO
		$MenuButtons.visible = false
		$Buttons.visible = true
		$Character/Camera3D.current = true
		$Character.velocity = Vector3.ZERO
		
		for i in 5 + wave:
			spawn_random()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	timer += delta
	if timer > 2 and rats < 50:
		timer = 0.0
	$Orbit.rotation += Vector3(0,0.025,0) * delta


func _on_wave_timer_timeout() -> void:
	wave += 1
	
	#add new rats
	if wave == 4:
		RatType.append("Pursuit")
	if wave == 3:
		RatType.append("Armored")
	if wave == 2:
		RatType.append("Tennis")
	if wave == 6:
		RatType.append("Thrower")
	if wave == 5:
		RatType.append("Spring")
	
	#spawn random rats
	for i in 5 + floor(wave / 5):
		spawn_random()


#when
func _on_menu_buttons_start(msg) -> void:
	if msg == "StartGame":
		start_game()


func _on_buttons_start_2(msg) -> void:
	if msg == "Resume":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_node("Buttons/PausePanel").visible = false
		get_tree().paused = false
	if msg == "MainMenu":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_node("Buttons/PausePanel").visible = false
		get_tree().paused = false
		$Character.health = 0
