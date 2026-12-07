extends SceneTree
## Pruebas automáticas de Serpiente Tropical.
## Uso: godot --headless --path . --script res://tests/run_tests.gd

const Game = preload("res://game.gd")
const Store = preload("res://store.gd")

var failures := 0
var checks := 0


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("  FALLO: ", what)


func _initialize() -> void:
	print("== Lógica")
	test_start()
	test_movement()
	test_growth_and_score()
	test_reversal_and_queue()
	test_walls()
	test_wrap()
	test_self_collision()
	test_tail_follow()
	test_food_never_on_snake()
	test_speed()
	test_bonus()
	test_timed()
	test_determinism()
	test_full_board()
	print("== Guardado")
	test_store()
	print("== Interfaz")
	await test_ui()
	for i in 5:
		await process_frame
	print("Resultado: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)


func fresh(mode: int = Game.MODE_CLASSIC, seed_value: int = 7) -> Game:
	var g := Game.new()
	g.reset(mode, seed_value)
	return g


## Pone la comida lejos para que no interfiera.
func park_food(g: Game) -> void:
	g.food = Vector2i(0, 0)
	g.bonus = Game.NO_CELL


func test_start() -> void:
	var g := fresh()
	check(g.snake.size() == Game.START_LENGTH, "longitud inicial")
	check(g.snake[0] == Vector2i(7, 12) and g.dir == Game.UP, "cabeza al centro mirando arriba")
	check(g.alive and g.score == 0, "empieza viva y sin puntos")
	check(g.food != Game.NO_CELL, "hay comida colocada")
	check(not g.snake.has(g.food), "comida inicial fuera de la serpiente")


func test_movement() -> void:
	var g := fresh()
	park_food(g)
	var head := g.snake[0]
	check(g.step() == "move", "paso normal devuelve move")
	check(g.snake[0] == head + Game.UP and g.snake.size() == 3, "avanza una casilla sin crecer")
	check(g.prev_head == head, "prev_head guardada para interpolar")
	g.queue_dir(Game.RIGHT)
	g.step()
	check(g.dir == Game.RIGHT and g.snake[0] == head + Game.UP + Game.RIGHT, "gira a la derecha")


func test_growth_and_score() -> void:
	var g := fresh()
	g.bonus = Game.NO_CELL
	g.food = g.snake[0] + Game.UP
	check(g.step() == "eat", "comer devuelve eat")
	check(g.snake.size() == 4 and g.score == Game.FOOD_POINTS and g.eaten == 1, "crece y suma 10")
	check(g.grew, "marca crecimiento")
	check(g.food != Game.NO_CELL and not g.snake.has(g.food), "nueva comida libre")
	g.food = Vector2i(0, 0)
	g.step()
	check(not g.grew and g.snake.size() == 4, "al paso siguiente no crece")


func test_reversal_and_queue() -> void:
	var g := fresh()
	park_food(g)
	check(not g.queue_dir(Game.DOWN), "rechaza giro de 180°")
	check(not g.queue_dir(Game.UP), "ignora la misma dirección")
	check(g.queue_dir(Game.LEFT), "acepta giro de lado")
	check(not g.queue_dir(Game.RIGHT), "rechaza inverso del giro encolado")
	check(g.queue_dir(Game.DOWN), "acepta segundo giro encolado (izq → abajo)")
	check(not g.queue_dir(Game.RIGHT), "cola máxima de 2")
	check(g.queue.size() == 2, "cola con 2 giros")
	g.step()
	check(g.dir == Game.LEFT and g.queue.size() == 1, "primer paso aplica el primer giro")
	g.step()
	check(g.dir == Game.DOWN and g.alive, "segundo paso aplica el segundo giro")
	# Dos giros rápidos no permiten chocar contra uno mismo: arriba → izq → abajo es válido, pero
	# arriba → derecha → izquierda no se acepta.
	var h := fresh()
	park_food(h)
	h.queue_dir(Game.RIGHT)
	check(not h.queue_dir(Game.LEFT), "no se puede invertir en cola (derecha → izquierda)")


func test_walls() -> void:
	var g := fresh(Game.MODE_CLASSIC)
	park_food(g)
	g.food = Vector2i(14, 24)
	var n := 0
	while g.alive and n < 100:
		g.step()
		n += 1
	check(not g.alive and g.reason == "pared", "choca contra la pared de arriba")
	check(n == 13, "tarda 13 pasos en llegar a la pared (%d)" % n)
	check(g.step() == "dead", "muerta no se mueve")


func test_wrap() -> void:
	var g := fresh(Game.MODE_WRAP)
	park_food(g)
	g.food = Vector2i(14, 24)
	for i in 12:
		g.step()
	check(g.alive and g.snake[0] == Vector2i(7, 0), "llega al borde de arriba")
	g.step()
	check(g.alive and g.snake[0] == Vector2i(7, Game.ROWS - 1), "reaparece por abajo")
	g.queue_dir(Game.LEFT)
	for i in 8:
		g.step()
	check(g.alive and g.snake[0].x == 14 and g.wraps(), "cruza el lado izquierdo y aparece a la derecha")


func test_self_collision() -> void:
	var g := fresh()
	park_food(g)
	g.food = Vector2i(14, 24)
	# serpiente larga en forma de espiral cerrada: cabeza a punto de pisar el cuerpo
	g.snake = [Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4), Vector2i(5, 4)]
	g.dir = Game.UP
	g.queue = []
	g.queue_dir(Game.RIGHT)  # (5,5) → (6,5): cuerpo
	check(g.step() == "dead" and g.reason == "cuerpo", "choca con su propio cuerpo")
	check(g.snake[0] == Vector2i(5, 5), "al morir no se mueve")


