extends Node3D

signal attachment_change

#@export var bayonet: String = "None"
#@export var barrel: String = "Default"
#var ammo = "Buckshot"

func _on_attachment_change(att: String, change: bool) -> void:
	
	#$Receiver/MeshInstance3D2.mesh.material.set_shader_parameter("scope_texture", $Receiver/ScopeView.get_viewport().get_texture())
	#$Receiver/MeshInstance3D2.mesh.material.set_shader_parameter("reticle_texture", $Receiver/ReticleView.get_viewport().get_texture())
	#$Receiver/MeshInstance3D2.mesh.material.set_shader_parameter("scope_radius", 0.2)
	#print_debug($Receiver/MeshInstance3D2.mesh.material.get_shader_parameter("scope_texture"))
	
	var inv: CanvasLayer = get_tree().root.get_node("Main/Inventory")
	
	if change == true:
		if att == "Bayonet":
			if $Receiver/Bayonet.visible == true:
				$Receiver/Bayonet.hide()
				get_node("../../..").stat_change.emit("aimspeed", 1.2, "*")
				get_node("../../..").stat_change.emit("melee_damage", 1.0/4, "*")
				get_node("../../..").stat_change.emit("melee_cooldown", 1.0/2, "*")
				inv.attname.emit(att, "None")
			else:
				$Receiver/Bayonet.show()
				get_node("../../..").stat_change.emit("aimspeed", 1.0/1.2, "*")
				get_node("../../..").stat_change.emit("melee_damage", 4.0, "*")
				get_node("../../..").stat_change.emit("melee_cooldown", 2.0, "*")
				inv.attname.emit(att, "Bayonet")
		
		
		if att == "Stock":
			if $Receiver/Stock.visible == true:
				$Receiver/Stock.hide()
				get_node("../../..").stat_change.emit("recoil_frequency", 5.0, "*")
				get_node("../../..").stat_change.emit("gun_recoil_power", 10.0, "*")
				get_node("../../..").stat_change.emit("aimspeed", 1.3, "*")
				inv.attname.emit(att, "Sawn Off")
			else:
				$Receiver/Stock.show()
				get_node("../../..").stat_change.emit("recoil_frequency", 1.0/5.0, "*")
				get_node("../../..").stat_change.emit("gun_recoil_power", 1.0/10.0, "*")
				get_node("../../..").stat_change.emit("aimspeed", 1.0/1.3, "*")
				inv.attname.emit(att, "Default")
		
		if att == "Scope":
			if $Receiver/Scope.visible == true:
				$Receiver/Scope.hide()
				get_node("../../..").stat_change.emit("zoom", 1.0, "=")
				get_node("../../..").stat_change.emit("aimspeed", 1.3, "*")
				inv.attname.emit(att, "None")
			else:
				$Receiver/Scope.show()
				get_node("../../..").stat_change.emit("zoom", 2.0, "=")
				get_node("../../..").stat_change.emit("aimspeed", 1.0/1.3, "*")
				inv.attname.emit(att, "No.1 2x Scope")
		
		if att == "Barrel":
			if $Receiver/Barrel.visible == true: 
				$Receiver/Barrel.hide()
				$Receiver/Barrel2.show()
				get_node("../../..").stat_change.emit("aimspeed", 1.0/1.5, '*')
				get_node("../../..").stat_change.emit("melee_cooldown", 1.25, '*')
				get_node("../../..").stat_change.emit("recoil_frequency", 1.0/2, "*")
				get_node("../../..").stat_change.emit("accuracy", 2.0, "*")
				get_node("../../..").stat_change.emit("velocity", 2.0, "*")
				inv.attname.emit(att, "Extended")
			else:
				$Receiver/Barrel.show()
				$Receiver/Barrel2.hide()
				get_node("../../..").stat_change.emit("aimspeed", 1.5, '*')
				get_node("../../..").stat_change.emit("melee_cooldown", 1.0/1.25, '*')
				get_node("../../..").stat_change.emit("recoil_frequency", 2.0, "*")
				get_node("../../..").stat_change.emit("accuracy", 1/2.0, "*")
				get_node("../../..").stat_change.emit("velocity", 1/2.0, "*")
				inv.attname.emit(att, "Default")
	
	else:
		if att == "Barrel":
			inv.attname.emit(att, "Default")
		if att == "Stock":
			inv.attname.emit(att, "Default")
		if att == "Bayonet":
			inv.attname.emit(att, "None")
		if att == "Scope":
			inv.attname.emit(att, "None")


func _on_animation_started(anim_name: StringName) -> void:
	if anim_name == "Fire":
		await create_tween().tween_interval(0.5).finished
		$CycleSound.play()
	if anim_name == "MidReload":
		await create_tween().tween_interval(0.2).finished
		$LoadSound.play()
	if anim_name == "FinishReload":
		await create_tween().tween_interval(0.5).finished
		$CycleSound.play()
