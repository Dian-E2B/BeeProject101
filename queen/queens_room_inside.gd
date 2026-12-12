extends Node2D
@onready var feedtrigger: Area2D = $Feedtrigger
@onready var feedprompt: Label = $Feedprompt
@onready var feedinput: CanvasLayer = $FeedInput
@onready var cancelbutton: Button = $FeedInput/Panel/MarginContainer/HBoxContainer/cancelbutton
@onready var feedbutton: Button = $FeedInput/Panel/MarginContainer/HBoxContainer/feedbutton

var player_near_queen := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	feedprompt.hide()
	feedtrigger.body_entered.connect(_on_body_entered)
	feedtrigger.body_exited.connect(_on_body_exited)
	cancelbutton.pressed.connect(func(): feedinput.hide())
	feedbutton.pressed.connect(func(): _on_feed_button_pressed())

func _process(delta: float) -> void:
	if player_near_queen and Input.is_action_just_pressed("interact"):
		_feed_queen()
		
func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		player_near_queen = true
		feedprompt.show()
		
func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		player_near_queen = false
		feedprompt.hide()
		
func _feed_queen() -> void:
	feedinput.show()
	
func _on_feed_button_pressed() -> void:
	if not NetworkManager.is_authenticated:
		push_warning("Can't save: not authenticated")
		return

# Called every frame. 'delta' is the elapsed time since the previous frame.
