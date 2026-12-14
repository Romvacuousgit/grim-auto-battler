extends Node
## Scene flow and the live run.

const MENU := "res://presentation/screens/main_menu.tscn"
const CLASS_SELECT := "res://presentation/screens/class_select.tscn"
const STARTER := "res://presentation/screens/starter.tscn"
const MAP := "res://presentation/screens/map_screen.tscn"
const BOARD := "res://presentation/screens/board_screen.tscn"
const SHOP := "res://presentation/screens/shop_screen.tscn"
const WAYSIDE := "res://presentation/screens/wayside.tscn"
const BATTLE := "res://presentation/screens/battle.tscn"
const CREDITS := "res://presentation/screens/credits.tscn"

var run: RunState = null
var tempo: float = 1.0


func prepare(seed_value: int) -> void:
	var chosen := seed_value if seed_value != 0 else 1
	run = RunState.new_run(chosen)
	tempo = 1.0
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false


func go_menu() -> void:
	run = null
	tempo = 1.0
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU)


func go_class_select() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(CLASS_SELECT)


func go_starter() -> void:
	get_tree().change_scene_to_file(STARTER)


func go_map() -> void:
	get_tree().change_scene_to_file(MAP)


func go_board() -> void:
	get_tree().change_scene_to_file(BOARD)


func go_shop() -> void:
	get_tree().change_scene_to_file(SHOP)


func go_wayside() -> void:
	get_tree().change_scene_to_file(WAYSIDE)


func go_battle() -> void:
	get_tree().paused = false
	Engine.time_scale = tempo
	get_tree().change_scene_to_file(BATTLE)


func go_credits() -> void:
	get_tree().change_scene_to_file(CREDITS)


func follow_phase() -> void:
	if run == null:
		go_menu()
		return
	match run.phase:
		"starter":
			go_starter()
		"opening", "fight", "pvp_fight":
			go_battle()
		"prep", "board", "upgrade":
			go_board()
		"shop":
			go_shop()
		"reward", "rest", "trainer", "skill_pick", "special", "mystery", "victory", "defeat":
			go_wayside()
		_:
			go_map()
