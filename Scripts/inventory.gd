extends CanvasLayer

@warning_ignore("unused_signal")
signal newtool
@warning_ignore("unused_signal")
signal attname

var current_tool: Node3D = null

@onready var main:Node = get_tree().root.get_child(0)
@onready var container: = $Panel/ToolList/VSplitContainer
@onready var scontainer: = $Panel/StatList/VSplitContainer
@onready var acontainer: = $Panel/AttList/FlowContainer
@onready var viewport: SubViewport = $SubViewport
@onready var attbuttons: = $Panel/AttButtons

var game_ready:bool = false

var lastrot: Vector3 = Vector3(0,0,0)

#add a new stat label
func add_stat(stat: String) -> void:
	var button:Label = scontainer.get_node("ButtonTemp").duplicate()
	scontainer.add_child(button)
	button.text = stat.capitalize()
	button.name = stat.capitalize()
	button.get_node("Text2").text = str($SubViewport/Preview.get(stat))
	if $SubViewport/Preview.get(stat) is float:
		button.get_node("Text2").text = str(snapped($SubViewport/Preview.get(stat),0.1))
	button.show()

func att_button_click(att_name: String):
	main.get_node("Click").play()
	get_node("SubViewport/Preview/GunAnimate/Gun/GunModel").attachment_change.emit(att_name, true)
	current_tool.get_node("GunAnimate/Gun/GunModel").attachment_change.emit(att_name, true)

func button_click(selfbutton: Button, tool: Node):
	
	#unselect other buttons
	for button in $Panel/ToolList/VSplitContainer.get_children():
		if button != selfbutton:
			button.button_pressed = false
	
	#put the weapon's model
	if has_node("SubViewport/Preview"):
		lastrot = $SubViewport/Preview.rotation
		$SubViewport/Preview.name = "deletetis"
		$SubViewport/deletetis.free()
		var preview = tool.duplicate()
		$SubViewport.add_child(preview, true)
		#preview.reparent($SubViewport)
		preview.name = "Preview"
		preview.rotation = lastrot
	else:
		var preview = tool.duplicate()
		$SubViewport.add_child(preview, true)
		preview.name = "Preview"
		preview.rotation = Vector3(0,deg_to_rad(-90),0)
	
	
	#if a gun
	if has_node("SubViewport/Preview/GunAnimate"):
		for button in scontainer.get_children():
			if button.text != "":
				button.queue_free()
		
		#add stats
		add_stat("damage")
		add_stat("damagemin")
		add_stat("firerate")
		add_stat("fullauto")
		add_stat("accuracy")
		add_stat("aim_speed")
		add_stat("pellets")
		add_stat("ammo_type")
		add_stat("capacity")
		add_stat("melee_damage")
		add_stat("melee_cooldown")
		
		#disable smoke and arms
		get_node("SubViewport/Preview/GunAnimate/Gun/Smoke").hide()
		get_node("SubViewport/Preview/GunAnimate/Gun/GunModel").find_child("LeftArm",true).hide()
		get_node("SubViewport/Preview/GunAnimate/Gun/GunModel").find_child("RightArm",true).hide()
	
	#offset the weapon's models
	get_node("SubViewport/Preview/GunAnimate/Gun/GunModel").scale = Vector3.ONE
	get_node("SubViewport/Preview/GunAnimate/Gun/GunModel").position = Vector3.ZERO
	
	#replace the tool in player's backpack
	
	var old_tool:Node3D = main.get_node("Character/Backpack").get_child(0)
	#main.get_node("Character/Storage")
	old_tool.queue_free()
	var ctool = tool.duplicate()
	current_tool = ctool
	get_node("../Character/Backpack").add_child(ctool)
	get_node("../Character/Backpack").move_child(ctool,0)
	ctool.get_node("GunAnimate/Gun/Smoke").restart()
	ctool.get_node("GunAnimate/Gun/Smoke").emitting = false
	
	#add attachment buttons
	for attbutton in acontainer.get_children():
		if attbutton.name != "ButtonTemp":
			attbutton.queue_free()
	if has_node("SubViewport/Preview/GunAnimate/Gun/GunModel/Attachments"):
		var attachs = get_node("SubViewport/Preview/GunAnimate/Gun/GunModel/Attachments")
		for attach in attachs.get_children():
			#current_tool.get_node("GunAnimate/Gun/GunModel").attachment_change.emit(attach.name, false)
			var attbutton = acontainer.get_node("ButtonTemp").duplicate()
			acontainer.add_child(attbutton)
			attbutton.get_node("Label").text = attach.name
			attbutton.name = attach.name
			attbutton.show()
			attbutton.button_down.connect(att_button_click.bind(attach.name))
			get_node("SubViewport/Preview/GunAnimate/Gun/GunModel").attachment_change.emit(attach.name, false)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.is_action_pressed("aim"):
			if $Panel.visible == true and has_node("SubViewport/Preview"):
				$SubViewport/Preview.rotation.y += event.relative.x / 200
				$SubViewport/Preview.rotation.x += event.relative.y / 200
				
				#rotate the attachment buttons
				#if has_node("SubViewport/Preview/GunAnimate/Gun/GunModel/Attachments"):
					#var attachs = get_node("SubViewport/Preview/GunAnimate/Gun/GunModel/Attachments")
					#for attbutton in attbuttons.get_children():
						#var attach = attachs.get_node(str(attbutton.name))
						#if attach != null:
							#attbutton.position = $SubViewport/Camera3D.unproject_position(attach.position)
							
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if has_node("SubViewport/Preview"):
				get_node("SubViewport/Preview").scale *= 1.1
		
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if has_node("SubViewport/Preview"):
				get_node("SubViewport/Preview").scale /= 1.1

func _ready() -> void:
	game_ready = true
	for item in main.get_node("Character/Storage").get_children():
		var button:Button = container.get_node("ButtonTemp").duplicate()
		container.add_child(button)
		button.text = item.actual_name
		button.show()
		button.button_down.connect(button_click.bind(button, item))

func _on_newtool(item: Node) -> void:
	if game_ready == true:
		var button:Button = container.get_node("ButtonTemp").duplicate()
		container.add_child(button)
		button.text = item.actual_name
		button.show()
		button.button_down.connect(button_click.bind(button, item))


func _on_attname(att: String, name: String) -> void:
	print(att)
	if $Panel/AttList/FlowContainer.has_node(att):
		acontainer.get_node(att).get_node("NameLabel").text = name
