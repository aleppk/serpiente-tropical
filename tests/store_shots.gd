extends SceneTree
## Capturas para Google Play (1080x1920). Necesita ventana:
## xvfb-run -a -s "-screen 0 1200x2000x24" godot --rendering-method gl_compatibility --rendering-driver opengl3 --path . --script res://tests/store_shots.gd -- <carpeta_salida>

const Game = preload("res://game.gd")
var out := "/tmp"


func shot(name: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("guardada ", name, " ", img.get_size())


func freeze(main: Node) -> void:
	# simula «ya empezó» sin que la serpiente se mueva durante la captura
	main.state = main.State.PLAYING
	main._grace = 1.0e9
	main._hide_toast()


func path_snake(segs: Array) -> Array[Vector2i]:
	# segs: [[start, dir, len], ...] de la cola a la cabeza
	var p: Array[Vector2i] = []
	var cur: Vector2i = segs[0][0]
	p.append(cur)
	for s in segs:
		for i in int(s[2]):
			cur += s[1]
			p.append(cur)
	p.reverse()
	return p


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1080, 1920)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_path = "user://store_shots.cfg"
	root.add_child(main)
	main.data.best.clasico = 180
	main.data.best.sinparedes = 130
	main.data.best.contrarreloj = 260
	await process_frame
	main.go_menu()
	await create_timer(1.0).timeout
	await shot("01_menu")

	# Clásico: serpiente larga en S
	main.start_game(Game.MODE_CLASSIC)
	main.game.rng.seed = 11
	var g: Game = main.game
	g.snake = path_snake([[Vector2i(2, 5), Vector2i.RIGHT, 10], [Vector2i(12, 5), Vector2i.DOWN, 4], [Vector2i(12, 9), Vector2i.LEFT, 9], [Vector2i(3, 9), Vector2i.DOWN, 4], [Vector2i(3, 13), Vector2i.RIGHT, 6]])
	g.dir = Game.RIGHT
	g.food = Vector2i(12, 14)
	g.food_kind = 1
	g.bonus = Vector2i(6, 18)
	g.bonus_left = 30
	g.score = 340
	g.eaten = 33
	main._refresh_hud()
	freeze(main)
	await create_timer(0.5).timeout
	await shot("02_clasico")

	# Sin paredes: serpiente cruzando el borde
	main.start_game(Game.MODE_WRAP)
	g = main.game
	g.snake = path_snake([[Vector2i(6, 20), Vector2i.UP, 7], [Vector2i(6, 13), Vector2i.RIGHT, 8], [Vector2i(14, 13), Vector2i.UP, 6], [Vector2i(14, 7), Vector2i.LEFT, 5]])
	g.dir = Game.LEFT
	g.food = Vector2i(2, 7)
	g.food_kind = 2
	g.bonus = Vector2i(10, 2)
	g.bonus_left = 22
	g.score = 210
	g.eaten = 21
	main._refresh_hud()
	freeze(main)
	await create_timer(0.5).timeout
	await shot("03_sin_paredes")

	# Contrarreloj
	main.start_game(Game.MODE_TIMED)
	g = main.game
	g.snake = path_snake([[Vector2i(3, 21), Vector2i.UP, 8], [Vector2i(3, 13), Vector2i.RIGHT, 7], [Vector2i(10, 13), Vector2i.UP, 6], [Vector2i(10, 7), Vector2i.LEFT, 4]])
	g.dir = Game.LEFT
	g.food = Vector2i(5, 7)
	g.food_kind = 0
	g.bonus = Vector2i(12, 18)
	g.bonus_left = 25
	g.score = 160
	g.eaten = 16
	g.time_left = 23.0
	main._refresh_hud()
	freeze(main)
	await create_timer(0.5).timeout
	await shot("04_contrarreloj")

	main.pause_game()
	await create_timer(0.5).timeout
	await shot("05_pausa")
	main.state = main.State.PLAYING
	main.pause_layer.visible = false
	main.game.alive = false
	main.game.reason = "cuerpo"
	main.game.score = 340
	main.view.dead = true
	main.finish_game()
	await create_timer(1.4).timeout
	await shot("06_fin")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://store_shots.cfg"))
	quit()
