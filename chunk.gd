extends Node3D

static var _tex_cache: Dictionary = {}

func setup(world: Node3D, coord: Vector2i, c_size: int, t_size: float):
	position = Vector3(coord.x * c_size * t_size, 0.0, coord.y * c_size * t_size)
	var img = Image.create(c_size * 8, c_size * 8, false, Image.FORMAT_RGBA8)
	
	for x in range(c_size):
		for z in range(c_size):
			var wx = coord.x * c_size + x
			var wz = coord.y * c_size + z
			var biome = world.get_biome_id(wx, wz)
			var col = world.get_biome_color(biome)
			var res_val = world.noise_r.get_noise_2d(wx, wz)
			
			img.fill_rect(Rect2i(x * 8, z * 8, 8, 8), col)
			
			if Vector2(wx, wz).length() > 4.0:
				var local_p = Vector3((x + 0.5) * t_size, 0.0, (z + 0.5) * t_size)
				if biome == "forest" and res_val > -0.1:
					_spawn_billboard("pine", local_p, 1.85)
				elif biome == "plains" and res_val > 0.12:
					_spawn_billboard("tree", local_p, 1.75)
				elif biome == "highlands" and res_val > 0.25:
					_spawn_billboard("gold", local_p, 1.15)
				elif biome == "highlands" and res_val > -0.05:
					_spawn_billboard("stone", local_p, 1.15)
					
	var tex = ImageTexture.create_from_image(img)
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.9
	
	var mesh_inst = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(c_size * t_size, c_size * t_size)
	mesh_inst.mesh = plane
	mesh_inst.material_override = mat
	mesh_inst.position = Vector3(c_size * t_size * 0.5, 0.0, c_size * t_size * 0.5)
	add_child(mesh_inst)
	
	var body = StaticBody3D.new()
	var col_shape = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(c_size * t_size, 0.2, c_size * t_size)
	col_shape.shape = box
	col_shape.position = Vector3(c_size * t_size * 0.5, -0.1, c_size * t_size * 0.5)
	body.add_child(col_shape)
	add_child(body)

func _spawn_billboard(kind: String, pos: Vector3, scale_h: float):
	var tex = _get_prop_tex(kind)
	var sp = Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = 0.032 * scale_h
	sp.centered = false
	sp.offset = Vector2(-tex.get_width() * 0.5, 0)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.shaded = true
	sp.position = pos
	add_child(sp)

static func _get_prop_tex(kind: String) -> ImageTexture:
	if _tex_cache.has(kind):
		return _tex_cache[kind]
	var img = Image.create(32, 44, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if kind in ["tree", "pine"]:
		img.fill_rect(Rect2i(13, 28, 6, 16), Color(0.42, 0.24, 0.12))
		var leaf = Color(0.14, 0.42, 0.18) if kind == "pine" else Color(0.22, 0.56, 0.22)
		img.fill_rect(Rect2i(6, 16, 20, 14), leaf)
		img.fill_rect(Rect2i(9, 8, 14, 10), leaf.lightened(0.12))
		img.fill_rect(Rect2i(12, 3, 8, 6), leaf.lightened(0.22))
	else:
		var rock = Color(0.52, 0.55, 0.60)
		img.fill_rect(Rect2i(6, 26, 20, 18), rock)
		img.fill_rect(Rect2i(10, 20, 12, 8), rock.lightened(0.15))
		if kind == "gold":
			img.fill_rect(Rect2i(10, 30, 4, 4), Color.GOLD)
			img.fill_rect(Rect2i(18, 28, 4, 4), Color.GOLD)
	var t = ImageTexture.create_from_image(img)
	_tex_cache[kind] = t
	return t
