extends Control
## Fondo tropical animado: cielo-mar en degradado, sol, nubes, olas e islas.

var t := 0.0
var _clouds := [Vector3(0.12, 0.17, 1.0), Vector3(0.62, 0.09, 0.8), Vector3(0.95, 0.22, 0.65)]


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Degradado vertical
	var top := Color.html("0f6b72")
	var bottom := Color.html("08434b")
	var bands := 24
	for i in bands:
		var y0 := h * i / bands
		draw_rect(Rect2(0, y0, w, h / bands + 1.0), top.lerp(bottom, float(i) / (bands - 1)))
	# Sol con halo
	var sun := Vector2(w * 0.64, 24)
	for k in 4:
		draw_circle(sun, 54 - k * 7, Color(1.0, 0.86, 0.55, 0.05 + k * 0.03), true, -1.0, true)
	var rot := t * 0.15
	for k in 12:
		var a := rot + k * TAU / 12.0
		draw_line(sun + Vector2(cos(a), sin(a)) * 36, sun + Vector2(cos(a), sin(a)) * 44, Color(1.0, 0.9, 0.6, 0.35), 4, true)
	draw_circle(sun, 28, Color.html("f7d58c"), true, -1.0, true)
	draw_circle(sun + Vector2(-6, -6), 18, Color.html("fbe3ad"), true, -1.0, true)
	# Nubes que se desplazan
	for cl in _clouds:
		var x := fposmod(cl.x * (w + 200) + t * 6.0 * cl.z, w + 200) - 100
		_cloud(Vector2(x, cl.y * h), 26 * cl.z)
	# Colinas lejanas
	draw_colored_polygon(PackedVector2Array([Vector2(0, 200), Vector2(90, 140), Vector2(170, 190), Vector2(270, 150),
		Vector2(400, 205), Vector2(w, 175), Vector2(w, 260), Vector2(0, 260)]), Color(0.16, 0.5, 0.48, 0.55))
	# Olas suaves
	for row in 9:
		var y := 260.0 + row * (h - 300.0) / 8.0
		var pts := PackedVector2Array()
		for i in 28:
			var x := w * i / 27.0
			pts.append(Vector2(x, y + sin(x * 0.03 + t * 0.8 + row) * 4.0))
		draw_polyline(pts, Color(0.55, 0.95, 0.9, 0.05), 3.0, true)
	# Islas en las esquinas inferiores
	draw_circle(Vector2(-40, h + 110), 270, Color.html("1b7a6c"), true, -1.0, true)
	draw_circle(Vector2(w + 40, h + 95), 235, Color.html("176b5f"), true, -1.0, true)
	draw_circle(Vector2(-40, h + 150), 270, Color(0.95, 0.85, 0.6, 0.12), true, -1.0, true)


func _cloud(p: Vector2, s: float) -> void:
	var col := Color(1, 1, 1, 0.13)
	draw_circle(p, s, col, true, -1.0, true)
	draw_circle(p + Vector2(s * 0.9, s * 0.15), s * 0.8, col, true, -1.0, true)
	draw_circle(p + Vector2(-s * 0.9, s * 0.2), s * 0.7, col, true, -1.0, true)
	draw_circle(p + Vector2(s * 0.2, -s * 0.5), s * 0.75, col, true, -1.0, true)
