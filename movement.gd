extends Node

@export var max_speed: float = 7.0
@export var acceleration: float = 45.0
@export var friction: float = 40.0
@export var gravity: float = 24.0

var body: CharacterBody3D
var sprite: Sprite3D
var move_dir: Vector3 = Vector3.ZERO
var last_dir: Vector3 = Vector3.RIGHT

var anim_timer: float = 0.0
var walk_frames: Array = []
var current_frame: int = 0

func setup(target_body: CharacterBody3D) -> void:
	body = target_body
	if body.get_node_or_null("CollisionShape3D") == null:
		var col := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.28
		cap.height = 1.1
		col.shape = cap
		col.position = Vector3(0, 0.55, 0)
		body.add_child(col)

	walk_frames = [
		_bake_frame(0, 0),
		_bake_frame(-4, 4),
		_bake_frame(0, 0),
		_bake_frame(4, -4)
	]

	sprite = Sprite3D.new()
	sprite.texture = walk_frames.front()
	sprite.pixel_size = 0.025
	sprite.centered = false
	sprite.offset = Vector2(-24, 0)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.shaded = true
	body.add_child(sprite)

func step_movement(delta: float, is_dashing: bool) -> void:
	if not body:
		return
	if not body.is_on_floor():
		body.velocity.y -= gravity * delta

	if not is_dashing:
		var input_x := float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
		var input_z := float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
		move_dir = Vector3(input_x, 0.0, input_z).normalized()

		if move_dir != Vector3.ZERO:
			last_dir = move_dir
			body.velocity.x = move_toward(body.velocity.x, move_dir.x * max_speed, acceleration * delta)
			body.velocity.z = move_toward(body.velocity.z, move_dir.z * max_speed, acceleration * delta)
		else:
			body.velocity.x = move_toward(body.velocity.x, 0.0, friction * delta)
			body.velocity.z = move_toward(body.velocity.z, 0.0, friction * delta)

	body.move_and_slide()
	_animate_legs(delta)

func _animate_legs(delta: float) -> void:
	if not sprite or not body:
		return
	if abs(move_dir.x) > 0.05:
		sprite.flip_h = (move_dir.x < 0.0)

	var flat_speed := Vector2(body.velocity.x, body.velocity.z).length()
	if flat_speed > 0.3:
		anim_timer += delta * (flat_speed * 1.8)
		var next_frame := int(anim_timer) % walk_frames.size()
		if next_frame != current_frame:
			current_frame = next_frame
			sprite.texture = walk_frames[current_frame]
		sprite.position.y = 0.05 if (current_frame % 2 == 1) else 0.0
	else:
		anim_timer = 0.0
		if current_frame != 0:
			current_frame = 0
			sprite.texture = walk_frames.front()
		sprite.position.y = 0.0

func _bake_frame(left_leg_dx: int, right_leg_dx: int) -> ImageTexture:
	var img := Image.create(48, 56, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out := Color(0.08, 0.07, 0.10)

	var ly := 41 - int(abs(left_leg_dx) / 2.0)
	_rect(img, Rect2i(19 + left_leg_dx, ly, 5, 13), Color(0.22, 0.16, 0.12), out)

	var ry := 41 - int(abs(right_leg_dx) / 2.0)
	_rect(img, Rect2i(25 + right_leg_dx, ry, 5, 13), Color(0.34, 0.24, 0.16), out)

	var cape_sway := -1 if left_leg_dx != 0 else 0
	_rect(img, Rect2i(13 + cape_sway, 22, 13, 22), Color(0.72, 0.14, 0.16), out)

	_rect(img, Rect2i(18, 21, 14, 21), Color(0.48, 0.54, 0.62), out)
	img.fill_rect(Rect2i(20, 23, 9, 10), Color(0.68, 0.74, 0.82))
	img.fill_rect(Rect2i(18, 37, 14, 3), Color.GOLD)

	_rect(img, Rect2i(19, 8, 12, 13), Color(0.62, 0.68, 0.76), out)
	img.fill_rect(Rect2i(24, 13, 6, 3), Color(0.10, 0.12, 0.16))
	_rect(img, Rect2i(22, 4, 7, 4), Color(0.85, 0.16, 0.18), out)

	return ImageTexture.create_from_image(img)

func _rect(img: Image, r: Rect2i, fill_c: Color, out_c: Color) -> void:
	img.fill_rect(Rect2i(r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2), out_c)
	img.fill_rect(r, fill_c)
