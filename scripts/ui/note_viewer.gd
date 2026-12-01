extends CanvasLayer

## Visor de cartas, notas, diarios y pantallas de computadora.
## Estilos: "papel" (hoja amarillenta), "terminal" (texto verde sobre negro) y "credencial".
## Pausa el juego mientras esta abierto; se cierra con E, Esc, Enter o clic.

signal cerrado

var abierto := false

var _panel: PanelContainer
var _titulo: Label
var _cuerpo: RichTextLabel
var _pie: Label
var _scroll: ScrollContainer
var _firma: Label
var _foto: Control
var _estilo_papel: StyleBoxFlat
var _estilo_terminal: StyleBoxFlat
var _fuente_papel: SystemFont
var _fuente_terminal: SystemFont
var _negrita_papel: SystemFont
var _cursiva_papel: SystemFont
var _negrita_terminal: SystemFont
var _cursiva_terminal: SystemFont
var _archivo_selector: OptionButton
var _archivo_notas: Array[Dictionary] = []
var _modo_archivo := false
var _indice_archivo := 0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_construir()
	ControllerInput.input_device_changed.connect(_on_input_device_changed)


func abrir(datos: Dictionary) -> void:
	_modo_archivo = false
	_archivo_selector.visible = false
	_cargar_nota(datos)
	_mostrar()


func abrir_archivo(notas: Array[Dictionary]) -> void:
	_modo_archivo = true
	_archivo_notas = notas.duplicate(true)
	_indice_archivo = 0
	_archivo_selector.clear()
	if _archivo_notas.is_empty():
		_archivo_selector.add_item("Sin documentos guardados")
		_archivo_selector.disabled = true
		_cargar_nota({"titulo": "ARCHIVO DEL TURNO", "texto": "Aún no has recogido ni leído ninguna nota. Interactúa con cartas, diarios y documentos del museo para guardarlos aquí.", "estilo": "papel", "firma": ""})
	else:
		_archivo_selector.disabled = false
		for nota_guardada in _archivo_notas:
			var clave := _es_nota_clave(nota_guardada)
			var prefijo := "✦ CLAVE · " if clave else ""
			_archivo_selector.add_item(prefijo + String(nota_guardada.get("titulo", "Documento")))
		_cargar_nota(_archivo_notas[0])
	_archivo_selector.visible = true
	_archivo_selector.select(0)
	_mostrar()


func _cargar_nota(datos: Dictionary) -> void:
	var estilo := String(datos.get("estilo", "papel"))
	var terminal := estilo == "terminal"
	var clave := _es_nota_clave(datos)
	_panel.add_theme_stylebox_override("panel", _estilo_terminal if terminal else _estilo_papel)
	var tinta := Color(0.16, 0.09, 0.04)
	if terminal:
		tinta = Color(0.35, 1.0, 0.5)
	elif clave:
		tinta = Color(0.54, 0.30, 0.07)
	var fuente := _fuente_terminal if terminal else _fuente_papel
	_titulo.text = ("✦ DOCUMENTO CLAVE · " if clave else "") + String(datos.get("titulo", ""))
	_titulo.add_theme_color_override("font_color", tinta)
	_titulo.add_theme_font_override("font", fuente)
	_cuerpo.clear()
	_cuerpo.add_theme_font_override("normal_font", fuente)
	_cuerpo.add_theme_font_override("bold_font", _negrita_terminal if terminal else _negrita_papel)
	_cuerpo.add_theme_font_override("italics_font", _cursiva_terminal if terminal else _cursiva_papel)
	_cuerpo.push_font(fuente)
	_cuerpo.push_color(tinta)
	_cuerpo.append_text(String(datos.get("texto", "")))
	_cuerpo.pop_all()
	_cuerpo.scroll_to_line(0)
	_firma.text = String(datos.get("firma", ""))
	_firma.add_theme_color_override("font_color", tinta)
	_firma.visible = _firma.text != ""
	_foto.visible = estilo == "credencial"
	_pie.add_theme_color_override("font_color", tinta * Color(1, 1, 1, 0.6))
	_scroll.scroll_vertical = 0


