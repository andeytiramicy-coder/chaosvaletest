extends Node3D

var pivot: Node3D
var body_sp: Sprite3D
var sword_pivot: Node3D
var sword_sp: Sprite3D

var run_t: float = 0.0
var atk_t: float = 0.0
var atk_duration: float = 0.24
var afterimage_t: float = 0.0
var current_pose: int = 0

func _ready():
	pivot = Node3D.new()
	add_child(pivot)
	
	body_sp = Sprite3D.new()
	body_sp.texture = _bake_samurai_tex()
	body_sp.pixel_size = 0.023
	body_sp.centered = false
	body_sp.offset = Vector2(-32, 0)
	body_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	body_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body_sp.shaded = true
	pivot.add_child(body_sp)
	
	sword_pivot = Node3D.new()
	sword_pivot.position = Vector3(0.08, 0.48, 0.03)
	pivot.add_child(sword_pivot)
	
	sword_sp = Sprite3D.new()
	sword_sp.texture = _bake_katana_tex()
	sword_sp.pixel_size = 0.023
	sword_sp.centered = false
	sword_sp.offset = Vector2(-4, -4)
	sword_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sword_pivot.add_child(sword_sp)

func trigger_cinematic_slash(dir: Vector3, is_crit: bool):
	current_pose = (current_pose + 1) % 4
	atk_duration = 0.28 if is_crit else 0.21
	atk_t = atk_duration
	afterimage_t = 0.16
	_spawn_cinematic_arc(dir, is_crit)

func update_anim(delta: float, speed_ratio: float, facing: float):
	scale.x = lerpf(scale.x, facing, 22.0 * delta)
	
	# Призрачные силуэты за спиной во время рывка/атаки
	if afterimage_t > 0.0:
		afterimage_t -= delta
		if int(afterimage_t * 60.0) % 2 == 0:
			_spawn_afterimage(facing)
			
	if atk_t > 0.0:
		atk_t -= delta
		var p = 1.0 - (atk_t / atk_duration)
		# Резкий выпад вперёд + фиксация в низкой самурайской стойке
		var lunge = sin(minf(p * 1.6, 1.0) * PI * 0.5)
		pivot.position.x = lunge * 0.35
		pivot.position.y = -0.08 * lunge
		pivot.rotation_degrees.z = -24.0 * lunge
		pivot.scale = Vector3(1.18, 0.86, 1.0)
		
		match current_pose:
			0: sword_pivot.rotation_degrees = Vector3(0, 0, lerpf(110.0, -135.0, smoothstep(0.0, 0.45, p)))
			1: sword_pivot.rotation_degrees = Vector3(0, 0, lerpf(-130.0, 85.0, smoothstep(0.0, 0.45, p)))
			2: sword_pivot.rotation_degrees = Vector3(0, lerpf(-90.0, 110.0, smoothstep(0.0, 0.45, p)), -90.0)
			3: sword_pivot.rotation_degrees = Vector3(0, 0, lerpf(165.0, 310.0, smoothstep(0.0, 0.45, p)))
	elif speed_ratio > 0.05:
		run_t += delta * 15.0
		var s = sin(run_t)
		pivot.position.x = lerpf(pivot.position.x, 0.0, 14.0 * delta)
		pivot.position.y = abs(cos(run_t)) * 0.07
		pivot.rotation_degrees.z = -16.0 + s * 4.0 # Низкий наклон вперёд при спринте (как в Katana ZERO)
		pivot.scale = pivot.scale.lerp(Vector3(1.06, 0.95, 1.0), 14.0 * delta)
		sword_pivot.rotation_degrees = sword_pivot.rotation_degrees.lerp(Vector3(0, 0, 135.0 + s * 6.0), 16.0 * delta)
	else:
		run_t += delta * 2.8
		pivot.position = pivot.position.lerp(Vector3.ZERO, 14.0 * delta)
		pivot.rotation_degrees.z = lerpf(pivot.rotation_degrees.z, -4.0, 12.0 * delta)
		var breathe = 1.0 + sin(run_t) * 0.02
		pivot.scale = pivot.scale.lerp(Vector3(2.0 - breathe, breathe, 1.0), 12.0 * delta)
		sword_pivot.rotation_degrees = sword_pivot.rotation_degrees.lerp(Vector3(0, 0, 128.0), 14.0 * delta)

