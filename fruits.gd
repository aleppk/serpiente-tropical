extends RefCounted
## Frutas dibujadas por código: manzana, naranja, piña y la fruta especial (carambola dorada).

const NAMES := ["manzana", "naranja", "piña"]
const COLORS := [Color("e8453c"), Color("ff9f2e"), Color("ffd23f")]


static func color_for(kind: int) -> Color:
	return COLORS[posmod(kind, COLORS.size())]


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := i * TAU / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _leaf(ci: CanvasItem, base: Vector2, tip: Vector2, w: float, col: Color) -> void:
	var mid := (base + tip) / 2.0
	var n := (tip - base).orthogonal().normalized() * w
	ci.draw_colored_polygon(PackedVector2Array([base, mid + n, tip, mid - n]), col)


static func draw_fruit(ci: CanvasItem, kind: int, c: Vector2, r: float, t: float) -> void:
	var pulse := 1.0 + 0.05 * sin(t * 6.0)
	r *= pulse
	# sombra
	ci.draw_circle(c + Vector2(0, r * 0.28), r * 0.8, Color(0, 0.1, 0.12, 0.28), true, -1.0, true)
	match posmod(kind, 3):
		0:
			ci.draw_circle(c + Vector2(-r * 0.3, r * 0.05), r * 0.72, Color("e8453c"), true, -1.0, true)
			ci.draw_circle(c + Vector2(r * 0.3, r * 0.05), r * 0.72, Color("e8453c"), true, -1.0, true)
			ci.draw_circle(c + Vector2(0, r * 0.12), r * 0.7, Color("f0574a"), true, -1.0, true)
			ci.draw_arc(c + Vector2(-r * 0.3, 0), r * 0.42, PI * 1.05, PI * 1.45, 8, Color(1, 1, 1, 0.55), maxf(2.0, r * 0.14), true)
			ci.draw_line(c + Vector2(0, -r * 0.5), c + Vector2(r * 0.08, -r * 0.95), Color("6b4423"), maxf(2.0, r * 0.14), true)
			_leaf(ci, c + Vector2(r * 0.08, -r * 0.8), c + Vector2(r * 0.7, -r * 1.1), r * 0.2, Color("5fcf6b"))
		1:
			ci.draw_circle(c + Vector2(0, r * 0.1), r * 0.86, Color("e8841a"), true, -1.0, true)
			ci.draw_circle(c, r * 0.84, Color("ffa73a"), true, -1.0, true)
			ci.draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.22, Color(1, 1, 1, 0.35), true, -1.0, true)
			for p in [Vector2(0.25, 0.1), Vector2(-0.1, 0.35), Vector2(0.4, 0.45), Vector2(-0.4, 0.05)]:
				ci.draw_circle(c + p * r, r * 0.04, Color(0.85, 0.5, 0.1, 0.8), true, -1.0, true)
			_leaf(ci, c + Vector2(0, -r * 0.8), c + Vector2(r * 0.65, -r * 1.05), r * 0.2, Color("5fcf6b"))
			_leaf(ci, c + Vector2(0, -r * 0.8), c + Vector2(-r * 0.5, -r * 1.05), r * 0.17, Color("49b85a"))
		_:
			# hojas de la corona
			for k in 3:
				var dx := (k - 1) * r * 0.32
				_leaf(ci, c + Vector2(dx * 0.4, -r * 0.55), c + Vector2(dx * 1.6, -r * 1.25), r * 0.14, Color("3fae56") if k != 1 else Color("5fcf6b"))
			var body := _ellipse(c + Vector2(0, r * 0.12), r * 0.62, r * 0.78)
			ci.draw_colored_polygon(body, Color("f2b21f"))
			ci.draw_colored_polygon(_ellipse(c + Vector2(-r * 0.05, r * 0.08), r * 0.55, r * 0.7), Color("ffd23f"))
			for k in range(-2, 3):
				ci.draw_line(c + Vector2(k * r * 0.28 - r * 0.45, -r * 0.5), c + Vector2(k * r * 0.28 + r * 0.45, r * 0.8), Color(0.75, 0.45, 0.05, 0.4), 1.5, true)
				ci.draw_line(c + Vector2(k * r * 0.28 + r * 0.45, -r * 0.5), c + Vector2(k * r * 0.28 - r * 0.45, r * 0.8), Color(0.75, 0.45, 0.05, 0.4), 1.5, true)


## Fruta especial: carambola dorada con halo y anillo que se vacía según el tiempo que le queda.
static func draw_bonus(ci: CanvasItem, c: Vector2, r: float, t: float, fraction: float) -> void:
	var pulse := 1.0 + 0.09 * sin(t * 8.0)
	for k in 3:
		ci.draw_circle(c, r * (1.9 - k * 0.3) * pulse, Color(1.0, 0.85, 0.3, 0.07 + k * 0.05), true, -1.0, true)
	var pts := PackedVector2Array()
	var rot := t * 0.8
	for i in 10:
		var a := rot - PI / 2.0 + i * TAU / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r * 1.12 if i % 2 == 0 else r * 0.55) * pulse)
	ci.draw_colored_polygon(pts, Color("e0a020"))
	var inner := PackedVector2Array()
	for i in 10:
		var a := rot - PI / 2.0 + i * TAU / 10.0
		inner.append(c + Vector2(cos(a), sin(a)) * (r * 0.95 if i % 2 == 0 else r * 0.48) * pulse)
	ci.draw_colored_polygon(inner, Color("ffd84d"))
	ci.draw_circle(c + Vector2(-r * 0.15, -r * 0.15), r * 0.14, Color(1, 1, 1, 0.8), true, -1.0, true)
	var col := Color("fff2b0") if fraction > 0.3 else Color("ff8a6a")
	ci.draw_arc(c, r * 1.35, -PI / 2.0, -PI / 2.0 + TAU * clampf(fraction, 0.0, 1.0), 40, col, 3.0, true)
