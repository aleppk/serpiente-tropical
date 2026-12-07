extends Control
## Serpiente Tropical: menú, partida con movimiento interpolado, pausa y fin de partida.

const Game = preload("res://game.gd")
const Store = preload("res://store.gd")
const FxScript = preload("res://fx.gd")
const SfxScript = preload("res://sfx.gd")
const SceneryScript = preload("res://scenery.gd")
const IconScript = preload("res://icon.gd")
const ViewScript = preload("res://snake_view.gd")
const DecoScript = preload("res://menu_deco.gd")
const Fruits = preload("res://fruits.gd")
const FONT_FILE = preload("res://fonts/Fredoka.ttf")

enum State { MENU, READY, PLAYING, PAUSED, OVER }

const C_CREAM := "fff4da"
const C_DARK := "063e50"
const C_LIME := "b6f26b"
const SWIPE_PX := 30.0
const HUD_H := 70.0
const MODE_COLORS := ["62c96f", "3fb0d0", "f6a03f"]
const MODE_DESCS := ["Las paredes son mortales", "Cruza los bordes sin chocar", "60 segundos: come todo lo que puedas"]

var game: Game
var state := State.MENU
var data := Store.default_data()
var save_path := Store.DEFAULT_PATH

var font_regular: FontVariation
var font_bold: FontVariation
var bg: Control
var view: Control
var fx: Control
var sfx: Node
var hud: Control
var score_label: Label
var best_label: Label
var third_title: Label
var third_label: Label
var pause_button: Button
var toast: Label
var menu_layer: Control
var pause_layer: Control
var over_layer: Control
var over_panel: Control
var pause_panel: Control
var over_title: Label
var over_detail: Label
var over_score: Label
var over_record: Label
var mode_records: Array = []
var toggle_widgets: Array = []

var _acc := 0.0
var _grace := 0.0
var _top_inset := 0.0
var _swiping := false
var _swipe_start := Vector2.ZERO
var _new_record := false
var _toast_tween: Tween
var _over_tween: Tween


func _ready() -> void:
	get_tree().set_quit_on_go_back(false)
	data = Store.load_data(save_path)
	game = Game.new()
	game.reset(Game.MODE_CLASSIC)
	_make_theme()
	_compute_safe_area()
	_build_ui()
	get_viewport().size_changed.connect(_layout)
	go_menu()
	_layout()


# =================================================================== bucle de juego

func _process(delta: float) -> void:
	if state == State.READY:
		view.alpha = 1.0
		return
	if state != State.PLAYING:
		return
	if _grace > 0.0:
		_grace -= delta
		return
	delta = minf(delta, 0.1)
	if game.is_timed():
		var before := ceili(game.time_left)
		if game.add_time(delta):
			_refresh_hud()
			finish_game()
			return
		if ceili(game.time_left) != before:
			_refresh_hud()
			if game.time_left <= 5.0:
				sfx.play("tick")
	_acc += delta
	var interval := game.step_interval()
	while _acc >= interval and state == State.PLAYING:
		_acc -= interval
		var kind := game.food_kind
		var result := game.step()
		_on_step(result, kind)
		interval = game.step_interval()
	view.alpha = clampf(_acc / interval, 0.0, 1.0)


func _on_step(result: String, eaten_kind: int) -> void:
	var head_pos: Vector2 = view.cell_global_center(game.snake[0])
	match result:
		"eat":
			sfx.play("eat", 1.0 + minf(game.eaten, 20) * 0.015)
			fx.burst(head_pos, Fruits.color_for(eaten_kind), 12, 200.0)
			fx.float_text(head_pos + Vector2(0, -22), "+%d" % Game.FOOD_POINTS)
			_vibrate(25)
			_pop_score()
		"bonus":
			sfx.play("bonus")
			fx.burst(head_pos, Color("ffd34d"), 30, 340.0)
			fx.ring(head_pos, Color("fff3c4"))
			fx.float_text(head_pos + Vector2(0, -22), "+%d" % Game.BONUS_POINTS, Color("ffe066"), 34)
			_vibrate(45)
			_pop_score()
		"dead":
			view.dead = true
			view.alpha = 1.0
			view.flash = 1.0
			sfx.play("die")
			fx.burst(head_pos, Color("ff6a5a"), 26, 300.0)
			_vibrate(220)
	_refresh_hud()
	if result == "dead":
		finish_game()


