extends CanvasLayer

signal closed

func _ready() -> void:
	visible = false

func open() -> void:
	visible = true

func close() -> void:
	visible = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