func test_tail_follow() -> void:
	var g := fresh()
	park_food(g)
	g.food = Vector2i(14, 24)
	# cuadrado de 2×2: la cabeza pisa la casilla que la cola libera en ese mismo paso
	g.snake = [Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5)]
	g.dir = Game.UP
	g.queue = []
	g.queue_dir(Game.RIGHT)
	check(g.step() == "move" and g.alive, "pisar la casilla de la cola que se aparta es válido")
	# pero si come en ese paso la cola no se aparta y es choque
	var h := fresh()
	h.snake = [Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5)]
	h.dir = Game.UP
	h.queue = []
	h.queue_dir(Game.RIGHT)
	h.food = Vector2i(6, 5)
	h.bonus = Game.NO_CELL
	check(h.step() == "dead", "si la cola no se aparta (comida) es choque")


func test_food_never_on_snake() -> void:
	var ok := true
	for s in 20:
		var g := fresh(Game.MODE_WRAP, s)
		for i in 400:
			# la IA simple busca la comida girando hacia ella
			var h := g.snake[0]
			var want := Game.UP
			if g.food.x > h.x: want = Game.RIGHT
			elif g.food.x < h.x: want = Game.LEFT
			elif g.food.y > h.y: want = Game.DOWN
			g.queue_dir(want)
			if g.step() == "dead":
				break
			if g.snake.has(g.food) or (g.bonus != Game.NO_CELL and g.snake.has(g.bonus)) or g.food == g.bonus:
				ok = false
	check(ok, "la comida nunca aparece sobre la serpiente (20 partidas)")
	var g2 := fresh()
	check(g2.free_cells().size() == Game.COLS * Game.ROWS - g2.snake.size() - 1, "casillas libres = total − serpiente − comida")


func test_speed() -> void:
	var g := fresh()
	check(is_equal_approx(g.step_interval(), Game.BASE_INTERVAL), "velocidad inicial")
	g.eaten = 10
	check(g.step_interval() < Game.BASE_INTERVAL, "acelera al comer")
	g.eaten = 1000
	check(is_equal_approx(g.step_interval(), Game.MIN_INTERVAL), "velocidad máxima limitada")


func test_bonus() -> void:
	var g := fresh()
	g.bonus = Game.NO_CELL
	g.eaten = Game.BONUS_EVERY - 1
	g.food = g.snake[0] + Game.UP
	g.step()
	check(g.bonus != Game.NO_CELL and g.bonus_left > 0, "cada 5 frutas aparece la especial")
	check(not g.snake.has(g.bonus) and g.bonus != g.food, "la especial no pisa serpiente ni fruta")
	# comerla
	var g2 := fresh()
	g2.food = Vector2i(0, 0)
	g2.bonus = g2.snake[0] + Game.UP
	g2.bonus_left = 10
	check(g2.step() == "bonus" and g2.score == Game.BONUS_POINTS and g2.snake.size() == 4, "especial da 50 y hace crecer")
	check(g2.bonus == Game.NO_CELL, "la especial desaparece al comerla")
	# caducar
	var g3 := fresh(Game.MODE_WRAP)
	g3.food = Vector2i(0, 0)
	g3.bonus = Vector2i(14, 24)
	g3.bonus_left = 2
	g3.step()
	check(g3.bonus != Game.NO_CELL, "aún no ha caducado")
	g3.step()
	check(g3.bonus == Game.NO_CELL, "caduca tras sus pasos")


func test_timed() -> void:
	var g := fresh(Game.MODE_TIMED)
	check(is_equal_approx(g.time_left, 60.0), "60 s al empezar")
	check(not g.add_time(30.0) and is_equal_approx(g.time_left, 30.0), "descuenta tiempo")
	check(g.add_time(31.0), "se acaba el tiempo")
	check(not g.alive and g.reason == "tiempo" and g.time_left == 0.0, "partida terminada por tiempo")
	var c := fresh(Game.MODE_CLASSIC)
	c.add_time(100.0)
	check(c.alive and is_equal_approx(c.time_left, 60.0), "en clásico no corre el reloj")
	var t := fresh(Game.MODE_TIMED)
	park_food(t)
	t.food = Vector2i(14, 24)
	for i in 14:
		t.step()
	check(t.reason == "pared", "contrarreloj también tiene paredes")