func _pop_score() -> void:
	score_label.pivot_offset = score_label.size / 2.0
	var tw := score_label.create_tween()
	tw.tween_property(score_label, "scale", Vector2(1.25, 1.25), 0.07)
	tw.tween_property(score_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# =================================================================== estados

func start_game(mode: int) -> void:
	game.reset(mode)
	view.dead = false
	view.alpha = 1.0
	view.flash = 0.0
	_acc = 0.0
	_grace = 0.0
	_new_record = false
	state = State.READY
	menu_layer.visible = false
	pause_layer.visible = false
	_hide_over()
	view.visible = true
	hud.visible = true
	_refresh_hud()
	_layout()
	_show_toast("Desliza el dedo\npara empezar", true)
	sfx.play("start")


func try_turn(d: Vector2i) -> void:
	if state == State.READY:
		if d == -game.dir:
			return
		if d != game.dir:
			game.queue_dir(d)
		state = State.PLAYING
		_acc = 0.0
		_hide_toast()
		sfx.play("turn")
	elif state == State.PLAYING:
		if game.queue_dir(d):
			sfx.play("turn")


func pause_game() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	pause_layer.visible = true
	_pop_in(pause_panel)
	_save()


func resume_game() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAYING
	pause_layer.visible = false
	_grace = 0.9
	_show_toast("¡Prepárate!", false)


func restart_game() -> void:
	start_game(game.mode)


func finish_game() -> void:
	if state == State.OVER:
		return
	state = State.OVER
	var id := game.mode_id()
	_new_record = game.score > int(data.best[id])
	if _new_record:
		data.best[id] = game.score
	_save()
	_refresh_hud()
	_hide_toast()
	over_title.text = _over_title()
	over_detail.text = _over_detail()
	over_score.text = str(game.score)
	over_record.text = "¡Nuevo récord!" if _new_record else "Récord: %d" % int(data.best[id])
	over_record.add_theme_color_override("font_color", Color("e0951c") if _new_record else Color("4d6655"))
	if _over_tween:
		_over_tween.kill()
	_over_tween = create_tween()
	_over_tween.tween_interval(0.7)
	_over_tween.tween_callback(func():
		if state == State.OVER:
			over_layer.visible = true
			_pop_in(over_panel)
			if _new_record:
				sfx.play("record")
				fx.burst(Vector2(size.x / 2.0, size.y * 0.38), Color("ffd34d"), 40, 420.0))


func go_menu() -> void:
	state = State.MENU
	menu_layer.visible = true
	pause_layer.visible = false
	_hide_over()
	_hide_toast()
	view.visible = false
	hud.visible = false
	_refresh_menu()


func _over_title() -> String:
	match game.reason:
		"tiempo":
			return "¡Se acabó el tiempo!"
		"completo":
			return "¡Tablero completo!"
	return "Fin de la partida"


func _over_detail() -> String:
	match game.reason:
		"pared":
			return "Te has chocado con la pared."
		"cuerpo":
			return "Te has mordido la cola."
		"tiempo":
			return "Has comido %d frutas en 60 s." % game.eaten
		"completo":
			return "¡Increíble! No queda ni un hueco."
	return ""


func _hide_over() -> void:
	if _over_tween:
		_over_tween.kill()
	over_layer.visible = false


# =================================================================== entrada

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.keycode)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_swiping = event.pressed
		_swipe_start = event.position
	elif event is InputEventMouseMotion and _swiping:
		if state != State.READY and state != State.PLAYING:
			return
		var d: Vector2 = event.position - _swipe_start
		if d.length() >= SWIPE_PX:
			try_turn(Game.RIGHT if (absf(d.x) > absf(d.y) and d.x > 0) else Game.LEFT if absf(d.x) > absf(d.y) else Game.DOWN if d.y > 0 else Game.UP)
			_swipe_start = event.position


func _on_key(code: int) -> void:
	match code:
		KEY_UP, KEY_W:
			try_turn(Game.UP)
		KEY_DOWN, KEY_S:
			try_turn(Game.DOWN)
		KEY_LEFT, KEY_A:
			try_turn(Game.LEFT)
		KEY_RIGHT, KEY_D:
			try_turn(Game.RIGHT)
		KEY_SPACE, KEY_P, KEY_ESCAPE:
			match state:
				State.PLAYING:
					pause_game()
				State.PAUSED:
					resume_game()
				State.OVER:
					if code == KEY_SPACE and over_layer.visible:
						restart_game()
		KEY_1, KEY_2, KEY_3:
			if state == State.MENU:
				start_game(code - KEY_1)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if game != null:
				pause_game()
				_save()
		NOTIFICATION_WM_CLOSE_REQUEST:
			if game != null:
				_save()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			match state:
				State.PLAYING:
					pause_game()
				State.PAUSED:
					resume_game()
				State.READY, State.OVER:
					go_menu()
				State.MENU:
					_save()
					get_tree().quit()


