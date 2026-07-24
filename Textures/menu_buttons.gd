extends CanvasLayer

signal start

func buttonpass():
	$Click.play()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for button in get_children(true):
		if button.is_class("Button"):
			button.button_down.connect(buttonpass)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	$Title.modulate.a = move_toward($Title.modulate.a, 1, delta)
	$BlackScreen.modulate.a = move_toward($BlackScreen.modulate.a, 0, delta * 0.1)


func _on_new_game_button_down() -> void:
	start.emit("StartGame")


func _on_exit_button_down() -> void:
	get_tree().quit()


func _on_settings_button_down() -> void:
	get_tree().root.get_node("Main/Settings").visible = true


func _on_credits_button_down() -> void:
	get_node("CreditScreen").visible = true
