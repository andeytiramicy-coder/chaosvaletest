extends CanvasLayer

var world_ref: Node3D
var player_ref: CharacterBody3D
var time_lbl: Label
var date_lbl: Label
var fps_lbl: Label
var hp_bar: ColorRect
var mp_bar: ColorRect

func setup(world: Node3D, player: CharacterBody3D):
	world_ref = world
	player_ref = player
	await get_tree().process_frame
	var s = get_viewport().get_visible_rect().size
	
	var bg = ColorRect.new()
	bg.position = Vector2(16, 16)
	bg.size = Vector2(210, 42)
	bg.color = Color(0.08, 0.09, 0.12, 0.85)
	add_child(bg)
	
	hp_bar = ColorRect.new()
	hp_bar.position = Vector2(22, 22)
	hp_bar.size = Vector2(198, 14)
	hp_bar.color = Color(0.82, 0.18, 0.18)
	add_child(hp_bar)
	
	mp_bar = ColorRect.new()
	mp_bar.position = Vector2(22, 40)
	mp_bar.size = Vector2(198, 10)
	mp_bar.color = Color(0.18, 0.52, 0.90)
	add_child(mp_bar)
	
	fps_lbl = _make_lbl(Vector2(18, 64), 14, Color.LIME_GREEN)
	
	var cal_bg = ColorRect.new()
	cal_bg.position = Vector2(s.x - 340, 16)
	cal_bg.size = Vector2(324, 52)
	cal_bg.color = Color(0.08, 0.09, 0.12, 0.85)
	add_child(cal_bg)
	
	time_lbl = _make_lbl(Vector2(s.x - 332, 20), 16, Color.GOLD)
	time_lbl.size = Vector2(308, 22)
	time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	
	date_lbl = _make_lbl(Vector2(s.x - 332, 42), 12, Color(0.86, 0.90, 0.98))
	date_lbl.size = Vector2(308, 20)
	date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _make_lbl(pos: Vector2, sz: int, col: Color) -> Label:
	var l = Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	add_child(l)
	return l

func _process(_delta: float):
	if world_ref and time_lbl:
		time_lbl.text = "%s • %02d:%02d [T: +6ч]" % [world_ref.get_day_period(), world_ref.sim_hour, world_ref.sim_minute]
		date_lbl.text = "День %d, %s • %d г. Эпохи Знамен" % [world_ref.sim_day, world_ref.SEASONS[world_ref.sim_season], world_ref.sim_year]
	if fps_lbl:
		fps_lbl.text = "FPS: %d" % int(Engine.get_frames_per_second())
	if player_ref and hp_bar:
		hp_bar.size.x = 198.0 * clampf(player_ref.hp / player_ref.max_hp, 0.0, 1.0)
		mp_bar.size.x = 198.0 * clampf(player_ref.mp / player_ref.max_mp, 0.0, 1.0)
