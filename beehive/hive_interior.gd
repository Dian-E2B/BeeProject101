extends Node2D

const SEED_RESOURCES := {
	"Common": preload("res://seeds/common.tres"),
	"Uncommon": preload("res://seeds/uncommon.tres"),
	"Rare": preload("res://seeds/rare.tres"),
	"Epic": preload("res://seeds/epic.tres"),
	"Legendary": preload("res://seeds/legendary.tres"),
	"Mythical": preload("res://seeds/mythical.tres"),
}

@export var exit_prompt_text: String = "Exit Hive [E]"

@onready var player = $Player
@onready var exit_area = $ExitPortal
@onready var exit_prompt = $ExitPortal/PromptExit
@onready var queen_area: Area2D = $Queen_input
@onready var queen_prompt: Label = $Queen_input/QueenLabelEnterPrompt
@onready var move_ui = $MoveUi
@onready var store = $Store
@onready var market = $Market
@onready var camera: Camera2D = $Camera2D
@onready var ant_working: AnimatedSprite2D = $AntWorking
@onready var ant_working_2: AnimatedSprite2D = $AntWorking2
@onready var ant_working_area: Area2D = $AntWorking/Area2D
@onready var ant_working_bubble: Panel = $AntWorking/Panel

var player_near_exit := false
var player_near_queen_door := false
var is_transitioning := false
var honey := 5000
var crops_held := 0
var crops_value := 0
var seeds: Dictionary = {}
var selected_seed: SeedData
var store_entered := false;

func _ready() -> void:
	_inititalize()

	if exit_prompt:
		exit_prompt.visible = false
		exit_prompt.text = exit_prompt_text


	if exit_area:
		exit_area.body_entered.connect(_on_exit_body_entered)
		exit_area.body_exited.connect(_on_exit_body_exited)
	
	ant_working_area.body_entered.connect(_ant_talking.bind(true))
	ant_working_area.body_exited.connect(_ant_talking.bind(false))

	queen_area.body_entered.connect(_on_queen_door_body_entered)
	queen_area.body_exited.connect(_on_queen_door_body_exited)
	queen_prompt.visible = false


	# Connect inventory button on MoveUi if present (or hide if not used inside hive)
	if move_ui and move_ui.has_node("Inventory"):
		move_ui.get_node("Inventory").visible = false

	store.interacted.connect(_open_market)
	store.player_left.connect(_close_market_if_open)
	market.buy_requested.connect(_buy_seed)
	market.sell_requested.connect(_sell_all)
	market.closed.connect(_on_market_closed)

	if not NetworkManager.game_data_loaded.is_connected(_on_game_data_loaded):
		NetworkManager.game_data_loaded.connect(_on_game_data_loaded)
	if not NetworkManager.last_game_data.is_empty():
		_on_game_data_loaded(NetworkManager.last_game_data)
	
	# Fade in when entering the scene
	_fade_in()
	if is_instance_valid(camera) and is_instance_valid(player):
		camera.global_position = player.global_position
		camera.reset_physics_interpolation()

func _inititalize() -> void:
	ant_working.play("hammer101")
	ant_working_bubble.visible = false
	
	await get_tree().create_timer(1.0).timeout
	ant_working_2.play("hammer101")
	
	
func _physics_process(_delta: float) -> void:
	if is_instance_valid(camera) and is_instance_valid(player):
		camera.global_position = player.global_position

func _process(_delta: float) -> void:
	if not market.visible and player_near_queen_door and not is_transitioning and Input.is_action_just_pressed("interact"):
		_enter_queens_room()
	if not market.visible and player_near_exit and not is_transitioning and Input.is_action_just_pressed("interact"):
		_exit_to_world()

func _open_market() -> void:
	_refresh_market()
	market.open()
	player.set_physics_process(false)

func _close_market_if_open() -> void:
	if market.visible:
		market.close()

func _on_market_closed() -> void:
	player.set_physics_process(true)

