extends CanvasLayer

signal start2

@onready var death_panel: Panel = $DeathPanel

@export var currenttool: Node
@onready var main:Node = get_tree().root.get_child(0)

@onready var character:CharacterBody3D = main.get_node("Character")
@onready var cray: RayCast3D =  main.get_node("Character/Camera3D/CenterRaycast")
@onready var backpack: Node3D = main.get_node("Backpack")

@onready var crosshair = $Crosshair
@onready var threat_label: Label = $ThreatBox/ThreatLabel
@onready var object_label: Label = $ObjectLabel
@onready var object_action_label: Label = $ObjectLabel/ObjectActionLabel

var scorelife: float = 0.0
var scoreadd: float = 0.0

var armorhitcolor:Color = Color(1,0.8,0.5)

var threatcolor: Gradient = Gradient.new()

func update_tools() -> void:
	for text in $ToolNames.get_children():
		text.position.x = 0
	$ToolNames.get_child(character.currtoolindex).position.x = -50
	#for tool in backpack.get_children():
		#

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	threatcolor.colors = [Color(1,1,1)]
	threatcolor.add_point(0.0, Color(1,1,1))
	threatcolor.add_point(1.0, Color(1,1,0.2))
	threatcolor.add_point(2.0, Color(1,0.2,0.2))


# Called every frame. 'delta' is the elapsed time since the previous frame.
# gonna optimize this
func _process(delta: float) -> void:
	scorelife += delta
	
	if death_panel.visible:
		death_panel.self_modulate.r -= delta * 3.5
		death_panel.self_modulate.g -= delta * 4
		death_panel.self_modulate.b -= delta * 4
		death_panel.get_node("Label").modulate.a = move_toward(death_panel.get_node("Label").modulate.a, 1, delta * 1)
	
	#display object and action
	var cray_collider:Node3D = cray.get_collider()
	if cray_collider:
		if cray_collider.name == "Door":
			object_label.show()
			object_label.text = "Door"
			if cray_collider.closed == true:
				object_action_label.text = "E - Open"
			else:
				object_action_label.text = "E - Close"
		elif cray_collider.name.begins_with("AmmoCrate"):
			object_label.show()
			object_label.text = str(cray_collider.keyname)
			object_action_label.text = "E - Pick up"
		elif cray_collider.name == "Vehicle":
			object_label.show()
			object_label.text = "Vehicle"
			object_action_label.text = "E - Drive"
		else:
			object_label.hide()
	else:
		object_label.hide()
	
	#display crosshair or not
	#if Input.is_action_pressed("aim"):
		#$Crosshair.visible = false
	#else:
		#$Crosshair.visible = true
	
	var threat_level:float = snapped(main.threat_meter, 0.1)
	threat_label.text = str(threat_level)
	threat_label.label_settings.font_color = threatcolor.sample(threat_level/25)
	
	if character.axis_lock_linear_y == false:
		if $IntroScreen/Label.visible_characters < $IntroScreen/Label.get_total_character_count():
			$IntroScreen/Label.visible_characters += 1
		else:
			$IntroScreen.modulate.a = move_toward($IntroScreen.modulate.a, 0,delta/4)
	#else:
		#$IntroScreen/Label.visible_characters = 0
		#$IntroScreen.modulate.a = 1
	
	$ProgressBar.value = character.progress
	if character.progress <= 0:
		$ProgressBar.visible = false
	else:
		$ProgressBar.visible = true
	
	
	if $FeedScoreLabel.modulate.a > 0:
		if scorelife > 5:
			$FeedScoreLabel.modulate.a = move_toward($FeedScoreLabel.modulate.a, 0, delta*0.2)
	elif scoreadd > 0:
		scoreadd = 0
	
	#display wave
	$WaveLabel.text = "WAVE " + str(main.wave) + ": " + str(ceil(main.get_node("WaveTimer").time_left))
	
	if $Sideblack.modulate.a > 0:
		$Sideblack.modulate.a = move_toward($Sideblack.modulate.a, 0, delta*1)
	
	#display health
	if character:
		$HealthBar.value = character.health
		$EnergyBar.value = character.energy
		
		#does player have any tools?
		if currenttool:
			$ToolLabel.text = currenttool.actual_name
			
			#is it a gun?
			if currenttool.has_node("GunAnimate"):
				if currenttool.get_node("AnimationPlayer").current_animation != "Reload" and currenttool.get_node("GunAnimate/Gun/GunModel/AnimationPlayer").current_animation != "Reload":
					#update reserve ammo count
					$Label.text = str(currenttool.ammo) + "/" + str(character.ammo_counts[currenttool.ammo_type])
					
				else:
					$Label.text = 'RELOADING'
			else:
				$Label.text = "TOOL EQUIPPED"
		else:
			$Label.text = ""
			$ToolLabel.text = ""
	$FPSLabel.text = "FPS: " + str(Engine.get_frames_per_second())
	$FeedScoreLabel.text = "+ " + str(scoreadd)

func _on_main_feed(message: String, color: Color = Color(1,1,1), _score: float = 0.0) -> void:
	
	for button in get_children():
		if button.name.begins_with("FeedLabel") and button.name != "FeedLabel":
			button.position.y += 20
	if _score > 0.0:
		$FeedScoreLabel.modulate.a = 1
		scorelife = 0
		scoreadd += _score
	if color == Color(1,0.5,0.5):
		main.get_node("Hitmarker").play()
	if color == armorhitcolor:
		main.get_node("Armormarker").play()
	var clone = $FeedLabel.duplicate()
	add_child(clone, true)
	clone.text = message
	clone.modulate = color
	clone.label_settings.outline_color = color * Color(1,1,1,0.5)
	
	#clear command
	if message == "CLEAR FEED":
		for button in get_children():
			if button.name.begins_with("FeedLabel") and button.name != "FeedLabel":
				button.queue_free()

func _input(event: InputEvent) -> void:
	update_tools()


func _on_resume_button_down() -> void:
	start2.emit("Resume")


func _on_main_menu_button_down() -> void:
	death_panel.hide()
	death_panel.get_node("Label").modulate.a = 0
	death_panel.self_modulate = Color(1,1,1,1)
	start2.emit("MainMenu")


func _on_settings_button_down() -> void:
	main.get_node("Settings").visible = true
