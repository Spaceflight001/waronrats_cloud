extends Node

@warning_ignore("unused_signal")
signal feed
@warning_ignore("unused_signal")
signal command


# Load data from a file.

#referecnes
@onready var character: CharacterBody3D = $Character

@export var Settings: Dictionary = {
	"Fog": false,
	"RenderResolution": 1.0,
	"Shadows": false,
	
	"Sensitivity": 15,
	"AimSensMult": 0.5,
}

@export var gamestate:String = "Menu"
@export var wave: int = 0
@export var rats: int = 0
@export var objpool: Array = []
@export var effpool: Array = []

@export var active_entities: Array[Node] = []

@export var threat_meter: float = 0.0

@export var rat_types: Array[String] = ["Thrower"]

@onready var rat:PackedScene = preload("res://Scenes/rat.tscn")

func resize(object: Node, size: float) -> void:
	for part in object.get_children():
		if part.is_class("Node3D"):
			part.scale *= size
			part.position *= size
	#object.health *= size

func spawn_specific(type: String, position: Vector3) -> void:
	if true:
		rats += 1
		var ratclone:RigidBody3D = rat.instantiate()
		add_child(ratclone, true)
		ratclone.health = 100.0
		ratclone.position = position
		ratclone.rattype = type
		resize(ratclone, 0.9)
		ratclone.lastability = randf()*4
		#ratclone.get_node("NavigationAgent").radius = ratclone.get_node("Sizer").scale.x
		
		if type == "Thrower":
			pass
			#ratclone.get_node("rat_legged/Armature/Body/Pouch").visible = true
		
		if type == "Pursuit":
			resize(ratclone, 0.8)
			ratclone.health = 85
		
		if type == "Soldier":
			resize(ratclone, 1.5)
			ratclone.health = 120
			ratclone.get_node("rat_legged/Armature/Head/Helmet").visible = true
			ratclone.get_node("rat_legged/Armature/Rig").visible = true
		
		if type == "Spring":
			ratclone.get_node("rat_legged/Armature/Head").material_override = load("res://Textures/rat_skin_white.tres")
			ratclone.get_node("rat_legged/Armature/Skeleton3D/Body").material_override = load("res://Textures/rat_skin_white.tres")
		
		if type == "Tennis":
			resize(ratclone, 1.5)
			ratclone.health = 120
			ratclone.get_node("rat_legged/Armature/Head/Helmet").visible = true
		
		if type == "Armored":
			resize(ratclone, 2.0)
			ratclone.armor = 0.8
			ratclone.health = 500
			ratclone.get_node("rat_legged/Armature/Head/HeadArmor").visible = true
			ratclone.get_node("rat_legged/Armature/Skeleton3D/Torso/Armor").visible = true
		
		if type == "Bomber":
			ratclone.get_node("rat_legged/Armature/BombRig").show()

#spawn rats function
#func spawn_random() -> void:
	##decide the spawn position
	#var spawn = $NavigationRegion3D2/Environment/RatSpawns.get_children().pick_random()
	#
	#
	##decide the rat type
	#if RatType.size() > 0:
		#var norm:int = randi_range(1,2)
		#if norm == 1:
			#var type:String = RatType.pick_random()
			#spawn_specific(type, spawn.position + Vector3(randf_range(-4,4),2, randf_range(-4,4)))
	else:
		spawn_specific("Normal", Vector3(-100 + randf_range(-4,4),2, randf_range(12,20)))

#func spawn_horde(type: String) -> void:
	#var pos: Vector3 = $NavigationRegion3D2/Environment/RatSpawns.get_children().pick_random().position
	#
	#if type == null:
		#type= RatType.pick_random()
		#
	#for i in 20:
		#spawn_specific(type, pos + Vector3(randf_range(-4,4),randf_range(0,1), randf_range(-4,4)))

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

func start_game() -> void:
	#start the game
	if wave == 0:
		$bullet_hit/Bloods.restart()
		$bullet_hit/Sparks.restart()
	
		$Settings.visible = false
		$MainMenu.stop()
		rats = 0
		#RatType.clear()
		wave = 1
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		$WaveTimer.start(15)
		$Character.axis_lock_linear_y = false
		$Character/Camera3D.rotation = Vector3(0,90,0)
		$Character.position = Vector3(-24,4,1.5)
		$MenuButtons.visible = false
		$Buttons.visible = true
		$Character/Camera3D.current = true
		$Character.velocity = Vector3.ZERO
		$Character.health = 100
		$Character.armor = 0
		$Buttons/DeathPanel.hide()
		
		
		#reset te intro scene
		$Buttons/IntroScreen/Label.visible_characters = 0
		$Buttons/IntroScreen.modulate.a = 1
		
		$NavigationRegion3D2/Environment.free()
		var newenv = load("res://Scenes/birmingham.tscn").instantiate()
		$NavigationRegion3D2.add_child(newenv)
		newenv.name = "Environment"
		newenv.position.y = -2.0
		#newenv.hide()
		
		for i in 1:
			spawn_specific("Normal", Vector3(0,-10000,0))

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var config:ConfigFile = ConfigFile.new()
	var err:Error = config.load("res://settings.cfg")
	if err != OK:
		return
	
	$MainMenu.call_deferred("play")
	# Make a Callable and bind the arguments to the node's rotate() call.
	#var callable: Callable = $MainMenu.play
	# Connect the callable to the process_frame signal, so it gets called in the next process frame.
	# CONNECT_ONE_SHOT makes sure it only gets called once instead of every frame.
	#get_tree().process_frame.connect($MainMenu.play(), CONNECT_ONE_SHOT)

	
	for section in config.get_sections():
		for key in config.get_section_keys(section):
			Settings[key] = config.get_value(section, key)
			print(config.get_value(section, key))


# Called every frame. 'delta' is the elapsed time since the previous frame.


func _on_wave_timer_timeout() -> void:
	wave += 1
	
	#$WaveTimer.start(15.0 / (1 + (threat_meter * 0.1)))
	
	#add new rats
	#if wave == 2:
		#RatType.append("Spring")
	#if wave == 3:
		#RatType.append("Bomber")
	#if wave == 4:
		#RatType.append("Pursuit")
	#if wave == 5:
		#RatType.append("Tennis")
	#if wave == 6:
		#RatType.append("Soldier")
	#if wave == 10:
		#RatType.append("Armored")
	
	#spawn random rats
	for i:int in 5:
		pass
		#spawn_random()
	


#when
func _on_menu_buttons_start(msg: String) -> void:
	if msg == "StartGame":
		start_game()


func _on_buttons_start_2(msg: String) -> void:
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
			if object.name != "RatManager":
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
		var camdir:Vector3 = -character.get_node("Camera3D").global_basis.z * 5
		spawn_specific(arg1, character.position + camdir)
	if command == "!spawnhorde":
		pass
		#spawn_horde(arg1)
	elif command == "!freeus":
		$Environment/FREEUS.position = Vector3(0,-600,0)
		$Environment/FREEUS.hide()
	elif command == "!speed":
		character.speedmult = float(arg1)
	elif command == "!health":
		character.health = float(arg1)
	elif command == "!ammo":
		if character.has_node("GunNode"):
			#var ammotype:String = character.ammo_counts[character.get_node("GunNode").get("ammo_type")]
			character.ammo_counts[character.get_node("GunNode").get("ammo_type")] = int(arg1)
