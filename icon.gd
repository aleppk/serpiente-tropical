extends Control
## Iconos sencillos dibujados por código (sin depender de glifos de la fuente).

var kind := "pause":
	set(v):
		kind = v
		queue_redraw()
var tint := Color.WHITE:
	set(v):
		tint = v
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.5
	var lw := maxf(2.0, r * 0.14)
	match kind:
		"pause":
			draw_rect(Rect2(c + Vector2(-0.6, -0.7) * r, Vector2(0.4, 1.4) * r), tint, true)
			draw_rect(Rect2(c + Vector2(0.2, -0.7) * r, Vector2(0.4, 1.4) * r), tint, true)
		"play":
			_poly(PackedVector2Array([c + Vector2(-0.55, -0.8) * r, c + Vector2(0.8, 0.0) * r, c + Vector2(-0.55, 0.8) * r]), tint)
		"retry":
			draw_arc(c, r * 0.65, -0.4, TAU - 0.9, 28, tint, lw * 1.4, true)
			var tip := c + Vector2(cos(-0.4), sin(-0.4)) * r * 0.65
			_poly(PackedVector2Array([tip + Vector2(-0.05, -0.55) * r, tip + Vector2(0.55, 0.25) * r, tip + Vector2(-0.45, 0.2) * r]), tint)
		"home":
			_poly(PackedVector2Array([c + Vector2(-0.95, -0.05) * r, c + Vector2(0, -0.9) * r, c + Vector2(0.95, -0.05) * r]), tint)
			draw_rect(Rect2(c + Vector2(-0.65, -0.05) * r, Vector2(1.3, 0.9) * r), tint, true)
			draw_rect(Rect2(c + Vector2(-0.15, 0.3) * r, Vector2(0.3, 0.55) * r), Color(0, 0, 0, 0.35), true)
		"trophy":
			draw_circle(c + Vector2(0, -0.1) * r, r * 0.62, tint, true, -1.0, true)
			draw_rect(Rect2(c + Vector2(-0.62, -0.75) * r, Vector2(1.24, 0.65) * r), tint, true)
			draw_arc(c + Vector2(-0.62, -0.3) * r, r * 0.3, PI * 0.5, PI * 1.5, 10, tint, lw, true)
			draw_arc(c + Vector2(0.62, -0.3) * r, r * 0.3, -PI * 0.5, PI * 0.5, 10, tint, lw, true)
			draw_rect(Rect2(c + Vector2(-0.12, 0.35) * r, Vector2(0.24, 0.35) * r), tint, true)
			draw_rect(Rect2(c + Vector2(-0.5, 0.68) * r, Vector2(1.0, 0.24) * r), tint, true)
		"clock":
			draw_circle(c, r * 0.9, tint, false, lw, true)
			draw_line(c, c + Vector2(0, -0.55) * r, tint, lw, true)
			draw_line(c, c + Vector2(0.4, 0.2) * r, tint, lw, true)
		"length":
			draw_polyline(PackedVector2Array([c + Vector2(-0.85, 0.3) * r, c + Vector2(-0.4, -0.3) * r, c + Vector2(0.1, 0.3) * r, c + Vector2(0.6, -0.3) * r]), tint, lw * 1.5, true)
			draw_circle(c + Vector2(0.75, -0.35) * r, r * 0.2, tint, true, -1.0, true)
		"sound", "mute":
			var body := PackedVector2Array([c + Vector2(-0.85, -0.3) * r, c + Vector2(-0.4, -0.3) * r, c + Vector2(0.1, -0.8) * r,
				c + Vector2(0.1, 0.8) * r, c + Vector2(-0.4, 0.3) * r, c + Vector2(-0.85, 0.3) * r])
			_poly(body, tint)
			if kind == "sound":
				draw_arc(c + Vector2(0.1, 0) * r, r * 0.45, -0.9, 0.9, 12, tint, lw * 0.9, true)
				draw_arc(c + Vector2(0.1, 0) * r, r * 0.8, -0.9, 0.9, 16, tint, lw * 0.9, true)
			else:
				draw_line(c + Vector2(0.35, -0.35) * r, c + Vector2(0.95, 0.35) * r, tint, lw, true)
				draw_line(c + Vector2(0.95, -0.35) * r, c + Vector2(0.35, 0.35) * r, tint, lw, true)
		"vibrate", "novibrate":
			var rect := Rect2(c - Vector2(0.35, 0.75) * r, Vector2(0.7, 1.5) * r)
			draw_rect(rect, tint, false, lw * 0.9, true)
			for side in [-1.0, 1.0]:
				draw_line(c + Vector2(0.6 * side, -0.4) * r, c + Vector2(0.6 * side, 0.4) * r, tint, lw * 0.7, true)
				draw_line(c + Vector2(0.85 * side, -0.25) * r, c + Vector2(0.85 * side, 0.25) * r, tint, lw * 0.7, true)
			if kind == "novibrate":
				draw_line(c + Vector2(-0.9, 0.9) * r, c + Vector2(0.9, -0.9) * r, Color.html("e8574a"), lw * 1.1, true)


func _poly(pts: PackedVector2Array, col: Color) -> void:
	draw_colored_polygon(pts, col)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, col, 1.0, true)