func _vibrate(ms: int) -> void:
	if data.vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _save() -> void:
	Store.save_data(data, save_path)


# =================================================================== construcción de la interfaz

func _make_theme() -> void:
	var ts := TextServerManager.get_primary_interface()
	font_regular = FontVariation.new()
	font_regular.base_font = FONT_FILE
	font_regular.variation_opentype = {ts.name_to_tag("wght"): 500}
	font_bold = FontVariation.new()
	font_bold.base_font = FONT_FILE
	font_bold.variation_opentype = {ts.name_to_tag("wght"): 650}
	var th := Theme.new()
	th.default_font = font_regular
	th.default_font_size = 18
	theme = th


func _compute_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.y > 0 and safe.position.y > 0:
		_top_inset = float(safe.position.y) * get_viewport_rect().size.y / float(win.y)


func _label(text: String, font_size: int, color: String = C_CREAM, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color.html(color))
	if bold:
		l.add_theme_font_override("font", font_bold)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _icon(kind: String, px: float, tint: Color = Color.WHITE) -> Control:
	var ic := Control.new()
	ic.set_script(IconScript)
	ic.kind = kind
	ic.tint = tint
	ic.custom_minimum_size = Vector2(px, px)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic


func _box(bg_col: Color, radius: int = 16, border: Color = Color.TRANSPARENT, bw: int = 0, bottom: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg_col
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	if bw > 0:
		s.set_border_width_all(bw)
		s.border_color = border
	if bottom > 0:
		s.border_width_bottom = bottom
		s.border_color = border
	return s


func _style_button(b: Button, normal: StyleBox, pressed: StyleBox) -> void:
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.button_down.connect(func():
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.06))
	b.button_up.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


func _big_button(text: String, col: String, fg: String = C_DARK, height: float = 64.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", 26)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(n, Color.html(fg))
	var c := Color.html(col)
	_style_button(b, _box(c, 22, c.darkened(0.3), 0, 6), _box(c.darkened(0.08), 22, c.darkened(0.3), 0, 2))
	b.pressed.connect(func(): sfx.play("tap"))
	return b


func _build_ui() -> void:
	bg = Control.new()
	bg.set_script(SceneryScript)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	view = Control.new()
	view.set_script(ViewScript)
	view.game = game
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)

	fx = Control.new()
	fx.set_script(FxScript)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fx)

	sfx = Node.new()
	sfx.set_script(SfxScript)
	add_child(sfx)
	sfx.enabled = data.sound

	_build_hud()

	toast = _label("", 32, C_CREAM, true)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_color_override("font_outline_color", Color(0.02, 0.2, 0.2, 0.9))
	toast.add_theme_constant_override("outline_size", 8)
	toast.visible = false
	add_child(toast)

	_build_menu()
	_build_pause()
	_build_over()


func _card(title: String, value_size: int = 30) -> Array:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := _box(Color(0.02, 0.2, 0.22, 0.6), 18, Color(1, 1, 1, 0.1), 1)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var t := _label(title, 13, "9fe0d6", true)
	v.add_child(t)
	var val := _label("0", value_size, C_CREAM, true)
	v.add_child(val)
	return [p, t, val]


func _build_hud() -> void:
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(row)
	var c1 := _card("PUNTOS")
	score_label = c1[2]
	row.add_child(c1[0])
	var c2 := _card("RÉCORD")
	best_label = c2[2]
	row.add_child(c2[0])
	var c3 := _card("LONGITUD")
	third_title = c3[1]
	third_label = c3[2]
	row.add_child(c3[0])
	pause_button = Button.new()
	pause_button.custom_minimum_size = Vector2(HUD_H, HUD_H)
	pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_button(pause_button, _box(Color.html("f6c453"), 22, Color.html("c98f1e"), 0, 5), _box(Color.html("e5b141"), 22, Color.html("c98f1e"), 0, 2))
	var ic := _icon("pause", 26, Color.html(C_DARK))
	ic.size = Vector2(26, 26)
	ic.position = (Vector2(HUD_H, HUD_H) - ic.size) / 2.0 - Vector2(0, 2)
	pause_button.add_child(ic)
	pause_button.pressed.connect(func():
		sfx.play("tap")
		pause_game())
	row.add_child(pause_button)


