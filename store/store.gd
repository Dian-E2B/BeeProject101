extends Area2D

signal interacted
signal player_left
var player_near := false
@onready var store_prompt: Label = $StorePrompt
func _ready() -> void:
	store_prompt.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body is CharacterBody2D:
		player_near = true
		store_prompt.visible = true

func _on_body_exited(body: Node) -> void:
	if body is CharacterBody2D:
		player_near = false
		store_prompt.visible = false
		player_left.emit()

func _process(_delta: float) -> void:
	if player_near and Input.is_action_just_pressed("interact"):
		interacted.emit()
