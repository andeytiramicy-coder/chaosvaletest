extends Label3D

var vel_y: float = 2.2
var life: float = 0.75

static func spawn(parent: Node3D, pos: Vector3, amount: int, is_crit: bool = false, col: Color = Color.WHITE):
	var lbl = Label3D.new()
	lbl.set_script(load("res://damage_popup_3d.gd"))
	lbl.text = ("%d!" % amount) if is_crit else str(amount)
	lbl.modulate = Color.GOLD if is_crit else col
	lbl.font_size = 42 if is_crit else 30
	lbl.outline_size = 8
	lbl.outline_modulate = Color.BLACK
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = pos + Vector3(randf_range(-0.25, 0.25), 1.3, randf_range(-0.25, 0.25))
	parent.add_child(lbl)

func _process(delta: float):
	life -= delta
	position.y += vel_y * delta
	vel_y = maxf(0.4, vel_y - 3.5 * delta)
	modulate.a = clampf(life / 0.35, 0.0, 1.0)
	if life <= 0.0:
		queue_free()
