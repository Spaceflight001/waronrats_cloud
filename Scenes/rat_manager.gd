extends Node3D

var thread: Thread

var grid:Array = []
var runframes:int = 0

var current_p: int = 0

const killcolor:Color = Color(0.8,0,0)

@onready var main:Node = get_tree().root.get_child(0)
@onready var character: CharacterBody3D = main.find_child("Character")

func pathfind(rat: Node3D) -> void:
	var dist:float = rat.position.distance_squared_to(character.position)
	#if dist > 2:
	var distmult:float = dist*0.15
	distmult = clampf(distmult, 0, 30)/30
	
	var pathfind_agent:NavigationAgent3D = rat.get_node("NavigationAgent")
	pathfind_agent.target_position = character.position+(rat.add_target_position)*distmult
	rat.target_position = pathfind_agent.get_next_path_position()

func move_rat(rat: Node3D, delta: float) -> void:
	#var dist = 0.1
	
	#rat.transform = rat.transform.interpolate_with(rat.transform.looking_at(character.position + (rat.add_target_position)*distmult), 0.25)
	#if rat.position.distance_squared_to(rat.target_position) > 1:
	rat.transform = rat.transform.interpolate_with(rat.transform.looking_at(rat.target_position), 0.25)
	
	rat.rotation.x = 0
	rat.rotation.z = 0
	
	
	if rat.last_action > 1:
		rat.position += -rat.global_basis.z*15*delta

func check_death(rat: Node3D) -> void:
	if rat.health <= 0:
		if rat.kill_credit == character:
			main.feed.emit("KILLED RAT", killcolor, 100)
			main.get_node("Killmarker").play()
		
		#rat.queue_free()
		rat.health = 100
		rat.position = Vector3(-160,-0.8,17)

func check_collider(rat: Node3D) -> void:
	var fd:RayCast3D = rat.get_node("FrontDetector")
	var collider = fd.get_collider()
	if collider:
		if collider.name == "Character":
			main.get_node("Buttons/Sideblack").modulate.a = 1
			var choose:int = randi_range(1,2)
			if choose == 1:
				collider.say.emit("Hurt 1")
			elif choose == 2:
				collider.say.emit("Hurt 2")
				
			rat_bite(collider, rat)
		else:
			rat.position += rat.global_basis.z*(1.0 - fd.get_collision_point().distance_to(rat.position))
			rat.rotate(Vector3.UP, randf()-0.5*TAU)
			
			if collider.name.begins_with("Door") and rat.last_action > 1:
				rat.last_action = 0
				collider.damage.emit(2)
				collider.apply_impulse(position, position.direction_to(collider.position)*20)

#func rat_attack(target)

func rat_bite(target: Node, rat: Node3D) -> void:
	if rat.last_action > 1:
		rat.last_action = 0
		target.health -= 10
		rat.get_node("BiteSound").play(0.35)

func operate(delta: float) -> void:
	
	for rat in get_children():
		
		#if grid.has(Vector3i(rat.position)):
			#rat.add_target_position *= 1.1
		#else:
			#rat.add_target_position *= 0.9
		
		#grid.append(Vector3i(rat.position))
		
		move_rat(rat, delta)
		check_death(rat)
		check_collider(rat)
	
	#thread.wait_to_finish()

func _ready() -> void:
	thread = Thread.new()

func _process(delta: float) -> void:
	runframes += 1
	
	var to_pathfind: Node3D = get_child(current_p)
	if  to_pathfind:
		#print_debug(current_p)
		pathfind(to_pathfind)
		current_p += 1
	else:
		current_p = 0
	
	#make the rats move away from each other
	if runframes % 3:
		thread.start(_process)
		
		grid.clear()
		operate(delta)
		thread.wait_to_finish()

func _exit_tree() -> void:
	thread.wait_to_finish()
