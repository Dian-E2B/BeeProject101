extends CharacterBody2D

const SPEED := 200.0
const FACING_DEADZONE := 0.2

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

# Tweak these numbers until idle and walk look the same size
const ANIM_SCALES := {
	"idle": Vector2(1.005,1.518),
	"walk": Vector2(0.983, 1.356),
}

# Optional: shift the sprite if the feet jump when switching
const ANIM_OFFSETS := {
	#"idle": Vector2(0, 0),
	#"walk": Vector2(0, 0),
}

var is_walking := false

func _ready() -> void:
	_stop_walk()

func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
        "ui_down"
	)

	var movement := Vector2(direction.x, direction.y * 0.5)

	if movement.length() > 0.0:
		movement = movement.normalized()

	velocity = movement * SPEED

	move_and_slide()

	# Keep the current facing when the touch joystick is close to vertical.
	# Small thumb movements there can otherwise flip the bee every frame.
	if direction.x < -FACING_DEADZONE:
		sprite.flip_h = true
	elif direction.x > FACING_DEADZONE:
		sprite.flip_h = false

	# Walking animation
	if direction.length() > 0.0:
		if not is_walking:
			_start_walk()
	else:
		if is_walking:
			_stop_walk()

func _play_anim(anim_name: String) -> void:
	sprite.scale = ANIM_SCALES.get(anim_name, Vector2.ONE)
	sprite.offset = ANIM_OFFSETS.get(anim_name, Vector2.ZERO)
	#sprite.play(anim_name)

func _start_walk() -> void:
	is_walking = true
	_play_anim("walk")

func _stop_walk() -> void:
	is_walking = false
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		_play_anim("idle")
	else:
		sprite.stop()
		sprite.frame = 0
