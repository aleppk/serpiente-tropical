extends RefCounted
## Lógica pura de la serpiente (sin interfaz): cuadrícula, movimiento, comida, puntos y modos.

const COLS := 15
const ROWS := 25

const MODE_CLASSIC := 0   # paredes mortales
const MODE_WRAP := 1      # sin paredes: sales por un lado y entras por el contrario
const MODE_TIMED := 2     # contrarreloj: 60 s, con paredes
const MODE_IDS := ["clasico", "sinparedes", "contrarreloj"]
const MODE_NAMES := ["Clásico", "Sin paredes", "Contrarreloj"]

const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)
const LEFT := Vector2i(-1, 0)
const RIGHT := Vector2i(1, 0)

const START_LENGTH := 3
const MAX_QUEUE := 2
const FOOD_POINTS := 10
const BONUS_POINTS := 50
const BONUS_EVERY := 5        # cada 5 frutas normales aparece una fruta especial
const BONUS_STEPS := 40       # pasos que dura la fruta especial
const TIMED_SECONDS := 60.0
const FOOD_KINDS := 3

const BASE_INTERVAL := 0.20   # segundos por paso al empezar
const MIN_INTERVAL := 0.085
const INTERVAL_DROP := 0.0035 # lo que se acorta el paso por cada fruta comida

const NO_CELL := Vector2i(-1, -1)

var mode := MODE_CLASSIC
var rng := RandomNumberGenerator.new()
var snake: Array[Vector2i] = []   # snake[0] es la cabeza
var dir := UP
var queue: Array[Vector2i] = []
var food := NO_CELL
var food_kind := 0
var bonus := NO_CELL
var bonus_left := 0
var score := 0
var eaten := 0
var steps := 0
var time_left := TIMED_SECONDS
var alive := true
var reason := ""                  # "pared", "cuerpo", "tiempo", "completo"
var grew := false                 # el último paso hizo crecer a la serpiente
var prev_head := NO_CELL          # cabeza antes del último paso (para interpolar)
var prev_tail := NO_CELL          # cola antes del último paso


func reset(new_mode: int = MODE_CLASSIC, seed_value: int = -1) -> void:
	mode = new_mode
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var hx := COLS / 2
	var hy := ROWS / 2
	snake = []
	for i in START_LENGTH:
		snake.append(Vector2i(hx, hy + i))
	dir = UP
	queue = []
	bonus = NO_CELL
	bonus_left = 0
	score = 0
	eaten = 0
	steps = 0
	time_left = TIMED_SECONDS
	alive = true
	reason = ""
	grew = false
	prev_head = snake[0]
	prev_tail = snake[snake.size() - 1]
	food = NO_CELL
	_place_food()


func wraps() -> bool:
	return mode == MODE_WRAP


func is_timed() -> bool:
	return mode == MODE_TIMED


func mode_id() -> String:
	return MODE_IDS[mode]


## Segundos entre pasos: se acorta con cada fruta comida.
func step_interval() -> float:
	return maxf(MIN_INTERVAL, BASE_INTERVAL - INTERVAL_DROP * eaten)


## Dirección sobre la que se valida el siguiente giro: la última en cola o la actual.
func pending_dir() -> Vector2i:
	return queue[queue.size() - 1] if not queue.is_empty() else dir


## Encola un giro. Devuelve true si se aceptó (no repetido, no inverso, cola no llena).
func queue_dir(d: Vector2i) -> bool:
	if not alive or queue.size() >= MAX_QUEUE:
		return false
	var base := pending_dir()
	if d == base or d == -base:
		return false
	queue.append(d)
	return true


func _wrap_cell(c: Vector2i) -> Vector2i:
	return Vector2i(posmod(c.x, COLS), posmod(c.y, ROWS))


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS


## Avanza un paso. Devuelve "move", "eat", "bonus" o "dead".
func step() -> String:
	if not alive:
		return "dead"
	if not queue.is_empty():
		dir = queue.pop_front()
	steps += 1
	prev_head = snake[0]
	prev_tail = snake[snake.size() - 1]
	var nh := snake[0] + dir
	if wraps():
		nh = _wrap_cell(nh)
	elif not in_bounds(nh):
		_die("pared")
		return "dead"
	var eats_food := nh == food
	var eats_bonus := nh == bonus
	var will_grow := eats_food or eats_bonus
	# La cola se aparta en este mismo paso, así que su casilla se puede pisar si no crece.
	var limit := snake.size() if will_grow else snake.size() - 1
	for i in limit:
		if snake[i] == nh:
			_die("cuerpo")
			return "dead"
	snake.push_front(nh)
	grew = will_grow
	if not will_grow:
		snake.pop_back()
	var result := "move"
	if eats_bonus:
		score += BONUS_POINTS
		bonus = NO_CELL
		bonus_left = 0
		result = "bonus"
	elif eats_food:
		score += FOOD_POINTS
		eaten += 1
		food = NO_CELL
		result = "eat"
		if eaten % BONUS_EVERY == 0 and bonus == NO_CELL:
			_place_bonus()
		_place_food()
	if bonus != NO_CELL and result != "bonus":
		bonus_left -= 1
		if bonus_left <= 0:
			bonus = NO_CELL
			bonus_left = 0
	if snake.size() >= COLS * ROWS:
		_die("completo")
	return result


## Consume tiempo (solo cuenta en contrarreloj). Devuelve true si se acaba el tiempo.
func add_time(dt: float) -> bool:
	if not is_timed() or not alive:
		return false
	time_left = maxf(0.0, time_left - dt)
	if time_left <= 0.0:
		_die("tiempo")
		return true
	return false


func _die(why: String) -> void:
	alive = false
	reason = why


func is_free(c: Vector2i) -> bool:
	return not snake.has(c) and c != food and c != bonus


func free_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if is_free(c):
				out.append(c)
	return out


func _random_free() -> Vector2i:
	var cells := free_cells()
	if cells.is_empty():
		return NO_CELL
	return cells[rng.randi() % cells.size()]


func _place_food() -> void:
	food = _random_free()
	food_kind = rng.randi() % FOOD_KINDS


func _place_bonus() -> void:
	var c := _random_free()
	if c != NO_CELL:
		bonus = c
		bonus_left = BONUS_STEPS
