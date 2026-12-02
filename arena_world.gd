extends Node3D

const PlayerScript = preload("res://player.gd")
const ArenaScript = preload("res://combat_arena.gd")
const HudScript = preload("res://hud.gd")

var player: CharacterBody3D
var arena: Node3D
var hud: CanvasLayer

var sim_hour: int = 12
var sim_minute: int = 0
var sim_day: int = 1
var sim_season: int = 0
var sim_year: int = 1142
const SEASONS = ["Весна", "Лето", "Осень", "Зима"]

func _ready():
	# Освещение арены
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.22, 0.25, 0.32)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.65)
	env.ambient_light_energy = 0.85
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	
	# Пол всей тренировочной площадки (40x40 метров)
	var floor_mesh = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(40.0, 40.0)
	floor_mesh.mesh = plane
	var f_mat = StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.24, 0.27, 0.23)
	floor_mesh.material_override = f_mat
	add_child(floor_mesh)
	
	var body = StaticBody3D.new()
	var col = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(40.0, 0.2, 40.0)
	col.shape = box
	col.position = Vector3(0, -0.1, 0)
	body.add_child(col)
	add_child(body)
	
	# Игрок в центре арены
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = Vector3(4.5, 0.5, 0.0)
	add_child(player)
	
	arena = Node3D.new()
	arena.set_script(ArenaScript)
	add_child(arena)
	arena.setup(player)
	player.arena_ref = arena
	
	hud = CanvasLayer.new()
	hud.set_script(HudScript)
	add_child(hud)
	hud.setup(self, player)
	
	# Подсказка переключения миров в левом нижнем углу
	var hint = Label.new()
	hint.text = "РЕЖИМ: БОЕВОЙ ПОЛИГОН | Нажми [F2], чтобы вернуться в Открытый Мир"
	hint.position = Vector2(18, 92)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color.CYAN)
	hud.add_child(hint)

func get_day_period() -> String:
	return "Полигон"

func _unhandled_input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		get_tree().change_scene_to_file("res://main.tscn")
