extends Node

## Traduce mandos reconocidos por Godot al esquema común de acciones del juego.
## Los eventos usan los índices estandarizados de JoyButton/JoyAxis y device = -1
## para aceptar cualquier mando conectado.

const DEADZONE := 0.24
const DEFAULT_BUTTONS := {
	"game_interact": JOY_BUTTON_A,
	"game_flashlight": JOY_BUTTON_X,
	"game_decoy": JOY_BUTTON_Y,
	"game_mirror": JOY_BUTTON_B,
	"game_view": JOY_BUTTON_RIGHT_STICK,
	"game_sprint": JOY_BUTTON_LEFT_STICK,
	"game_notes": JOY_BUTTON_DPAD_UP,
}
const DEFAULT_KEYS := {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"game_interact": KEY_E,
	"game_flashlight": KEY_F,
	"game_decoy": KEY_R,
	"game_mirror": KEY_V,
	"game_view": KEY_C,
	"game_pause": KEY_ESCAPE,
	"game_sprint": KEY_SHIFT,
	"game_notes": KEY_N,
}
const BUTTON_LABELS := {
	JOY_BUTTON_A: "Inferior (A / ✕ / B)",
	JOY_BUTTON_B: "Derecho (B / ○ / A)",
	JOY_BUTTON_X: "Izquierdo (X / □ / Y)",
	JOY_BUTTON_Y: "Superior (Y / △ / X)",
	JOY_BUTTON_BACK: "Atrás / Share",
	JOY_BUTTON_GUIDE: "Guía / Home",
	JOY_BUTTON_START: "Start / Options",
	JOY_BUTTON_LEFT_STICK: "L3 / Stick izq.",
	JOY_BUTTON_RIGHT_STICK: "R3 / Stick der.",
	JOY_BUTTON_LEFT_SHOULDER: "LB / L1",
	JOY_BUTTON_RIGHT_SHOULDER: "RB / R1",
	JOY_BUTTON_DPAD_UP: "Cruceta arriba",
	JOY_BUTTON_DPAD_DOWN: "Cruceta abajo",
	JOY_BUTTON_DPAD_LEFT: "Cruceta izquierda",
	JOY_BUTTON_DPAD_RIGHT: "Cruceta derecha",
}

signal pause_pressed
signal pause_back_pressed
signal input_device_changed(using_gamepad: bool)
signal sprint_toggle_changed(enabled: bool)
var remapping := false
var using_gamepad := false
var active_joypad_id := -1
var sprint_toggle_active := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.changed.connect(_on_settings_changed)
	# Movimiento y cámara con sticks analógicos.
	_bind_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_bind_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_bind_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_bind_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_bind_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	_bind_axis("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_bind_axis("look_right", JOY_AXIS_RIGHT_X, 1.0)
	# Navegación universal para botones y paneles de opciones.
	_bind_button("ui_accept", JOY_BUTTON_A)
	_bind_button("ui_cancel", JOY_BUTTON_B)
	_bind_button("ui_up", JOY_BUTTON_DPAD_UP)
	_bind_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_bind_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_bind_button("ui_right", JOY_BUTTON_DPAD_RIGHT)
	_bind_axis("ui_up", JOY_AXIS_LEFT_Y, -1.0)
	_bind_axis("ui_down", JOY_AXIS_LEFT_Y, 1.0)
	_bind_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)

	# Acciones del guardia. En mandos estandar: inferior=A/Cruz, izquierda=X/Cuadrado,
	# derecha=B/Círculo y superior=Y/Triángulo.
	for accion in DEFAULT_KEYS:
		_ensure_action(accion)
		_set_key(accion, int(Settings.keyboard_bindings.get(accion, DEFAULT_KEYS[accion])))
	_bind_mouse("game_interact", MOUSE_BUTTON_LEFT)
	_bind_button("game_interact", JOY_BUTTON_A)
	_bind_mouse("game_flashlight", MOUSE_BUTTON_RIGHT)
	_bind_button("game_flashlight", JOY_BUTTON_X)
	_bind_button("game_decoy", JOY_BUTTON_Y)
	_bind_button("game_mirror", JOY_BUTTON_B)
	_bind_button("game_view", JOY_BUTTON_RIGHT_STICK)
	_bind_button("game_pause", JOY_BUTTON_START)
	_bind_button("game_sprint", JOY_BUTTON_LEFT_STICK)
	_bind_button("game_notes", JOY_BUTTON_DPAD_UP)
	for accion in DEFAULT_BUTTONS:
		if Settings.controller_bindings.has(accion):
			_set_joy_button(accion, int(Settings.controller_bindings[accion]))