func _on_game_data_loaded(data: Dictionary) -> void:
	honey = int(data.get("honey", honey))
	crops_held = int(data.get("crops_held", crops_held))
	crops_value = int(data.get("crops_value", crops_value))

	var saved_seeds: Variant = data.get("seeds", {})
	if saved_seeds is Dictionary:
		seeds.clear()
		for seed_name in saved_seeds:
			for rarity in SEED_RESOURCES:
				if rarity.to_lower() == str(seed_name).to_lower():
					seeds[SEED_RESOURCES[rarity]] = int(saved_seeds[seed_name])
					break

	if market.is_node_ready():
		_refresh_market()

func _buy_seed(seed_data: SeedData) -> void:
	if honey < seed_data.price:
		return

	honey -= seed_data.price
	seeds[seed_data] = seeds.get(seed_data, 0) + 1
	selected_seed = seed_data
	_save_game_data()
	_refresh_market()

func _sell_all() -> void:
	if crops_value <= 0:
		return

	honey += crops_value
	crops_held = 0
	crops_value = 0
	_save_game_data()
	_refresh_market()

func _refresh_market() -> void:
	var planting := "none"
	if selected_seed != null:
		planting = "%s x%d" % [selected_seed.rarity, seeds.get(selected_seed, 0)]
	market.update_info(crops_held, crops_value, planting)

func _save_game_data() -> void:
	var seed_counts := {}
	for seed_data in seeds:
		if seed_data is SeedData:
			seed_counts[seed_data.rarity.to_lower()] = seeds[seed_data]

	var game_data: Dictionary = NetworkManager.last_game_data.duplicate(true)
	game_data["honey"] = honey
	game_data["seeds"] = seed_counts
	game_data["crops_held"] = crops_held
	game_data["crops_value"] = crops_value
	NetworkManager.last_game_data = game_data
	NetworkManager.save_game(game_data)

func _on_exit_body_entered(body: Node) -> void:
	if body == player or body is CharacterBody2D:
		player_near_exit = true
		if exit_prompt:
			exit_prompt.visible = true

func _on_exit_body_exited(body: Node) -> void:
	if body == player or body is CharacterBody2D:
		player_near_exit = false
		if exit_prompt:
			exit_prompt.visible = false

func _on_queen_door_body_entered(body: Node) -> void:
	if body == player:
		player_near_queen_door = true
		queen_prompt.visible = true

func _on_queen_door_body_exited(body: Node) -> void:
	if body == player:
		player_near_queen_door = false
		queen_prompt.visible = false

func _enter_queens_room() -> void:
	is_transitioning = true
	var fade_rect = $FadeLayer/ColorRect
	if fade_rect:
		fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		var tween = create_tween()
		tween.tween_property(fade_rect, "modulate:a", 1.0, 0.3)
		await tween.finished

	var error := get_tree().change_scene_to_file("res://scenes/Queens_room_inside.tscn")
	if error != OK:
		is_transitioning = false
		push_error("Could not open Queen's Room: %s" % error_string(error))

func _exit_to_world() -> void:
	if is_transitioning:
		return
	is_transitioning = true
	
	# Fade out then change scene back to world
	var tween = create_tween()
	var fade_rect = $FadeLayer/ColorRect
	if fade_rect:
		fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		tween.tween_property(fade_rect, "modulate:a", 1.0, 0.3)
		await tween.finished
	
	get_tree().change_scene_to_file("res://scenes/world.tscn")

func _fade_in() -> void:
	var fade_rect = $FadeLayer/ColorRect
	if fade_rect:
		fade_rect.modulate.a = 1.0
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tween = create_tween()
		tween.tween_property(fade_rect, "modulate:a", 0.0, 0.3)


func _ant_talking(body: Node2D, entered: bool) -> void:
	var labelthis = $AntWorking2/Panel/Label
	if body == player:
		if entered:
			ant_working_bubble.visible = true
			labelthis.visible = true
		else:
			ant_working_bubble.visible = false
			labelthis.visible = false
	
