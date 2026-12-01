extends Node3D

## Epílogo autónomo "Golden Sunrise Exit".
## Sigue el storyboard de 6 viñetas:
##   1. Desaparece el aviso SALIDAS BLOQUEADAS.
##   2. Las puertas se abren.
##   3. Alex camina hacia la salida.
##   4. La luz dorada del amanecer ilumina progresivamente a Alex.
##   5. Alex se detiene contemplando el amanecer mientras la cámara se aleja.
##   6. Pantalla negra con el texto TURNO COMPLETADO.

const ALEX_SCENE: PackedScene = preload("res://assets/characters/guardia_alex_miedo.glb")

const ALEX_INICIO_Z := 3.65
const ALEX_FIN_Z := -6.5
const ORO := Color(0.95, 0.70, 0.30)

@onready var camara: Camera3D = $EndingCamera
@onready var fundido: ColorRect = $CinematicUI/Fade
@onready var titulo: Label = $CinematicUI/Title
@onready var subtitulo: Label = $CinematicUI/Subtitle
@onready var continuar: Label = $CinematicUI/ContinueHint
@onready var musica: AudioStreamPlayer = $EndingMusic

var _mirar_a := Vector3.ZERO
var _terminado := false

var _alex: Node3D
var _modelo_alex: Node3D
var _puertas: Array[Node3D] = []
var _barrera: MeshInstance3D
var _barrera_mat: StandardMaterial3D
var _sombra_vano: MeshInstance3D
var _letrero: Label3D

var _luz: DirectionalLight3D
var _luz_alarma: OmniLight3D
var _luz_puerta: OmniLight3D
var _luz_relleno: OmniLight3D
var _entorno: Environment
var _cielo_proc: ProceduralSkyMaterial
var _pulso_alarma: Tween

# Rig procedural de caminata (el GLB no trae animaciones ni esqueleto).
var _piernas: Array[Node3D] = []
var _brazos: Array[Node3D] = []
var _fase_paso := 0.0
var _peso_paso := 0.0
var _z_previa := ALEX_INICIO_Z

var _ornamento_final: Control
var _resumen_final: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	ControllerInput.input_device_changed.connect(_on_input_device_changed)
	camara.current = true
	camara.fov = 48.0
	fundido.modulate.a = 1.0
	titulo.modulate.a = 0.0
	subtitulo.modulate.a = 0.0
	continuar.modulate.a = 0.0
	_construir_escenario()
	# Arranca desde el primer fotograma del fundido; el reproductor va directo al bus maestro.
	musica.play()
	await get_tree().process_frame
	var entrada := create_tween()
	entrada.tween_property(fundido, "modulate:a", 0.0, 1.2)
	await entrada.finished
	await _secuencia()


