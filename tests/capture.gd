extends SceneTree
## Captura de pantallas para documentación (necesita ventana, no vale --headless).
## xvfb-run godot --rendering-method gl_compatibility --rendering-driver opengl3 --path . --script res://tests/capture.gd

const Game = preload("res://game.gd")


func shot(name: String) -> void:
	for i in 6:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png("res://screens/%s.png" % name)
	print("guardada ", name, " ", img.get_size())


func _initialize() -> void:
	root.size = Vector2i(540, 960)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_path = "user://capture.cfg"
	root.add_child(main)
	main.data.best.clasico = 180
	main.data.best.sinparedes = 90
	main.data.best.contrarreloj = 260
	await process_frame
	main.go_menu()
	await create_timer(0.8).timeout
	await shot("01_menu")
	main.start_game(Game.MODE_WRAP)
	main.game.rng.seed = 5
	# serpiente larga y sinuosa para la captura
	var g: Game = main.game
	var path: Array[Vector2i] = []
	for i in 9:
		path.append(Vector2i(10 - i, 8))
	for i in 5:
		path.append(Vector2i(2, 9 + i))
	for i in 8:
		path.append(Vector2i(3 + i, 13))
	for i in 4:
		path.append(Vector2i(10, 12 - i))
	path.reverse()
	g.snake = path
	g.dir = Game.UP
	g.food = Vector2i(11, 3)
	g.food_kind = 2
	g.bonus = Vector2i(4, 18)
	g.bonus_left = 28
	g.score = 150
	g.eaten = 15
	main._refresh_hud()
	await create_timer(0.3).timeout
	await shot("02_juego_sin_paredes")
	main.try_turn(Game.RIGHT)
	for i in 8:
		await process_frame
	await shot("03_jugando")
	main.start_game(Game.MODE_TIMED)
	main.game.score = 70
	main.game.time_left = 8.0
	main.try_turn(Game.LEFT)
	main._refresh_hud()
	await create_timer(0.35).timeout
	await shot("04_contrarreloj")
	main.pause_game()
	await create_timer(0.4).timeout
	await shot("05_pausa")
	main.resume_game()
	main.game.alive = false
	main.game.reason = "cuerpo"
	main.game.score = 210
	main.view.dead = true
	main.finish_game()
	await create_timer(1.3).timeout
	await shot("06_fin")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture.cfg"))
	quit()
