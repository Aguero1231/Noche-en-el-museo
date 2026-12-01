extends Control

## Menu principal: Jugar / Opciones / Controles / Creditos / Salir.
## Todo se conecta por codigo en _ready(), no hace falta tocar
## señales a mano en el editor.
##
## Resaltado de opciones: en vez de un recuadro de foco, la opcion
## activa (mouse encima O seleccionada con teclado) se pone dorada
## y un poco mas grande. Las demas quedan en blanco.
##
## Navegación con WASD o stick izquierdo; las flechas y la cruceta usan el foco UI.

const OptionsPanel = preload("res://scripts/ui/options_panel.gd")

const COLOR_NORMAL := Color(0.92, 0.92, 0.88, 1)
const COLOR_RESALTADO := Color(1.0, 0.82, 0.22, 1)
const ESCALA_NORMAL := Vector2.ONE
const ESCALA_RESALTADA := Vector2(1.12, 1.12)

@onready var jugar_button: Button = $MenuOpciones/JugarButton
@onready var trailer_button: Button = $MenuOpciones/TrailerButton
@onready var opciones_button: Button = $MenuOpciones/OpcionesButton
@onready var controles_button: Button = $MenuOpciones/ControlesButton
@onready var creditos_button: Button = $MenuOpciones/CreditosButton
@onready var salir_button: Button = $MenuOpciones/SalirButton

@onready var overlay_opciones: Panel = $OverlayOpciones
@onready var overlay_controles: Panel = $OverlayControles
@onready var overlay_creditos: Panel = $OverlayCreditos

@onready var contenido_opciones: VBoxContainer = $OverlayOpciones/Contenido
@onready var volver_opciones: Button = $OverlayOpciones/Contenido/VolverButton
@onready var volver_controles: Button = $OverlayControles/Contenido/VolverButton
@onready var volver_creditos: Button = $OverlayCreditos/Contenido/VolverButton

var botones_menu: Array[Button] = []
var _stick_menu_y_armado := true
var _overlay_dificultad: Panel


func _ready() -> void:
	ControllerInput.input_device_changed.connect(_on_input_device_changed)
	_on_input_device_changed(ControllerInput.using_gamepad)
	_cerrar_overlays()
	_preparar_creditos()
	_construir_selector_dificultad()
	_actualizar_texto_controles()

	botones_menu = [jugar_button, trailer_button, opciones_button, controles_button, creditos_button, salir_button]
	for boton in botones_menu:
		boton.pivot_offset = Vector2(0, boton.custom_minimum_size.y / 2.0)
		boton.mouse_entered.connect(_actualizar_resaltado.bind(boton))
		boton.mouse_exited.connect(_actualizar_resaltado.bind(boton))
		boton.focus_entered.connect(_actualizar_resaltado.bind(boton))
		boton.focus_exited.connect(_actualizar_resaltado.bind(boton))
		_actualizar_resaltado(boton)

	jugar_button.pressed.connect(_abrir_selector_dificultad)
	trailer_button.pressed.connect(_start_trailer)
	opciones_button.pressed.connect(func(): _abrir_overlay(overlay_opciones))
	controles_button.pressed.connect(func(): _abrir_overlay(overlay_controles))
	creditos_button.pressed.connect(func(): _abrir_overlay(overlay_creditos))
	salir_button.pressed.connect(func(): get_tree().quit())

	volver_opciones.pressed.connect(_cerrar_overlays)
	volver_controles.pressed.connect(_cerrar_overlays)
	volver_creditos.pressed.connect(_cerrar_overlays)

	_construir_opciones()

	jugar_button.grab_focus()


