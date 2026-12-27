extends CanvasLayer

@onready var richtextlabel: = $Container/VBoxContainer/RichTextLabel
@onready var main = get_tree().root.get_child(0)

var open_shortcut = Shortcut.new()

func printout(text):
	richtextlabel.text += "\n" + text

func _ready() -> void:
	var key_event = InputEventKey.new()
	key_event.keycode = KEY_EQUAL
	key_event.ctrl_pressed = true
	key_event.command_or_control_autoremap = true # Swaps Ctrl for Command on Mac.
	open_shortcut.events = [key_event]

func _input(event: InputEvent) -> void:
	if open_shortcut.matches_event(event) and event.is_pressed():
		visible = not visible
		if visible == true:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_text_submitted(new_text: String) -> void:
	$Container/VBoxContainer/LineEdit.text = ""
	var splits = new_text.split(" ", false)
	
	#if its a command
	if splits[0].begins_with("!"):
		
		if splits[0] == "!ammo":
			if splits.size() > 1:
				main.command.emit("!ammo", splits[1])
				printout("gave ammo to smithwack")
		
		if splits[0] == "!countrat":
			var rats: int = 0
			
			for node in main.get_children():
				if node.name.begins_with("Rat"):
					rats += 1
			
			printout("there are " + str(rats) + " rats")
		
		
		if splits[0] == "!freeus":
			main.command.emit("!freeus", "")
			printout("LETS GOOOO")
		
		if splits[0] == "!health":
			if splits.size() > 1:
				main.command.emit("!health", splits[1])
				printout("smithwack's health is now " + splits[1])
			else:
				printout("enter desired health amount")
		
		if splits[0] == "!say":
			main.get_node("Character").say.emit(splits[1])
		
		if splits[0] == "!spawnrat":
			if splits.size() > 1:
				main.command.emit("!spawnrat", splits[1])
				printout("spawned rat with type " + str(splits[1]).to_lower())
			else:
				printout("enter rat name")
		
		if splits[0] == "!spawnhorde":
			if splits.size() > 1:
				main.command.emit("!spawnhorde", splits[1])
				printout("spawned a horde of rats with type " + str(splits[1]).to_lower())
			else:
				printout("enter rat name")
		
		if splits[0] == "!spawntestrat":
			pass
		
		if splits[0] == "!speed":
			if splits.size() > 1:
				main.command.emit("!speed", splits[1])
				printout("smithwack's speed is now " + splits[1])
			else:
				printout("enter desired speed")
		
		
		if splits[0] == "!threat":
			if splits.size() > 1:
				main.threat_meter = float(splits[1])
				printout("set threat level to " + splits[1])
		
		if splits[0] == "!timescale":
			if splits.size() > 1:
				Engine.time_scale = float(splits[1])
				AudioServer.playback_speed_scale = float(splits[1])
				printout("the game's timescale is now " + splits[1])
		
		if splits[0] == "!timer":
			if splits.size() > 0:
				if splits[1] == "true":
					main.get_node("WaveTimer").paused = false
					printout("wave timer is unpaused")
				elif splits[1] == "false":
					main.get_node("WaveTimer").paused = true
					printout("wave timer is paused")
		
		elif splits[0] == "!toggle":
			if splits[1] == "humans":
				if main.get_node("HumanManager").process_mode == Node.PROCESS_MODE_PAUSABLE:
					printout("humans has been disabled")
					main.get_node("HumanManager").process_mode = Node.PROCESS_MODE_DISABLED
					main.get_node("HumanManager").hide()
				else:
					printout("humans has been enabled")
					main.get_node("HumanManager").process_mode = Node.PROCESS_MODE_PAUSABLE
					main.get_node("HumanManager").show()
			
			elif splits[1] == "rats":
				if main.get_node("RatManager").process_mode == Node.PROCESS_MODE_PAUSABLE:
					printout("rats has been disabled")
					main.get_node("RatManager").process_mode = Node.PROCESS_MODE_DISABLED
					main.get_node("RatManager").hide()
				else:
					printout("rats has been enabled")
					main.get_node("RatManager").process_mode = Node.PROCESS_MODE_PAUSABLE
					main.get_node("RatManager").show()
		
		
		#quitgame
		if splits[0] == "!quitgame":
			get_tree().quit()
			
		
	else:
		richtextlabel.text += "\n [b]" + new_text + '[/b]'
