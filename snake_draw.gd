extends RefCounted
## Dibujo de la serpiente: cuerpo redondeado con degradado y manchas, cabeza con ojos y lengua.

const HEAD_COL := Color("a6ec5f")
const MID_COL := Color("4fc46a")
const TAIL_COL := Color("2a9d86")
const OUTLINE_COL := Color("0b4a40")
const DEAD_COL := Color("b9b27a")


static func body_color(k: float, dead: bool) -> Color:
	var col := HEAD_COL.lerp(MID_COL, clampf(k * 2.0, 0.0, 1.0)) if k < 0.5 else MID_COL.lerp(TAIL_COL, (k - 0.5) * 2.0)
	if dead:
		col = col.lerp(DEAD_COL, 0.65)
	return col


## pts[0] es la cabeza. `radius` es el radio del cuerpo junto a la cabeza.
static func draw_snake(ci: CanvasItem, pts: Array, radius: float, heading: Vector2, t: float, dead: bool = false, tongue: bool = true, phase: int = 0) -> void:
	var n := pts.size()
	if n == 0:
		return
	var radii: Array = []
	for i in n:
		var k := float(i) / maxf(1.0, n - 1.0)
		radii.append(radius * lerpf(0.9, 0.5, k * k * 0.6 + k * 0.4))
	# contorno oscuro
	for i in range(n - 1, -1, -1):
		var r: float = radii[i]
		if i < n - 1 and (pts[i] - pts[i + 1]).length() < radius * 3.0:
			ci.draw_line(pts[i], pts[i + 1], OUTLINE_COL, (r + radii[i + 1]) + 4.0, true)
		ci.draw_circle(pts[i], r + 2.0, OUTLINE_COL, true, -1.0, true)
	# relleno con degradado, de la cola a la cabeza
	for i in range(n - 1, -1, -1):
		var r: float = radii[i]
		var col := body_color(float(i) / maxf(1.0, n - 1.0), dead)
		if i < n - 1 and (pts[i] - pts[i + 1]).length() < radius * 3.0:
			var col2 := body_color(float(i + 1) / maxf(1.0, n - 1.0), dead)
			ci.draw_line(pts[i], pts[i + 1], col.lerp(col2, 0.5), r + radii[i + 1], true)
		ci.draw_circle(pts[i], r, col, true, -1.0, true)
	# brillo y manchas
	for i in range(n - 1, 0, -1):
		var r: float = radii[i]
		var col := body_color(float(i) / maxf(1.0, n - 1.0), dead)
		ci.draw_circle(pts[i] + Vector2(-r * 0.18, -r * 0.22), r * 0.45, Color(1, 1, 1, 0.16), true, -1.0, true)
		if posmod(i - phase, 2) == 0:
			ci.draw_circle(pts[i], r * 0.36, col.darkened(0.25), true, -1.0, true)
	_draw_head(ci, pts[0], radius, heading, t, dead, tongue)


static func _draw_head(ci: CanvasItem, p: Vector2, radius: float, heading: Vector2, t: float, dead: bool, tongue: bool) -> void:
	var f := heading.normalized() if heading.length() > 0.01 else Vector2.UP
	var s := f.orthogonal()
	var hr := radius * 1.22
	# lengua que sale y entra
	if tongue and not dead and fmod(t, 2.0) < 0.4:
		var ext := sin(fmod(t, 2.0) / 0.4 * PI) * radius * 0.95
		var base := p + f * hr * 0.9
		var tip := base + f * ext
		ci.draw_line(base, tip, Color("e8454f"), 2.5, true)
		ci.draw_line(tip, tip + (f + s * 0.6) * radius * 0.28, Color("e8454f"), 2.0, true)
		ci.draw_line(tip, tip + (f - s * 0.6) * radius * 0.28, Color("e8454f"), 2.0, true)
	# cabeza algo alargada hacia delante
	ci.draw_circle(p + f * hr * 0.12, hr + 2.0, OUTLINE_COL, true, -1.0, true)
	ci.draw_circle(p + f * hr * 0.12, hr, body_color(0.0, dead), true, -1.0, true)
	ci.draw_circle(p + f * hr * 0.05 + Vector2(-hr * 0.12, -hr * 0.2), hr * 0.5, Color(1, 1, 1, 0.14), true, -1.0, true)
	# ojos
	for side in [-1.0, 1.0]:
		var e: Vector2 = p + f * hr * 0.28 + s * side * hr * 0.52
		var er := hr * 0.36
		ci.draw_circle(e, er + 1.2, OUTLINE_COL, true, -1.0, true)
		ci.draw_circle(e, er, Color("fffdf0"), true, -1.0, true)
		if dead:
			var d := er * 0.55
			ci.draw_line(e + Vector2(-d, -d), e + Vector2(d, d), OUTLINE_COL, 2.0, true)
			ci.draw_line(e + Vector2(-d, d), e + Vector2(d, -d), OUTLINE_COL, 2.0, true)
		else:
			ci.draw_circle(e + f * er * 0.3, er * 0.52, Color("12332f"), true, -1.0, true)
			ci.draw_circle(e + f * er * 0.3 + Vector2(-er * 0.15, -er * 0.2), er * 0.16, Color.WHITE, true, -1.0, true)
	# mejillas
	for side in [-1.0, 1.0]:
		ci.draw_circle(p - f * hr * 0.2 + s * side * hr * 0.7, hr * 0.14, Color(1, 0.55, 0.5, 0.35), true, -1.0, true)
