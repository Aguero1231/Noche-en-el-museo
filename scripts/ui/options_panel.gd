extends VBoxContainer

## Panel de opciones reutilizable (menu principal y menu de pausa).
## Todo lo que se mueva aqui se aplica al instante y se guarda (ver scripts/settings.gd).

const COLOR_TEXTO := Color(0.85, 0.83, 0.78)
const COLOR_VALOR := Color(0.92, 0.85, 0.66)

var _rows: Dictionary = {}          # key -> Control
var _value_labels: Dictionary = {}  # key -> Label
var _building := true
var mostrar_opciones_hud := false
var _capturing_action: StringName = &""
var _capturing_controller := false

const CONTROLLER_ACTIONS := [
	["Usar / interactuar", &"game_interact"],
	["Linterna", &"game_flashlight"],
	["Señuelo", &"game_decoy"],
	["Espejo", &"game_mirror"],
	["Cambiar perspectiva", &"game_view"],
	["Correr", &"game_sprint"],
	["Archivo de notas", &"game_notes"],
]
const KEYBOARD_ACTIONS := [
	["Avanzar", &"move_forward"],
	["Retroceder", &"move_back"],
	["Mover a la izquierda", &"move_left"],
	["Mover a la derecha", &"move_right"],
	["Usar / interactuar", &"game_interact"],
	["Linterna", &"game_flashlight"],
	["Señuelo", &"game_decoy"],
	["Espejo", &"game_mirror"],
	["Cambiar perspectiva", &"game_view"],
	["Correr", &"game_sprint"],
	["Notas", &"game_notes"],
]


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_add_check("Pantalla completa  (F11)", "fullscreen")
	_add_check("Sincronización vertical (VSync)", "vsync")
	_add_slider("Volumen general", "volume", 0.0, 1.0, 0.05)
	_add_slider("Sensibilidad del mouse", "sensitivity", 0.03, 0.30, 0.01)
	_add_slider("Campo de visión (FOV)", "fov", 60.0, 100.0, 1.0)
	_add_slider("Brillo", "brightness", 0.6, 1.6, 0.05)
	_add_quality()
	_add_check("Mostrar FPS", "show_fps")
	_add_check("Correr: alternar (desmarca para mantener pulsado)", "sprint_toggle")
	_add_controller_bindings()
	if mostrar_opciones_hud:
		var separador := HSeparator.new()
		add_child(separador)
		var titulo_hud := _label("INTERFAZ · HUD")
		titulo_hud.add_theme_color_override("font_color", COLOR_VALOR)
		titulo_hud.add_theme_font_size_override("font_size", 16)
		add_child(titulo_hud)
		_add_check("Barras de linterna y estamina", "hud_show_resources")
		_add_check("Objetivo y fragmentos", "hud_show_objective")
		_add_check("Reloj y fecha", "hud_show_clock")
		_add_check("Indicaciones de controles", "hud_show_controls")
		_add_check("Aviso para interactuar (tecla / mando)", "hud_show_prompts")
		_add_check("Mensajes breves del juego", "hud_show_notifications")
		_add_check("Filtro de suspenso", "hud_filter")
		var nota_dialogos := _label("Los diálogos de radio siempre permanecen visibles.")
		nota_dialogos.add_theme_font_size_override("font_size", 12)
		add_child(nota_dialogos)

	var reset := Button.new()
	reset.text = "Restablecer valores"
	reset.pressed.connect(func(): Settings.reset_defaults())
	add_child(reset)

	Settings.changed.connect(_on_settings_changed)
	ControllerInput.input_device_changed.connect(func(_using_gamepad: bool): _refresh_controller_bindings())
	visibility_changed.connect(_on_visibility_changed)
	_refresh_all()
	_building = false


func _input(event: InputEvent) -> void:
	if _capturing_action == &"":
		return
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		_cancel_rebind()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and _capturing_controller:
		var boton := (event as InputEventJoypadButton).button_index
		if ControllerInput.rebind_button(_capturing_action, boton):
			_finish_rebind()
		else:
			(_rows["binding_" + String(_capturing_action)] as Button).text = "Botón reservado"
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and not _capturing_controller:
		var tecla := (event as InputEventKey).physical_keycode
		if ControllerInput.rebind_key(_capturing_action, tecla):
			_finish_rebind()
		else:
			(_rows["key_binding_" + String(_capturing_action)] as Button).text = "Tecla reservada"
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not ControllerInput.using_gamepad:
		return
	var scroll := get_parent() as ScrollContainer
	if scroll == null:
		return
	var eje_y := Input.get_axis("look_up", "look_down")
	if absf(eje_y) > 0.12:
		scroll.scroll_vertical = maxi(0, scroll.scroll_vertical + roundi(eje_y * 620.0 * delta))


func _add_controller_bindings() -> void:
	var separador := HSeparator.new()
	add_child(separador)
	_agregar_titulo_controles("TECLADO Y RATÓN")
	var nota_teclado := _label("Selecciona Cambiar y pulsa la tecla que quieras asignar.")
	nota_teclado.custom_minimum_size = Vector2(420, 30)
	add_child(nota_teclado)
	for entrada in KEYBOARD_ACTIONS:
		_agregar_fila_asignacion(entrada, false)
	add_child(HSeparator.new())
	_agregar_titulo_controles("CONTROL · XBOX / PLAYSTATION")
	var nota := _label("Cada asignación muestra Xbox / PlayStation (por ejemplo A / ✕). Selecciona Cambiar y pulsa el botón deseado. El stick derecho desplaza estas opciones y las notas; Start / Options queda reservado para pausa.")
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size = Vector2(420, 40)
	add_child(nota)
	for entrada in CONTROLLER_ACTIONS:
		_agregar_fila_asignacion(entrada, true)
	_refresh_controller_bindings()