func _on_input_device_changed(using_gamepad: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if using_gamepad else Input.MOUSE_MODE_VISIBLE
	if overlay_controles.visible:
		_actualizar_texto_controles()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_overlay_dificultad) and _overlay_dificultad.visible:
			_overlay_dificultad.visible = false
			jugar_button.grab_focus()
			get_viewport().set_input_as_handled()
		elif overlay_opciones.visible or overlay_controles.visible or overlay_creditos.visible:
			_cerrar_overlays()
			get_viewport().set_input_as_handled()
		return
	if overlay_creditos.visible and event is InputEventJoypadMotion and (event as InputEventJoypadMotion).axis == JOY_AXIS_RIGHT_Y:
		var movimiento_scroll := (event as InputEventJoypadMotion).axis_value
		var scroll_creditos := overlay_creditos.find_child("CreditosScroll", true, false) as ScrollContainer
		if scroll_creditos and absf(movimiento_scroll) > 0.15:
			scroll_creditos.scroll_vertical = maxi(0, scroll_creditos.scroll_vertical + roundi(movimiento_scroll * 44.0))
			get_viewport().set_input_as_handled()
		return
	# Un solo movimiento de foco por empuje del stick; vuelve a armar al soltarlo.
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		var eje_y := (event as InputEventJoypadMotion).axis_value
		if absf(eje_y) < 0.18:
			_stick_menu_y_armado = true
		elif _stick_menu_y_armado and absf(eje_y) >= 0.5:
			_stick_menu_y_armado = false
			_mover_foco(-1 if eje_y < 0.0 else 1)
			get_viewport().set_input_as_handled()
		return
	# WASD ademas de flechas/Tab para moverse por el menu.
	if event.is_action_pressed("move_forward"):
		_mover_foco(-1)
	elif event.is_action_pressed("move_back"):
		_mover_foco(1)


func _mover_foco(direccion: int) -> void:
	var actual := get_viewport().gui_get_focus_owner()
	if actual == null:
		botones_menu[0].grab_focus()
		return
	var siguiente: Control = actual.find_next_valid_focus() if direccion > 0 else actual.find_prev_valid_focus()
	if siguiente:
		siguiente.grab_focus()


func _actualizar_resaltado(boton: Button) -> void:
	var resaltado := boton.is_hovered() or boton.has_focus()
	if resaltado:
		boton.add_theme_color_override("font_color", COLOR_RESALTADO)
		boton.scale = ESCALA_RESALTADA
	else:
		boton.add_theme_color_override("font_color", COLOR_NORMAL)
		boton.scale = ESCALA_NORMAL


func _start_game() -> void:
	_iniciar_con_dificultad("normal")


func _iniciar_con_dificultad(dificultad: String) -> void:
	Engine.set_meta("game_difficulty", dificultad)
	for meta in ["checkpoint_data", "retry_checkpoint"]:
		if Engine.has_meta(meta):
			Engine.remove_meta(meta)
	Engine.set_meta("next_scene", "res://scenes/museum.tscn")
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


func _abrir_selector_dificultad() -> void:
	_overlay_dificultad.visible = true
	var primer_boton := _overlay_dificultad.find_child("FacilButton", true, false) as Button
	if primer_boton:
		primer_boton.grab_focus()


