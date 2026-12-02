extends Node3D

const Popup3D = preload("res://damage_popup_3d.gd")

var enemies: Array = []
var slash_fx: Array = []
var player_ref: CharacterBody3D

func setup(player: CharacterBody3D):
	player_ref = player
	# Строим каменную площадку полигона чуть правее точки старта (x = 7.5)
	var center = Vector3(7.5, 0.01, 0.0)
	var pad = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 5.5
	cyl.bottom_radius = 5.7
	cyl.height = 0.06
	pad.mesh = cyl
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.30, 0.28)
	pad.material_override = mat
	pad.position = center
	add_child(pad)
	
	# Подсказка над полигоном
	var sign_lbl = Label3D.new()
	sign_lbl.text = "БОЕВОЙ ПОЛИГОН\n[ЛКМ / F] Комбо-удар | [ПКМ / Q] Вихрь | [Пробел] Рывок\n[1] Бандит | [2] Стая волков | [3] Огр-босс"
	sign_lbl.font_size = 26
	sign_lbl.outline_size = 6
	sign_lbl.modulate = Color.GOLD
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_lbl.position = center + Vector3(0, 2.5, -4.8)
	add_child(sign_lbl)
	
	# Ставим 2 тренировочных манекена и 1 живого бандита
	spawn_unit("dummy", center + Vector3(-2.0, 0, -1.5))
	spawn_unit("dummy", center + Vector3(2.0, 0, -1.5))
	spawn_unit("bandit", center + Vector3(0.0, 0, 2.0))

func spawn_unit(kind: String, pos: Vector3):
	var root = Node3D.new()
	root.position = pos
	add_child(root)
	
	var sp = Sprite3D.new()
	sp.texture = _bake_enemy_tex(kind)
	sp.pixel_size = 0.034 if kind == "ogre" else 0.026
	sp.centered = false
	sp.offset = Vector2(-24, 0)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.shaded = true
	root.add_child(sp)
	
	var hp_lbl = Label3D.new()
	hp_lbl.font_size = 24
	hp_lbl.outline_size = 6
	hp_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_lbl.position = Vector3(0, 2.1 if kind == "ogre" else 1.55, 0)
	root.add_child(hp_lbl)
	
	var max_hp = 9999.0 if kind == "dummy" else (320.0 if kind == "ogre" else (65.0 if kind == "wolf" else 100.0))
	var dmg = 0.0 if kind == "dummy" else (26.0 if kind == "ogre" else (11.0 if kind == "wolf" else 15.0))
	var spd = 0.0 if kind == "dummy" else (2.6 if kind == "ogre" else (4.8 if kind == "wolf" else 3.4))
	
	var u = {
		"kind": kind, "node": root, "sprite": sp, "hp_lbl": hp_lbl,
		"hp": max_hp, "max_hp": max_hp, "dmg": dmg, "spd": spd,
		"cd": 0.0, "hit_flash": 0.0, "knock": Vector3.ZERO
	}
	_update_hp_label(u)
	enemies.append(u)

func _unhandled_input(event: InputEvent):
	if not player_ref: return
	if event is InputEventKey and event.pressed and not event.echo:
		var p = player_ref.position + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
		if event.keycode == KEY_1:
			spawn_unit("bandit", p)
		elif event.keycode == KEY_2:
			spawn_unit("wolf", p + Vector3(-0.8, 0, 0))
			spawn_unit("wolf", p + Vector3(0.8, 0, 0.5))
		elif event.keycode == KEY_3:
			spawn_unit("ogre", p)

func _process(delta: float):
	if not player_ref: return
	
	# Анимация 3D-дуг взмаха меча
	for s_i in range(slash_fx.size() - 1, -1, -1):
		var fx = slash_fx[s_i]
		fx["t"] -= delta
		fx["node"].scale = Vector3.ONE * (1.0 + (0.22 - fx["t"]) * 2.5)
		if fx["t"] <= 0.0:
			fx["node"].queue_free()
			slash_fx.remove_at(s_i)
			
	for i in range(enemies.size() - 1, -1, -1):
		var u = enemies[i]
		if u["hit_flash"] > 0.0:
			u["hit_flash"] -= delta
			u["sprite"].modulate = Color(2.2, 0.5, 0.5) if u["hit_flash"] > 0.0 else Color.WHITE
		if u["knock"].length() > 0.05:
			u["node"].position += u["knock"] * delta
			u["knock"] = u["knock"].lerp(Vector3.ZERO, 10.0 * delta)
		if u["cd"] > 0.0:
			u["cd"] -= delta
			
		if u["kind"] == "dummy":
			continue
			
		var diff = player_ref.position - u["node"].position
		diff.y = 0.0
		var dist = diff.length()
		if dist < 9.0 and dist > 1.15:
			var dir = diff.normalized()
			u["node"].position += dir * u["spd"] * delta
			u["sprite"].flip_h = (dir.x < 0.0)
		elif dist <= 1.15 and u["cd"] <= 0.0:
			u["cd"] = 1.1
			player_ref.take_damage(u["dmg"])