func _toggle_chip(kind: String, on_panel: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := _box(Color(0.02, 0.2, 0.22, 0.55), 18, Color(1, 1, 1, 0.1), 1)
	var p := _box(Color(0.02, 0.2, 0.22, 0.75), 18, Color(1, 1, 1, 0.1), 1)
	if on_panel:
		n = _box(Color.html("0f5a66"), 18)
		p = _box(Color.html("0a4650"), 18)
	_style_button(b, n, p)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var ic := _icon("sound", 26, Color.html(C_CREAM))
	h.add_child(ic)
	var l := _label("", 18, C_CREAM, true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	b.pressed.connect(func(): _toggle(kind))
	toggle_widgets.append({"kind": kind, "icon": ic, "label": l})
	return b


func _toggle(kind: String) -> void:
	if kind == "sound":
		data.sound = not data.sound
		sfx.enabled = data.sound
	else:
		data.vibration = not data.vibration
	sfx.play("tap")
	if kind == "vibration" and data.vibration:
		_vibrate(30)
	_save()
	_refresh_toggles()


func _refresh_toggles() -> void:
	for w in toggle_widgets:
		var on: bool = data.sound if w.kind == "sound" else data.vibration
		if w.kind == "sound":
			w.icon.kind = "sound" if on else "mute"
			w.label.text = "Sonido: %s" % ("sí" if on else "no")
		else:
			w.icon.kind = "vibrate" if on else "novibrate"
			w.label.text = "Vibración: %s" % ("sí" if on else "no")


func _toggle_row(on_panel: bool = false) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	r.add_child(_toggle_chip("sound", on_panel))
	r.add_child(_toggle_chip("vibration", on_panel))
	return r


func _build_menu() -> void:
	menu_layer = Control.new()
	menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu_layer)
	var m := MarginContainer.new()
	m.name = "Margin"
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 35)
	m.add_theme_constant_override("margin_right", 35)
	m.add_theme_constant_override("margin_top", 20 + int(_top_inset))
	m.add_theme_constant_override("margin_bottom", 24)
	menu_layer.add_child(m)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)

	for spec in [["Serpiente", 76, C_CREAM], ["Tropical", 58, C_LIME]]:
		var t := _label(spec[0], spec[1], spec[2], true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_color_override("font_shadow_color", Color(0, 0.15, 0.15, 0.55))
		t.add_theme_constant_override("shadow_offset_y", 4)
		t.add_theme_constant_override("line_spacing", 0)
		v.add_child(t)
		if spec[0] == "Serpiente":
			t.add_theme_constant_override("shadow_offset_x", 0)
	v.get_child(1).add_theme_constant_override("outline_size", 0)

	var deco := Control.new()
	deco.set_script(DecoScript)
	deco.custom_minimum_size = Vector2(0, 130)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(deco)

	for i in 3:
		v.add_child(_mode_card(i))

	v.add_child(_toggle_row())
	var hint := _label("Desliza el dedo por la pantalla para girar", 16, "bfe9e0")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)


func _mode_card(i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 94)
	var c := Color.html(MODE_COLORS[i])
	_style_button(b, _box(c, 24, c.darkened(0.35), 0, 7), _box(c.darkened(0.08), 24, c.darkened(0.35), 0, 2))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 20
	h.offset_right = -20
	h.offset_bottom = -6
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", -2)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(left)
	left.add_child(_label(Game.MODE_NAMES[i], 32, C_DARK, true))
	left.add_child(_label(MODE_DESCS[i], 15, "1c5560"))
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", -4)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(right)
	var rt := _label("RÉCORD", 12, "1c5560", true)
	rt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(rt)
	var rv := _label("0", 34, C_DARK, true)
	rv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(rv)
	mode_records.append(rv)
	b.pressed.connect(func():
		sfx.play("tap")
		start_game(i))
	return b


func _panel_style() -> StyleBoxFlat:
	var ps := _box(Color.html("fdf3d4"), 30, Color.html("e8cf93"), 4)
	ps.content_margin_left = 24
	ps.content_margin_right = 24
	ps.content_margin_top = 20
	ps.content_margin_bottom = 24
	ps.shadow_color = Color(0, 0, 0, 0.35)
	ps.shadow_size = 16
	ps.shadow_offset = Vector2(0, 8)
	return ps


