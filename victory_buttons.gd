extends CanvasLayer



func _on_visibility_changed() -> void:
	if visible == true:
		create_tween().tween_property($Panel, "self_modulate", Color(0,0,0,1),2)
		create_tween().tween_property($Panel/Label, "self_modulate", Color(1,1,1,1),2)
		create_tween().parallel().tween_property($Panel/MainMenu, "self_modulate",Color(1,1,1,1),2)


func _on_main_menu_pressed() -> void:
	$Panel.self_modulate = Color(0,0,0,0)
	$Panel/Label.self_modulate = Color(1,1,1,0)
	$Panel/MainMenu.self_modulate = Color(1,1,1,0)
	visible = false
	get_node("../Buttons").start2.emit("MainMenu")
