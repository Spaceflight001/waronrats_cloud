extends Node3D

var cooldown1: float = -10.0
var cooldown2: float = -20.0

func play_random() -> void:
	var sound:AudioStreamPlayer3D = $Ambient.get_children().pick_random()
	var soundclone:AudioStreamPlayer3D = sound.duplicate()
	
	var randx:float = randi_range(-10,10)*100
	var randz:float = randi_range(-10,10)*100
	
	get_tree().root.get_child(0).add_child(soundclone, true)
	soundclone.global_position = Vector3(randx,0,randz)
	soundclone.play()
	await create_tween().tween_interval(soundclone.stream.get_length()).finished
	soundclone.queue_free()


func _process(delta: float) -> void:
	cooldown1 += delta
	cooldown2 += delta
	
	if cooldown1 > 0:
		cooldown1 = -10 + randf()*3
		play_random()
	
	if cooldown2 > 0:
		cooldown2 = -20 + randf()*10
		play_random()