func _agregar_titulo_controles(texto: String) -> void:
	var titulo := _label(texto)
	titulo.add_theme_color_override("font_color", COLOR_VALOR)
	titulo.add_theme_font_size_override("font_size", 16)
	add_child(titulo)


func _agregar_fila_asignacion(entrada: Array, mando: bool) -> void:
	var accion: StringName = entrada[1]
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	fila.add_child(_label(entrada[0]))
	var boton := Button.new()
	boton.custom_minimum_size = Vector2(220, 34)
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton.pressed.connect(_start_rebind.bind(accion, mando))
	fila.add_child(boton)
	add_child(fila)
	_rows[("binding_" if mando else "key_binding_") + String(accion)] = boton


func _refresh_controller_bindings() -> void:
	for entrada in KEYBOARD_ACTIONS:
		var accion_teclado: StringName = entrada[1]
		var key_teclado := "key_binding_" + String(accion_teclado)
		if _rows.has(key_teclado):
			var boton_teclado := _rows[key_teclado] as Button
			if _capturing_action == accion_teclado and not _capturing_controller:
				boton_teclado.text = "Pulsa una tecla…"
			else:
				boton_teclado.text = ControllerInput.key_label(accion_teclado) + "  ·  Cambiar"
	for entrada in CONTROLLER_ACTIONS:
		var accion_mando: StringName = entrada[1]
		var key_mando := "binding_" + String(accion_mando)
		if not _rows.has(key_mando):
			continue
		var boton_mando := _rows[key_mando] as Button
		if _capturing_action == accion_mando and _capturing_controller:
			boton_mando.text = "Pulsa un botón…"
		else:
			boton_mando.text = ControllerInput.cross_platform_button_label(ControllerInput.get_button_binding(accion_mando)) + "  ·  Cambiar"


func _start_rebind(action: StringName, mando: bool) -> void:
	if _capturing_action != &"":
		_finish_rebind()
	_capturing_action = action
	_capturing_controller = mando
	ControllerInput.begin_remapping()
	_refresh_controller_bindings()


func _finish_rebind() -> void:
	_capturing_action = &""
	_capturing_controller = false
	ControllerInput.end_remapping()
	_refresh_controller_bindings()


func _cancel_rebind() -> void:
	_finish_rebind()


func _label(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.custom_minimum_size = Vector2(230, 0)
	l.add_theme_color_override("font_color", COLOR_TEXTO)
	return l


func _add_check(texto: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_label(texto))
	var check := CheckButton.new()
	check.toggled.connect(func(on: bool): _on_user_changed(key, on))
	row.add_child(check)
	add_child(row)
	_rows[key] = check


func _add_slider(texto: String, key: String, vmin: float, vmax: float, step: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_label(texto))
	var slider := HSlider.new()
	slider.min_value = vmin
	slider.max_value = vmax
	slider.step = step
	slider.custom_minimum_size = Vector2(170, 0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(v: float): _on_user_changed(key, v))
	row.add_child(slider)
	var val := Label.new()
	val.custom_minimum_size = Vector2(52, 0)
	val.add_theme_color_override("font_color", COLOR_VALOR)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	add_child(row)
	_rows[key] = slider
	_value_labels[key] = val


func _add_quality() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_label("Calidad gráfica"))
	var opt := OptionButton.new()
	opt.add_item("Baja", 0)
	opt.add_item("Media", 1)
	opt.add_item("Alta", 2)
	opt.item_selected.connect(func(i: int): _on_user_changed("quality", i))
	row.add_child(opt)
	add_child(row)
	_rows["quality"] = opt


func _on_user_changed(key: String, value: Variant) -> void:
	if _building:
		return
	Settings.set_setting(key, value)
	Settings.save_settings()


func _on_settings_changed(_key: String) -> void:
	_refresh_all()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree() and _capturing_action != &"":
		_cancel_rebind()
	_refresh_all()


func _refresh_all() -> void:
	if _rows.is_empty():
		return
	_set_check("fullscreen", Settings.fullscreen)
	_set_check("vsync", Settings.vsync)
	_set_check("show_fps", Settings.show_fps)
	_set_check("sprint_toggle", Settings.sprint_toggle)
	for key in ["hud_show_resources", "hud_show_objective", "hud_show_clock", "hud_show_controls", "hud_show_prompts", "hud_show_notifications", "hud_filter"]:
		if _rows.has(key):
			_set_check(key, bool(Settings.get(key)))
	_set_slider("volume", Settings.volume, "%d%%" % int(round(Settings.volume * 100.0)))
	_set_slider("sensitivity", Settings.sensitivity, "%.2f" % Settings.sensitivity)
	_set_slider("fov", Settings.fov, "%d°" % int(Settings.fov))
	_set_slider("brightness", Settings.brightness, "%d%%" % int(round(Settings.brightness * 100.0)))
	var opt := _rows["quality"] as OptionButton
	if opt.selected != Settings.quality:
		opt.select(Settings.quality)
	_refresh_controller_bindings()


func _set_check(key: String, value: bool) -> void:
	var c := _rows[key] as CheckButton
	if c.button_pressed != value:
		c.set_pressed_no_signal(value)


func _set_slider(key: String, value: float, texto: String) -> void:
	var s := _rows[key] as HSlider
	if not is_equal_approx(s.value, value):
		s.set_value_no_signal(value)
	(_value_labels[key] as Label).text = texto
