extends CanvasLayer

@onready var main:Node = get_tree().root.get_child(0)
var isready = false

func _on_visibility_changed() -> void:
	#var keynames = main.Settings.keys()
	if isready == true:
		
		if visible == true:
			for setting in $ScrollContainer2/VSplitContainer.get_children():
				if setting.has_node("ValueLabel"):
					setting.get_node("ValueLabel").text = str(main.Settings[setting.name])
					
					if setting.has_node("Slider"):
						setting.get_node("Slider").value = main.Settings[setting.name]
					if setting.has_node("CheckBox"):
						setting.get_node("CheckBox").button_pressed = main.Settings[setting.name]
	
		if visible == false:
			var config = ConfigFile.new()
			var err = config.load("res://settings.cfg")
			if err != OK:
				return
			
			for section in config.get_sections():
				for key in config.get_section_keys(section):
					
					var keyvalue
					
					var setting = $ScrollContainer2/VSplitContainer.get_node(key)
					if setting:
						if setting.has_node("Slider"):
							keyvalue = setting.get_node("Slider").value
						if setting.has_node("CheckBox"):
							keyvalue = setting.get_node("CheckBox").button_pressed
		
					
					config.set_value(section, key, keyvalue)
			
			config.save("res://settings.cfg")



func _ready() -> void:
	isready = true

func _input(event: InputEvent) -> void:
	if event.is_action("escape"):
		visible = false

func _on_sensitivity_changed(value: float) -> void:
	main.Settings["Sensitivity"] = value
	$ScrollContainer2/VSplitContainer/Sensitivity/ValueLabel.text = str(value)

func _on_aim_sens_mult_changed(value: float) -> void:
	main.Settings["AimSensMult"] = value
	$ScrollContainer2/VSplitContainer/AimSensMult/ValueLabel.text = str(value)

func _on_button_button_down() -> void:
	visible = false

func _on_3d_scaling_changed(value: float) -> void:
	main.Settings["RenderResolution"] = value
	get_tree().root.scaling_3d_scale = value
	$ScrollContainer2/VSplitContainer/RenderResolution/ValueLabel.text = str(value)

func _on_fog_toggled(toggled_on: bool) -> void:
	main.Settings["Fog"] = toggled_on
	main.get_node("Environment").environment.fog_enabled = toggled_on


func _on_shadow_toggled(toggled_on: bool) -> void:
	main.Settings["Shadows"] = toggled_on
	for light in main.find_children("*"):
		if light.is_class("Light3D"):
			print_debug("true is lifht 3d " + light.name)
			light.set_shadow(toggled_on)
