extends Node2D

@export var exit_prompt_text: String = "Exit Hive [E]"

@onready var player = $Player
@onready var exit_area = $ExitPortal
@onready var exit_prompt = $ExitPortal/Prompt
@onready var move_ui = $MoveUi

var player_near_exit := false
var is_transitioning := false

func _ready() -> void:
	if exit_prompt:
		exit_prompt.visible = false
		exit_prompt.text = exit_prompt_text
	
	if exit_area:
		exit_area.body_entered.connect(_on_exit_body_entered)
		exit_area.body_exited.connect(_on_exit_body_exited)
	
	# Connect inventory button on MoveUi if present (or hide if not used inside hive)
	if move_ui and move_ui.has_node("Inventory"):
		move_ui.get_node("Inventory").visible = false
	
	# Fade in when entering the scene
	_fade_in()

func _process(_delta: float) -> void:
	if player_near_exit and not is_transitioning and Input.is_action_just_pressed("interact"):
		_exit_to_world()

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
	
	get_tree().change_scene_to_file("res://world.tscn")

func _fade_in() -> void:
	var fade_rect = $FadeLayer/ColorRect
	if fade_rect:
		fade_rect.modulate.a = 1.0
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tween = create_tween()
		tween.tween_property(fade_rect, "modulate:a", 0.0, 0.3)