func _mostrar() -> void:
	_actualizar_ayuda()
	visible = true
	abierto = true
	_actualizar_cursor()
	get_tree().paused = true


func _on_archivo_item_selected(indice: int) -> void:
	if indice >= 0 and indice < _archivo_notas.size():
		_indice_archivo = indice
		_cargar_nota(_archivo_notas[indice])


func _cambiar_nota_archivo(direccion: int) -> void:
	if not _modo_archivo or _archivo_notas.size() < 2:
		return
	_indice_archivo = posmod(_indice_archivo + direccion, _archivo_notas.size())
	_archivo_selector.select(_indice_archivo)
	_cargar_nota(_archivo_notas[_indice_archivo])


func _es_nota_clave(datos: Dictionary) -> bool:
	if bool(datos.get("importante", false)):
		return true
	var titulo := String(datos.get("titulo", "")).to_lower()
	var texto := String(datos.get("texto", "")).to_lower()
	for pista in ["carta de roberto", "escudo del fundador", "última nota", "ultima nota", "notas de la dra. torres", "plano de evacuación", "plano de evacuacion", "registro de la cripta", "microscopio", "secuencia"]:
		if titulo.contains(pista) or texto.contains(pista):
			return true
	return texto.contains("código de la") or texto.contains("codigo de la") or texto.contains("combinación de") or texto.contains("combinacion de")


func cerrar() -> void:
	if not abierto:
		return
	visible = false
	abierto = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	cerrado.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not abierto:
		return
	if ControllerInput.using_gamepad and _modo_archivo:
		if event.is_action_pressed("ui_right"):
			_cambiar_nota_archivo(1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_left"):
			_cambiar_nota_archivo(-1)
			get_viewport().set_input_as_handled()
			return
	var cerrar_ya := false
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and (k.keycode == KEY_E or k.keycode == KEY_ESCAPE or k.keycode == KEY_ENTER or k.keycode == KEY_SPACE):
			cerrar_ya = true
	elif event.is_action_pressed("ui_cancel"):
		cerrar_ya = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			cerrar_ya = true
	if cerrar_ya:
		get_viewport().set_input_as_handled()
		cerrar()


func _process(delta: float) -> void:
	if not abierto or not ControllerInput.using_gamepad:
		return
	var eje_y := Input.get_axis("look_up", "look_down")
	if absf(eje_y) < 0.12:
		eje_y = Input.get_axis("ui_up", "ui_down")
	if absf(eje_y) > 0.12:
		_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical + roundi(eje_y * 560.0 * delta))


func _on_input_device_changed(_using_gamepad: bool) -> void:
	if abierto:
		_actualizar_cursor()
		_actualizar_ayuda()


func _actualizar_cursor() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if ControllerInput.using_gamepad else Input.MOUSE_MODE_VISIBLE


func _actualizar_ayuda() -> void:
	if ControllerInput.using_gamepad:
		if _modo_archivo:
			_pie.text = "%s CERRAR  ·  CRUCETA IZQ./DER. CAMBIAR NOTA  ·  STICK DER. DESPLAZAR" % ControllerInput.active_button_label(JOY_BUTTON_B)
		else:
			_pie.text = "%s CERRAR  ·  STICK DERECHO / CRUCETA DESPLAZAR" % ControllerInput.active_button_label(JOY_BUTTON_B)
	else:
		_pie.text = "ESC / ENTER / ESPACIO CERRAR  ·  RUEDA DESPLAZAR" if _modo_archivo else "E / ESC / ENTER / ESPACIO CERRAR  ·  RUEDA DESPLAZAR"


func _variante(base: SystemFont, negrita: bool, cursiva: bool) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = base.font_names
	f.font_weight = 700 if negrita else 400
	f.font_italic = cursiva
	return f


