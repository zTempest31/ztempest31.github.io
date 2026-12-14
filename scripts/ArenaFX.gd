extends Control

var time_acc: float = 0.0
var slash_timer: float = 0.0
var last_crit: bool = false
var bolts: Array = []
var floating_texts: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.enemy_hit_visual.connect(_on_enemy_hit)

func _on_enemy_hit(dmg: float, is_crit: bool, killed: bool) -> void:
	slash_timer = 0.28
	last_crit = is_crit
	_spawn_bolts(3 if is_crit else 2)
	var txt := ("⚡ " if is_crit else "") + GameState.format_num(dmg)
	if killed:
		txt += " ☠"
	floating_texts.append({
		"text": txt,
		"pos": Vector2(size.x * 0.72 + randf_range(-24.0, 24.0), size.y * 0.38 + randf_range(-14.0, 14.0)),
		"vel": Vector2(randf_range(-12.0, 12.0), -58.0),
		"alpha": 1.0,
		"crit": is_crit
	})

func _spawn_bolts(count: int) -> void:
	for i in range(count):
		var pts := PackedVector2Array()
		var start := Vector2(size.x * 0.24, size.y * 0.52)
		var target := Vector2(size.x * 0.74 + randf_range(-18.0, 18.0), size.y * 0.46 + randf_range(-22.0, 22.0))
		var segs := 6
		for s in range(segs + 1):
			var t := float(s) / float(segs)
			var p := start.lerp(target, t)
			if s > 0 and s < segs:
				p += Vector2(randf_range(-14.0, 14.0), randf_range(-18.0, 18.0))
			pts.append(p)
		bolts.append({"pts": pts, "life": 0.22})

func _process(delta: float) -> void:
	time_acc += delta
	if slash_timer > 0.0:
		slash_timer = maxf(0.0, slash_timer - delta)
	for i in range(bolts.size() - 1, -1, -1):
		bolts[i]["life"] -= delta
		if bolts[i]["life"] <= 0.0:
			bolts.remove_at(i)
	for i in range(floating_texts.size() - 1, -1, -1):
		floating_texts[i]["pos"] += floating_texts[i]["vel"] * delta
		floating_texts[i]["alpha"] -= delta * 1.15
		if floating_texts[i]["alpha"] <= 0.0:
			floating_texts.remove_at(i)
	queue_redraw()

func _draw() -> void:
	var pal_key := str(GameState.state.get("palette", "raiden"))
	var pal: Dictionary = GameState.PALETTES.get(pal_key, GameState.PALETTES["raiden"])
	var c_main: Color = pal["main"]
	var c_sub: Color = pal["sub"]
	var c_core: Color = pal["core"]

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.05, 0.92), true)
	var horizon_y := size.y * 0.78
	draw_line(Vector2(0, horizon_y), Vector2(size.x, horizon_y), Color(c_main.r, c_main.g, c_main.b, 0.35), 1.5)

	for p in range(14):
		var px := fmod(float(p) * 43.7 + time_acc * (18.0 + float(p % 4) * 7.0), maxf(10.0, size.x))
		var py := fmod(float(p) * 29.3 + sin(time_acc * 2.0 + float(p)) * 12.0 + horizon_y * 0.6, maxf(10.0, horizon_y))
		draw_circle(Vector2(px, py), 1.5, Color(c_main.r, c_main.g, c_main.b, 0.45))

	var lunge := sin((1.0 - slash_timer / 0.28) * PI) * 26.0 if slash_timer > 0.0 else 0.0
	var v_pos := Vector2(size.x * 0.23 + lunge, horizon_y - 26.0 + sin(time_acc * 3.2) * 3.0)
	var aura_r := 28.0 + sin(time_acc * 5.0) * 4.0 + (10.0 if GameState.is_overcharged() else 0.0)
	draw_circle(v_pos, aura_r, Color(c_main.r, c_main.g, c_main.b, 0.22))
	draw_arc(v_pos, aura_r + 4.0, time_acc * 2.0, time_acc * 2.0 + PI * 1.4, 24, c_main, 1.5)
	draw_circle(v_pos + Vector2(0, -14), 8.0, Color("#181026"))
	draw_circle(v_pos + Vector2(3, -15), 2.0, c_core)
	draw_line(v_pos + Vector2(6, -6), v_pos + Vector2(32, -26), c_main, 3.5)
	draw_line(v_pos + Vector2(6, -6), v_pos + Vector2(32, -26), c_core, 1.4)

	var st := int(GameState.state.get("stage", 1))
	var is_boss := (st % 10 == 0) or bool(GameState.state.get("invasionActive", false))
	var e_scale := 1.45 if is_boss else 1.0
	var e_pos := Vector2(size.x * 0.74, horizon_y - 28.0 * e_scale + cos(time_acc * 2.6) * 2.5)
	var e_col := Color("#ffd166") if is_boss else Color("#ff4d6d")
	draw_circle(e_pos, 26.0 * e_scale, Color(e_col.r, e_col.g, e_col.b, 0.16))
	draw_rect(Rect2(e_pos - Vector2(14.0 * e_scale, 22.0 * e_scale), Vector2(28.0 * e_scale, 44.0 * e_scale)), Color("#140d1f"), true)
	draw_rect(Rect2(e_pos - Vector2(14.0 * e_scale, 22.0 * e_scale), Vector2(28.0 * e_scale, 44.0 * e_scale)), e_col, false, 1.6)
	if is_boss:
		draw_arc(e_pos, 10.0, 0.0, TAU, 20, Color("#ffd166"), 2.0)

	if slash_timer > 0.0:
		var a := slash_timer / 0.28
		var s_col := Color("#ffd166") if last_crit else c_core
		draw_arc(e_pos, 34.0 * e_scale, -PI * 0.75, PI * 0.35, 18, Color(c_main.r, c_main.g, c_main.b, a), 5.0)
		draw_arc(e_pos, 34.0 * e_scale, -PI * 0.75, PI * 0.35, 18, Color(s_col.r, s_col.g, s_col.b, a), 2.0)

	for b in bolts:
		var pts: PackedVector2Array = b["pts"]
		var al := clampf(float(b["life"]) / 0.22, 0.0, 1.0)
		draw_polyline(pts, Color(c_sub.r, c_sub.g, c_sub.b, al * 0.7), 4.0)
		draw_polyline(pts, Color(c_core.r, c_core.g, c_core.b, al), 1.6)

	var font := ThemeDB.fallback_font
	for ft in floating_texts:
		var col := Color(1.0, 0.85, 0.35, ft["alpha"]) if ft["crit"] else Color(0.95, 0.94, 1.0, ft["alpha"])
		draw_string(font, ft["pos"], ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 15 if ft["crit"] else 12, col)
