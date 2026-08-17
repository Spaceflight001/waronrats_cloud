extends Node

signal feed
signal command

#referecnes
@onready var character: CharacterBody3D = $Character

@export var Settings: Dictionary = {
	"Shadows": false,
	
	"Sensitivity": 15,
	"AimSensMult": 0.5,
}

@export var gamestate:String = "Menu"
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
	#object.health *= size

func spawn_specific(type: String, position: Vector3):
	rats += 1
	var ratclone:RigidBody3D = rat.instantiate()
	add_child(ratclone, true)
	ratclone.health = 100.0
	ratclone.position = position
	ratclone.rattype = type
	
	if type == "Thrower":
		pass
		#ratclone.get_node("rat_legged/Armature/Body/Pouch").visible = true
	
	if type == "Spring":
		ratclone.get_node("rat_legged/Armature/Head").material_override = load("res://Textures/rat_skin_white.tres")
		ratclone.get_node("rat_legged/Armature/Skeleton3D/Body").material_override = load("res://Textures/rat_skin_white.tres")
	
	if type == "Pursuit":
		ratclone.get_node("PursuitSound").play()
	
	if type == "Tennis":
		resize(ratclone, 1.5)
		ratclone.health = 120
		ratclone.get_node("rat_legged/Armature/Head/Helmet").visible = true
	
	if type == "Armored":
		resize(ratclone, 2.0)
		ratclone.armor = 0.75
		ratclone.health = 200
		ratclone.get_node("rat_legged/Armature/Head/HeadArmor").visible = true
		ratclone.get_node("rat_legged/Armature/Skeleton3D/Torso/Armor").visible = true

#spawn rats function
func spawn_random():
	#decide the rat type
	if RatType.size() > 0:
		var norm = randi_range(1,2)
		if norm == 1:
			var type:String = RatType.pick_random()
			spawn_specific(type, Vector3(-100 + randf_range(-4,4),2, randf_range(12,20)))
	else:
		spawn_specific("Normal", Vector3(-100 + randf_range(-4,4),2, randf_range(12,20)))

func  _input(event: InputEvent) -> void:
	#freemouse
	if event.is_action_pressed("escape"):
		$MenuButtons/CreditScreen.hide()
		if wave > 0:
			if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_node("Buttons/PausePanel").visible = true
				get_node("Inventory").visible = false
				get_tree().paused = true
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_node("Buttons/PausePanel").visible = false
				get_node("Inventory").visible = true
				get_tree().paused = false

func start_game():
	#start the game
	if wave == 0:
		$bullet_hit/Bloods.restart()
		$bullet_hit/Sparks.restart()
	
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
		$Buttons/DeathPanel.hide()
		
		for i in 2:
			spawn_random()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	spawn_random()
	#get_node("Rat").queue_free()
	#$Lighting.environment.ambient_light_energy = 0.0
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	#timer += delta
	#if timer > 2 and rats < 50:
		#timer = 0.0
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
	if wave == 2:
		RatType.append("Spring")
	
	#spawn random rats
	for i in 3 + floor(wave / 2):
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
		character.say.emit("")
		character.axis_lock_linear_y = true
		character.position.y = -100
		get_node("Buttons/DeathPanel").visible = true
		
		for object in get_tree().root.get_node("Main").get_children():
			if object.name.begins_with("Rat"):
				object.queue_free()
			if object.name.begins_with("AmmoCrate"):
				object.queue_free()
		
		
		character.axis_lock_linear_y = true
		character.process_mode = Node.PROCESS_MODE_PAUSABLE
		character.position = Vector3(0,-200,0)
		get_tree().root.get_node("Main/Orbit/MenuCamera").current = true
		get_tree().root.get_node("Main/MenuButtons").visible = true
		get_tree().root.get_node("Main/Buttons").visible = false
		get_tree().root.get_node("Main/WaveTimer").stop()
		get_tree().root.get_node("Main").wave = 0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if get_tree().root.get_node("Main/MainMenu").playing == false:
			get_tree().root.get_node("Main/MainMenu").play()
		get_tree().root.get_node("Main").feed.emit("CLEAR FEED")
		
		#Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_node("Buttons/PausePanel").visible = false
		get_tree().paused = false
		$Character.health = 0
		$Buttons/DeathPanel.hide()
		$Buttons/DeathPanel/Label.modulate.a = 0
		$Buttons/DeathPanel.self_modulate = Color(1,1,1,1)


func _on_command(command: String, arg1: String) -> void:
	if command == "!spawnrat":
		var camdir = -character.get_node("Camera3D").global_basis.z * 5
		spawn_specific(arg1, character.position + camdir)
	elif command == "!freeus":
		$Environment/FREEUS.position = Vector3(0,-600,0)
		$Environment/FREEUS.hide()
	elif command == "!speed":
		character.speedmult = float(arg1)
	elif command == "!health":
		character.health = float(arg1)