func _construir() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.62)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)

	_fuente_papel = SystemFont.new()
	_fuente_papel.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "serif"])
	_fuente_terminal = SystemFont.new()
	_fuente_terminal.font_names = PackedStringArray(["Consolas", "Courier New", "monospace"])
	_negrita_papel = _variante(_fuente_papel, true, false)
	_cursiva_papel = _variante(_fuente_papel, false, true)
	_negrita_terminal = _variante(_fuente_terminal, true, false)
	_cursiva_terminal = _variante(_fuente_terminal, false, true)

	_estilo_papel = StyleBoxFlat.new()
	_estilo_papel.bg_color = Color(0.83, 0.74, 0.55)
	_estilo_papel.border_color = Color(0.45, 0.32, 0.16)
	_estilo_papel.set_border_width_all(3)
	_estilo_papel.set_corner_radius_all(3)
	_estilo_papel.set_content_margin_all(28)
	_estilo_papel.shadow_color = Color(0, 0, 0, 0.6)
	_estilo_papel.shadow_size = 14

	_estilo_terminal = StyleBoxFlat.new()
	_estilo_terminal.bg_color = Color(0.02, 0.05, 0.03)
	_estilo_terminal.border_color = Color(0.25, 0.7, 0.4)
	_estilo_terminal.set_border_width_all(3)
	_estilo_terminal.set_corner_radius_all(10)
	_estilo_terminal.set_content_margin_all(28)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(700, 0)
	centro.add_child(_panel)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	_panel.add_child(caja)

	_titulo = Label.new()
	_titulo.add_theme_font_size_override("font_size", 26)
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(_titulo)

	var linea := ColorRect.new()
	linea.color = Color(0, 0, 0, 0.35)
	linea.custom_minimum_size = Vector2(0, 2)
	caja.add_child(linea)
	_archivo_selector = OptionButton.new()
	_archivo_selector.custom_minimum_size = Vector2(640, 38)
	_archivo_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_archivo_selector.visible = false
	_archivo_selector.item_selected.connect(_on_archivo_item_selected)
	caja.add_child(_archivo_selector)

	# Foto de credencial (retrato simple con formas)
	_foto = Control.new()
	_foto.custom_minimum_size = Vector2(0, 110)
	var marco := ColorRect.new()
	marco.color = Color(0.55, 0.62, 0.7)
	marco.position = Vector2(0, 0)
	marco.size = Vector2(90, 110)
	_foto.add_child(marco)
	var cuerpo_f := ColorRect.new()
	cuerpo_f.color = Color(0.15, 0.2, 0.3)
	cuerpo_f.position = Vector2(10, 78)
	cuerpo_f.size = Vector2(70, 32)
	_foto.add_child(cuerpo_f)
	var cuello := ColorRect.new()
	cuello.color = Color(0.74, 0.55, 0.44)
	cuello.position = Vector2(38, 66)
	cuello.size = Vector2(14, 14)
	_foto.add_child(cuello)
	var cara := ColorRect.new()
	cara.color = Color(0.78, 0.6, 0.48)
	cara.position = Vector2(26, 28)
	cara.size = Vector2(38, 42)
	_foto.add_child(cara)
	var pelo := ColorRect.new()
	pelo.color = Color(0.12, 0.07, 0.05)
	pelo.position = Vector2(22, 20)
	pelo.size = Vector2(46, 18)
	_foto.add_child(pelo)
	caja.add_child(_foto)

	_cuerpo = RichTextLabel.new()
	_cuerpo.bbcode_enabled = true
	_cuerpo.fit_content = true
	_cuerpo.scroll_active = false
	_cuerpo.custom_minimum_size = Vector2(640, 420)
	_cuerpo.add_theme_font_size_override("normal_font_size", 19)
	_cuerpo.add_theme_font_size_override("bold_font_size", 19)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(640, 420)
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.add_child(_cuerpo)
	caja.add_child(_scroll)

	_firma = Label.new()
	_firma.add_theme_font_size_override("font_size", 20)
	_firma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caja.add_child(_firma)

	_pie = Label.new()
	_pie.add_theme_font_size_override("font_size", 14)
	_pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(_pie)