func apply_player_attack(origin: Vector3, facing_dir: Vector3, radius: float, reach: float, dmg: float, is_crit: bool, is_whirlwind: bool = false):
	_spawn_slash_visual(origin + facing_dir * (0.2 if is_whirlwind else 0.9), is_whirlwind, is_crit)
	for i in range(enemies.size() - 1, -1, -1):
		var u = enemies[i]
		var to_e = u["node"].position - origin
		to_e.y = 0.0
		var d = to_e.length()
		var hit_ok = (d <= radius) if is_whirlwind else (d <= reach and (d < 0.4 or to_e.normalized().dot(facing_dir) > 0.15))
		if hit_ok:
			u["hp"] -= dmg
			u["hit_flash"] = 0.14
			u["knock"] = (to_e.normalized() if d > 0.05 else facing_dir) * (7.5 if is_crit else 3.5)
			Popup3D.spawn(self, u["node"].position, int(dmg), is_crit)
			if u["hp"] <= 0.0 and u["kind"] != "dummy":
				u["node"].queue_free()
				enemies.remove_at(i)
			else:
				if u["kind"] == "dummy" and u["hp"] <= 0.0:
					u["hp"] = u["max_hp"]
				_update_hp_label(u)

func _spawn_slash_visual(pos: Vector3, is_whirlwind: bool, is_crit: bool):
	var mesh_i = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 1.25 if is_whirlwind else 0.75
	torus.outer_radius = 1.55 if is_whirlwind else 1.05
	mesh_i.mesh = torus
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color.GOLD if is_crit else (Color.CYAN if is_whirlwind else Color(0.95, 0.95, 1.0))
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 2.0
	mesh_i.material_override = mat
	mesh_i.position = pos + Vector3(0, 0.65, 0)
	add_child(mesh_i)
	slash_fx.append({"node": mesh_i, "t": 0.22})

func _update_hp_label(u: Dictionary):
	if u["kind"] == "dummy":
		u["hp_lbl"].text = "Манекен (Бей меня!)"
		u["hp_lbl"].modulate = Color.LIGHT_SKY_BLUE
	else:
		var title = "Огр-Босс" if u["kind"] == "ogre" else ("Волк" if u["kind"] == "wolf" else "Бандит")
		u["hp_lbl"].text = "%s: %d/%d" % [title, int(u["hp"]), int(u["max_hp"])]
		u["hp_lbl"].modulate = Color.ORANGE_RED

func _bake_enemy_tex(kind: String) -> ImageTexture:
	var img = Image.create(48, 56, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if kind == "dummy":
		img.fill_rect(Rect2i(21, 14, 6, 40), Color(0.45, 0.28, 0.14))
		img.fill_rect(Rect2i(10, 22, 28, 5), Color(0.45, 0.28, 0.14))
		img.fill_rect(Rect2i(16, 18, 16, 20), Color(0.82, 0.68, 0.34))
		img.fill_rect(Rect2i(18, 6, 12, 11), Color(0.88, 0.74, 0.38))
	elif kind == "wolf":
		img.fill_rect(Rect2i(10, 32, 28, 12), Color(0.36, 0.38, 0.42))
		img.fill_rect(Rect2i(32, 26, 11, 10), Color(0.42, 0.44, 0.48))
		img.fill_rect(Rect2i(38, 28, 3, 3), Color.RED)
		img.fill_rect(Rect2i(13, 44, 4, 10), Color(0.25, 0.26, 0.30))
		img.fill_rect(Rect2i(30, 44, 4, 10), Color(0.25, 0.26, 0.30))
	elif kind == "ogre":
		img.fill_rect(Rect2i(10, 16, 28, 28), Color(0.32, 0.54, 0.26))
		img.fill_rect(Rect2i(15, 4, 18, 13), Color(0.38, 0.62, 0.30))
		img.fill_rect(Rect2i(19, 8, 3, 3), Color.YELLOW)
		img.fill_rect(Rect2i(26, 8, 3, 3), Color.YELLOW)
		img.fill_rect(Rect2i(13, 44, 8, 12), Color(0.28, 0.20, 0.12))
		img.fill_rect(Rect2i(27, 44, 8, 12), Color(0.28, 0.20, 0.12))
	else: # bandit
		img.fill_rect(Rect2i(16, 22, 16, 20), Color(0.42, 0.16, 0.16))
		img.fill_rect(Rect2i(18, 10, 12, 11), Color.PEACH_PUFF)
		img.fill_rect(Rect2i(17, 8, 14, 4), Color(0.18, 0.18, 0.22))
		img.fill_rect(Rect2i(18, 42, 5, 12), Color(0.22, 0.16, 0.12))
		img.fill_rect(Rect2i(25, 42, 5, 12), Color(0.22, 0.16, 0.12))
	return ImageTexture.create_from_image(img)