func _process(delta: float) -> void:
	if camara.current:
		camara.look_at(_mirar_a, Vector3.UP)
	_animar_caminata(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _terminado:
		return
	var avanzar := false
	if event is InputEventKey:
		var tecla := event as InputEventKey
		avanzar = tecla.pressed and not tecla.echo
	elif event is InputEventMouseButton:
		avanzar = (event as InputEventMouseButton).pressed
	elif event is InputEventJoypadButton:
		avanzar = (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A
	if avanzar:
		_volver_al_menu()


func _on_input_device_changed(_using_gamepad: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if _terminado:
		continuar.text = "%s  CONTINUAR" % ControllerInput.active_button_label(JOY_BUTTON_A) if ControllerInput.using_gamepad else "PULSA CUALQUIER TECLA PARA CONTINUAR"


# ------------------------------------------------------------------------------
#  ESCENARIO
# ------------------------------------------------------------------------------

func _construir_escenario() -> void:
	_construir_ambiente()

	var ladrillo := _mat_tex(_textura_ladrillo(), Vector3(0.5, 1.0, 0.5), 0.92)
	var piedra := _mat(Color(0.17, 0.09, 0.065), 0.94)
	var piedra_clara := _mat(Color(0.32, 0.18, 0.105), 0.86)
	var sombra := _mat(Color(0.03, 0.025, 0.035), 0.95)
	var zocalo := _mat(Color(0.045, 0.03, 0.04), 0.9)
	var oro := _mat(Color(0.72, 0.43, 0.14), 0.48, 0.42)
	var azul := _mat(Color(0.025, 0.055, 0.14), 0.35, 0.12, Color(0.025, 0.07, 0.22), 0.32)
	var alfombra := _mat(Color(0.30, 0.025, 0.025), 0.98)
	var puerta_negra := _mat(Color(0.035, 0.028, 0.034), 0.55, 0.15)

	# --- Suelos: damero oscuro interior, baldosas cálidas en el patio exterior.
	var damero := _mat_tex(_textura_suelo(Color(0.055, 0.05, 0.07), Color(0.13, 0.11, 0.13), Color(0.02, 0.02, 0.03)), Vector3(0.5, 0.5, 0.5), 0.35, 0.1)
	var baldosa := _mat_tex(_textura_suelo(Color(0.62, 0.40, 0.31), Color(0.55, 0.34, 0.27), Color(0.30, 0.17, 0.13)), Vector3(0.5, 0.5, 0.5), 0.85)
	_pieza("SueloInterior", Vector3(0, -0.25, 8.9), Vector3(26, 0.5, 17.4), damero)
	_pieza("PatioExterior", Vector3(0, -0.25, -62.4), Vector3(240, 0.5, 125.2), baldosa)

	# --- Alfombra roja con borde dorado y rombos.
	_pieza("AlfombraSalida", Vector3(0, 0.0125, 1.0), Vector3(4.1, 0.025, 27), alfombra)
	for x in [-2.12, 2.12]:
		_pieza("BordeDoradoAlfombra", Vector3(x, 0.03, 1.0), Vector3(0.075, 0.03, 27), oro)
	for z in [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]:
		_pieza("RomboAlfombra", Vector3(0, 0.035, z), Vector3(0.42, 0.02, 0.42), oro, null, Vector3(0, 45, 0))

	# --- Fachada de ladrillo (altura extra para que nunca se vea el cielo por encima).
	for x in [-7.2, 7.2]:
		_pieza("AlaFachada", Vector3(x, 4.2, 0.2), Vector3(5.6, 8.4, 0.65), ladrillo)
		_pieza("ZocaloAla", Vector3(x, 0.5, 0.56), Vector3(5.6, 1.0, 0.04), zocalo)
		_pieza("LineaDoradaAla", Vector3(x, 1.03, 0.57), Vector3(5.6, 0.07, 0.05), oro)
	_pieza("PanoSuperior", Vector3(0, 7.3, 0.2), Vector3(8.8, 2.2, 0.65), ladrillo)
	for lado in [-1.0, 1.0]:
		var x := float(lado) * 3.75
		_pieza("PilastraExterior", Vector3(x, 2.45, -0.18), Vector3(0.9, 4.9, 1.0), piedra_clara)
		_pieza("BasePilastra", Vector3(x, 0.25, -0.12), Vector3(1.35, 0.5, 1.18), oro)
		_pieza("CapitelPilastra", Vector3(x, 4.9, -0.12), Vector3(1.3, 0.45, 1.18), oro)
		_pieza("RelievePilastra", Vector3(x, 3.2, 0.34), Vector3(0.34, 1.5, 0.08), oro)
	_pieza("DintelFachada", Vector3(0, 5.95, 0.15), Vector3(8.4, 0.8, 0.85), piedra)
	_construir_friso(oro, sombra)

	# --- Marco profundo y doble puerta negra con paneles azules.
	for x in [-2.66, 2.66]:
		_pieza("MarcoVertical", Vector3(x, 2.58, 0.18), Vector3(0.42, 5.16, 0.92), piedra_clara)
		_pieza("MolduraVertical", Vector3(x * 0.91, 2.58, 0.69), Vector3(0.09, 5.02, 0.08), oro)
	_pieza("MarcoSuperior", Vector3(0, 5.12, 0.18), Vector3(5.72, 0.42, 0.92), piedra_clara)
	_pieza("MolduraSuperior", Vector3(0, 5.18, 0.69), Vector3(5.30, 0.09, 0.08), oro)
	# Se elimina al abrir las puertas; si no, taparía el amanecer.
	_sombra_vano = _pieza("SombraVano", Vector3(0, 2.55, -0.16), Vector3(4.95, 5.05, 0.18), sombra)
	_crear_puertas(oro, azul, puerta_negra)

	_construir_puertas_laterales(oro)

	# --- Aviso rojo SALIDAS BLOQUEADAS / protocolo / cuenta atrás.
	_letrero = Label3D.new()
	_letrero.name = "AvisoSalidasBloqueadas"
	_letrero.text = "SALIDAS BLOQUEADAS\nPROTOCOLO SEG-13\nSE LIBERAN EN 00:03"
	_letrero.font_size = 60
	_letrero.pixel_size = 0.0075
	_letrero.position = Vector3(0, 6.05, 0.82)
	_letrero.modulate = Color(1.0, 0.12, 0.045)
	_letrero.outline_size = 10
	_letrero.outline_modulate = Color(0.055, 0.008, 0.004)
	_letrero.line_spacing = -4.0
	add_child(_letrero)

	_barrera_mat = _mat(Color(0.9, 0.025, 0.01), 0.32, 0.0, Color(1.0, 0.02, 0.005), 2.0)
	_barrera_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_barrera = _pieza("BarreraProtocolo", Vector3(0, 2.55, 0.82), Vector3(4.48, 0.13, 0.14), _barrera_mat)

	_construir_mobiliario(oro)
	_construir_exterior(piedra, piedra_clara, oro)
	_construir_luces()
	_crear_alex()

	camara.position = Vector3(0, 3.1, 11.2)
	_mirar_a = Vector3(0, 3.0, 0.1)


func _construir_ambiente() -> void:
	var mundo := WorldEnvironment.new()
	mundo.name = "Ambiente"
	_entorno = Environment.new()
	_entorno.background_mode = Environment.BG_SKY
	var cielo := Sky.new()
	_cielo_proc = ProceduralSkyMaterial.new()
	_cielo_proc.sky_top_color = Color(0.07, 0.10, 0.24)
	_cielo_proc.sky_horizon_color = Color(0.70, 0.20, 0.12)
	_cielo_proc.ground_bottom_color = Color(0.10, 0.06, 0.07)
	_cielo_proc.ground_horizon_color = Color(0.55, 0.20, 0.12)
	_cielo_proc.sun_angle_max = 30.0
	cielo.sky_material = _cielo_proc
	_entorno.sky = cielo
	_entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_entorno.ambient_light_color = Color(0.30, 0.22, 0.27)
	_entorno.ambient_light_energy = 0.45
	_entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_entorno.glow_enabled = true
	_entorno.glow_intensity = 0.7
	_entorno.glow_hdr_threshold = 1.0
	# Rayos de luz (solo se ve con el renderer Forward+; en Compatibility se ignora sin error).
	_entorno.volumetric_fog_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
	_entorno.volumetric_fog_density = 0.0
	_entorno.volumetric_fog_albedo = Color(1.0, 0.72, 0.5)
	_entorno.volumetric_fog_length = 50.0
	mundo.environment = _entorno
	add_child(mundo)


func _construir_luces() -> void:
	# Sol: el disco del cielo sigue a esta luz. Viene de detrás de las puertas (hacia +Z)
	# y empieza justo bajo el horizonte; se anima en _iniciar_amanecer().
	_luz = DirectionalLight3D.new()
	_luz.name = "LuzAmanecer"
	_luz.rotation_degrees = Vector3(2.0, 172.0, 0.0)
	_luz.light_color = Color(1.0, 0.40, 0.18)
	_luz.light_energy = 0.0
	_luz.light_angular_distance = 2.0
	_luz.shadow_enabled = true
	_luz.shadow_bias = 0.06
	_luz.shadow_normal_bias = 1.5
	_luz.directional_shadow_max_distance = 45.0
	add_child(_luz)

	# Resplandor rojo de la alarma sobre las puertas (viñeta 1).
	_luz_alarma = OmniLight3D.new()
	_luz_alarma.name = "LuzAlarma"
	_luz_alarma.position = Vector3(0, 4.7, 1.8)
	_luz_alarma.light_color = Color(1.0, 0.07, 0.03)
	_luz_alarma.light_energy = 2.4
	_luz_alarma.omni_range = 11.0
	add_child(_luz_alarma)

	# Luz cálida que entra por el vano cuando se abren las puertas.
	_luz_puerta = OmniLight3D.new()
	_luz_puerta.name = "ResplandorPuerta"
	_luz_puerta.position = Vector3(0, 2.4, -2.5)
	_luz_puerta.light_color = Color(1.0, 0.56, 0.25)
	_luz_puerta.light_energy = 0.0
	_luz_puerta.omni_range = 16.0
	add_child(_luz_puerta)

	# Relleno suave desde la cámara para que Alex (visto de espaldas) siga leyéndose.
	_luz_relleno = OmniLight3D.new()
	_luz_relleno.name = "RellenoCamara"
	_luz_relleno.position = Vector3(0, 3.8, 9.5)
	_luz_relleno.light_color = Color(0.62, 0.68, 1.0)
	_luz_relleno.light_energy = 0.35
	_luz_relleno.omni_range = 24.0
	add_child(_luz_relleno)


func _construir_friso(oro: Material, fondo: Material) -> void:
	# Franja decorativa tipo jeroglífico (geométrica, no depende de ninguna fuente).
	_pieza("FrisoFondo", Vector3(0, 6.5, 0.62), Vector3(20.4, 0.62, 0.08), fondo)
	_pieza("FrisoLineaSup", Vector3(0, 6.86, 0.66), Vector3(20.4, 0.05, 0.05), oro)
	_pieza("FrisoLineaInf", Vector3(0, 6.14, 0.66), Vector3(20.4, 0.05, 0.05), oro)
	for i in 50:
		var x := -9.8 + float(i) * 0.4
		var variante := (i * 7 + i % 3) % 5
		var alto := 0.16 + float(variante) * 0.05
		_pieza("GlifoTallo", Vector3(x, 6.5, 0.67), Vector3(0.05, alto, 0.04), oro)
		match variante:
			0:
				_pieza("GlifoCabeza", Vector3(x, 6.5 + alto * 0.5, 0.67), Vector3(0.17, 0.05, 0.04), oro)
			1:
				_pieza("GlifoOjo", Vector3(x + 0.08, 6.5, 0.67), Vector3(0.11, 0.09, 0.04), oro)
			2:
				_pieza("GlifoBrazo", Vector3(x - 0.07, 6.5 + alto * 0.25, 0.67), Vector3(0.1, 0.045, 0.04), oro)
			3:
				_pieza("GlifoOnda", Vector3(x + 0.07, 6.5 - alto * 0.3, 0.67), Vector3(0.1, 0.045, 0.04), oro)
			_:
				_pieza("GlifoBase", Vector3(x, 6.5 - alto * 0.5, 0.67), Vector3(0.16, 0.045, 0.04), oro)


func _construir_puertas_laterales(oro: Material) -> void:
	var roja := _mat(Color(0.20, 0.03, 0.03), 0.6)
	var marino := _mat(Color(0.03, 0.05, 0.12), 0.6)
	var placa := _mat(Color(0.85, 0.48, 0.10), 0.5, 0.2, Color(0.5, 0.25, 0.04), 0.25)
	var cian := _mat(Color(0.10, 0.60, 0.75), 0.4, 0.0, Color(0.10, 0.65, 0.85), 1.1)
	var lector_rojo := _mat(Color(0.8, 0.05, 0.03), 0.4, 0.0, Color(1.0, 0.05, 0.02), 1.5)
	var lector_base := _mat(Color(0.02, 0.02, 0.025), 0.5)
	var texto := Color(0.10, 0.04, 0.01)

	for lado in [-1.0, 1.0]:
		var s := float(lado)
		var x := s * 6.9
		_pieza("PuertaLateral", Vector3(x, 1.85, 0.58), Vector3(2.0, 3.7, 0.12), roja if s < 0.0 else marino)
		_pieza("MarcoLateralSup", Vector3(x, 3.76, 0.6), Vector3(2.3, 0.12, 0.16), oro)
		for dx in [-1.1, 1.1]:
			_pieza("MarcoLateral", Vector3(x + dx, 1.9, 0.6), Vector3(0.12, 3.8, 0.16), oro)
		_pieza("TiradorLateral", Vector3(x + s * -0.7, 1.7, 0.68), Vector3(0.08, 0.35, 0.08), oro)
		_pieza("LectorBase", Vector3(s * 5.3, 1.45, 0.58), Vector3(0.14, 0.24, 0.05), lector_base)
		_pieza("LectorLuz", Vector3(s * 5.3, 1.52, 0.62), Vector3(0.05, 0.05, 0.02), lector_rojo)
		_pieza("PlacaCartel", Vector3(x + s * 0.4, 4.25, 0.58), Vector3(3.3, 0.48, 0.06), placa)

	_crear_texto_3d("TextoSalidaEmergencia", "SALIDA DE EMERGENCIA", Vector3(-6.5, 4.25, 0.63), 40, 0.0068, texto)
	_crear_texto_3d("TextoEscaleraServicio", "ESCALERA DE SERVICIO", Vector3(7.3, 4.25, 0.63), 40, 0.0068, texto)
	_pieza("CartelSalida", Vector3(-8.35, 3.35, 0.58), Vector3(1.3, 0.42, 0.05), cian)
	_crear_texto_3d("TextoSalida", "SALIDA", Vector3(-8.35, 3.35, 0.62), 34, 0.0065, Color(0.9, 1.0, 1.0))


func _construir_mobiliario(oro: Material) -> void:
	var madera := _mat(Color(0.82, 0.46, 0.11), 0.55, 0.1)
	var base := _mat(Color(0.035, 0.03, 0.035), 0.7)
	_pieza("EscritorioBase", Vector3(4.7, 0.48, 3.8), Vector3(2.3, 0.96, 1.3), base)
	_pieza("EscritorioTapa", Vector3(4.7, 1.0, 3.8), Vector3(2.5, 0.1, 1.5), madera)
	_pieza("EscritorioBorde", Vector3(4.7, 0.94, 4.56), Vector3(2.5, 0.05, 0.03), oro)
	_pieza("Objeto1", Vector3(4.2, 1.08, 3.7), Vector3(0.55, 0.07, 0.3), _mat(Color(0.04, 0.04, 0.045), 0.4))
	_pieza("Objeto2", Vector3(5.0, 1.07, 3.9), Vector3(0.25, 0.05, 0.4), _mat(Color(0.05, 0.3, 0.12), 0.5))


func _construir_exterior(piedra: Material, piedra_clara: Material, oro: Material) -> void:
	var exterior_piedra := _mat(Color(0.48, 0.30, 0.20), 0.88)
	var rojo := _mat(Color(0.40, 0.045, 0.055), 0.8)
	var oscuro := _mat(Color(0.12, 0.02, 0.025), 0.8)
	var naranja := _mat(Color(0.95, 0.55, 0.15), 0.4, 0.0, Color(1.0, 0.5, 0.1), 0.6)

	# Pilares con estandartes (el ojo del museo) que enmarcan la salida.
	for lado in [-1.0, 1.0]:
		var s := float(lado)
		var x := s * 2.95
		_pieza("PilarPatio", Vector3(x, 2.4, -3.4), Vector3(1.1, 4.8, 1.1), piedra_clara)
		_pieza("BasePilarPatio", Vector3(x, 0.2, -3.4), Vector3(1.45, 0.4, 1.45), oro)
		_pieza("CapitelPilarPatio", Vector3(x, 4.95, -3.4), Vector3(1.45, 0.3, 1.45), oro)
		_pieza("Estandarte", Vector3(x, 2.9, -2.8), Vector3(0.78, 2.3, 0.05), rojo)
		_pieza("BordeEstandarte", Vector3(x, 1.7, -2.78), Vector3(0.78, 0.06, 0.05), oro)
		_pieza("OjoMarco", Vector3(x, 3.2, -2.77), Vector3(0.36, 0.36, 0.04), oro, null, Vector3(0, 0, 45))
		_pieza("OjoInterior", Vector3(x, 3.2, -2.75), Vector3(0.26, 0.26, 0.04), oscuro, null, Vector3(0, 0, 45))
		var iris := _pieza("OjoIris", Vector3(x, 3.2, -2.73), Vector3(0.13, 0.13, 0.04), naranja)
		iris.rotation_degrees = Vector3(0, 0, 45)
		_crear_planta(Vector3(s * 3.9, 0.0, -1.5), piedra)
		_crear_planta(Vector3(s * 4.6, 0.0, -7.5), piedra)

	# Horizonte: bloques de ruinas; el centro queda bajo para dejar libre el sol.
	for i in 21:
		var x := -26.0 + float(i) * 2.6
		var ancho := 1.2 + float((i * 7) % 5) * 0.45
		var alto := 1.6 + float((i * 11) % 6) * 0.55
		if absf(x) < 7.0:
			alto = 0.7 + float(i % 3) * 0.35
		var z := -30.0 - float(i % 3) * 1.2
		_pieza("RuinaHorizonte", Vector3(x, alto * 0.5, z), Vector3(ancho, alto, 1.2), exterior_piedra)
		_pieza("DintelRuina", Vector3(x, alto + 0.14, z), Vector3(ancho + 0.25, 0.28, 1.3), piedra)

	# Árboles de bloques en las orillas del patio.
	var posiciones := [
		Vector2(-8.5, -9.0), Vector2(9.0, -11.0), Vector2(-12.0, -15.0), Vector2(13.0, -17.0),
		Vector2(-7.0, -21.0), Vector2(8.0, -24.0), Vector2(-16.0, -26.0), Vector2(17.0, -22.0),
	]
	for p in posiciones:
		_crear_arbol(Vector3((p as Vector2).x, 0.0, (p as Vector2).y))


func _crear_planta(pos: Vector3, maceta_mat: Material) -> void:
	_pieza("Maceta", pos + Vector3(0, 0.3, 0), Vector3(0.8, 0.6, 0.8), maceta_mat)
	var arbusto := MeshInstance3D.new()
	arbusto.name = "Arbusto"
	var esfera := SphereMesh.new()
	esfera.radius = 0.62
	esfera.height = 1.24
	esfera.radial_segments = 14
	esfera.rings = 8
	arbusto.mesh = esfera
	arbusto.material_override = _mat(Color(0.08, 0.28, 0.09), 0.9)
	arbusto.position = pos + Vector3(0, 1.0, 0)
	add_child(arbusto)


func _crear_arbol(pos: Vector3) -> void:
	var tronco := _mat(Color(0.28, 0.16, 0.09), 0.95)
	var hoja := _mat(Color(0.16, 0.30, 0.10), 0.92)
	_pieza("Tronco", pos + Vector3(0, 1.2, 0), Vector3(0.6, 2.4, 0.6), tronco)
	_pieza("CopaBaja", pos + Vector3(0, 2.9, 0), Vector3(2.6, 1.3, 2.6), hoja)
	_pieza("CopaAlta", pos + Vector3(0, 4.0, 0), Vector3(1.7, 1.0, 1.7), hoja)


func _crear_puertas(oro: Material, azul: Material, madera: Material) -> void:
	for lado in [-1.0, 1.0]:
		var bisagra := Node3D.new()
		bisagra.name = "HojaPuerta"
		bisagra.position = Vector3(float(lado) * 2.38, 0.0, 0.30)
		add_child(bisagra)
		_puertas.append(bisagra)
		var centro_x := -float(lado) * 1.18
		_pieza("HojaMadera", Vector3(centro_x, 2.48, 0), Vector3(2.38, 4.82, 0.28), madera, bisagra)
		_pieza("PanelCentral", Vector3(centro_x, 2.72, 0.17), Vector3(1.62, 2.18, 0.07), azul, bisagra)
		_pieza("PanelInterior", Vector3(centro_x, 2.72, 0.22), Vector3(1.34, 1.91, 0.04), _mat(Color(0.045, 0.07, 0.12), 0.48), bisagra)
		for y in [0.25, 0.77, 1.45, 3.85, 4.42, 4.70]:
			_pieza("TravesanoOro", Vector3(centro_x, y, 0.23), Vector3(2.12, 0.11, 0.10), oro, bisagra)
		for x in [-0.77, -0.26, 0.25, 0.76]:
			_pieza("ClavoPuerta", Vector3(centro_x + x, 1.02, 0.25), Vector3(0.09, 0.09, 0.07), oro, bisagra)
		_pieza("TiradorPuerta", Vector3(centro_x + float(lado) * 0.28, 2.35, 0.29), Vector3(0.12, 0.48, 0.12), oro, bisagra)
		_pieza("PlacaInferior", Vector3(centro_x, 0.42, 0.20), Vector3(1.65, 0.34, 0.06), madera, bisagra)


# ------------------------------------------------------------------------------
#  ALEX + CAMINATA PROCEDURAL
# ------------------------------------------------------------------------------

func _crear_alex() -> void:
	_alex = Node3D.new()
	_alex.name = "Alex"
	_alex.position = Vector3(0, 0, ALEX_INICIO_Z)
	_modelo_alex = ALEX_SCENE.instantiate() as Node3D
	_modelo_alex.name = "ModeloAlex"
	_modelo_alex.rotation.y = PI # el GLB mira a +Z; así queda de espaldas a la cámara
	_alex.add_child(_modelo_alex)
	add_child(_alex)
	# El GLB trae un "Cube" de 2x2x2 m olvidado en la raíz (el cubo por defecto de Blender).
	var cubo := _modelo_alex.get_node_or_null("Cube")
	if cubo != null:
		cubo.queue_free()
	_preparar_rig_caminata(_modelo_alex)


func _nuevo_pivote(padre: Node3D, nombre: String, pos: Vector3) -> Node3D:
	var pivote := Node3D.new()
	pivote.name = nombre
	pivote.position = pos
	padre.add_child(pivote)
	return pivote


func _preparar_rig_caminata(modelo: Node3D) -> void:
	# El GLB son ~88 mallas sueltas sin esqueleto. Agrupo piernas y brazos bajo pivotes
	# (cadera y hombros) para poder balancearlos sin tocar el modelo original.
	var cuerpo := modelo.find_child("Alex_Guardia_21", true, false) as Node3D
	if cuerpo == null:
		cuerpo = modelo
	var pierna_i := _nuevo_pivote(cuerpo, "PivotePiernaIzq", Vector3(-0.115, 0.95, 0.0))
	var pierna_d := _nuevo_pivote(cuerpo, "PivotePiernaDer", Vector3(0.115, 0.95, 0.0))
	var brazo_i := _nuevo_pivote(cuerpo, "PivoteBrazoIzq", Vector3(-0.335, 1.38, 0.0))
	var brazo_d := _nuevo_pivote(cuerpo, "PivoteBrazoDer", Vector3(0.335, 1.38, 0.0))

	var por_mover: Array = []
	for hijo in cuerpo.get_children():
		var malla := hijo as MeshInstance3D
		if malla == null:
			continue
		var p: Vector3 = malla.position
		var izquierda := p.x < 0.0
		if p.y < 0.62:
			por_mover.append([malla, pierna_i if izquierda else pierna_d])
		elif absf(p.x) >= 0.3 and p.y > 0.6 and p.y < 1.5:
			por_mover.append([malla, brazo_i if izquierda else brazo_d])
	for par in por_mover:
		(par[0] as Node3D).reparent(par[1] as Node3D)

	_piernas = [pierna_i, pierna_d]
	_brazos = [brazo_i, brazo_d]


func _animar_caminata(delta: float) -> void:
	if _alex == null or _piernas.size() < 2 or delta <= 0.0:
		return
	# El ciclo de paso depende de la distancia real recorrida: arranca y frena solo.
	var dz := absf(_alex.position.z - _z_previa)
	_z_previa = _alex.position.z
	var velocidad := dz / delta
	var objetivo := clampf(velocidad / 1.1, 0.0, 1.0)
	_peso_paso = lerpf(_peso_paso, objetivo, 1.0 - exp(-12.0 * delta))
	_fase_paso += dz * 4.2
	var s := sin(_fase_paso)
	var amp_pierna := 0.46 * _peso_paso
	var amp_brazo := 0.38 * _peso_paso
	_piernas[0].rotation.x = s * amp_pierna
	_piernas[1].rotation.x = -s * amp_pierna
	_brazos[0].rotation.x = -s * amp_brazo
	_brazos[1].rotation.x = s * amp_brazo
	# El cuerpo baja un poco cuando las piernas están abiertas (los pies no flotan).
	var abierto := amp_pierna * absf(s)
	_modelo_alex.position.y = -0.95 * (1.0 - cos(abierto))


# ------------------------------------------------------------------------------
#  SECUENCIA (viñetas 1 a 6)
# ------------------------------------------------------------------------------

func _secuencia() -> void:
	# Viñeta 1: el aviso parpadea con la cuenta atrás y desaparece.
	_pulso_alarma = create_tween().set_loops()
	_pulso_alarma.tween_property(_luz_alarma, "light_energy", 1.3, 0.5)
	_pulso_alarma.tween_property(_luz_alarma, "light_energy", 2.8, 0.5)

	var plano1 := create_tween().set_parallel(true)
	plano1.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	plano1.tween_property(camara, "position", Vector3(0, 3.0, 10.2), 3.6)
	plano1.tween_method(_actualizar_cuenta, 3.0, 0.0, 3.0)
	await plano1.finished
	await get_tree().create_timer(0.5).timeout

	_pulso_alarma.kill()
	var apagar := create_tween().set_parallel(true)
	apagar.tween_property(_letrero, "modulate:a", 0.0, 0.7)
	apagar.tween_property(_letrero, "outline_modulate:a", 0.0, 0.7)
	apagar.tween_property(_barrera_mat, "albedo_color:a", 0.0, 0.6)
	apagar.tween_property(_barrera_mat, "emission_energy_multiplier", 0.0, 0.6)
	apagar.tween_property(_luz_alarma, "light_energy", 0.0, 0.8)
	await apagar.finished
	await get_tree().create_timer(0.5).timeout

	# Viñeta 2: las puertas se abren y entra la primera luz.
	_sombra_vano.queue_free()
	_iniciar_amanecer()
	var abrir := create_tween().set_parallel(true)
	abrir.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	abrir.tween_property(_puertas[0], "rotation:y", deg_to_rad(78), 3.0)
	abrir.tween_property(_puertas[1], "rotation:y", deg_to_rad(-78), 3.0)
	abrir.tween_property(camara, "position", Vector3(0, 2.9, 8.8), 3.4)
	abrir.tween_property(self, "_mirar_a", Vector3(0, 2.6, -1.0), 3.4)
	await abrir.finished
	await get_tree().create_timer(0.4).timeout

	# Viñetas 3 y 4: Alex camina hacia la salida y la cámara lo sigue por el vano.
	var caminar := create_tween().set_parallel(true)
	caminar.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	caminar.tween_property(_alex, "position:z", ALEX_FIN_Z, 8.5)
	caminar.tween_property(camara, "position", Vector3(0, 2.0, 2.6), 8.0)
	caminar.tween_property(self, "_mirar_a", Vector3(0, 1.7, -8.0), 6.0)
	await caminar.finished

	# Viñeta 5: Alex se detiene a contemplar el amanecer mientras la cámara se aleja.
	await get_tree().create_timer(0.8).timeout
	var alejar := create_tween().set_parallel(true)
	alejar.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	alejar.tween_property(camara, "position", Vector3(0, 3.6, 9.2), 6.0)
	alejar.tween_property(self, "_mirar_a", Vector3(0, 1.9, -6.5), 6.0)
	await alejar.finished
	await get_tree().create_timer(0.8).timeout

	# Viñeta 6: negro y TURNO COMPLETADO.
	var cierre := create_tween()
	cierre.tween_property(fundido, "modulate:a", 1.0, 1.4)
	# El OGG dura 28.8 s: dejamos su cola bajo la cartela y la bajamos suavemente.
	var fundido_musical := create_tween()
	fundido_musical.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fundido_musical.tween_property(musica, "volume_db", -36.0, 3.5)
	await cierre.finished
	await _mostrar_cartel_final()


func _actualizar_cuenta(restante: float) -> void:
	var segundos := int(ceil(restante))
	_letrero.text = "SALIDAS BLOQUEADAS\nPROTOCOLO SEG-13\nSE LIBERAN EN 00:%02d" % segundos


func _iniciar_amanecer() -> void:
	# Todo el amanecer corre en paralelo mientras las puertas se abren y Alex camina.
	var t := create_tween().set_parallel(true)
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_luz, "light_energy", 1.8, 5.0).set_delay(1.0)
	t.tween_property(_luz, "rotation_degrees:x", -7.0, 15.0)
	t.tween_property(_luz, "light_color", Color(1.0, 0.66, 0.34), 10.0)
	t.tween_property(_cielo_proc, "sky_horizon_color", Color(1.0, 0.62, 0.28), 10.0)
	t.tween_property(_cielo_proc, "sky_top_color", Color(0.22, 0.30, 0.56), 12.0)
	t.tween_property(_entorno, "ambient_light_energy", 0.85, 9.0)
	t.tween_property(_entorno, "volumetric_fog_density", 0.02, 6.0)
	t.tween_property(_luz_puerta, "light_energy", 3.2, 4.0).set_delay(0.4)
	t.tween_property(_luz_relleno, "light_energy", 0.9, 9.0)
	t.tween_property(_luz_relleno, "light_color", Color(1.0, 0.72, 0.5), 9.0)


func _mostrar_cartel_final() -> void:
	var tam := get_viewport().get_visible_rect().size
	var centro := tam * 0.5
	titulo.text = "TURNO COMPLETADO"
	subtitulo.text = ""
	titulo.add_theme_font_size_override("font_size", maxi(36, int(tam.y * 0.085)))
	titulo.anchor_top = 0.17
	titulo.anchor_bottom = 0.17
	titulo.offset_top = -44.0
	titulo.offset_bottom = 44.0

	_ornamento_final = Control.new()
	_ornamento_final.name = "OrnamentoFinal"
	_ornamento_final.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ornamento_final.modulate.a = 0.0
	$CinematicUI.add_child(_ornamento_final)
	_crear_ornamento_ojo(Vector2(centro.x, tam.y * 0.31), tam.x * 0.17)
	_crear_ornamento_ojo(Vector2(centro.x, tam.y * 0.40), tam.x * 0.17)
	_resumen_final = Label.new()
	_resumen_final.name = "ResumenDeTurno"
	_resumen_final.anchor_left = 0.12
	_resumen_final.anchor_right = 0.88
	_resumen_final.anchor_top = 0.49
	_resumen_final.anchor_bottom = 0.90
	_resumen_final.offset_left = 0.0
	_resumen_final.offset_right = 0.0
	_resumen_final.offset_top = 0.0
	_resumen_final.offset_bottom = 0.0
	_resumen_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resumen_final.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_resumen_final.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_resumen_final.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
	_resumen_final.add_theme_font_size_override("font_size", maxi(13, int(tam.y * 0.020)))
	_resumen_final.text = _texto_reporte_final()
	_resumen_final.modulate.a = 0.0
	$CinematicUI.add_child(_resumen_final)

	continuar.visible = true
	continuar.text = "%s  CONTINUAR" % ControllerInput.active_button_label(JOY_BUTTON_A) if ControllerInput.using_gamepad else "PULSA CUALQUIER TECLA PARA CONTINUAR"
	var cartel := create_tween().set_parallel(true)
	cartel.tween_property(titulo, "modulate:a", 1.0, 0.9)
	cartel.tween_property(_ornamento_final, "modulate:a", 1.0, 0.9)
	cartel.tween_property(_resumen_final, "modulate:a", 1.0, 0.9).set_delay(0.25)
	cartel.tween_property(continuar, "modulate:a", 1.0, 0.9).set_delay(0.6)
	await cartel.finished
	_terminado = true


func _texto_reporte_final() -> String:
	var r: Dictionary = Settings.last_game_report
	if r.is_empty():
		return ""
	var vistas: Array = r.get("estatuas_vistas", [])
	var faltantes: Array = r.get("estatuas_faltantes", [])
	var notas_vistas: Array = r.get("notas_leidas_lista", [])
	var notas_pendientes: Array = r.get("notas_pendientes", [])
	var lista_vistas := PackedStringArray()
	var lista_faltantes := PackedStringArray()
	var lista_notas_vistas := PackedStringArray()
	var lista_notas_pendientes := PackedStringArray()
	for nombre in vistas:
		lista_vistas.append(String(nombre))
	for nombre in faltantes:
		lista_faltantes.append(String(nombre))
	for titulo_nota in notas_vistas:
		lista_notas_vistas.append(String(titulo_nota))
	for titulo_nota in notas_pendientes:
		lista_notas_pendientes.append(String(titulo_nota))
	var linea_vistas := _limitar_lista(lista_vistas, 3, "Ninguna")
	var linea_faltantes := _limitar_lista(lista_faltantes, 3, "Ninguna")
	var linea_notas := _limitar_lista(lista_notas_vistas, 2, "Ningún documento")
	var linea_notas_pendientes := _limitar_lista(lista_notas_pendientes, 2, "Ninguno")
	return "RANGO %s  ·  %d%%\nFragmentos: %d/4  ·  Documentos: %d/%d  ·  Mejoras: %d\nEstatuas observadas: %s\nEstatuas pendientes: %s\nDocumentos guardados: %s\nDocumentos pendientes: %s\nVitrinas fallidas: %d  ·  Golpes de Anubis: %d  ·  Salud: %d%%" % [String(r.get("rango", "—")), int(r.get("porcentaje", 0)), int(r.get("fragmentos", 0)), int(r.get("notas", 0)), int(r.get("notas_totales", 0)), int(r.get("mejoras", 0)), linea_vistas, linea_faltantes, linea_notas, linea_notas_pendientes, int(r.get("intentos_vitrina", 0)), int(r.get("golpes_jefe", 0)), int(r.get("salud", 0))]


func _limitar_lista(elementos: PackedStringArray, maximo: int, vacio: String) -> String:
	if elementos.is_empty():
		return vacio
	var visibles := PackedStringArray()
	for i in mini(maximo, elementos.size()):
		visibles.append(elementos[i])
	if elementos.size() > maximo:
		visibles.append("+%d más" % (elementos.size() - maximo))
	return ", ".join(visibles)


func _crear_ornamento_ojo(pos: Vector2, largo: float) -> void:
	for lado in [-1.0, 1.0]:
		var linea := ColorRect.new()
		linea.color = ORO
		linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linea.size = Vector2(largo, 3.0)
		var dx := 42.0 if float(lado) > 0.0 else -42.0 - largo
		linea.position = Vector2(pos.x + dx, pos.y - 1.5)
		_ornamento_final.add_child(linea)
	_agregar_poligono(_poligono_ojo(28.0, 16.0), ORO, pos)
	_agregar_poligono(_poligono_ojo(22.0, 10.5), Color(0.02, 0.015, 0.01), pos)
	_agregar_poligono(_poligono_circulo(7.5), ORO, pos)
	_agregar_poligono(_poligono_circulo(3.0), Color(0.02, 0.015, 0.01), pos)


func _agregar_poligono(puntos: PackedVector2Array, color: Color, pos: Vector2) -> void:
	var poligono := Polygon2D.new()
	poligono.polygon = puntos
	poligono.color = color
	poligono.position = pos
	_ornamento_final.add_child(poligono)


func _poligono_ojo(ancho: float, alto: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * float(i) / 12.0
		pts.append(Vector2(-cos(a) * ancho, -sin(a) * alto))
	for i in range(11, 0, -1):
		var a := PI * float(i) / 12.0
		pts.append(Vector2(-cos(a) * ancho, sin(a) * alto))
	return pts


func _poligono_circulo(radio: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * radio)
	return pts


func _volver_al_menu() -> void:
	if not _terminado:
		return
	_terminado = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if ControllerInput.using_gamepad else Input.MOUSE_MODE_VISIBLE
	var salida := create_tween()
	salida.tween_property(fundido, "modulate:a", 1.0, 0.45)
	await salida.finished
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


# ------------------------------------------------------------------------------
#  UTILIDADES (mallas, materiales y texturas procedurales)
# ------------------------------------------------------------------------------

func _pieza(nombre: String, posicion: Vector3, tamano: Vector3, material: Material, padre: Node = null, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var pieza := MeshInstance3D.new()
	pieza.name = nombre
	var caja := BoxMesh.new()
	caja.size = tamano
	pieza.mesh = caja
	pieza.material_override = material
	pieza.position = posicion
	pieza.rotation_degrees = rot
	if padre:
		padre.add_child(pieza)
	else:
		add_child(pieza)
	return pieza


func _crear_texto_3d(nombre: String, texto: String, pos: Vector3, tam_fuente: int, escala: float, color: Color) -> void:
	var etiqueta := Label3D.new()
	etiqueta.name = nombre
	etiqueta.text = texto
	etiqueta.font_size = tam_fuente
	etiqueta.pixel_size = escala
	etiqueta.position = pos
	etiqueta.modulate = color
	etiqueta.outline_size = 0
	add_child(etiqueta)


func _mat(color: Color, rugosidad: float, metalico: float = 0.0, emision: Color = Color.BLACK, energia: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rugosidad
	material.metallic = metalico
	if emision != Color.BLACK:
		material.emission_enabled = true
		material.emission = emision
		material.emission_energy_multiplier = energia
	return material


func _mat_tex(textura: Texture2D, escala: Vector3, rugosidad: float, metalico: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = textura
	material.roughness = rugosidad
	material.metallic = metalico
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = escala
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return material


func _textura_ladrillo() -> ImageTexture:
	# 128x64 px = 2 m x 1 m: 4 ladrillos por hilada, 4 hiladas, trabadas.
	var img := Image.create(128, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.09, 0.04, 0.03))
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for fila in 4:
		var desplazo := 16 if fila % 2 == 1 else 0
		for col in 5:
			var x0 := col * 32 - desplazo
			var tono := rng.randf_range(-0.035, 0.035)
			var c := Color(0.36 + tono, 0.15 + tono * 0.5, 0.10 + tono * 0.4)
			for y in range(fila * 16 + 1, fila * 16 + 15):
				for x in range(x0 + 1, x0 + 31):
					img.set_pixel(posmod(x, 128), y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _textura_suelo(color_a: Color, color_b: Color, junta: Color) -> ImageTexture:
	# 64x64 px = 2 m x 2 m: damero de 2x2 losas de 1 m con junta fina y algo de veta.
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in 64:
		for x in 64:
			var par := ((x / 32) + (y / 32)) % 2 == 0
			var base := color_a if par else color_b
			var ruido := rng.randf_range(-0.012, 0.012)
			var c := Color(base.r + ruido, base.g + ruido, base.b + ruido)
			if x % 32 == 0 or y % 32 == 0:
				c = junta
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
