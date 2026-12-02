extends Node3D

const PlayerScript = preload("res://player.gd")
const ChunkScript = preload("res://chunk.gd")
const HudScript = preload("res://hud.gd")

const SEASONS = ["Весна", "Лето", "Осень", "Зима"]

var tile_size: float = 1.0
var chunk_size: int = 16
var render_distance: int = 3

var noise_h := FastNoiseLite.new()
var noise_m := FastNoiseLite.new()
var noise_r := FastNoiseLite.new()

var loaded_chunks: Dictionary = {}
var last_chunk: Vector2i = Vector2i(999999, 999999)

var sun_light: DirectionalLight3D
var env_node: WorldEnvironment
var player: CharacterBody3D
var hud: CanvasLayer

var sim_hour: int = 8
var sim_minute: int = 0
var sim_day: int = 1
var sim_season: int = 0
var sim_year: int = 1142
var _time_accum: float = 0.0

func _ready():
	noise_h.seed = 4201
	noise_h.frequency = 0.018
	noise_m.seed = 9182
	noise_m.frequency = 0.015
	noise_r.seed = 5511
	noise_r.frequency = 0.14
	
	_setup_atmosphere()
	
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = Vector3(0, 0.5, 0)
	add_child(player)
	
	hud = CanvasLayer.new()
	hud.set_script(HudScript)
	add_child(hud)
	hud.setup(self, player)
	
	var hint = Label.new()
	hint.text = "РЕЖИМ: ОТКРЫТЫЙ МИР | [F2] — Перейти на Боевой Полигон"
	hint.position = Vector2(18, 92)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color.GOLD)
	hud.add_child(hint)
	
	_update_chunks(true)
	_update_sun()

func _setup_atmosphere():
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	sun_light.light_energy = 1.35
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.04
	add_child(sun_light)
	
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.52, 0.72, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.50, 0.62)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.78, 0.88)
	env.fog_density = 0.012
	
	env_node = WorldEnvironment.new()
	env_node.environment = env
	add_child(env_node)

func _process(delta: float):
	_time_accum += delta
	var add_mins = int((_time_accum / 12.0) * 60.0)
	if add_mins >= 1:
		_time_accum -= (float(add_mins) / 60.0) * 12.0
		advance_minutes(add_mins)
	_update_chunks(false)

func _unhandled_input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_T:
			advance_minutes(60 * 6)
		elif event.keycode == KEY_F2:
			get_tree().change_scene_to_file("res://arena.tscn")

func advance_minutes(mins: int):
	sim_minute += mins
	while sim_minute >= 60:
		sim_minute -= 60
		sim_hour += 1
		if sim_hour >= 24:
			sim_hour = 0
			sim_day += 1
			if sim_day > 30:
				sim_day = 1
				sim_season = (sim_season + 1) % 4
				if sim_season == 0:
					sim_year += 1
	_update_sun()

func _update_sun():
	if not sun_light: return
	var t = float(sim_hour) + float(sim_minute) / 60.0
	sun_light.rotation_degrees.x = lerpf(-15.0, -165.0, t / 24.0)
	var is_night = (t < 5.5 or t >= 21.0)
	sun_light.light_energy = 0.28 if is_night else 1.35
	sun_light.light_color = Color(0.38, 0.48, 0.82) if is_night else Color(1.0, 0.95, 0.86)

func get_day_period() -> String:
	if sim_hour >= 5 and sim_hour < 11: return "Утро"
	if sim_hour >= 11 and sim_hour < 17: return "День"
	if sim_hour >= 17 and sim_hour < 21: return "Вечер"
	return "Ночь"

func get_biome_id(wx: int, wz: int) -> String:
	var h = noise_h.get_noise_2d(wx, wz)
	var m = noise_m.get_noise_2d(wx, wz)
	if h < -0.35: return "ocean"
	if h < -0.24: return "beach"
	if h > 0.48: return "snow_peaks"
	if h > 0.26: return "highlands"
	if m < -0.25: return "desert"
	if m > 0.25: return "forest"
	return "plains"

func get_biome_color(biome: String) -> Color:
	var winter = (sim_season == 3)
	match biome:
		"ocean": return Color(0.14, 0.36, 0.68)
		"beach": return Color(0.86, 0.78, 0.52)
		"forest": return Color(0.75, 0.86, 0.88) if winter else Color(0.18, 0.44, 0.20)
		"desert": return Color(0.84, 0.72, 0.42)
		"highlands": return Color(0.46, 0.48, 0.52)
		"snow_peaks": return Color(0.92, 0.95, 0.98)
	return Color(0.84, 0.90, 0.94) if winter else Color(0.28, 0.58, 0.24)

func _update_chunks(instant: bool):
	if not player: return
	var cx = int(floor(player.position.x / (chunk_size * tile_size)))
	var cz = int(floor(player.position.z / (chunk_size * tile_size)))
	var cur = Vector2i(cx, cz)
	if cur == last_chunk and not instant: return
	last_chunk = cur
	
	for x in range(cur.x - render_distance, cur.x + render_distance + 1):
		for z in range(cur.y - render_distance, cur.y + render_distance + 1):
			var cc = Vector2i(x, z)
			if not loaded_chunks.has(cc):
				var ch = Node3D.new()
				ch.set_script(ChunkScript)
				ch.setup(self, cc, chunk_size, tile_size)
				add_child(ch)
				loaded_chunks[cc] = ch
				
	for cc in loaded_chunks.keys():
		if abs(cc.x - cur.x) > render_distance + 1 or abs(cc.y - cur.y) > render_distance + 1:
			loaded_chunks[cc].queue_free()
			loaded_chunks.erase(cc)