func _spawn_cinematic_arc(dir: Vector3, is_crit: bool):
	if not get_parent() or not get_parent().get_parent(): return
	var world = get_parent().get_parent()
	
	# Длинный неоново-белый росчерк разреза в пространстве
	var slash = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2(3.8 if is_crit else 3.1, 0.42 if is_crit else 0.26)
	slash.mesh = quad
	
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.88, 0.35, 0.95) if is_crit else Color(0.55, 0.95, 1.0, 0.92)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.65, 0.1) if is_crit else Color(0.2, 0.85, 1.0)
	mat.emission_energy_multiplier = 3.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	slash.material_override = mat
	
	slash.position = get_parent().global_position + dir * 1.1 + Vector3(0, 0.65, 0)
	var yaw = atan2(-dir.z, dir.x)
	var tilt = [-22.0, 24.0, 5.0, -38.0][current_pose]
	slash.rotation_degrees = Vector3(-35.0, rad_to_deg(yaw), tilt)
	world.add_child(slash)
	
	var tw = world.create_tween()
	tw.set_parallel(true)
	tw.tween_property(slash, "scale", Vector3(1.35, 0.05, 1.0), 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(slash.queue_free)

func _spawn_afterimage(facing: float):
	if not get_parent() or not get_parent().get_parent(): return
	var world = get_parent().get_parent()
	var ghost = Sprite3D.new()
	ghost.texture = body_sp.texture
	ghost.pixel_size = body_sp.pixel_size
	ghost.centered = false
	ghost.offset = body_sp.offset
	ghost.flip_h = (facing < 0.0)
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.modulate = Color(0.3, 0.85, 1.0, 0.55)
	ghost.position = get_parent().global_position
	world.add_child(ghost)
	
	var tw = world.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ghost.queue_free)

# Поджарый силуэт мечника с развевающимся алым шарфом и катаной
func _bake_samurai_tex() -> ImageTexture:
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out = Color(0.06, 0.05, 0.08)
	
	# Длинный развевающийся шарф
	_rect(img, Rect2i(10, 21, 18, 6), Color(0.86, 0.14, 0.20), out)
	_rect(img, Rect2i(6, 25, 10, 5), Color(0.68, 0.10, 0.15), out)
	
	# Ноги в широкой боевой стойке
	_rect(img, Rect2i(21, 43, 6, 19), Color(0.16, 0.17, 0.22), out)
	_rect(img, Rect2i(35, 43, 6, 19), Color(0.20, 0.22, 0.28), out)
	
	# Стройный торс в тёмном доспехе
	_rect(img, Rect2i(25, 23, 14, 21), Color(0.24, 0.27, 0.34), out)
	img.fill_rect(Rect2i(27, 25, 9, 10), Color(0.38, 0.43, 0.52))
	img.fill_rect(Rect2i(25, 39, 14, 3), Color(0.86, 0.14, 0.20))
	
	# Голова и капюшон/шлем со светящимся взглядом
	_rect(img, Rect2i(26, 9, 13, 14), Color(0.22, 0.24, 0.30), out)
	img.fill_rect(Rect2i(32, 14, 6, 3), Color.PEACH_PUFF)
	img.fill_rect(Rect2i(35, 14, 3, 2), Color.CYAN)
	return ImageTexture.create_from_image(img)

func _bake_katana_tex() -> ImageTexture:
	var img = Image.create(12, 46, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var out = Color(0.06, 0.05, 0.08)
	_rect(img, Rect2i(5, 36, 3, 9), Color(0.18, 0.14, 0.16), out)
	_rect(img, Rect2i(3, 34, 7, 2), Color.GOLD, out)
	_rect(img, Rect2i(5, 2, 3, 32), Color(0.88, 0.95, 1.0), out)
	img.fill_rect(Rect2i(6, 3, 1, 30), Color.WHITE)
	return ImageTexture.create_from_image(img)

func _rect(img: Image, r: Rect2i, fill_c: Color, out_c: Color):
	img.fill_rect(Rect2i(r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2), out_c)
	img.fill_rect(r, fill_c)
