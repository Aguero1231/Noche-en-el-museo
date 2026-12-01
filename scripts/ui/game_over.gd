extends CanvasLayer

## Pantalla de "TE ATRAPARON": fundido a rojo, frase y botones para reintentar o volver al menu.

var _titulo: Label
var _causa: Label
var _caja: VBoxContainer
var _fondo: ColorRect
var _ayuda: Label
var _boton_reintentar: Button


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_construir()
	ControllerInput.input_device_changed.connect(_on_input_device_changed)


func mostrar(causa: String) -> void:
	_titulo.text = "TE ATRAPARON"
	_titulo.add_theme_color_override("font_color", Color(0.9, 0.12, 0.1))
	_fondo.color = Color(0.25, 0.0, 0.0, 0.0)
	_mostrar_mensaje(causa)


func mostrar_victoria() -> void:
	_titulo.text = "SELLO RESTAURADO"
	_titulo.add_theme_color_override("font_color", Color(0.88, 0.69, 0.3))
	_fondo.color = Color(0.01, 0.035, 0.055, 0.0)
	_mostrar_mensaje("Las cuatro piezas vuelven a unirse. Anubis queda inmóvil y la primera luz del amanecer entra en el museo.")


func _mostrar_mensaje(causa: String) -> void:
	_causa.text = causa
	if is_instance_valid(_boton_reintentar):
		if _titulo.text == "TE ATRAPARON":
			_boton_reintentar.text = "REINTENTAR DESDE CHECKPOINT" if Engine.has_meta("checkpoint_data") else "REINTENTAR DESDE EL INICIO"
		else:
			_boton_reintentar.text = "JUGAR DE NUEVO"
	visible = true
	_fondo.color.a = 0.0
	_caja.modulate.a = 0.0
	_actualizar_cursor()
	_actualizar_ayuda()
	get_tree().paused = true
	_caja.get_child(3).call_deferred("grab_focus")
	var tw := create_tween()
	tw.tween_property(_fondo, "color:a", 0.88, 0.8)
	tw.tween_property(_caja, "modulate:a", 1.0, 0.6)


func _reintentar() -> void:
	get_tree().paused = false
	if _titulo.text == "TE ATRAPARON" and Engine.has_meta("checkpoint_data"):
		Engine.set_meta("retry_checkpoint", true)
	else:
		for meta in ["checkpoint_data", "retry_checkpoint"]:
			if Engine.has_meta(meta):
				Engine.remove_meta(meta)
	get_tree().reload_current_scene()


func _al_menu() -> void:
	get_tree().paused = false
	for meta in ["checkpoint_data", "retry_checkpoint", "game_difficulty"]:
		if Engine.has_meta(meta):
			Engine.remove_meta(meta)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_input_device_changed(_using_gamepad: bool) -> void:
	if visible:
		_actualizar_cursor()
		_actualizar_ayuda()


func _actualizar_cursor() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if ControllerInput.using_gamepad else Input.MOUSE_MODE_VISIBLE


func _actualizar_ayuda() -> void:
	if not is_instance_valid(_ayuda):
		return
	_ayuda.text = "CRUCETA / STICK IZQ. ELEGIR  ·  %s CONFIRMAR  ·  %s MENÚ" % [ControllerInput.active_button_label(JOY_BUTTON_A), ControllerInput.active_button_label(JOY_BUTTON_B)] if ControllerInput.using_gamepad else "ENTER CONFIRMAR  ·  ESC MENÚ"


func _construir() -> void:
	_fondo = ColorRect.new()
	_fondo.color = Color(0.25, 0.0, 0.0, 0.0)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 16)
	centro.add_child(_caja)

	_titulo = Label.new()
	_titulo.text = "TE ATRAPARON"
	_titulo.add_theme_font_size_override("font_size", 56)
	_titulo.add_theme_color_override("font_color", Color(0.9, 0.12, 0.1))
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(_titulo)

	_causa = Label.new()
	_causa.add_theme_font_size_override("font_size", 20)
	_causa.add_theme_color_override("font_color", Color(0.85, 0.8, 0.75))
	_causa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_causa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_causa.custom_minimum_size = Vector2(560, 0)
	_caja.add_child(_causa)

	var lema := Label.new()
	lema.text = "«Lo que no miras, se mueve.»"
	lema.add_theme_font_size_override("font_size", 16)
	lema.add_theme_color_override("font_color", Color(0.6, 0.55, 0.5))
	lema.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(lema)

	_boton_reintentar = Button.new()
	_boton_reintentar.text = "REINTENTAR"
	_boton_reintentar.custom_minimum_size = Vector2(360, 52)
	_boton_reintentar.pressed.connect(_reintentar)
	_caja.add_child(_boton_reintentar)
	var b2 := Button.new()
	b2.text = "MENÚ PRINCIPAL"
	b2.custom_minimum_size = Vector2(300, 52)
	b2.pressed.connect(_al_menu)
	_caja.add_child(b2)
	_ayuda = Label.new()
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.add_theme_font_size_override("font_size", 13)
	_ayuda.add_theme_color_override("font_color", Color(0.58, 0.55, 0.50))
	_caja.add_child(_ayuda)