func _overlay(panel_width: float) -> Array:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.visible = false
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.1, 0.12, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(panel_width, 0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	return [layer, panel, v]


func _build_pause() -> void:
	var o := _overlay(400)
	pause_layer = o[0]
	pause_panel = o[1]
	var v: VBoxContainer = o[2]
	var t := _label("Pausa", 44, C_DARK, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var resume := _big_button("Continuar", "62c96f")
	resume.pressed.connect(resume_game)
	v.add_child(resume)
	var again := _big_button("Reiniciar", "f6a03f")
	again.pressed.connect(restart_game)
	v.add_child(again)
	var menu := _big_button("Menú", "3fb0d0")
	menu.pressed.connect(go_menu)
	v.add_child(menu)
	v.add_child(_toggle_row(true))


func _build_over() -> void:
	var o := _overlay(420)
	over_layer = o[0]
	over_panel = o[1]
	var v: VBoxContainer = o[2]
	v.add_theme_constant_override("separation", 6)
	over_title = _label("Fin de la partida", 36, C_DARK, true)
	over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(over_title)
	over_detail = _label("", 18, "4d6655")
	over_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(over_detail)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	v.add_child(sp)
	var st := _label("PUNTOS", 14, "4d6655", true)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	over_score = _label("0", 80, "1f8a5b", true)
	over_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_score.add_theme_constant_override("line_spacing", -10)
	v.add_child(over_score)
	over_record = _label("", 24, "4d6655", true)
	over_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(over_record)
	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 8)
	v.add_child(sp2)
	var retry := _big_button("Jugar otra vez", "62c96f")
	retry.pressed.connect(restart_game)
	v.add_child(retry)
	var menu := _big_button("Menú", "3fb0d0")
	menu.pressed.connect(go_menu)
	v.add_child(menu)


# =================================================================== presentación

func _pop_in(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(0.85, 0.85)
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.15)


func _show_toast(text: String, persistent: bool) -> void:
	if _toast_tween:
		_toast_tween.kill()
	toast.text = text
	toast.visible = true
	toast.modulate.a = 1.0
	_toast_tween = toast.create_tween()
	if persistent:
		_toast_tween.set_loops()
		_toast_tween.tween_property(toast, "modulate:a", 0.55, 0.7).set_trans(Tween.TRANS_SINE)
		_toast_tween.tween_property(toast, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	else:
		_toast_tween.tween_interval(0.6)
		_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.3)
		_toast_tween.tween_callback(func(): toast.visible = false)


func _hide_toast() -> void:
	if _toast_tween:
		_toast_tween.kill()
	toast.visible = false


func _refresh_hud() -> void:
	var id := game.mode_id()
	score_label.text = str(game.score)
	best_label.text = str(maxi(int(data.best[id]), game.score))
	if game.is_timed():
		third_title.text = "TIEMPO"
		third_label.text = str(ceili(game.time_left))
		third_label.add_theme_color_override("font_color", Color("ff9c8a") if game.time_left <= 10.0 else Color.html(C_CREAM))
	else:
		third_title.text = "LONGITUD"
		third_label.text = str(game.snake.size())
		third_label.add_theme_color_override("font_color", Color.html(C_CREAM))


func _refresh_menu() -> void:
	for i in 3:
		mode_records[i].text = str(int(data.best[Game.MODE_IDS[i]]))
	_refresh_toggles()


func _layout() -> void:
	if view == null:
		return
	var vs := get_viewport_rect().size
	hud.position = Vector2(14, _top_inset + 10)
	hud.size = Vector2(vs.x - 28, HUD_H)
	var top_y := _top_inset + 10 + HUD_H + 14
	var avail_h := vs.y - top_y - 16
	var cell := floorf(minf((vs.x - 36.0) / Game.COLS, avail_h / Game.ROWS))
	view.fit(cell)
	view.position = Vector2(roundf((vs.x - view.size.x) / 2.0), roundf(top_y + (avail_h - view.size.y) / 2.0))
	toast.size = Vector2(vs.x, 90)
	toast.position = Vector2(0, view.position.y + view.size.y * 0.64)
	if menu_layer != null:
		menu_layer.get_node("Margin").add_theme_constant_override("margin_top", 20 + int(_top_inset))