func _construir_selector_dificultad() -> void:
	_overlay_dificultad = Panel.new()
	_overlay_dificultad.name = "SelectorDificultad"
	_overlay_dificultad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_dificultad.offset_left = 0
	_overlay_dificultad.offset_top = 0
	_overlay_dificultad.offset_right = 0
	_overlay_dificultad.offset_bottom = 0
	_overlay_dificultad.visible = false
	_overlay_dificultad.z_index = 20
	_overlay_dificultad.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_overlay_dificultad)
	var oscurecer := ColorRect.new()
	oscurecer.color = Color(0.0, 0.0, 0.0, 0.72)
	oscurecer.set_anchors_preset(Control.PRESET_FULL_RECT)
	oscurecer.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_dificultad.add_child(oscurecer)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_dificultad.add_child(centro)
	var tarjeta := PanelContainer.new()
	tarjeta.custom_minimum_size = Vector2(720, 0)
	var estilo_tarjeta := StyleBoxFlat.new()
	estilo_tarjeta.bg_color = Color(0.025, 0.025, 0.03, 0.98)
	estilo_tarjeta.border_color = Color(0.62, 0.42, 0.14, 1)
	estilo_tarjeta.set_border_width_all(2)
	estilo_tarjeta.set_corner_radius_all(14)
	estilo_tarjeta.content_margin_left = 22
	estilo_tarjeta.content_margin_right = 22
	estilo_tarjeta.content_margin_top = 20
	estilo_tarjeta.content_margin_bottom = 20
	tarjeta.add_theme_stylebox_override("panel", estilo_tarjeta)
	centro.add_child(tarjeta)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size = Vector2(680, 0)
	columna.add_theme_constant_override("separation", 10)
	tarjeta.add_child(columna)
	var titulo := Label.new()
	titulo.text = "ELIGE LA DIFICULTAD"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color(0.95, 0.75, 0.34))
	columna.add_child(titulo)
	var descripcion := Label.new()
	descripcion.text = "La dificultad afecta la velocidad de las criaturas, el combate y los puntos de control."
	descripcion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	descripcion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descripcion.add_theme_color_override("font_color", Color(0.78, 0.76, 0.71))
	columna.add_child(descripcion)
	_agregar_dificultad(columna, "FacilButton", "FÁCIL", "Criaturas más lentas · daño reducido · recuperas salud durante el jefe · checkpoints en piso 2 y sótano.", "facil")
	_agregar_dificultad(columna, "NormalButton", "NORMAL", "Velocidades actuales · daño de Anubis reducido · checkpoints en piso 2 y sótano.", "normal")
	_agregar_dificultad(columna, "DificilButton", "DIFÍCIL", "Ritmo actual del combate · criaturas más rápidas · solo checkpoint en el sótano.", "dificil")
	_agregar_dificultad(columna, "ExtremaButton", "EXTREMA", "Sin checkpoints · criaturas muy rápidas · las varillas de Anubis derrotan de un impacto.", "extrema")
	var volver := Button.new()
	volver.text = "VOLVER"
	volver.custom_minimum_size.y = 42
	volver.pressed.connect(func():
		_overlay_dificultad.visible = false
		jugar_button.grab_focus()
	)
	columna.add_child(volver)


func _agregar_dificultad(columna: VBoxContainer, nombre: String, titulo: String, detalle: String, dificultad: String) -> void:
	var fila := VBoxContainer.new()
	fila.add_theme_constant_override("separation", 2)
	columna.add_child(fila)
	var boton := Button.new()
	boton.name = nombre
	boton.text = titulo
	boton.custom_minimum_size = Vector2(660, 40)
	boton.add_theme_font_size_override("font_size", 17)
	boton.pressed.connect(_iniciar_con_dificultad.bind(dificultad))
	fila.add_child(boton)
	var detalle_label := Label.new()
	detalle_label.text = detalle
	detalle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detalle_label.add_theme_font_size_override("font_size", 14)
	detalle_label.add_theme_color_override("font_color", Color(0.72, 0.70, 0.66))
	fila.add_child(detalle_label)


func _start_trailer() -> void:
	Engine.set_meta("trailer_from_menu", true)
	get_tree().change_scene_to_file("res://scenes/trailer.tscn")


