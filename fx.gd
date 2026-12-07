extends Control
## Capa de efectos: partículas, textos flotantes y monedas que vuelan al contador.

const IconScript = preload("res://icon.gd")

var _parts: Array = []
var font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _local(global_pos: Vector2) -> Vector2:
	return global_pos - global_position


func burst(global_pos: Vector2, color: Color, count: int = 14, speed: float = 220.0) -> void:
	var p := _local(global_pos)
	for i in count:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a)) * randf_range(speed * 0.4, speed)
		_parts.append({"p": p, "v": v, "life": randf_range(0.45, 0.8), "t": 0.0,
			"c": color.lerp(Color.WHITE, randf() * 0.5), "s": randf_range(3.0, 7.0), "star": randf() < 0.45})
	set_process(true)


func ring(global_pos: Vector2, color: Color) -> void:
	_parts.append({"p": _local(global_pos), "v": Vector2.ZERO, "life": 0.45, "t": 0.0, "c": color, "s": 10.0, "ring": true})
	set_process(true)


func _process(delta: float) -> void:
	for part in _parts:
		part.t += delta
		part.p += part.v * delta
		part.v = part.v * (1.0 - 3.0 * delta) + Vector2(0, 260) * delta
	_parts = _parts.filter(func(q): return q.t < q.life)
	if _parts.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for part in _parts:
		var k: float = part.t / part.life
		var col: Color = part.c
		col.a = 1.0 - k
		if part.get("ring", false):
			draw_arc(part.p, 20.0 + k * 50.0, 0, TAU, 40, col, 5.0 * (1.0 - k) + 1.0, true)
		elif part.star:
			_star(part.p, part.s * (1.0 - k * 0.5), col)
		else:
			draw_circle(part.p, part.s * (1.0 - k * 0.6), col, true, -1.0, true)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := -PI / 2.0 + i * TAU / 8.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r * 1.6 if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


func float_text(global_pos: Vector2, text: String, color: Color = Color.html("fff4da"), font_size: int = 26) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.2, 0.18, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.size = Vector2(240, 40)
	l.position = _local(global_pos) - Vector2(120, 20)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.6, 0.6)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 60, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)


## Monedas que vuelan de `from` a `to` (coordenadas globales). `on_arrive` se llama con cada llegada.
func fly_icons(from: Vector2, to: Vector2, kind: String, count: int, on_arrive: Callable = Callable()) -> void:
	for i in count:
		var ic := Control.new()
		ic.set_script(IconScript)
		ic.kind = kind
		ic.size = Vector2(26, 26)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ic)
		var start := _local(from) + Vector2(randf_range(-22, 22), randf_range(-14, 14)) - ic.size / 2.0
		var end := _local(to) - ic.size / 2.0
		var mid := (start + end) / 2.0 + Vector2(randf_range(-80, 80), -randf_range(40, 120))
		ic.position = start
		ic.modulate.a = 0.0
		var tw := ic.create_tween()
		tw.tween_interval(i * 0.06)
		tw.tween_property(ic, "modulate:a", 1.0, 0.08)
		tw.tween_method(func(k: float): ic.position = start.lerp(mid, k).lerp(mid.lerp(end, k), k), 0.0, 1.0, 0.55) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		if on_arrive.is_valid():
			tw.tween_callback(on_arrive)
		tw.tween_callback(ic.queue_free)
