extends CanvasLayer

@onready var main:Node = get_tree().root.get_child(0)

func _input(event: InputEvent) -> void:
	if event.is_action("escape"):
		visible = false

func _on_sensitivity_changed(value: float) -> void:
	main.Settings["Sensitivity"] = value
	$ScrollContainer2/VSplitContainer/Sensitivity/ValueLabel.text = str(value)

func _on_aim_sens_mult_changed(value: float) -> void:
	main.Settings["AimSensMult"] = value
	$ScrollContainer2/VSplitContainer/AimSensitivity/ValueLabel.text = str(value)

func _on_button_button_down() -> void:
	visible = false