func _input(event: InputEvent) -> void:
	_actualizar_dispositivo(event)
	if remapping:
		return
	if Settings.sprint_toggle and event.is_action_pressed(&"game_sprint"):
		sprint_toggle_active = not sprint_toggle_active
		sprint_toggle_changed.emit(sprint_toggle_active)
	# El juego se pausa al mostrar sus menús; este autoload mantiene Start/Esc y B disponibles.
	if not get_tree().paused:
		return
	if event.is_action_pressed("game_pause"):
		pause_pressed.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		pause_back_pressed.emit()
		get_viewport().set_input_as_handled()


func _bind_axis(action: StringName, axis: JoyAxis, value: float) -> void:
	_ensure_action(action, DEADZONE)
	var evento := InputEventJoypadMotion.new()
	evento.device = -1
	evento.axis = axis
	evento.axis_value = value
	_add_event(action, evento)


func _bind_button(action: StringName, button: JoyButton) -> void:
	_ensure_action(action)
	var evento := InputEventJoypadButton.new()
	evento.device = -1
	evento.button_index = button
	_add_event(action, evento)


func begin_remapping() -> void:
	remapping = true


func end_remapping() -> void:
	remapping = false
	sprint_toggle_active = false
	sprint_toggle_changed.emit(false)


func desactivar_correr_alternado() -> void:
	if not sprint_toggle_active:
		return
	sprint_toggle_active = false
	sprint_toggle_changed.emit(false)


func _on_settings_changed(key: String) -> void:
	if key == "sprint_toggle":
		desactivar_correr_alternado()


func get_button_binding(action: StringName) -> int:
	for evento in InputMap.action_get_events(action):
		if evento is InputEventJoypadButton:
			return (evento as InputEventJoypadButton).button_index
	return int(DEFAULT_BUTTONS.get(action, JOY_BUTTON_A))


func button_label(button: int) -> String:
	return str(BUTTON_LABELS.get(button, "Botón %d" % button))


## Nombre fijo para la pantalla de reasignación: enseña las marcas de Xbox y PlayStation
## a la vez, sin depender del mando que esté conectado en ese momento.
func cross_platform_button_label(button: int) -> String:
	match button:
		JOY_BUTTON_A:
			return "A / ✕"
		JOY_BUTTON_B:
			return "B / ○"
		JOY_BUTTON_X:
			return "X / □"
		JOY_BUTTON_Y:
			return "Y / △"
		JOY_BUTTON_LEFT_SHOULDER:
			return "LB / L1"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "RB / R1"
		JOY_BUTTON_LEFT_STICK:
			return "L3 / Stick izq."
		JOY_BUTTON_RIGHT_STICK:
			return "R3 / Stick der."
		JOY_BUTTON_START:
			return "Menu / Options"
		JOY_BUTTON_BACK:
			return "View / Share"
		_:
			return button_label(button)


func get_key_binding(action: StringName) -> int:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			if key_event.physical_keycode != KEY_NONE:
				return key_event.physical_keycode
	return int(DEFAULT_KEYS.get(action, KEY_NONE))


func key_label(action: StringName) -> String:
	var key := get_key_binding(action)
	return OS.get_keycode_string(key) if key != KEY_NONE else "Sin asignar"


func active_button_label(button: int) -> String:
	if not using_gamepad:
		return button_label(button)
	var nombre := Input.get_joy_name(active_joypad_id).to_lower()
	var es_xbox := "xbox" in nombre or "xinput" in nombre or "microsoft" in nombre
	var es_playstation := "playstation" in nombre or "dualshock" in nombre or "dualsense" in nombre or "sony" in nombre or "ps4" in nombre or "ps5" in nombre
	var es_nintendo := "nintendo" in nombre or "switch" in nombre
	match button:
		JOY_BUTTON_A:
			if es_nintendo:
				return "B"
			if es_playstation:
				return "✕"
			return "A" if es_xbox else button_label(button)
		JOY_BUTTON_B:
			if es_nintendo:
				return "A"
			if es_playstation:
				return "○"
			return "B" if es_xbox else button_label(button)
		JOY_BUTTON_X:
			if es_nintendo:
				return "Y"
			if es_playstation:
				return "□"
			return "X" if es_xbox else button_label(button)
		JOY_BUTTON_Y:
			if es_nintendo:
				return "X"
			if es_playstation:
				return "△"
			return "Y" if es_xbox else button_label(button)
		JOY_BUTTON_START:
			return "Options" if es_playstation else "Start"
		JOY_BUTTON_LEFT_SHOULDER:
			return "L1" if es_playstation else "LB"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "R1" if es_playstation else "RB"
		JOY_BUTTON_LEFT_STICK:
			return "L3"
		JOY_BUTTON_RIGHT_STICK:
			return "R3"
		_:
			return button_label(button)