func _preparar_creditos() -> void:
	var cuerpo := $OverlayCreditos/Contenido/Cuerpo as Label
	cuerpo.text = "DIRECCIÓN Y DESARROLLO\nAguero Cardenas Angel Eduardo · Dirección, programación e integración del proyecto\nOximea Garcia Jose Joel · Historia, narrativa y documentación\nLopez Gracia Jose Gustavo · Diseño de niveles y ambientación\nBurrola Valencia Angel Gael · Pruebas de juego y revisión de recorridos\n\nDISEÑO DE PERSONAJES\nPoom Flores Brian Eduardo · Concepto y diseño de personajes\nCodex · Apoyo en modelado, integración y ajustes de personajes\n\nDESARROLLO Y CINEMÁTICAS\nCodex y Claude · Programación, mecánicas, soporte técnico y secuencias cinematográficas\n\nARTE E IMÁGENES\nChatGPT y Gemini · Referencias visuales, conceptos e imágenes\n\nDesarrollado por el equipo de TURNO DE NOCHE: EL MUSEO\nUniversidad Tecnológica de Nogales, Sonora\n\nSin ustedes no somos nada Codex & Claude"
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.custom_minimum_size.x = 720.0
	var scroll := ScrollContainer.new()
	scroll.name = "CreditosScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(720, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var contenedor := cuerpo.get_parent() as VBoxContainer
	var indice := cuerpo.get_index()
	contenedor.remove_child(cuerpo)
	scroll.add_child(cuerpo)
	contenedor.add_child(scroll)
	contenedor.move_child(scroll, indice)


func _abrir_overlay(overlay: Panel) -> void:
	_cerrar_overlays()
	overlay.visible = true
	_enfocar_primer_control(overlay)


func _cerrar_overlays() -> void:
	overlay_opciones.visible = false
	overlay_controles.visible = false
	overlay_creditos.visible = false
	if is_instance_valid(opciones_button):
		opciones_button.grab_focus()


func _enfocar_primer_control(root: Control) -> void:
	for nodo in root.find_children("*", "Control", true, false):
		var control := nodo as Control
		if control.focus_mode != Control.FOCUS_NONE and control.is_visible_in_tree():
			control.call_deferred("grab_focus")
			return


## Reemplaza los dos controles sueltos por el panel completo de opciones
## (pantalla completa, VSync, volumen, sensibilidad, FOV, brillo, calidad, FPS).
## Todo se aplica al instante y se guarda en user://settings.cfg.
func _construir_opciones() -> void:
	$OverlayOpciones/Contenido/FilaVolumen.queue_free()
	$OverlayOpciones/Contenido/FilaPantalla.queue_free()
	contenido_opciones.offset_left = -320.0
	contenido_opciones.offset_right = 320.0
	contenido_opciones.offset_top = -310.0
	contenido_opciones.offset_bottom = 310.0
	contenido_opciones.add_theme_constant_override("separation", 12)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, 450)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	contenido_opciones.add_child(scroll)
	var panel := OptionsPanel.new()
	panel.mostrar_opciones_hud = true
	panel.custom_minimum_size = Vector2(580, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)


func _actualizar_texto_controles() -> void:
	var tecla := func(accion: StringName) -> String:
		return ControllerInput.key_label(accion)
	var mando := func(accion: StringName) -> String:
		return ControllerInput.active_button_label(ControllerInput.get_button_binding(accion))
	$OverlayControles/Contenido/Cuerpo.text = "TECLADO Y MOUSE\n%s %s %s %s mover · Mouse mirar · %s correr · %s usar\n%s linterna · %s señuelo · %s espejo · %s perspectiva · %s pausa\n\nMANDO\nStick izquierdo mover · Stick derecho mirar / desplazar opciones y notas\n%s correr · %s usar · %s linterna · %s señuelo · %s espejo\n%s perspectiva · %s pausa / volver\n\nReasigna teclas y botones por separado en Opciones.\nLas estatuas solo se mueven cuando NO las miras." % [tecla.call(&"move_forward"), tecla.call(&"move_left"), tecla.call(&"move_back"), tecla.call(&"move_right"), tecla.call(&"game_sprint"), tecla.call(&"game_interact"), tecla.call(&"game_flashlight"), tecla.call(&"game_decoy"), tecla.call(&"game_mirror"), tecla.call(&"game_view"), tecla.call(&"game_pause"), mando.call(&"game_sprint"), mando.call(&"game_interact"), mando.call(&"game_flashlight"), mando.call(&"game_decoy"), mando.call(&"game_mirror"), mando.call(&"game_view"), ControllerInput.active_button_label(JOY_BUTTON_START)]