func test_determinism() -> void:
	var a := fresh(Game.MODE_CLASSIC, 42)
	var b := fresh(Game.MODE_CLASSIC, 42)
	var c := fresh(Game.MODE_CLASSIC, 43)
	check(a.food == b.food and a.food_kind == b.food_kind, "misma semilla, misma comida")
	var diff := false
	for s in 10:
		if fresh(Game.MODE_CLASSIC, s).food != a.food:
			diff = true
	check(diff, "semillas distintas dan comidas distintas")
	check(c.snake == a.snake, "posición inicial igual")


func test_full_board() -> void:
	var g := fresh(Game.MODE_WRAP)
	var cells: Array[Vector2i] = []
	for y in Game.ROWS:
		for x in Game.COLS:
			cells.append(Vector2i(x, y))
	# serpiente que llena todo salvo una casilla (recorrido en serpentina) y comida en ella
	var path: Array[Vector2i] = []
	for y in Game.ROWS:
		for x in Game.COLS:
			path.append(Vector2i(x if y % 2 == 0 else Game.COLS - 1 - x, y))
	var last: Vector2i = path.pop_back()
	path.reverse()  # cabeza al final del recorrido
	g.snake = path
	g.food = last
	g.bonus = Game.NO_CELL
	var head := g.snake[0]
	g.dir = last - head if (last - head).length() == 1.0 else Game.UP
	g.queue = []
	var res := g.step()
	check(res == "eat" and not g.alive and g.reason == "completo", "tablero lleno = victoria total")
	check(g.food == Game.NO_CELL, "sin hueco no se coloca comida")


func test_store() -> void:
	var path := "user://test_serpiente.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var d := Store.load_data(path)
	check(d.best.clasico == 0 and d.sound and d.vibration, "sin archivo: valores por defecto")
	d.best.clasico = 120
	d.best.contrarreloj = 340
	d.sound = false
	d.vibration = false
	check(Store.save_data(d, path), "guarda correctamente")
	var r := Store.load_data(path)
	check(r.best.clasico == 120 and r.best.contrarreloj == 340 and r.best.sinparedes == 0, "récords recuperados")
	check(r.sound == false and r.vibration == false, "ajustes recuperados")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_ui() -> void:
	var scene: PackedScene = load("res://main.tscn")
	var main: Node = scene.instantiate()
	main.save_path = "user://test_ui.cfg"
	root.add_child(main)
	main.data = Store.default_data()
	for i in 5:
		await process_frame
	check(main.state == main.State.MENU, "arranca en el menú")
	main.start_game(Game.MODE_CLASSIC)
	await process_frame
	check(main.state == main.State.READY, "partida lista para empezar")
	main.try_turn(Game.RIGHT)
	check(main.state == main.State.PLAYING, "el primer giro arranca la partida")
	for i in 40:
		await process_frame
	main.game.food = Vector2i(0, 0)
	main.pause_game()
	check(main.state == main.State.PAUSED, "pausa")
	main.resume_game()
	check(main.state == main.State.PLAYING, "reanuda")
	main.game.alive = false
	main.game.reason = "pared"
	main.game.score = 30
	main.finish_game()
	check(main.state == main.State.OVER, "fin de partida")
	check(main.data.best.clasico == 30, "récord actualizado")
	main.go_menu()
	check(main.state == main.State.MENU, "vuelve al menú")
	await test_bot(main, Game.MODE_WRAP)
	await test_bot(main, Game.MODE_TIMED)
	# fin por tiempo desde la interfaz
	main.start_game(Game.MODE_TIMED)
	main.try_turn(Game.RIGHT)
	main.game.time_left = 0.12
	for i in 4:
		main._process(0.05)
	check(main.state == main.State.OVER and main.game.reason == "tiempo", "contrarreloj termina por tiempo desde la interfaz")
	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_ui.cfg"))


## Un jugador automático avanza la partida a base de _process manuales para ejercitar comer, bonus,
## efectos, muerte y fin de partida sin errores de script.
func test_bot(main: Node, mode: int) -> void:
	main.start_game(mode)
	var g: Game = main.game
	main.try_turn(Game.LEFT)
	g.food = g.snake[0] + Game.LEFT * 3
	var ate := 0
	var n := 0
	while main.state == main.State.PLAYING and n < 4000:
		var h := g.snake[0]
		var target := g.bonus if g.bonus != Game.NO_CELL else g.food
		var want := g.dir
		if target.x > h.x: want = Game.RIGHT
		elif target.x < h.x: want = Game.LEFT
		elif target.y > h.y: want = Game.DOWN
		elif target.y < h.y: want = Game.UP
		main.try_turn(want)
		var before := g.score
		main._process(0.05)
		if g.score > before:
			ate += 1
		n += 1
	check(ate > 0, "el jugador automático come en modo %s (%d veces)" % [Game.MODE_IDS[mode], ate])
	check(main.state == main.State.OVER, "la partida acaba (%s, %d ticks)" % [g.reason, n])
	for i in 3:
		await process_frame
