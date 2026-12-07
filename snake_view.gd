extends Control
## Tablero: cuadrícula, paredes, frutas y serpiente con movimiento interpolado entre pasos.

const Game = preload("res://game.gd")
const SnakeDraw = preload("res://snake_draw.gd")
const Fruits = preload("res://fruits.gd")

var game: Game
var cell := 32.0
var alpha := 1.0          # progreso (0..1) entre el paso anterior y el actual
var t := 0.0
var dead := false
var flash := 0.0          # destello al comer o morir (se apaga solo)


func cell_center(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * cell


func cell_global_center(c: Vector2i) -> Vector2:
	return global_position + cell_center(c) * get_global_transform().get_scale()


func fit(cell_px: float) -> void:
	cell = cell_px
	size = Vector2(Game.COLS, Game.ROWS) * cell


func _process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta * 2.5)
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var w := Game.COLS * cell
	var h := Game.ROWS * cell
	# panel y paredes
	draw_rect(Rect2(-2, 6, w + 4, h + 4), Color(0, 0.1, 0.12, 0.35))
	draw_rect(Rect2(0, 0, w, h), Color("0a4650"))
	for y in Game.ROWS:
		for x in Game.COLS:
			if (x + y) % 2 == 0:
				draw_rect(Rect2(x * cell, y * cell, cell, cell), Color(1, 1, 1, 0.045))
	if flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.35, 0.3, flash * 0.28) if dead else Color(1, 1, 0.8, flash * 0.06))
	if game.wraps():
		# borde punteado que se desplaza: se puede atravesar
		var off := fmod(t * 24.0, 24.0)
		var col := Color(0.5, 0.95, 0.95, 0.75)
		var x := -off
		while x < w:
			var a := maxf(0.0, x)
			var b := minf(w, x + 12.0)
			if b > a:
				draw_line(Vector2(a, -3), Vector2(b, -3), col, 4.0)
				draw_line(Vector2(w - b, h + 3), Vector2(w - a, h + 3), col, 4.0)
			x += 24.0
		var y := -off
		while y < h:
			var a := maxf(0.0, y)
			var b := minf(h, y + 12.0)
			if b > a:
				draw_line(Vector2(-3, h - b), Vector2(-3, h - a), col, 4.0)
				draw_line(Vector2(w + 3, a), Vector2(w + 3, b), col, 4.0)
			y += 24.0
	else:
		var wall := Color("e9b872")
		draw_rect(Rect2(-4, -4, w + 8, h + 8), Color("8a5a2b"), false, 8.0)
		draw_rect(Rect2(-4, -4, w + 8, h + 8), wall, false, 5.0)
	# frutas
	if game.food != Game.NO_CELL:
		Fruits.draw_fruit(self, game.food_kind, cell_center(game.food), cell * 0.5, t)
	if game.bonus != Game.NO_CELL:
		Fruits.draw_bonus(self, cell_center(game.bonus), cell * 0.5, t, float(game.bonus_left) / Game.BONUS_STEPS)
	_draw_snake()


## Puntos del dibujo (cabeza primero). La cabeza avanza de la casilla anterior a la actual y la cola
## retrocede desde la casilla que acaba de dejar, de modo que el largo visible es constante.
func snake_points() -> Array:
	var s := game.snake
	var n := s.size()
	var pts: Array = []
	for i in n:
		pts.append(cell_center(s[i]))
	if n >= 2 and not dead:
		var a := clampf(alpha, 0.0, 1.0)
		if (Vector2(s[0]) - Vector2(game.prev_head)).length() < 1.5:
			pts[0] = cell_center(game.prev_head).lerp(cell_center(s[0]), a)
		if not game.grew and (Vector2(s[n - 1]) - Vector2(game.prev_tail)).length() < 1.5:
			pts.append(cell_center(game.prev_tail).lerp(cell_center(s[n - 1]), a))
	return pts


func _draw_snake() -> void:
	var pts := snake_points()
	SnakeDraw.draw_snake(self, pts, cell * 0.46, Vector2(game.dir), t, dead, true, game.steps)