func prompt_for_action(action: StringName, keyboard_label: String) -> String:
	if using_gamepad:
		return "[%s]" % active_button_label(get_button_binding(action))
	return "[%s]" % (key_label(action) if DEFAULT_KEYS.has(String(action)) else keyboard_label)


func prompt_to_skip() -> String:
	if using_gamepad:
		return "%s PARA OMITIR" % active_button_label(JOY_BUTTON_A)
	return "ESPACIO · ENTER · ESC PARA OMITIR"


func prompt_to_close(keyboard_label: String = "ESC") -> String:
	if using_gamepad:
		return "[%s]  CERRAR" % active_button_label(JOY_BUTTON_B)
	return "[%s]  CERRAR" % keyboard_label


func _actualizar_dispositivo(event: InputEvent) -> void:
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		_set_input_device(true, event.device)
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= 0.28:
		_set_input_device(true, event.device)
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		_set_input_device(false)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_set_input_device(false)
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() >= 2.0:
		_set_input_device(false)


func _set_input_device(mando: bool, device_id: int = -1) -> void:
	var cambio := using_gamepad != mando or (mando and active_joypad_id != device_id)
	using_gamepad = mando
	if mando:
		active_joypad_id = device_id
	else:
		active_joypad_id = -1
	if cambio:
		input_device_changed.emit(using_gamepad)


func rebind_button(action: StringName, button: int) -> bool:
	if button == JOY_BUTTON_START or button == JOY_BUTTON_GUIDE:
		return false
	var previous := get_button_binding(action)
	# Mantén asignaciones únicas: el botón nuevo intercambia lugar con la acción que lo usaba.
	for other_action in DEFAULT_BUTTONS.keys():
		if other_action != action and get_button_binding(other_action) == button:
			_set_joy_button(other_action, previous)
	_set_joy_button(action, button)
	var bindings: Dictionary = {}
	for action_name in DEFAULT_BUTTONS.keys():
		bindings[action_name] = get_button_binding(action_name)
	Settings.set_controller_bindings(bindings)
	Settings.save_settings()
	return true


func rebind_key(action: StringName, key: int) -> bool:
	if key == KEY_ESCAPE or key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE or key == KEY_TAB:
		return false
	var anterior := get_key_binding(action)
	for otra in DEFAULT_KEYS.keys():
		if otra != action and get_key_binding(otra) == key:
			_set_key(otra, anterior)
	_set_key(action, key)
	var bindings: Dictionary = {}
	for nombre in DEFAULT_KEYS.keys():
		bindings[nombre] = get_key_binding(nombre)
	Settings.set_keyboard_bindings(bindings)
	Settings.save_settings()
	return true


func reset_bindings() -> void:
	for action in DEFAULT_BUTTONS:
		_set_joy_button(action, int(DEFAULT_BUTTONS[action]))
	Settings.set_controller_bindings({})
	for action in DEFAULT_KEYS:
		_set_key(action, int(DEFAULT_KEYS[action]))
	Settings.set_keyboard_bindings({})


func _set_joy_button(action: StringName, button: int) -> void:
	for evento in InputMap.action_get_events(action).duplicate():
		if evento is InputEventJoypadButton:
			InputMap.action_erase_event(action, evento)
	var nuevo := InputEventJoypadButton.new()
	nuevo.device = -1
	nuevo.button_index = button
	InputMap.action_add_event(action, nuevo)


func _set_key(action: StringName, key: int) -> void:
	for event in InputMap.action_get_events(action).duplicate():
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	var nuevo := InputEventKey.new()
	nuevo.device = InputEvent.DEVICE_ID_KEYBOARD
	nuevo.physical_keycode = key
	InputMap.action_add_event(action, nuevo)


func _bind_key(action: StringName, key: Key) -> void:
	_ensure_action(action)
	var evento := InputEventKey.new()
	evento.device = InputEvent.DEVICE_ID_KEYBOARD
	evento.physical_keycode = key
	_add_event(action, evento)


func _bind_mouse(action: StringName, button: MouseButton) -> void:
	_ensure_action(action)
	var evento := InputEventMouseButton.new()
	evento.device = InputEvent.DEVICE_ID_MOUSE
	evento.button_index = button
	_add_event(action, evento)


func _ensure_action(action: StringName, deadzone: float = 0.5) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, deadzone)
	else:
		InputMap.action_set_deadzone(action, deadzone)


func _add_event(action: StringName, evento: InputEvent) -> void:
	# Al ser autoload, corre una vez por inicio. Evita duplicados si se cambia la escena.
	for existente in InputMap.action_get_events(action):
		if existente.is_match(evento, true):
			return
	InputMap.action_add_event(action, evento)
