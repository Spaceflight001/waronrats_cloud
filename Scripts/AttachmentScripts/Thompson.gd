extends Node3D

signal attachment_change

#@export var bayonet: String = "None"
#@export var barrel: String = "Default"
var bolt: String = "Heavy"


func _on_attachment_change(att: String, change: bool) -> void:
	
	var inv: CanvasLayer = get_tree().root.get_node("Main/Inventory")
	
	if change == true:
		
		if att == "Stock":
			if $Receiver/Stock.visible == true:
				$Receiver/Stock.hide()
				get_node("../../..").stat_change.emit("aimspeed", 1.5, "*")
				get_node("../../..").stat_change.emit("gun_recoil_power", 5.0 , "*")
				get_node("../../..").stat_change.emit("recoil_frequency", 1.25, "*")
				inv.attname.emit(att, "None")
			else:
				$Receiver/Stock.show()
				get_node("../../..").stat_change.emit("aimspeed", 1.0/1.5, "*")
				get_node("../../..").stat_change.emit("gun_recoil_power", 1.0/5.0 , "*")
				get_node("../../..").stat_change.emit("recoil_frequency", 1.0/1.25, "*")
				inv.attname.emit(att, "Stock")
		
		
		if att == "Bolt":
			if bolt == "Heavy":
				bolt = "Light"
				get_node("../../..").stat_change.emit("firerate", 1.5, "*")
				get_node("../../..").stat_change.emit("recoil_frequency", 1.1, "*")
				inv.attname.emit(att, "Light")
			else:
				bolt = "Heavy"
				get_node("../../..").stat_change.emit("firerate", 1.0/1.5, "*")
				get_node("../../..").stat_change.emit("recoil_frequency", 1.0/1.1, "*")
				inv.attname.emit(att, "Heavy")
	
	else:
		if att == "Stock":
			inv.attname.emit(att, "Stock")
		if att == "Bolt":
			inv.attname.emit(att, "Heavy")


func _on_animation_player_animation_started(anim_name: StringName) -> void:
	if anim_name == "Reload":
		await create_tween().tween_interval(0.7).finished
		$MagRelease.play()
		await create_tween().tween_interval(2.2).finished
		$MagRelease.play()
		await create_tween().tween_interval(0.3).finished
		$MagInsert.play()
