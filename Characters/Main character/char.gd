extends CharacterBody2D

signal interact_requested

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
const SPEED := 100.0
var movement_locked := false

func set_movement_locked(locked: bool) -> void:
	movement_locked = locked
	if locked:
		velocity = Vector2.ZERO

func _ready() -> void:
	_apply_character_style()
	anim.play("idle_down")

func _apply_character_style() -> void:
	var style_name := GameManager.character_style
	if not ["Alex", "Adam", "Amelia", "Bob"].has(style_name):
		style_name = "Alex"

	var atlas_texture: Texture2D = load("res://Characters/Characters_free/%s_16x16.png" % style_name)
	if atlas_texture == null:
		push_warning("Could not load character texture for %s; keeping the default sprite." % style_name)
		return

	var frames := anim.sprite_frames.duplicate(true) as SpriteFrames
	for animation_name in frames.get_animation_names():
		for frame_index in range(frames.get_frame_count(animation_name)):
			var original = frames.get_frame_texture(animation_name, frame_index)
			if original is AtlasTexture:
				var replacement := original.duplicate() as AtlasTexture
				replacement.atlas = atlas_texture
				frames.set_frame(
					animation_name,
					frame_index,
					replacement,
					frames.get_frame_duration(animation_name, frame_index)
				)
	anim.sprite_frames = frames

func _physics_process(_delta: float) -> void:
	if movement_locked:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var direction := Input.get_vector("ml", "mr", "mu", "md")
	if direction.length() > 0.0:
		velocity = direction * SPEED
		if absf(direction.x) > absf(direction.y):
			anim.play("walk_right" if direction.x > 0.0 else "walk_left")
		else:
			anim.play("walk_down" if direction.y > 0.0 else "walk_up")
	else:
		velocity = Vector2.ZERO
		if anim.animation.begins_with("walk"):
			var idle := "idle_down"
			if anim.animation.ends_with("left"):
				idle = "idle_left"
			elif anim.animation.ends_with("right"):
				idle = "idle_right"
			elif anim.animation.ends_with("up"):
				idle = "idle_up"
			anim.play(idle)
	move_and_slide()

func _input(event: InputEvent) -> void:
	if movement_locked:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			interact_requested.emit()
			get_viewport().set_input_as_handled()
