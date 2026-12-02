extends CharacterBody3D

const MovementScript = preload("res://movement.gd")
const Popup3D = preload("res://damage_popup_3d.gd")

var hp: float = 120.0
var max_hp: float = 120.0
var mp: float = 100.0
var max_mp: float = 100.0
var attack_damage: float = 24.0

var mover: Node
var spring: SpringArm3D
var cam: Camera3D

var attack_cd: float = 0.0
var combo_step: int = 0
var combo_reset_t: float = 0.0
var invuln_t: float = 0.0
var dash_vel: Vector3 = Vector3.ZERO
var shake_t: float = 0.0
var base_cam_dist: float = 10.5
var arena_ref: Node3D

func _ready() -> void:
	mover = Node.new()
	mover.set_script(MovementScript)
	add_child(mover)
	mover.setup(self)

	spring = SpringArm3D.new()
	spring.spring_length = base_cam_dist
	spring.rotation_degrees = Vector3(-36.0, 0.0, 0.0)
	spring.position = Vector3(0, 0.8, 0)
	add_child(spring)

	cam = Camera3D.new()
	cam.fov = 40.0
	spring.add_child(cam)
	cam.make_current()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			base_cam_dist = clampf(base_cam_dist - 1.2, 5.0, 22.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			base_cam_dist = clampf(base_cam_dist + 1.2, 5.0, 22.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_do_attack()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			_do_attack()
		elif event.keycode == KEY_SPACE:
			_do_dash()

func _do_attack() -> void:
	if attack_cd > 0.0:
		return
	combo_step = (combo_step % 3) + 1
	combo_reset_t = 1.15
	attack_cd = 0.28
	var is_crit := (combo_step == 3)
	shake_t = 0.14 if is_crit else 0.06

	if arena_ref and mover:
		var dmg := attack_damage * (1.75 if is_crit else (1.0 + (combo_step - 1) * 0.2))
		arena_ref.apply_player_attack(position, mover.last_dir, 2.0, 2.5, dmg, is_crit, false)

func _do_dash() -> void:
	if mp < 15.0 or dash_vel.length() > 2.0 or not mover:
		return
	mp -= 15.0
	invuln_t = 0.30
	dash_vel = mover.last_dir * 20.0

func take_damage(dmg: float) -> void:
	if invuln_t > 0.0:
		return
	hp = maxf(0.0, hp - dmg)
	invuln_t = 0.45
	shake_t = 0.16
	if mover and mover.sprite:
		mover.sprite.modulate = Color(2.0, 0.4, 0.4)
	if get_parent():
		Popup3D.spawn(get_parent(), position, int(dmg), false, Color.ORANGE_RED)
	if hp <= 0.0:
		hp = max_hp
		position = Vector3(0, 0.5, 0)

func _physics_process(delta: float) -> void:
	if attack_cd > 0.0:
		attack_cd -= delta
	if combo_reset_t > 0.0:
		combo_reset_t -= delta
		if combo_reset_t <= 0.0:
			combo_step = 0
	if invuln_t > 0.0:
		invuln_t -= delta
		if invuln_t <= 0.0 and mover and mover.sprite:
			mover.sprite.modulate = Color.WHITE

	spring.spring_length = lerpf(spring.spring_length, base_cam_dist, 8.0 * delta)
	if shake_t > 0.0:
		shake_t -= delta
		cam.h_offset = randf_range(-0.12, 0.12)
		cam.v_offset = randf_range(-0.12, 0.12)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

	mp = minf(max_mp, mp + 6.0 * delta)
	hp = minf(max_hp, hp + 2.5 * delta)

	var is_dashing := dash_vel.length() > 0.5
	if is_dashing:
		velocity.x = dash_vel.x
		velocity.z = dash_vel.z
		dash_vel = dash_vel.lerp(Vector3.ZERO, 13.0 * delta)

	if mover:
		mover.step_movement(delta, is_dashing)
