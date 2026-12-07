extends Control
## Serpiente ondulante decorativa para el menú.

const SnakeDraw = preload("res://snake_draw.gd")
const Fruits = preload("res://fruits.gd")

var t := 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var cy := size.y * 0.5
	var pts: Array = []
	var head_x := w * 0.78 + sin(t * 0.7) * 10.0
	for i in 26:
		var x := head_x - i * 13.0
		pts.append(Vector2(x, cy + sin(x * 0.045 - t * 2.6) * size.y * 0.28))
	var dir: Vector2 = (pts[0] - pts[1]).normalized()
	Fruits.draw_fruit(self, 0, Vector2(w * 0.93, cy + sin(t * 2.0) * 4.0), 20.0, t)
	SnakeDraw.draw_snake(self, pts, 17.0, dir, t, false)
