extends Node3D

const OfficeBuilder = preload("res://scripts/environment/office_builder.gd")
const MuseumBuilder = preload("res://scripts/environment/museum_builder.gd")
const RoomLobby = preload("res://scripts/environment/room_lobby.gd")
const RoomControl = preload("res://scripts/environment/room_control.gd")
const RoomCurator = preload("res://scripts/environment/room_curator.gd")
const RoomRestoration = preload("res://scripts/environment/room_restoration.gd")
const RoomStairs = preload("res://scripts/environment/room_stairs.gd")
const RoomGaleria = preload("res://scripts/environment/room_galeria.gd")
const RoomArmeria = preload("res://scripts/environment/room_armeria.gd")
const RoomPaleontologia = preload("res://scripts/environment/room_paleontologia.gd")
const RoomCripta = preload("res://scripts/environment/room_cripta.gd")
const RoomSotano = preload("res://scripts/environment/room_sotano.gd")
const CCTV = preload("res://scripts/environment/cctv_system.gd")
const GameState = preload("res://scripts/game/game_state.gd")
const Interactables = preload("res://scripts/game/interactables.gd")
const GameHud = preload("res://scripts/ui/game_hud.gd")
const NoteViewer = preload("res://scripts/ui/note_viewer.gd")
const CodeLock = preload("res://scripts/ui/code_lock.gd")
const OptionsPanel = preload("res://scripts/ui/options_panel.gd")
const RoomBase = preload("res://scripts/environment/room_base.gd")
const Guardia = preload("res://scripts/player/guardia.gd")
const ZonaActivacion = preload("res://scripts/game/zona_activacion.gd")
const ObjetoInteractivo = preload("res://scripts/game/objeto_interactivo.gd")
const EstatuaEnemiga = preload("res://scripts/enemies/estatua_enemiga.gd")
const AnubisBoss = preload("res://scripts/enemies/anubis_boss.gd")
const ALEX_GLB: PackedScene = preload("res://assets/characters/guardia_alex_miedo.glb")
const GameOver = preload("res://scripts/ui/game_over.gd")

# --- Ajustes de camara (tercera persona). Las velocidades estan en el Inspector del nodo Guardia. ---
const CAM_DISTANCE := 3.8          # distancia maxima de la camara detras del guardia
const CAM_PIVOT_HEIGHT := 1.62     # altura de los ojos en primera persona
const PITCH_MIN := -35.0           # grados: mirar abajo
const PITCH_MAX := 40.0            # grados: mirar arriba
const DURACION_LUZ_SEGURA := 10.0

# Camaras de seguridad (coordenadas del mundo). Los monitores de la oficina y de la sala
# de control las muestran en vivo. El orden es el de CAM 01, CAM 02...
const CAMARAS := [
	{"nombre": "CAM 01 VESTIBULO", "pos": Vector3(8.4, 5.3, 17.0), "mira": Vector3(-2.0, 0.8, 26.0), "fov": 75.0},
	{"nombre": "CAM 02 SALA EGIPCIA S", "pos": Vector3(-3.5, 7.0, 15.4), "mira": Vector3(1.0, 0.5, 0.0), "fov": 70.0},
	{"nombre": "CAM 03 SALA EGIPCIA N", "pos": Vector3(4.5, 7.0, -15.4), "mira": Vector3(-1.0, 1.0, 10.0), "fov": 65.0},
	{"nombre": "CAM 04 SALA EGIPCIA O", "pos": Vector3(-15.4, 6.5, -12.0), "mira": Vector3(6.0, 1.0, 8.0), "fov": 70.0},
	{"nombre": "CAM 05 RESTAURACION", "pos": Vector3(-10.0, 3.3, 24.1), "mira": Vector3(-14.0, 1.0, 28.5), "fov": 75.0},
	{"nombre": "CAM 06 ENTRADA", "pos": Vector3(-8.4, 5.3, 17.0), "mira": Vector3(0.0, 1.5, 29.5), "fov": 75.0},
	{"nombre": "CAM 07 GALERIA", "pos": Vector3(8.4, 13.6, 29.4), "mira": Vector3(0.0, 10.0, 12.0), "fov": 72.0},
	{"nombre": "CAM 08 ARMERIA", "pos": Vector3(5.9, 13.3, -11.1), "mira": Vector3(-3.0, 10.2, -10.25), "fov": 75.0},
]

var player: Guardia
var camera: Camera3D
var primera_persona := false
var brazo_izquierdo_vista: Node3D
var brazo_derecho_vista: Node3D
var espejo_modelo_vista: Node3D
var walkie_vista: Node3D
var linterna_vista: MeshInstance3D
var material_niebla_espejo: ShaderMaterial
var body_model: Node3D
var flashlight: SpotLight3D
var linterna_pos_tercera := Vector3(0.22, 1.3, -0.3)
var flashlight_model: MeshInstance3D
var linterna_cinto_partes: Array[GeometryInstance3D] = []
var walkie_model: MeshInstance3D
var pierna_izquierda: Node3D
var pierna_derecha: Node3D
var brazo_izquierdo: Node3D
var brazo_derecho: Node3D
var codo_izquierdo: Node3D
var codo_derecho: Node3D
var torso_model: Node3D
var cabeza_model: Node3D
var mano_derecha: Node3D
var estado: GameState
var registry: Interactables
var cctv: CCTV
var hall: MuseumBuilder
var office: OfficeBuilder
var lobby: RoomLobby
var control: RoomControl
var curator: RoomCurator
var restoration: RoomRestoration
var stairs: RoomStairs
var galeria: RoomGaleria
var armeria: RoomArmeria
var paleontologia: RoomPaleontologia
var cripta: RoomCripta
var sotano: RoomSotano
var hud: GameHud
var note_viewer: NoteViewer
var code_lock: CodeLock
var pause_layer: CanvasLayer
var pause_backdrop: ColorRect
var pause_panel: Panel
var pause_continue_button: Button
var pause_footer: Label
var pause_view_button: Button
var options_panel: Panel
var controls_panel: Panel
var mouse_captured := true

var look_pitch := deg_to_rad(-12.0)   # positivo = mirando hacia arriba
var cam_dist_now := CAM_DISTANCE
var stamina := 100.0
var stamina_max := 100.0
var _sprint_bloqueado_hasta_soltar := false
var salud_max := 100.0
var _estatuas_totales := 0
var _notas_totales := 0
var _titulos_notas: Array[String] = []
var battery := 100.0
var salud := 100.0
var _invulnerabilidad_jefe := 0.0
var flashlight_on := false
var target: Dictionary = {}
var _acc_hud := 0.0
var _acc_cuenta := 0.0

# Dificultad: espejo, tension y fin del juego
var game_over_ui: GameOver
var game_over_activo := false
var espejo_vp: SubViewport
var espejo_cam: Camera3D
var _sway_mouse := Vector2.ZERO
var _peligro_actual := 0.0
var _espejo_solicitado := false
var _t_latido := 0.0
var _t_static := 0.0
var _t_senuelo := 0.0
var _anim_t := 0.0
var _fase_pasos := 0.0
var _intensidad_movimiento := 0.0
var _t_pisada := 0.0
var _checkpoint_restaurado := false
var _checkpoint_posicion := Vector3.ZERO
var _checkpoint_rotacion := Vector3.ZERO
var _checkpoint_salud := 100.0
var _checkpoint_salud_max := 100.0
var _checkpoint_stamina := 100.0
var _checkpoint_bateria := 100.0
var _checkpoint_enemigos: Dictionary = {}
var _temporizador_regen_facil := 0.0
var _turnos_luz: Dictionary = {}
var _acc_interaccion := 0.0
var _acc_brazos_occlusion := 0.0
var _brazo_izq_tapado := false
var _brazo_der_tapado := false

func _ready() -> void:
	# Todo vive en la escena museum.tscn (ver el Scene Tree): aqui solo se conecta y se arma el mundo.
	ControllerInput.pause_pressed.connect(_toggle_pause)
	ControllerInput.pause_back_pressed.connect(_retroceder_menu_mando)
	ControllerInput.input_device_changed.connect(_on_input_device_changed)
	estado = $Estado as GameState
	_restaurar_checkpoint_al_inicio()
	registry = $RegistroInteractivos as Interactables
	hud = $HUD as GameHud
	note_viewer = $VisorDeNotas as NoteViewer
	code_lock = $Candado as CodeLock
	game_over_ui = $GameOver as GameOver
	hud.aplicar_opciones_hud()
	hud.set_salud(salud, salud_max, false)

	_build_world()
	_aplicar_progreso_checkpoint_a_objetos()
	for nodo_estatua in get_tree().get_nodes_in_group("enemigos"):
		var estatua := nodo_estatua as EstatuaEnemiga
		if estatua and not estatua is AnubisBoss:
			_estatuas_totales += 1
	for interactivo in registry.lista:
		if String(interactivo.get("tipo", "")) == "nota":
			_notas_totales += 1
			var nota_datos: Dictionary = interactivo.get("nota", {})
			var titulo_nota := String(nota_datos.get("titulo", "Documento"))
			if not _titulos_notas.has(titulo_nota):
				_titulos_notas.append(titulo_nota)
	_agregar_mejoras_estamina()
	_build_player()
	_build_espejo()
	_brazos_primera_persona()
	_sync_linterna_vista()
	_update_camera(1.0)
	_connect_estado()
	_connect_escena()
	_build_ui()
	Settings.changed.connect(_on_settings_changed)
	_apply_settings()
	Sfx.zumbido(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Primer mensaje: Roberto por la radio de la oficina
	get_tree().create_timer(3.5).timeout.connect(func():
		estado.radio_una_vez("inicio", "RADIO (base): «Alex... ¿me escuchas? Soy Roberto. Recoge tu walkie y tu linterna del escritorio. Y lee mi carta, ¿sí?»"))

func _exit_tree() -> void:
	Sfx.zumbido(false)

## Pasa el estado, el registro de interactivos y las camaras a un cuarto y lo construye.
func _preparar_sala(sala: Node3D) -> Node3D:
	if not sala.has_method("build"):
		push_error("La sala '%s' no tiene un script con build()." % sala.name)
		return sala
	sala.set("estado", estado)
	sala.set("registry", registry)
	sala.set("cctv", cctv)
	sala.call("build")
	return sala

func _build_world() -> void:
	# Camaras de seguridad (primero, para que los monitores ya tengan imagen)
	cctv = $CCTV as CCTV
	cctv.estado = estado
	cctv.crear_camaras(CAMARAS)

	# Sala Egipcia (suelo, paredes, luces, vitrinas, estatuas...): scripts/environment/museum_builder.gd
	hall = $Mundo/SalaEgipcia as MuseumBuilder
	hall.registry = registry
	hall.estado = estado
	hall.build()
	hall.jefe_iniciado.connect(_convocar_enemigos_jefe)

	# Primer piso: vestibulo y los cuartos que salen de el (nodos de Mundo en museum.tscn)
	lobby = _preparar_sala($Mundo/Vestibulo) as RoomLobby
	control = _preparar_sala($Mundo/SalaDeControl) as RoomControl
	curator = _preparar_sala($Mundo/OficinaDraTorres) as RoomCurator
	restoration = _preparar_sala($Mundo/SalaDeRestauracion) as RoomRestoration
	stairs = _preparar_sala($Mundo/EscaleraDeServicio) as RoomStairs
	galeria = _preparar_sala($Mundo/GaleriaMedieval) as RoomGaleria
	armeria = _preparar_sala($Mundo/Armeria) as RoomArmeria
	# Piso 3: pabellón de paleontología, nueve metros sobre la Galería.
	paleontologia = RoomPaleontologia.new()
	paleontologia.name = "PabellonPaleontologia"
	paleontologia.position = Vector3(0, 18, 0)
	$Mundo.add_child(paleontologia)
	_preparar_sala(paleontologia)
	_agregar_zona("paleontologia", Vector3(0, 19.5, 17.0), Vector3(17.0, 3.0, 25.0),
		"ROBERTO (radio): «Alex, la cámara térmica marca algo grande en Paleontología... ¿no dijiste que el fósil estaba inmóvil?»")
	# Escalera de emergencia cerrada: conecta el tercer piso, el vestíbulo y el sótano técnico.
	sotano = RoomSotano.new()
	sotano.name = "EscaleraEmergenciaYSotano"
	$Mundo.add_child(sotano)
	_preparar_sala(sotano)
	_agregar_zona("escalera_emergencia", Vector3(5.2, 19.5, 32.0), Vector3(4.2, 3.0, 2.0),
		"ROBERTO (radio): «Escalera de emergencia... son seis tramos, Alex. Fíjate en los números de las paredes: en planta baja sales al vestíbulo, y abajo del todo está el sótano.»")
	_agregar_zona("sotano", Vector3(3.3, -7.5, 27.4), Vector3(10.0, 3.0, 6.0),
		"ROBERTO (radio): «...Alex... la señal... [estática] ...ese sótano no aparece en los planos que me dieron. Si ves una valla de la doctora... supongo que tienes que cruzarla.»")
	# Cripta bajo la Sala Egipcia, con el altar directamente bajo el pedestal de sellado.
	cripta = RoomCripta.new()
	cripta.name = "CriptaSotano"
	cripta.position = Vector3(0, -9, -13.5)
	$Mundo.add_child(cripta)
	_preparar_sala(cripta)
	_agregar_zona("cripta", cripta.position + Vector3(0, 1.5, 27.5), Vector3(18.0, 3.0, 5.0),
		"ROBERTO (radio): «Alex, perdí la señal bajo el museo. Hay tres firmas térmicas acercándose. Busca el último fragmento y vuelve por la escalera.»")

	# Oficina de seguridad (inicio del juego): pegada a la pared este del vestibulo, girada 90 grados
	office = _preparar_sala($Mundo/OficinaSeguridad) as OfficeBuilder


## Crea una zona activable para las salas que se construyen dinámicamente.
func _agregar_zona(id_zona: String, pos: Vector3, tam: Vector3, mensaje: String) -> void:
	var zona := ZonaActivacion.new()
	zona.name = "Zona_" + id_zona
	zona.add_child(CollisionShape3D.new())
	zona.position = pos
	zona.id_zona = id_zona
	zona.mensaje_radio = mensaje
	zona.tamano = tam
	zona.add_to_group("zonas")
	$Zonas.add_child(zona)

func _build_player() -> void:
	# El guardia es un nodo de la escena (scenes/player/guardia.tscn, instanciado en museum.tscn);
	# su origen esta en los pies. Aqui solo se coloca en la oficina y se le arma el modelo.
	player = $Guardia as Guardia
	player.global_position = office.punto_de_aparicion() + Vector3(0, 0.05, 0)
	player.rotation.y = OfficeBuilder.SPAWN_YAW
	if _checkpoint_restaurado:
		player.global_position = _checkpoint_posicion
		player.global_rotation = _checkpoint_rotacion
		player.velocity = Vector3.ZERO
		salud_max = _checkpoint_salud_max
		salud = _checkpoint_salud
		stamina = _checkpoint_stamina
		battery = _checkpoint_bateria
	body_model = player.get_node("Modelo") as Node3D
	_build_guard_model()
	flashlight = player.get_node("Linterna") as SpotLight3D
	linterna_pos_tercera = flashlight.position
	camera = Camera3D.new()
	camera.fov = Settings.fov
	camera.cull_mask = 1 | 2
	add_child(camera)
	camera.current = true


func _aplicar_progreso_checkpoint_a_objetos() -> void:
	var banderas_fragmentos := {
		"Fragmento": "frag1",
		"Fragmento2": "frag2",
		"Fragmento3": "frag3",
		"Fragmento4": "frag4"
	}
	for interactivo in registry.lista:
		if String(interactivo.get("tipo", "")) != "recoger" or String(interactivo.get("item", "")) != "fragmento":
			continue
		var nodo_fragmento := interactivo.get("nodo") as Node3D
		if nodo_fragmento == null:
			continue
		var bandera := String(banderas_fragmentos.get(String(nodo_fragmento.name), ""))
		if bandera != "" and estado.flag(bandera):
			interactivo["activo"] = false
			nodo_fragmento.visible = false
	if _checkpoint_restaurado:
		for nodo_enemigo in get_tree().get_nodes_in_group("enemigos"):
			var enemigo := nodo_enemigo as EstatuaEnemiga
			if enemigo == null or not _checkpoint_enemigos.has(String(enemigo.name)):
				continue
			var registro: Dictionary = _checkpoint_enemigos[String(enemigo.name)]
			enemigo.activa = bool(registro.get("activa", enemigo.activa))
			enemigo.fijada = bool(registro.get("fijada", enemigo.fijada))
			enemigo.protegida_por_luz = bool(registro.get("protegida", enemigo.protegida_por_luz))
func _brazos_primera_persona() -> void:
	# Brazos de primer plano modelados con cápsulas y cajas, apoyados en los bordes bajos.
	var manga := _flat_vista(Color(0.045, 0.085, 0.19))
	var puño := _flat_vista(Color(0.13, 0.20, 0.32))
	var piel := _flat_vista(Color(0.74, 0.53, 0.40))
	var parche := _flat_vista(Color(0.72, 0.57, 0.25))
	brazo_izquierdo_vista = _crear_brazo_vista(-1.0, manga, puño, piel, parche)
	brazo_derecho_vista = _crear_brazo_vista(1.0, manga, puño, piel, parche)
	brazo_izquierdo_vista.visible = false
	brazo_derecho_vista.visible = false
	_crear_espejo_vista(parche)
	_crear_walkie_vista()

func _flat_vista(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _crear_brazo_vista(lado: float, manga: Material, puño: Material, piel: Material, parche: Material) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "BrazoVistaIzquierdo" if lado < 0.0 else "BrazoVistaDerecho"
	raiz.position = Vector3(lado * 0.48, -0.56, -0.62)
	camera.add_child(raiz)
	var direccion := Vector2(-lado * 0.19, 0.32)
	var largo := direccion.length()
	var manga_malla := CapsuleMesh.new()
	manga_malla.radius = 0.095
	manga_malla.height = largo + 0.12
	manga_malla.radial_segments = 8
	manga_malla.rings = 3
	var manga_inst := MeshInstance3D.new()
	manga_inst.mesh = manga_malla
	manga_inst.material_override = manga
	manga_inst.position = Vector3(direccion.x * 0.5, direccion.y * 0.5, 0.0)
	manga_inst.rotation.z = atan2(-direccion.x, direccion.y)
	raiz.add_child(manga_inst)
	var puno_malla := BoxMesh.new()
	puno_malla.size = Vector3(0.20, 0.065, 0.19)
	var puno_inst := MeshInstance3D.new()
	puno_inst.mesh = puno_malla
	puno_inst.material_override = puño
	puno_inst.position = Vector3(direccion.x, direccion.y - 0.02, 0.0)
	puno_inst.rotation.z = manga_inst.rotation.z
	raiz.add_child(puno_inst)
	var mano := MeshInstance3D.new()
	var mano_malla := SphereMesh.new()
	mano_malla.radius = 0.085
	mano_malla.height = 0.14
	mano_malla.radial_segments = 8
	mano_malla.rings = 4
	mano.mesh = mano_malla
	mano.material_override = piel
	mano.position = Vector3(direccion.x, direccion.y + 0.055, -0.015)
	raiz.add_child(mano)
	var placa := MeshInstance3D.new()
	var placa_malla := BoxMesh.new()
	placa_malla.size = Vector3(0.085, 0.075, 0.018)
	placa.mesh = placa_malla
	placa.material_override = parche
	placa.position = Vector3(lado * 0.045, direccion.y * 0.57, 0.085)
	placa.rotation.z = manga_inst.rotation.z
	raiz.add_child(placa)
	# Dedos cuadrados estilizados para conservar la lectura de la mano en baja resolución.
	for dedo in range(3):
		var dedo_inst := MeshInstance3D.new()
		var dedo_malla := BoxMesh.new()
		dedo_malla.size = Vector3(0.035, 0.075, 0.045)
		dedo_inst.mesh = dedo_malla
		dedo_inst.material_override = piel
		dedo_inst.position = Vector3(direccion.x + (float(dedo) - 1.0) * 0.04, direccion.y + 0.11, -0.01)
		raiz.add_child(dedo_inst)
	if lado > 0.0:
		linterna_vista = MeshInstance3D.new()
		linterna_vista.name = "LinternaModelo"
		var linterna_malla := CylinderMesh.new()
		linterna_malla.top_radius = 0.026
		linterna_malla.bottom_radius = 0.034
		linterna_malla.height = 0.20
		linterna_vista.mesh = linterna_malla
		linterna_vista.material_override = _flat_vista(Color(0.075, 0.08, 0.09))
		linterna_vista.position = Vector3(direccion.x - 0.015, direccion.y + 0.10, -0.055)
		linterna_vista.rotation.x = deg_to_rad(90.0)
		linterna_vista.visible = flashlight_model.visible
		raiz.add_child(linterna_vista)
	_aislar_modelo_vista(raiz)
	return raiz

func _crear_espejo_vista(oro: Material) -> void:
	# La empuñadura y el marco forman un pequeño espejo sostenido desde la mano izquierda.
	espejo_modelo_vista = Node3D.new()
	espejo_modelo_vista.name = "EspejoEnManoIzquierda"
	espejo_modelo_vista.position = Vector3(0.23, 0.61, -0.015)
	espejo_modelo_vista.rotation.z = deg_to_rad(-9.0)
	brazo_izquierdo_vista.add_child(espejo_modelo_vista)
	var soporte := MeshInstance3D.new()
	var mango := CapsuleMesh.new()
	mango.radius = 0.025
	mango.height = 0.24
	mango.radial_segments = 8
	mango.rings = 3
	soporte.mesh = mango
	soporte.material_override = oro
	soporte.position = Vector3(0.0, -0.27, 0.0)
	espejo_modelo_vista.add_child(soporte)
	var marco := MeshInstance3D.new()
	var marco_malla := BoxMesh.new()
	marco_malla.size = Vector3(0.30, 0.39, 0.045)
	marco.mesh = marco_malla
	marco.material_override = oro
	espejo_modelo_vista.add_child(marco)
	var cristal := MeshInstance3D.new()
	var cristal_malla := QuadMesh.new()
	cristal_malla.size = Vector2(0.235, 0.315)
	cristal.mesh = cristal_malla
	var cristal_mat := StandardMaterial3D.new()
	cristal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cristal_mat.albedo_texture = espejo_vp.get_texture()
	cristal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cristal.material_override = cristal_mat
	cristal.position.z = 0.026
	espejo_modelo_vista.add_child(cristal)
	var remate := MeshInstance3D.new()
	var remate_malla := BoxMesh.new()
	remate_malla.size = Vector3(0.065, 0.065, 0.012)
	remate.mesh = remate_malla
	remate.material_override = oro
	remate.position = Vector3(0.0, 0.17, 0.033)
	remate.rotation.z = deg_to_rad(45.0)
	espejo_modelo_vista.add_child(remate)
	var niebla := MeshInstance3D.new()
	var niebla_malla := QuadMesh.new()
	niebla_malla.size = Vector2(0.225, 0.305)
	niebla.mesh = niebla_malla
	var niebla_shader := Shader.new()
	niebla_shader.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, cull_disabled;\nuniform float nivel = 0.0;\nvoid fragment(){ vec2 p=UV*vec2(7.0,5.0); float n=sin(p.x+sin(p.y*1.7))*sin(p.y+p.x*0.7); float nube=smoothstep(-0.2,0.65,n); ALBEDO=vec3(0.76,0.86,0.9); ALPHA=nivel*nube*0.34; }"
	material_niebla_espejo = ShaderMaterial.new()
	material_niebla_espejo.shader = niebla_shader
	niebla.material_override = material_niebla_espejo
	niebla.position.z = 0.029
	espejo_modelo_vista.add_child(niebla)
	espejo_modelo_vista.visible = false
	_aislar_modelo_vista(espejo_modelo_vista)

func _crear_walkie_vista() -> void:
	# La radio queda sobre el cinturón y solo entra en el encuadre al mirar hacia abajo.
	walkie_vista = Node3D.new()
	walkie_vista.name = "WalkieCinturonVista"
	player.add_child(walkie_vista)
	walkie_vista.position = Vector3(0.19, 0.96, -0.13)
	var pecho := MeshInstance3D.new()
	var pecho_malla := BoxMesh.new()
	pecho_malla.size = Vector3(0.48, 0.34, 0.14)
	pecho.mesh = pecho_malla
	pecho.material_override = _flat_vista(Color(0.045, 0.085, 0.19))
	pecho.position = Vector3(-0.02, 0.0, 0.06)
	walkie_vista.add_child(pecho)
	var cuerpo := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.075, 0.15, 0.045)
	cuerpo.mesh = caja
	cuerpo.material_override = _flat_vista(Color(0.075, 0.08, 0.085))
	walkie_vista.add_child(cuerpo)
	var pantalla := MeshInstance3D.new()
	var panel := BoxMesh.new()
	panel.size = Vector3(0.046, 0.04, 0.008)
	pantalla.mesh = panel
	pantalla.material_override = _flat_vista(Color(0.18, 0.62, 0.42))
	pantalla.position = Vector3(0.0, 0.035, 0.027)
	walkie_vista.add_child(pantalla)
	var antena := MeshInstance3D.new()
	var barra := CylinderMesh.new()
	barra.top_radius = 0.005
	barra.bottom_radius = 0.008
	barra.height = 0.095
	antena.mesh = barra
	antena.material_override = _flat_vista(Color(0.08, 0.08, 0.09))
	antena.position = Vector3(-0.024, 0.115, -0.005)
	walkie_vista.add_child(antena)
	var correa := MeshInstance3D.new()
	var correa_malla := BoxMesh.new()
	correa_malla.size = Vector3(0.48, 0.12, 0.055)
	correa.mesh = correa_malla
	correa.material_override = _flat_vista(Color(0.10, 0.075, 0.055))
	correa.position = Vector3(-0.02, -0.05, -0.025)
	walkie_vista.add_child(correa)
	_aislar_modelo_vista(walkie_vista)
	walkie_vista.visible = false


func _aislar_modelo_vista(raiz_modelo: Node3D) -> void:
	for n in raiz_modelo.find_children("*", "GeometryInstance3D", true, false):
		var malla := n as GeometryInstance3D
		malla.layers = 2
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _sync_linterna_vista() -> void:
	if is_instance_valid(linterna_vista) and is_instance_valid(flashlight_model):
		linterna_vista.visible = flashlight_model.visible

func _build_guard_model() -> void:
	# Sustituye el maniquí de formas básicas por el modelo del guardia creado en Blender.
	var modelo := ALEX_GLB.instantiate() as Node3D
	modelo.name = "AlexGuardia21"
	modelo.rotation.y = PI
	body_model.add_child(modelo)
	torso_model = Node3D.new()
	torso_model.name = "PivoteTorso"
	torso_model.position.y = 0.94
	modelo.add_child(torso_model)
	cabeza_model = Node3D.new()
	cabeza_model.position.y = 1.55
	modelo.add_child(cabeza_model)
	pierna_izquierda = Node3D.new()
	pierna_izquierda.position = Vector3(0.115, 0.92, 0.0)
	pierna_derecha = Node3D.new()
	pierna_derecha.position = Vector3(-0.115, 0.92, 0.0)
	brazo_izquierdo = Node3D.new()
	brazo_izquierdo.position = Vector3(0.35, 0.46, 0.0)
	brazo_derecho = Node3D.new()
	brazo_derecho.position = Vector3(-0.35, 0.46, 0.0)
	torso_model.add_child(brazo_izquierdo)
	torso_model.add_child(brazo_derecho)
	codo_izquierdo = Node3D.new()
	codo_izquierdo.position = Vector3(0.0, -0.30, 0.0)
	codo_derecho = Node3D.new()
	codo_derecho.position = Vector3(0.0, -0.30, 0.0)
	brazo_izquierdo.add_child(codo_izquierdo)
	brazo_derecho.add_child(codo_derecho)
	mano_derecha = Node3D.new()
	codo_derecho.add_child(mano_derecha)
	modelo.add_child(pierna_izquierda)
	modelo.add_child(pierna_derecha)
	for nodo in modelo.find_children("*", "GeometryInstance3D", true, false):
		var pieza := nodo as GeometryInstance3D
		var nombre := pieza.name.to_lower()
		var lado_izquierdo := pieza.position.x > 0.0
		if _nombre_contiene(nombre, ["pantalon", "bota", "suela", "lengueta", "cordones", "rodilla"]):
			pieza.reparent(pierna_izquierda if lado_izquierdo else pierna_derecha, true)
		elif _nombre_contiene(nombre, ["hombro", "manga", "puño de manga"]):
			pieza.reparent(brazo_izquierdo if lado_izquierdo else brazo_derecho, true)
		elif _nombre_contiene(nombre, ["antebrazo", "palma caricaturesca", "dedo redondeado", "pulgar hacia adentro"]):
			pieza.reparent(codo_izquierdo if lado_izquierdo else codo_derecho, true)
		elif _nombre_contiene(nombre, ["cabeza", "boca", "ceja", "iris", "ojo", "nariz", "oreja", "cabello", "mechon", "patilla", "gorra", "visera"]):
			pieza.reparent(cabeza_model, true)
		else:
			pieza.reparent(torso_model, true)
		if nombre.contains("palma caricaturesca") and pieza.get_parent() == codo_derecho:
			mano_derecha.global_position = pieza.global_position
		if nombre.contains("linterna sujeta al costado") or nombre.contains("lente de linterna"):
			linterna_cinto_partes.append(pieza)

	# Linterna articulada en la mano; el modelo incluye otra guardada en el cinturón.
	flashlight_model = MeshInstance3D.new()
	flashlight_model.name = "LinternaEnMano"
	var fl_mesh := CylinderMesh.new()
	fl_mesh.top_radius = 0.035
	fl_mesh.bottom_radius = 0.042
	fl_mesh.height = 0.27
	fl_mesh.radial_segments = 12
	flashlight_model.mesh = fl_mesh
	flashlight_model.material_override = _flat(Color(0.055, 0.06, 0.07), 0.32)
	flashlight_model.position = Vector3(0.0, 0.0, 0.06)
	flashlight_model.rotation.x = PI * 0.5
	flashlight_model.visible = false
	mano_derecha.add_child(flashlight_model)
	var lente := MeshInstance3D.new()
	var lente_malla := SphereMesh.new()
	lente_malla.radius = 0.036
	lente_malla.height = 0.018
	lente.mesh = lente_malla
	var lente_material := StandardMaterial3D.new()
	lente_material.albedo_color = Color(0.9, 0.78, 0.42)
	lente_material.emission_enabled = true
	lente_material.emission = Color(1.0, 0.65, 0.18)
	lente_material.emission_energy_multiplier = 0.55
	lente.material_override = lente_material
	lente.position.y = 0.14
	flashlight_model.add_child(lente)
	# El GLB ya trae la radio en el cinturón; este nodo conserva el estado del inventario.
	walkie_model = MeshInstance3D.new()
	walkie_model.name = "EstadoWalkie"
	walkie_model.visible = false
	modelo.add_child(walkie_model)


func _nombre_contiene(nombre: String, palabras: Array) -> bool:
	for palabra in palabras:
		if nombre.contains(String(palabra)):
			return true
	return false

func _flat(color: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _guard_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	_guard_box_en(body_model, size, pos, mat)

func _guard_box_en(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _crear_pierna(x: float, material_pantalon: Material, material_bota: Material) -> Node3D:
	var pivote := Node3D.new()
	pivote.position = Vector3(x, 0.86, 0)
	body_model.add_child(pivote)
	_guard_box_en(pivote, Vector3(0.14, 0.78, 0.2), Vector3(0, -0.39, 0), material_pantalon)
	_guard_box_en(pivote, Vector3(0.16, 0.14, 0.28), Vector3(0, -0.72, -0.03), material_bota)
	return pivote

func _crear_brazo(x: float, uniforme: Material, piel: Material, derecho: bool) -> Node3D:
	var pivote := Node3D.new()
	pivote.position = Vector3(x, 1.42, 0)
	body_model.add_child(pivote)
	_guard_box_en(pivote, Vector3(0.14, 0.4, 0.15), Vector3(0, -0.18, 0), uniforme)
	var codo := Node3D.new()
	codo.position = Vector3(0, -0.36, 0)
	pivote.add_child(codo)
	_guard_box_en(codo, Vector3(0.11, 0.32, 0.12), Vector3(0, -0.14, 0), uniforme)
	_guard_box_en(codo, Vector3(0.105, 0.12, 0.12), Vector3(0, -0.34, -0.015), piel)
	if derecho:
		codo_derecho = codo
		mano_derecha = Node3D.new()
		mano_derecha.position = Vector3(0, -0.25, -0.04)
		codo.add_child(mano_derecha)
	else:
		codo_izquierdo = codo
	return pivote


func _animar_guardia(delta: float, velocidad: float, corriendo: bool) -> void:
	_anim_t += delta
	var actividad_objetivo := clampf(velocidad / maxf(player.velocidad_caminar, 0.1), 0.0, 1.5)
	_intensidad_movimiento = move_toward(_intensidad_movimiento, actividad_objetivo, 5.0 * delta)
	if _intensidad_movimiento > 0.025:
		var ritmo := 8.0 if corriendo else 6.1
		_fase_pasos = fposmod(_fase_pasos + delta * ritmo * (0.7 + _intensidad_movimiento * 0.3), TAU)
	var amplitud := (0.38 if not corriendo else 0.58) * minf(_intensidad_movimiento, 1.2)
	var paso := sin(_fase_pasos) * amplitud
	pierna_izquierda.rotation.x = -paso
	pierna_derecha.rotation.x = paso
	brazo_izquierdo.rotation.x = paso * 0.62
	if flashlight_model.visible:
		brazo_derecho.rotation.x = lerpf(brazo_derecho.rotation.x, -0.78, 10.0 * delta)
	else:
		brazo_derecho.rotation.x = -paso * 0.62
	if is_instance_valid(brazo_izquierdo_vista):
		brazo_izquierdo_vista.rotation.x = brazo_izquierdo.rotation.x
		brazo_derecho_vista.rotation.x = brazo_derecho.rotation.x
	codo_izquierdo.rotation.x = -0.10 - absf(paso) * 0.18
	codo_derecho.rotation.x = -0.10 - absf(paso) * 0.18
	var inclinacion := -0.035 * _intensidad_movimiento - (0.045 if corriendo else 0.0)
	torso_model.rotation.x = lerpf(torso_model.rotation.x, inclinacion, 7.0 * delta)
	var inclinacion_lateral := -Input.get_axis("move_left", "move_right") * 0.04
	var balanceo := sin(_fase_pasos) * 0.025 * _intensidad_movimiento
	torso_model.rotation.z = lerpf(torso_model.rotation.z, inclinacion_lateral + balanceo, 8.0 * delta)
	body_model.position.y = absf(sin(_fase_pasos)) * 0.045 * _intensidad_movimiento + sin(_anim_t * 2.0) * 0.008
	cabeza_model.rotation.x = clampf(-look_pitch * 0.12, -0.08, 0.08)
	cabeza_model.rotation.y = sin(_anim_t * 0.65) * 0.035 * (1.0 - minf(_intensidad_movimiento, 1.0))

func _connect_estado() -> void:
	estado.mensaje.connect(hud.show_message)
	estado.radio.connect(_on_radio)
	estado.nota.connect(note_viewer.abrir)
	estado.pedir_codigo.connect(code_lock.abrir)
	estado.sonido.connect(Sfx.tocar.bind(0.0))
	estado.despertar.connect(func(grupo: String): _despertar(grupo, "", ""))
	estado.inventario_cambio.connect(_on_inventario)
	estado.checkpoint_solicitado.connect(_al_checkpoint_solicitado)
	estado.recargar_bateria.connect(func(p: float): battery = minf(100.0, battery + p))
	hud.set_objetivo_texto(estado.objetivo_actual())

## Zonas de activacion e interactivos que estan puestos en la escena (visibles en el Scene Tree).
func _connect_escena() -> void:
	var n_zonas := 0
	for nodo in get_tree().get_nodes_in_group("zonas"):
		var zona := nodo as ZonaActivacion
		zona.zona_activada.connect(_on_zona_activada)
		n_zonas += 1
	var n_obj := 0
	for nodo in get_tree().get_nodes_in_group("interactivos"):
		var obj := nodo as ObjetoInteractivo
		obj.interactuado.connect(_on_objeto_interactuado)
		n_obj += 1
	var n_enem := 0
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var e := nodo as EstatuaEnemiga
		e.atrapo_al_jugador.connect(_on_enemigo_atrapo)
		e.se_acerca.connect(_on_enemigo_se_acerca)
		e.congelada.connect(_on_enemigo_congelada)
		e.sonido_paso.connect(_on_enemigo_paso)
		if e is AnubisBoss:
			e.golpe_por_varilla.connect(_on_anubis_varilla)
			e.inicio_descarga.connect(_on_anubis_descarga)
			e.derrotado.connect(_on_anubis_derrotado)
		n_enem += 1
	print("[JUEGO] Escena lista: jugador '%s', %d zonas de activacion, %d interruptores, %d estatuas." % [player.name, n_zonas, n_obj, n_enem])

# EVENTO: el jugador entro a una zona de activacion -> Roberto habla por radio (una sola vez)
func _on_zona_activada(id_zona: String, mensaje: String) -> void:
	if mensaje != "":
		estado.radio_una_vez("zona_" + id_zona, mensaje)
	# Las estatuas de un cuarto despiertan unos segundos despues de que el jugador entra a su zona
	match id_zona:
		"vestibulo":
			get_tree().create_timer(14.0).timeout.connect(_despertar.bind("wake_vestibulo", "bustos_despiertan", "ROBERTO (radio): «Alex... en las cámaras del vestíbulo... los bustos. Se movieron. Dime que estoy viendo mal. [estática] No los pierdas de vista.»"))
		"sala":
			get_tree().create_timer(14.0).timeout.connect(_despertar.bind("wake_sala", "estatuas_despiertan", "ROBERTO (radio): «Alex, la sala... las estatuas de la sala se están moviendo en las cámaras. [estática] Ve con cuidado, no les des la espalda.»"))
		"galeria":
			estado.poner_flag("piso2_visitado")
			control.activar_camaras_piso2()
			hud.show_message("Nivel 2: Galería Medieval.")
			get_tree().create_timer(10.0).timeout.connect(_despertar.bind("wake_galeria", "armaduras_despiertan", "ROBERTO (radio): «¡Alex, las armaduras se mueven! Se oyen hasta por el walkie. Usa el reflector de cada una... y no corras de espaldas.»"))
		"armeria":
			get_tree().create_timer(8.0).timeout.connect(_despertar.bind("wake_armeria", "armeria_despierta", "ROBERTO (radio): «Dos armaduras en esos pasillos, Alex. Elige una ruta y fija a la de esa ruta con su reflector.»"))
		"paleontologia":
			estado.poner_flag("piso3_visitado")
			hud.show_message("Nivel 3: Pabellón de Paleontología y Bóveda de Contención.")
			get_tree().create_timer(4.5).timeout.connect(_despertar.bind("wake_paleontologia", "fosil_despierta", "ROBERTO (radio): «Alex, los fósiles se movieron. Hay más de uno; no dejes que te rodeen.»"))
		"sotano":
			hud.show_message("Sótano técnico: encuentra el acceso a la cripta.")
			if not estado.flag("checkpoint_sotano"):
				estado.poner_flag("checkpoint_sotano")
				_guardar_checkpoint("sotano")
			get_tree().create_timer(4.0).timeout.connect(_despertar.bind("wake_sotano", "", ""))
		"cripta":
			estado.poner_flag("piso4_visitado")
			hud.show_message("Nivel 4: Cripta del museo. Encuentra el cuarto fragmento.")
			get_tree().create_timer(3.5).timeout.connect(_despertar.bind("wake_cripta", "momias_despiertan", "ROBERTO (radio): «¡Alex, se levantaron las momias! Hay varias señales. No pierdas de vista la que viene por el pasillo.»"))


func _al_checkpoint_solicitado(id_checkpoint: String) -> void:
	if id_checkpoint != "piso2" or estado.flag("checkpoint_fragmento2"):
		return
	estado.poner_flag("checkpoint_fragmento2")
	if _dificultad_actual() in ["facil", "normal"]:
		_guardar_checkpoint("piso2")

# EVENTO: el jugador uso un interruptor de la escena -> prender / apagar las luces de ESA sala
func _on_objeto_interactuado(nombre: String, encendido: bool, id_luces: String) -> void:
	if id_luces == "danado":
		hud.show_message("%s: está dañado, solo chispea." % nombre)
		return
	var salas := {"vestibulo": lobby, "control": control, "oficina_dra": curator, "restauracion": restoration}
	if not salas.has(id_luces):
		return
	var sala: RoomBase = salas[id_luces]
	sala.set_luces(encendido)
	if encendido:
		_turnos_luz[id_luces] = int(_turnos_luz.get(id_luces, 0)) + 1
		_establecer_proteccion_luz(sala, true)
		_iniciar_apagado_luces(id_luces, sala, int(_turnos_luz[id_luces]))
		hud.show_message("%s: luces encendidas. Las criaturas quedan inmóviles por unos segundos." % nombre)
	else:
		_turnos_luz[id_luces] = int(_turnos_luz.get(id_luces, 0)) + 1
		_establecer_proteccion_luz(sala, false)
		hud.show_message("%s: luces apagadas." % nombre)
		estado.radio_una_vez("luces_off", "ROBERTO (radio): «¿Se fue la luz otra vez? Es el generador nuevo, Alex... no te asustes. Prende el interruptor.»")


func _establecer_proteccion_luz(sala: RoomBase, activa: bool) -> void:
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var enemigo := nodo as EstatuaEnemiga
		if enemigo and sala.is_ancestor_of(enemigo) and not enemigo.fijada:
			enemigo.protegida_por_luz = activa


func _iniciar_apagado_luces(id_luces: String, sala: RoomBase, turno: int) -> void:
	await get_tree().create_timer(DURACION_LUZ_SEGURA).timeout
	if not is_instance_valid(sala) or int(_turnos_luz.get(id_luces, -1)) != turno or not sala.luces_encendidas:
		return
	sala.set_luces(false)
	_establecer_proteccion_luz(sala, false)
	_turnos_luz[id_luces] = turno + 1
	var interruptores := {"vestibulo": "InterruptorVestibulo", "control": "InterruptorControl", "oficina_dra": "InterruptorOficinaDra", "restauracion": "InterruptorRestauracion"}
	var nodo_interruptor := get_node_or_null("Interactivos/" + String(interruptores.get(id_luces, ""))) as ObjetoInteractivo
	if nodo_interruptor:
		nodo_interruptor.forzar(false)
	hud.show_message("Las luces se apagaron. Las criaturas pueden volver a moverse.")

## Roberto habla por el walkie: se abre el canal (squelch), sale el subtitulo y se cierra con un pitido.
func _on_radio(texto: String) -> void:
	Sfx.tocar("radio_in")
	var dur := clampf(float(texto.length()) * 0.055, 4.0, 9.0)
	hud.show_radio(texto, dur)
	get_tree().create_timer(dur).timeout.connect(func(): Sfx.tocar("radio_out", -4.0))

func _on_inventario(item: String) -> void:
	hud.set_objetivo_texto(estado.objetivo_actual())
	match item:
		"linterna":
			if not flashlight_model.visible:
				flashlight_on = true
				flashlight.visible = true
				flashlight_model.visible = true
				for pieza in linterna_cinto_partes:
					pieza.visible = false
				_sync_linterna_vista()
		"walkie":
			walkie_model.visible = true
			_actualizar_walkie_vista()
		"fragmento":
			get_tree().create_timer(6.0).timeout.connect(func():
				estado.radio_una_vez("reliquia_acelera", "ROBERTO (radio): «Alex... las estatuas se aceleraron en cuanto tomaste eso. [estática fuerte] Corre... pero sin darles la espalda.»"))

func _apply_settings() -> void:
	camera.fov = Settings.fov
	hall.environment.adjustment_brightness = Settings.brightness
	hall.environment.glow_enabled = Settings.quality >= 1
	flashlight.shadow_enabled = Settings.quality >= 1

func _on_settings_changed(_key: String) -> void:
	_apply_settings()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not mouse_captured or game_over_activo:
		return
	_invulnerabilidad_jefe = maxf(0.0, _invulnerabilidad_jefe - delta)
	if _dificultad_actual() == "facil" and estado.flag("boss_anubis_activo") and salud < salud_max:
		_temporizador_regen_facil = maxf(0.0, _temporizador_regen_facil - delta)
		if _temporizador_regen_facil <= 0.0:
			salud = minf(salud_max, salud + salud_max * 0.015 * delta)
			hud.set_salud(salud, salud_max, true)
	estado.avanzar_reloj(delta)
	_t_senuelo = maxf(0.0, _t_senuelo - delta)
	if not estado.tiene("espejo"):
		_espejo_solicitado = false
		player.espejo_levantado = false

	# Movimiento relativo a hacia donde mira el guardia (W = hacia adelante)
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var correr_solicitado := ControllerInput.sprint_toggle_active if Settings.sprint_toggle else Input.is_action_pressed("game_sprint")
	var running := correr_solicitado and stamina > 0.0 and not _sprint_bloqueado_hasta_soltar and input_vec != Vector2.ZERO
	# El stick derecho mira con velocidad independiente del framerate.
	if mouse_captured:
		var look_x := Input.get_axis("look_left", "look_right")
		var look_y := Input.get_axis("look_up", "look_down")
		if absf(look_x) > 0.08 or absf(look_y) > 0.08:
			var sensibilidad_mando := lerpf(90.0, 300.0, clampf((Settings.sensitivity - 0.02) / 0.38, 0.0, 1.0))
			player.rotate_y(deg_to_rad(-look_x * sensibilidad_mando * delta))
			look_pitch = clampf(look_pitch - deg_to_rad(look_y * sensibilidad_mando * delta), deg_to_rad(PITCH_MIN), deg_to_rad(PITCH_MAX))
	if running:
		stamina = maxf(0.0, stamina - 22.0 * delta)
		if stamina <= 0.0:
			_sprint_bloqueado_hasta_soltar = true
			if Settings.sprint_toggle:
				ControllerInput.desactivar_correr_alternado()
	else:
		stamina = minf(stamina_max, stamina + 12.0 * delta)
		if not correr_solicitado:
			_sprint_bloqueado_hasta_soltar = false
	var speed := player.velocidad_correr if running else player.velocidad_caminar
	if player.espejo_levantado:
		speed *= 0.65   # con el espejo en alto caminas mas lento
	var direction := player.global_transform.basis * Vector3(input_vec.x, 0, input_vec.y)
	var aceleracion := 20.0 if input_vec != Vector2.ZERO else 26.0
	player.velocity.x = move_toward(player.velocity.x, direction.x * speed, aceleracion * delta)
	player.velocity.z = move_toward(player.velocity.z, direction.z * speed, aceleracion * delta)
	player.velocity.y = -0.5
	player.move_and_slide()
	var velocidad_plana := Vector2(player.velocity.x, player.velocity.z).length()
	var sprint_activo := running and velocidad_plana > 0.2 and not player.espejo_levantado
	_animar_guardia(delta, velocidad_plana, sprint_activo)
	if velocidad_plana > 0.5:
		_t_pisada -= delta
		if _t_pisada <= 0.0:
			Sfx.tocar("paso_jugador", -13.0 if sprint_activo else -17.0)
			_t_pisada = 0.39 if sprint_activo else 0.52
	else:
		_t_pisada = 0.08

	# Linterna: apunta con la misma inclinacion que la vista y gasta bateria
	flashlight.rotation.x = look_pitch
	if flashlight_on:
		battery = maxf(0.0, battery - 1.5 * delta * (0.6 if estado.flag("bateria_ampliada") else 1.0))
		if battery <= 0.0:
			flashlight_on = false
			flashlight.visible = false
			hud.show_message("La linterna se quedó sin batería")

	# Mundo: puerta automatica, camaras de seguridad y objeto al que tiene enfrente el guardia
	office.actualizar(delta, player.global_position)
	cctv.set_jugador(player.global_position)
	_update_camera(delta)
	_update_espejo()
	_actualizar_walkie_vista()
	# Las búsquedas incluyen varias pruebas de línea de visión. 12 Hz mantiene la
	# respuesta inmediata al apuntar sin repetir el barrido completo cada física.
	_acc_interaccion += delta
	if _acc_interaccion >= 0.083:
		_acc_interaccion = 0.0
		_actualizar_objetivo()

	hud.set_bateria(battery)
	hud.set_energia(stamina, stamina_max)
	_tick_hud(delta)
	_tension(delta)

func _tick_hud(delta: float) -> void:
	hud.set_reloj(estado.hora_texto())
	_acc_hud += delta
	if _acc_hud > 0.5:
		_acc_hud = 0.0
		hud.set_objetivo_texto(estado.objetivo_actual())
	_acc_cuenta += delta
	if _acc_cuenta > 1.0:
		_acc_cuenta = 0.0
		lobby.set_cuenta_regresiva(estado.faltan_texto())

func _update_camera(delta: float) -> void:
	var pivot := player.global_position + Vector3(0, CAM_PIVOT_HEIGHT, 0)
	if primera_persona:
		# Pequeño balanceo al caminar, con la misma dirección que el cuerpo y la linterna.
		pivot.y += sin(_fase_pasos) * 0.018 * _intensidad_movimiento
		var hacia_delante := player.global_transform.basis * Vector3(0, sin(look_pitch), -cos(look_pitch))
		camera.global_position = pivot + player.global_transform.basis * Vector3(0, 0, -0.04)
		camera.look_at(camera.global_position + hacia_delante)
		body_model.visible = false
		_actualizar_brazos_vista(delta)
		return
	# Camara detras y arriba del guardia. Si una pared la obstruye, se acerca y luego se aleja suave.
	var elevation := -look_pitch
	var back := player.global_transform.basis * Vector3(0, sin(elevation), cos(elevation))
	var query := PhysicsRayQueryParameters3D.create(pivot, pivot + back * CAM_DISTANCE)
	query.exclude = [player.get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var dist := CAM_DISTANCE
	if not hit.is_empty():
		dist = maxf(pivot.distance_to(hit.position) - 0.25, 0.3)
	if dist < cam_dist_now:
		cam_dist_now = dist
	else:
		cam_dist_now = minf(dist, cam_dist_now + 6.0 * delta)
	camera.global_position = pivot + back * cam_dist_now
	camera.look_at(pivot)
	# Si la camara queda pegada al guardia, se oculta su modelo para no tapar la vista.
	body_model.visible = cam_dist_now > 0.9
	brazo_izquierdo_vista.visible = false
	brazo_derecho_vista.visible = false
	espejo_modelo_vista.visible = false


func _alternar_vista() -> void:
	primera_persona = not primera_persona
	cam_dist_now = 0.0 if primera_persona else 0.75
	flashlight.position = Vector3(0.0, CAM_PIVOT_HEIGHT - 0.06, -0.12) if primera_persona else linterna_pos_tercera
	if is_instance_valid(pause_view_button):
		pause_view_button.text = "USAR TERCERA PERSONA" if primera_persona else "USAR PRIMERA PERSONA"
	_update_camera(1.0 / 60.0)
	if mouse_captured:
		hud.show_message("Vista de primera persona." if primera_persona else "Vista de tercera persona.")

func _actualizar_brazos_vista(delta: float) -> void:
	var pasos := sin(_fase_pasos) * 0.018 * _intensidad_movimiento
	var temblor := sin(_anim_t * 27.0) * _peligro_actual * 0.012
	var deriva := Vector3(_sway_mouse.x, -_sway_mouse.y, 0.0)
	brazo_izquierdo_vista.position = Vector3(-0.48, -0.56 + pasos + temblor, -0.62) + deriva
	brazo_derecho_vista.position = Vector3(0.48, -0.56 - pasos + temblor, -0.62) - deriva
	brazo_izquierdo_vista.rotation = Vector3(brazo_izquierdo.rotation.x + temblor, 0.0, deg_to_rad(3.0) + _sway_mouse.x * 0.12)
	brazo_derecho_vista.rotation = Vector3(brazo_derecho.rotation.x - temblor, 0.0, deg_to_rad(-3.0) - _sway_mouse.x * 0.12)
	_sway_mouse = _sway_mouse.lerp(Vector2.ZERO, minf(1.0, delta * 8.0))
	_acc_brazos_occlusion += delta
	if _acc_brazos_occlusion >= 0.075:
		_acc_brazos_occlusion = 0.0
		_brazo_izq_tapado = _vista_bloqueada(brazo_izquierdo_vista)
		_brazo_der_tapado = _vista_bloqueada(brazo_derecho_vista)
	brazo_izquierdo_vista.visible = not _brazo_izq_tapado
	brazo_derecho_vista.visible = not _brazo_der_tapado
	espejo_modelo_vista.visible = player.espejo_levantado and not _brazo_izq_tapado

func _vista_bloqueada(modelo: Node3D) -> bool:
	var espacio := get_world_3d().direct_space_state
	var origen := camera.global_position
	var puntos := [
		modelo.to_global(Vector3(0.0, 0.0, 0.0)),
		modelo.to_global(Vector3(0.0, 0.18, 0.0)),
		modelo.to_global(Vector3(0.0, 0.32, 0.0)),
		modelo.to_global(Vector3(0.0, 0.60, 0.0)),
	]
	for punto in puntos:
		var query := PhysicsRayQueryParameters3D.create(origen, punto)
		query.exclude = [player.get_rid()]
		query.collision_mask = 1
		var hit := espacio.intersect_ray(query)
		if not hit.is_empty() and origen.distance_to(hit.position) < origen.distance_to(punto) - 0.025:
			return true
	return false

func _actualizar_walkie_vista() -> void:
	if not is_instance_valid(walkie_vista):
		return
	walkie_vista.visible = primera_persona and estado.tiene("walkie") and look_pitch < deg_to_rad(-20.0)

# ---------------------------------------------------------------- objetivo de interaccion

## Elige UN objetivo (el que tienes enfrente y mas cerca; lo que se agarra gana a notas y puertas, y
## estas a los interruptores) y muestra en pantalla exactamente lo que hara E.
func _actualizar_objetivo() -> void:
	var direccion_mira := -camera.global_transform.basis.z
	target = registry.buscar(player.global_position, camera.global_position, direccion_mira, player.get_rid(), get_world_3d())
	registry.resaltar(target)
	if target.is_empty():
		hud.set_prompt("")
	else:
		hud.set_prompt(String(target["texto"]))

# ---------------------------------------------------------------- espejo de inspeccion sostenido (V)

func _build_espejo() -> void:
	# Vista de atrás: resolución reducida y actualización suspendida mientras el espejo está abajo.
	espejo_vp = SubViewport.new()
	espejo_vp.size = Vector2i(192, 256)
	espejo_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	espejo_vp.msaa_3d = Viewport.MSAA_DISABLED
	espejo_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	add_child(espejo_vp)
	espejo_cam = Camera3D.new()
	espejo_cam.fov = 76.0
	espejo_cam.cull_mask = 1
	espejo_vp.add_child(espejo_cam)
	espejo_cam.current = true
	player.camara_espejo = espejo_cam

func _update_espejo() -> void:
	var bloqueado := primera_persona and is_instance_valid(brazo_izquierdo_vista) and not brazo_izquierdo_vista.visible
	var arriba := estado.tiene("espejo") and _espejo_solicitado and not bloqueado
	player.espejo_levantado = arriba
	hud.set_espejo(arriba and not primera_persona, espejo_vp.get_texture())
	if is_instance_valid(material_niebla_espejo):
		material_niebla_espejo.set_shader_parameter("nivel", clampf((_peligro_actual - 0.18) * 1.45, 0.0, 0.72) if arriba else 0.0)
	espejo_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if arriba and not bloqueado else SubViewport.UPDATE_DISABLED
	if arriba:
		# El espejo siempre mira hacia atrás respecto a Alex, independiente de si la cámara
		# de juego está en primera o tercera persona.
		var frente := player.global_transform.basis * Vector3(0.0, sin(look_pitch), -cos(look_pitch))
		var base_espejo := Basis.looking_at(-frente.normalized(), Vector3.UP)
		var pos: Vector3
		if primera_persona:
			pos = espejo_modelo_vista.global_position
		else:
			# En tercera persona coloca el punto de captura junto a la mano izquierda,
			# un poco delante del torso para que el propio modelo no tape el reflejo.
			pos = player.global_position + Vector3(0, CAM_PIVOT_HEIGHT, 0) - player.global_transform.basis.x * 0.28 + frente.normalized() * 0.42
		pos += base_espejo.z * 0.04
		espejo_cam.global_transform = Transform3D(base_espejo, pos)


func _agregar_mejoras_estamina() -> void:
	# Se apoyan en muebles que ya forman parte de las habitaciones; no hay mesas nuevas.
	# Las joyas elevan la salud máxima exclusiva del combate final.
	var muebles: Array[Node3D] = [
		$Mundo/OficinaSeguridad.get_node_or_null("Escritorio") as Node3D,
		restoration.get_node_or_null("MesaTrabajo") as Node3D,
		curator.get_node_or_null("EscritorioLateral") as Node3D,
	]
	var posiciones := [Vector3(-0.72, 0.78, 0.35), Vector3(0.30, 0.86, -0.78), Vector3(0.42, 0.75, 0.18)]
	var nombres := ["Ración de guardia", "Anillo de la Orden", "Collar protector"]
	for i in posiciones.size():
		var mueble := muebles[i]
		if not is_instance_valid(mueble):
			continue
		var raiz := Node3D.new()
		raiz.name = "MejoraAtributo_%d" % (i + 1)
		raiz.position = posiciones[i]
		mueble.add_child(raiz)
		if i == 0:
			_crear_racion_visual(raiz)
		else:
			_crear_joya_visual(raiz, i)
		var tipo_mejora := "mejora_estamina" if i == 0 else "mejora_salud"
		var atributo := "estamina" if i == 0 else "salud"
		registry.registrar(raiz, self, tipo_mejora, "Recoger " + String(nombres[i]).to_lower(), 3.0, Vector3(0, 0.24, 0), {"id": i + 1, "nombre": nombres[i], "atributo": atributo}, raiz)


func _crear_malla_mejora(padre: Node3D, malla: Mesh, posicion: Vector3, material: Material, escala: Vector3 = Vector3.ONE, giro: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	instancia.mesh = malla
	instancia.position = posicion
	instancia.scale = escala
	instancia.rotation_degrees = giro
	instancia.material_override = material
	padre.add_child(instancia)
	return instancia


func _crear_racion_visual(raiz: Node3D) -> void:
	var pan := StandardMaterial3D.new()
	pan.albedo_color = Color(0.58, 0.30, 0.10)
	pan.roughness = 0.95
	var miga := StandardMaterial3D.new()
	miga.albedo_color = Color(0.86, 0.61, 0.29)
	miga.roughness = 0.9
	var relleno := StandardMaterial3D.new()
	relleno.albedo_color = Color(0.26, 0.43, 0.15)
	var queso := StandardMaterial3D.new()
	queso.albedo_color = Color(0.92, 0.66, 0.15)
	var tabla_base := StandardMaterial3D.new()
	tabla_base.albedo_color = Color(0.18, 0.07, 0.035)
	tabla_base.roughness = 0.95
	var base := BoxMesh.new()
	base.size = Vector3(0.42, 0.045, 0.3)
	_crear_malla_mejora(raiz, base, Vector3(0, 0.045, 0), tabla_base)
	var pan_abajo := CapsuleMesh.new()
	pan_abajo.radius = 0.12
	pan_abajo.height = 0.34
	_crear_malla_mejora(raiz, pan_abajo, Vector3(0, 0.12, 0), pan, Vector3(1.2, 0.55, 0.8), Vector3(0, 0, 90))
	var capa := BoxMesh.new()
	capa.size = Vector3(0.3, 0.035, 0.19)
	_crear_malla_mejora(raiz, capa, Vector3(0, 0.19, 0), relleno)
	var capa_queso := BoxMesh.new()
	capa_queso.size = Vector3(0.28, 0.025, 0.18)
	_crear_malla_mejora(raiz, capa_queso, Vector3(0, 0.215, 0), queso)
	var tapa := CapsuleMesh.new()
	tapa.radius = 0.12
	tapa.height = 0.34
	_crear_malla_mejora(raiz, tapa, Vector3(0, 0.27, 0), miga, Vector3(1.16, 0.42, 0.78), Vector3(0, 0, 90))


func _crear_joya_visual(raiz: Node3D, tipo_joya: int) -> void:
	var terciopelo := StandardMaterial3D.new()
	terciopelo.albedo_color = Color(0.16, 0.045, 0.055)
	terciopelo.roughness = 0.92
	var oro := StandardMaterial3D.new()
	oro.albedo_color = Color(0.86, 0.56, 0.16)
	oro.metallic = 0.88
	oro.roughness = 0.24
	var rubi := StandardMaterial3D.new()
	rubi.albedo_color = Color(0.48, 0.035, 0.045)
	rubi.metallic = 0.25
	rubi.roughness = 0.22
	var cojin := CylinderMesh.new()
	cojin.top_radius = 0.24
	cojin.bottom_radius = 0.28
	cojin.height = 0.07
	_crear_malla_mejora(raiz, cojin, Vector3(0, 0.055, 0), terciopelo)
	var aro := TorusMesh.new()
	aro.outer_radius = 0.18 if tipo_joya == 1 else 0.22
	aro.inner_radius = 0.135 if tipo_joya == 1 else 0.18
	aro.rings = 12
	aro.ring_segments = 16
	_crear_malla_mejora(raiz, aro, Vector3(0, 0.14, 0), oro)
	if tipo_joya == 1:
		var gema := SphereMesh.new()
		gema.radius = 0.055
		gema.height = 0.09
		_crear_malla_mejora(raiz, gema, Vector3(0, 0.19, 0.16), rubi)
	else:
		var colgante := BoxMesh.new()
		colgante.size = Vector3(0.11, 0.12, 0.045)
		_crear_malla_mejora(raiz, colgante, Vector3(0, 0.105, 0.21), oro, Vector3.ONE, Vector3(0, 0, 45))
		var gema_collar := SphereMesh.new()
		gema_collar.radius = 0.045
		gema_collar.height = 0.07
		_crear_malla_mejora(raiz, gema_collar, Vector3(0, 0.17, 0.22), rubi)

# ---------------------------------------------------------------- estatuas: dificultad

## Despierta a las estatuas de un grupo ("wake_vestibulo", "wake_galeria"...). Las que ya fueron fijadas
## por un reflector no se despiertan nunca.
func _despertar(grupo: String, id_radio: String, texto: String) -> void:
	for nodo in get_tree().get_nodes_in_group(grupo):
		var e := nodo as EstatuaEnemiga
		if e.velocidad > 0.0 and not e.fijada:
			e.activa = true
	print("[ENEMIGOS] Despiertan: %s" % grupo)
	if id_radio != "":
		estado.radio_una_vez(id_radio, texto)

## Tension: borde rojo, latido, arrastre de piedra y estatica del walkie segun lo cerca que esta una estatua.
func _tension(delta: float) -> void:
	var peligro := 0.0
	var acelerar := 1.0 + 0.15 * minf(float(estado.fragmentos_total()), 3.0)   # +15% por fragmento
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var e := nodo as EstatuaEnemiga
		e.multiplicador = acelerar
		if not e.activa:
			continue
		var d := e.global_position.distance_to(player.global_position)
		if not e.observada and d < 10.0:
			peligro = maxf(peligro, 1.0 - d / 10.0)
	hud.set_peligro(peligro)
	_peligro_actual = peligro
	_t_latido -= delta
	_t_static -= delta
	if peligro > 0.12 and _t_latido <= 0.0:
		Sfx.tocar("latido", lerpf(-16.0, -2.0, peligro))
		_t_latido = lerpf(1.1, 0.45, peligro)
	if estado.tiene("walkie") and peligro > 0.2 and _t_static <= 0.0:
		Sfx.tocar("static", lerpf(-26.0, -10.0, peligro))
		_t_static = 1.6

## Pasos de las estatuas: arrastre de piedra, o golpes de metal si es una armadura (se oyen de lejos).
func _on_enemigo_paso(e: Node3D) -> void:
	var d := e.global_position.distance_to(player.global_position)
	var alcance := 22.0 if bool(e.get("ruidosa")) else 14.0
	if d > alcance:
		return
	var vol := lerpf(-4.0, -26.0, clampf(d / alcance, 0.0, 1.0))
	Sfx.tocar("clank" if bool(e.get("ruidosa")) else "arrastre", vol)

func _on_enemigo_congelada(_e: Node3D, motivo: String) -> void:
	if motivo == "linterna":
		estado.radio_una_vez("luz_congela", "ROBERTO (radio): «¡Eso! La luz los detiene. Y el espejo también, si no puedes mirarlos de frente. Mantenlos alumbrados.»")

## Un busto se acerca en el vestibulo: las luces se apagan "solas" y hay que volver a prenderlas.
func _on_enemigo_se_acerca(e: Node3D) -> void:
	var p := e.global_position
	if p.x > -9.0 and p.x < 9.0 and p.z > 16.25 and p.z < 30.25 and lobby.luces_encendidas:
		lobby.set_luces(false)
		_turnos_luz["vestibulo"] = int(_turnos_luz.get("vestibulo", 0)) + 1
		_establecer_proteccion_luz(lobby, false)
		($Interactivos/InterruptorVestibulo as ObjetoInteractivo).forzar(false)
		hud.show_message("¡Las luces del vestíbulo se apagaron! Busca el interruptor.")
		Sfx.tocar("beep_no")
		estado.radio_una_vez("luces_enemigo", "ROBERTO (radio): «¡Se apagaron las luces del vestíbulo! ¡Prende el interruptor, Alex, rápido! [estática]»")

func _on_enemigo_atrapo(e: Node3D) -> void:
	if game_over_activo:
		return
	game_over_activo = true
	Sfx.tocar("golpe")
	hud.set_peligro(1.0)
	hud.set_prompt("")
	registry.resaltar({})
	game_over_ui.mostrar("Un %s te alcanzó mientras no lo mirabas." % String(e.get("tipo")).to_lower())


func _game_over_por_danio(motivo: String) -> void:
	if game_over_activo:
		return
	game_over_activo = true
	hud.set_peligro(1.0)
	hud.set_prompt("")
	registry.resaltar({})
	game_over_ui.mostrar(motivo)


func _on_anubis_descarga() -> void:
	hud.show_message("Anubis levanta la lanza: ¡prepárate para esquivar!")


func _on_anubis_varilla() -> void:
	if game_over_activo or _invulnerabilidad_jefe > 0.0:
		return
	_invulnerabilidad_jefe = 0.8
	_temporizador_regen_facil = 5.0
	estado.golpes_jefe += 1
	var dano := 0.28
	match _dificultad_actual():
		"facil":
			dano = 0.14
		"normal":
			dano = 0.20
		"extrema":
			dano = 1.0
	salud = maxf(0.0, salud - salud_max * dano)
	hud.set_salud(salud, salud_max, true)
	Sfx.tocar("golpe")
	if salud <= 0.0:
		_game_over_por_danio("Anubis agotó tu salud. Esquiva las varillas y usa las vitrinas como cobertura.")
	else:
		hud.show_message("La varilla te hirió: salud %d%%. ¡Esquiva la siguiente descarga!" % roundi(salud / salud_max * 100.0))


func _convocar_enemigos_jefe() -> void:
	salud = salud_max
	_invulnerabilidad_jefe = 0.0
	hud.set_salud(salud, salud_max, true)
	var pisos: Array[Array] = [[], [], [], []]
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var enemigo := nodo as EstatuaEnemiga
		if enemigo == null or enemigo is AnubisBoss:
			continue
		var altura := enemigo.global_position.y
		var nivel := 0 if altura < 6.0 else 1 if altura < 15.0 else 2 if altura < 22.0 else 3
		pisos[nivel].append(enemigo)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var convocados: Array[EstatuaEnemiga] = []
	for piso in pisos:
		if not piso.is_empty():
			convocados.append(piso.pop_at(rng.randi_range(0, piso.size() - 1)) as EstatuaEnemiga)
	while convocados.size() < 7:
		var disponibles: Array[Array] = []
		for piso in pisos:
			if not piso.is_empty():
				disponibles.append(piso)
		if disponibles.is_empty():
			break
		var piso_elegido: Array = disponibles[rng.randi_range(0, disponibles.size() - 1)]
		convocados.append(piso_elegido.pop_at(rng.randi_range(0, piso_elegido.size() - 1)) as EstatuaEnemiga)
	var posiciones := [Vector3(-12.0, 0.0, -2.0), Vector3(12.0, 0.0, -2.0), Vector3(-12.0, 0.0, 5.5), Vector3(12.0, 0.0, 5.5), Vector3(-7.0, 0.0, 12.0), Vector3(7.0, 0.0, 12.0), Vector3(0.0, 0.0, 12.5)]
	for i in convocados.size():
		var enemigo := convocados[i]
		enemigo.global_position = posiciones[i]
		enemigo.region = Rect2(-15.0, -15.0, 30.0, 30.0)
		enemigo.fijada = false
		enemigo.protegida_por_luz = false
		enemigo.visible = true
		enemigo.velocidad = maxf(enemigo.velocidad, 1.25)
		enemigo.activa = true
		if enemigo.has_node("Bloqueo"):
			(enemigo.get_node("Bloqueo") as StaticBody3D).collision_layer = 1
	hud.show_message("Las criaturas de los otros pisos irrumpen en la sala. Vigila tu salud y la secuencia de las vitrinas.")


func _dificultad_actual() -> String:
	return String(Engine.get_meta("game_difficulty", "normal"))


func _restaurar_checkpoint_al_inicio() -> void:
	if not bool(Engine.get_meta("retry_checkpoint", false)):
		return
	if Engine.has_meta("retry_checkpoint"):
		Engine.remove_meta("retry_checkpoint")
	if not Engine.has_meta("checkpoint_data"):
		return
	var datos: Dictionary = Engine.get_meta("checkpoint_data", {})
	if datos.is_empty():
		return
	estado.items = (datos.get("items", {}) as Dictionary).duplicate(true)
	estado.flags = (datos.get("flags", {}) as Dictionary).duplicate(true)
	estado.minutos = float(datos.get("minutos", 0.0))
	estado.secuencia_vitrinas = String(datos.get("secuencia_vitrinas", ""))
	estado.estatuas_observadas = (datos.get("estatuas_observadas", {}) as Dictionary).duplicate(true)
	estado.notas_recogidas.clear()
	for nota_guardada in datos.get("notas_recogidas", []):
		estado.notas_recogidas.append((nota_guardada as Dictionary).duplicate(true))
	estado.intentos_vitrina_fallidos = int(datos.get("intentos_vitrina_fallidos", 0))
	estado.codigos_candado = (datos.get("codigos_candado", {}) as Dictionary).duplicate(true)
	estado.golpes_jefe = int(datos.get("golpes_jefe", 0))
	_checkpoint_posicion = datos.get("posicion", Vector3.ZERO)
	_checkpoint_rotacion = datos.get("rotacion", Vector3.ZERO)
	_checkpoint_salud = float(datos.get("salud", 100.0))
	_checkpoint_salud_max = float(datos.get("salud_max", 100.0))
	_checkpoint_stamina = float(datos.get("stamina", 100.0))
	_checkpoint_bateria = float(datos.get("bateria", 100.0))
	_checkpoint_enemigos = (datos.get("enemigos", {}) as Dictionary).duplicate(true)
	_checkpoint_restaurado = true


func _guardar_checkpoint(id_checkpoint: String) -> void:
	var dificultad := _dificultad_actual()
	if id_checkpoint == "piso2" and dificultad not in ["facil", "normal"]:
		return
	if dificultad == "extrema" or not is_instance_valid(player):
		return
	var estado_enemigos: Dictionary = {}
	for nodo_enemigo in get_tree().get_nodes_in_group("enemigos"):
		var enemigo := nodo_enemigo as EstatuaEnemiga
		if enemigo:
			estado_enemigos[String(enemigo.name)] = {
				"activa": enemigo.activa,
				"fijada": enemigo.fijada,
				"protegida": enemigo.protegida_por_luz
			}
	Engine.set_meta("checkpoint_data", {
		"id": id_checkpoint,
		"items": estado.items.duplicate(true),
		"flags": estado.flags.duplicate(true),
		"minutos": estado.minutos,
		"secuencia_vitrinas": estado.secuencia_vitrinas,
		"estatuas_observadas": estado.estatuas_observadas.duplicate(true),
		"notas_recogidas": estado.notas_recogidas.duplicate(true),
		"intentos_vitrina_fallidos": estado.intentos_vitrina_fallidos,
		"codigos_candado": estado.codigos_candado.duplicate(true),
		"golpes_jefe": estado.golpes_jefe,
		"posicion": player.global_position,
		"rotacion": player.global_rotation,
		"enemigos": estado_enemigos,
		"salud": salud,
		"salud_max": salud_max,
		"stamina": stamina,
		"bateria": battery
	})
	hud.show_message("Punto de control guardado: %s." % ("Galería Medieval" if id_checkpoint == "piso2" else "sótano"))


func _on_anubis_derrotado() -> void:
	if game_over_activo:
		return
	game_over_activo = true
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var enemigo := nodo as EstatuaEnemiga
		enemigo.activa = false
		enemigo.velocity = Vector3.ZERO
	get_tree().create_timer(1.35).timeout.connect(_mostrar_victoria)


func _mostrar_victoria() -> void:
	hud.set_prompt("")
	registry.resaltar({})
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_guardar_reporte_final()
	get_tree().change_scene_to_file("res://scenes/ending_cinematic.tscn")


func _guardar_reporte_final() -> void:
	var estatuas_vistas := estado.estatuas_observadas.size()
	var notas_leidas := estado.notas_recogidas.size()
	var piezas := estado.fragmentos_total()
	var porcentaje_piezas := 40.0 * float(piezas) / float(GameState.FRAGMENTOS_TOTALES)
	var porcentaje_estatuas := 30.0 * float(estatuas_vistas) / maxf(1.0, float(_estatuas_totales))
	var porcentaje_notas := 15.0 * float(notas_leidas) / maxf(1.0, float(_notas_totales))
	var porcentaje_pulcritud := 10.0 if estado.intentos_vitrina_fallidos == 0 else maxf(0.0, 10.0 - estado.intentos_vitrina_fallidos * 2.0)
	var porcentaje_salud := 5.0 * clampf(salud / maxf(salud_max, 1.0), 0.0, 1.0)
	var total := roundi(porcentaje_piezas + porcentaje_estatuas + porcentaje_notas + porcentaje_pulcritud + porcentaje_salud)
	var rango := "C"
	if total >= 95:
		rango = "S"
	elif total >= 90:
		rango = "A+"
	elif total >= 82:
		rango = "A"
	elif total >= 70:
		rango = "B"
	elif total >= 55:
		rango = "C"
	else:
		rango = "D"
	var vistas: Array[String] = []
	for nombre in estado.estatuas_observadas.keys():
		vistas.append("%s (%s)" % [String(estado.estatuas_observadas[nombre]), String(nombre)])
	var sin_ver: Array[String] = []
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var enemigo := nodo as EstatuaEnemiga
		if enemigo and not enemigo is AnubisBoss and not estado.estatuas_observadas.has(String(enemigo.name)):
			sin_ver.append("%s (%s)" % [enemigo.tipo, String(enemigo.name)])
	var notas_vistas: Array[String] = []
	var notas_pendientes: Array[String] = []
	for titulo_nota in _titulos_notas:
		if estado.notas_recogidas.any(func(nota: Dictionary) -> bool: return String(nota.get("titulo", "")) == titulo_nota):
			notas_vistas.append(titulo_nota)
		else:
			notas_pendientes.append(titulo_nota)
	Settings.last_game_report = {
		"porcentaje": total, "rango": rango, "estatuas_vistas": vistas,
		"estatuas_faltantes": sin_ver, "notas": notas_leidas, "notas_totales": _notas_totales,
		"notas_leidas_lista": notas_vistas, "notas_pendientes": notas_pendientes,
		"fragmentos": piezas, "intentos_vitrina": estado.intentos_vitrina_fallidos,
		"golpes_jefe": estado.golpes_jefe, "mejoras": int(estado.flag("mejora_atributo_1")) + int(estado.flag("mejora_atributo_2")) + int(estado.flag("mejora_atributo_3")),
		"salud": roundi(salud)
	}

## Walkie-talkie como senuelo: lo dejas sonando unos pasos al frente y las armaduras van hacia el pitido
## en vez de ir por ti (sirve para alejarlas de una puerta). Enfriamiento de 25 s.
func _lanzar_senuelo() -> void:
	if not estado.tiene("walkie"):
		return
	if _t_senuelo > 0.0:
		hud.show_message("El walkie aún se está recuperando (%d s)." % int(ceil(_t_senuelo)))
		return
	_t_senuelo = 25.0
	var pos := player.global_position + (-player.global_transform.basis.z) * 3.5
	var marcador := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.07, 0.17, 0.035)
	marcador.mesh = caja
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.1, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.2, 0.1)
	mat.emission_energy_multiplier = 2.0
	marcador.material_override = mat
	marcador.position = pos + Vector3(0, 0.09, 0)
	add_child(marcador)
	var n := 0
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var e := nodo as EstatuaEnemiga
		# Solo las armaduras del mismo cuarto (y piso) que el pitido lo oyen y pueden ir hacia el
		if e.tipo == "ARMADURA" and not e.fijada and e.region.has_point(Vector2(pos.x, pos.z)) and absf(e.global_position.y - player.global_position.y) < 3.5:
			e.atraer(pos, 8.0)
			n += 1
	hud.show_message("Señuelo: dejaste el walkie sonando. %d armadura(s) van hacia el pitido." % n)
	for k in 10:
		get_tree().create_timer(k * 0.8).timeout.connect(func(): Sfx.tocar("pitido", -6.0))
	get_tree().create_timer(8.0).timeout.connect(marcador.queue_free)

func _interact() -> void:
	_update_camera(0.0)
	_actualizar_objetivo()
	if not target.is_empty() and String(target.get("tipo", "")) == "examinar":
		_registrar_estatua_observada(target)
	if not target.is_empty() and String(target.get("tipo", "")) == "nota":
		var datos_nota: Dictionary = target.get("nota", {})
		estado.guardar_nota(datos_nota)
		# Solo los papeles sueltos marcados como consumibles se guardan y desaparecen; las placas,
		# vitrinas, libros, credenciales y terminales permanecen en sus estructuras.
		if bool(target.get("consumible", false)):
			var nodo_nota := target.get("nodo") as Node3D
			registry.quitar(target)
			if is_instance_valid(nodo_nota):
				nodo_nota.queue_free()
	registry.interactuar(target)


func _registrar_estatua_observada(interactuable: Dictionary) -> void:
	var nombre_exacto := String(interactuable.get("enemy_name", ""))
	if nombre_exacto != "":
		estado.registrar_estatua(nombre_exacto, String(interactuable.get("enemy_type", "ESTATUA")))
		return
	var nodo_objetivo := interactuable.get("nodo") as Node3D
	if nodo_objetivo == null:
		return
	var mejor: EstatuaEnemiga
	var distancia := 3.5
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var enemigo := nodo as EstatuaEnemiga
		if enemigo == null:
			continue
		var d := enemigo.global_position.distance_to(nodo_objetivo.global_position)
		if d < distancia:
			distancia = d
			mejor = enemigo
	if mejor:
		estado.registrar_estatua(String(mejor.name), String(mejor.tipo))


func interactuar(it: Dictionary) -> void:
	var tipo := String(it.get("tipo", ""))
	if tipo not in ["mejora_estamina", "mejora_salud"]:
		return
	var id := str(it.get("id", 0))
	var flag_id := "mejora_atributo_" + id
	if estado.flag(flag_id):
		return
	estado.poner_flag(flag_id)
	registry.quitar(it)
	var raiz := it.get("resaltar") as Node
	if is_instance_valid(raiz):
		raiz.queue_free()
	var atributo := String(it.get("atributo", "estamina"))
	var nombre := String(it.get("nombre", "Mejora"))
	if atributo == "salud":
		var salud_previa := salud_max
		salud_max *= 1.2
		if estado.flag("boss_anubis_activo"):
			salud = minf(salud_max, salud + salud_max - salud_previa)
			hud.set_salud(salud, salud_max, true)
		estado.mensaje.emit("%s: aumentó 20 por ciento la salud máxima del jefe final." % nombre)
	else:
		var estamina_previa := stamina_max
		stamina_max *= 1.2
		stamina = minf(stamina_max, stamina + estamina_previa * 0.2)
		hud.set_energia(stamina, stamina_max)
		estado.mensaje.emit("%s: aumentó 20 por ciento tu estamina máxima." % nombre)
	Sfx.tocar("pickup")

func _toggle_flashlight() -> void:
	if not estado.tiene("linterna"):
		return
	if battery <= 0.0:
		hud.show_message("Sin batería")
		return
	flashlight_on = not flashlight_on
	flashlight.visible = flashlight_on
	_sync_linterna_vista()

func _alternar_espejo() -> void:
	if not estado.tiene("espejo"):
		hud.show_message("Aún no tienes el espejo de inspección.")
		return
	_espejo_solicitado = not _espejo_solicitado
	hud.show_message("Espejo levantado. Revisa detrás de ti." if _espejo_solicitado else "Espejo guardado.")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("game_pause"):
		_toggle_pause()
		get_viewport().set_input_as_handled()
	elif mouse_captured and event.is_action_pressed("game_interact"):
		_interact()
		get_viewport().set_input_as_handled()
	elif mouse_captured and event.is_action_pressed("game_flashlight"):
		_toggle_flashlight()
		get_viewport().set_input_as_handled()
	elif mouse_captured and event.is_action_pressed("game_decoy"):
		_lanzar_senuelo()
		get_viewport().set_input_as_handled()
	elif mouse_captured and event.is_action_pressed("game_view"):
		_alternar_vista()
		get_viewport().set_input_as_handled()
	elif mouse_captured and event.is_action_pressed("game_notes"):
		note_viewer.abrir_archivo(estado.notas_recogidas)
		get_viewport().set_input_as_handled()
	elif mouse_captured and event.is_action_pressed("game_mirror"):
		_alternar_espejo()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and mouse_captured:
		var sens := Settings.sensitivity
		_sway_mouse.x = clampf(_sway_mouse.x + event.relative.x * sens * 0.00022, -0.065, 0.065)
		_sway_mouse.y = clampf(_sway_mouse.y + event.relative.y * sens * 0.00018, -0.045, 0.045)
		player.rotate_y(deg_to_rad(-event.relative.x * sens))
		look_pitch = clampf(look_pitch - deg_to_rad(event.relative.y * sens), deg_to_rad(PITCH_MIN), deg_to_rad(PITCH_MAX))

func _build_ui() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.name = "PauseUI"
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.layer = 10
	add_child(pause_layer)
	pause_backdrop = ColorRect.new()
	pause_backdrop.name = "PauseBackdrop"
	pause_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_backdrop.color = Color(0.008, 0.012, 0.018, 0.78)
	pause_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_backdrop.visible = false
	pause_layer.add_child(pause_backdrop)

	pause_panel = _make_panel("PAUSA", [
		["CONTINUAR", Callable(self, "_resume")],
		["USAR PRIMERA PERSONA", Callable(self, "_alternar_vista")],
		["OPCIONES", Callable(self, "_show_options")],
		["CONTROLES", Callable(self, "_show_controls")],
		["MENU PRINCIPAL", Callable(self, "_back_to_menu")]
	])
	pause_panel.visible = false
	pause_layer.add_child(pause_panel)

	options_panel = _make_options_panel()
	options_panel.visible = false
	pause_layer.add_child(options_panel)

	controls_panel = _make_controls_panel()
	controls_panel.visible = false
	pause_layer.add_child(controls_panel)

func _make_panel(title: String, buttons: Array) -> Panel:
	var panel := Panel.new()
	var es_pausa := title == "PAUSA"
	var panel_size := _tamano_panel(title)
	panel.set_meta("tamano_panel", panel_size)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -panel_size.x / 2.0
	panel.offset_right = panel_size.x / 2.0
	panel.offset_top = -panel_size.y / 2.0
	panel.offset_bottom = panel_size.y / 2.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.026, 0.033, 0.98)
	style.border_color = Color(0.55, 0.39, 0.16, 0.85)
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.set_corner_radius_all(10)
	style.set_content_margin_all(0)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var title_label := Label.new()
	title_label.text = title
	title_label.position = Vector2(34, 24)
	title_label.size = Vector2(panel_size.x - 68, 44)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 32 if es_pausa else 28)
	title_label.add_theme_color_override("font_color", Color(0.91, 0.77, 0.48))
	panel.add_child(title_label)

	var y := 90.0
	if es_pausa:
		var subtitulo := Label.new()
		subtitulo.text = "TURNO DE NOCHE  ·  EL MUSEO"
		subtitulo.position = Vector2(30, 65)
		subtitulo.size = Vector2(panel_size.x - 60, 20)
		subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subtitulo.add_theme_font_size_override("font_size", 12)
		subtitulo.add_theme_color_override("font_color", Color(0.57, 0.62, 0.62))
		panel.add_child(subtitulo)
		var divisor := ColorRect.new()
		divisor.color = Color(0.55, 0.39, 0.16, 0.68)
		divisor.position = Vector2(panel_size.x / 2.0 - 38.0, 96)
		divisor.size = Vector2(76, 1)
		panel.add_child(divisor)
		y = 116.0

	var alto_boton := 50.0 if es_pausa else 52.0
	var paso_boton := 64.0 if es_pausa else 66.0
	for entry in buttons:
		var button := Button.new()
		button.text = entry[0]
		button.position = Vector2(36, y)
		button.size = Vector2(panel_size.x - 72, alto_boton)
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_color_override("font_color", Color(0.87, 0.87, 0.83))
		button.add_theme_color_override("font_hover_color", Color(0.98, 0.89, 0.68))
		button.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.82))
		button.add_theme_stylebox_override("normal", _pause_button_style(false, false))
		button.add_theme_stylebox_override("hover", _pause_button_style(false, true))
		button.add_theme_stylebox_override("pressed", _pause_button_style(true, false))
		button.add_theme_stylebox_override("focus", _pause_button_style(false, true))
		if es_pausa and entry[0] == "CONTINUAR":
			pause_continue_button = button
			button.add_theme_color_override("font_color", Color(0.08, 0.07, 0.04))
			button.add_theme_color_override("font_hover_color", Color(0.08, 0.07, 0.04))
			button.add_theme_stylebox_override("normal", _pause_button_style(true, false))
			button.add_theme_stylebox_override("hover", _pause_button_style(true, true))
			button.add_theme_stylebox_override("pressed", _pause_button_style(true, true))
		elif es_pausa and entry[0] == "USAR PRIMERA PERSONA":
			pause_view_button = button
		button.pressed.connect(entry[1])
		panel.add_child(button)
		y += paso_boton

	if es_pausa:
		var pie := Label.new()
		pie.text = _texto_ayuda_pausa()
		pie.position = Vector2(30, panel_size.y - 36)
		pie.size = Vector2(panel_size.x - 60, 20)
		pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pie.add_theme_font_size_override("font_size", 12)
		pie.add_theme_color_override("font_color", Color(0.48, 0.54, 0.55))
		panel.add_child(pie)
		pause_footer = pie
	return panel

func _tamano_panel(titulo: String) -> Vector2:
	var base := Vector2(480, 500)
	if titulo == "OPCIONES":
		base = Vector2(620, 600)
	elif titulo == "CONTROLES":
		base = Vector2(420, 540)
	var tamano_visible := get_viewport().get_visible_rect().size
	var limite := Vector2(maxf(1.0, tamano_visible.x - 40.0), maxf(1.0, tamano_visible.y - 40.0))
	return Vector2(minf(base.x, limite.x), minf(base.y, limite.y))

func _pause_button_style(primario: bool, iluminado: bool) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	if primario:
		estilo.bg_color = Color(0.83, 0.65, 0.30) if not iluminado else Color(0.96, 0.78, 0.40)
		estilo.border_color = Color(1.0, 0.86, 0.55, 0.9)
	else:
		estilo.bg_color = Color(0.055, 0.074, 0.08, 0.94) if not iluminado else Color(0.10, 0.13, 0.13, 0.98)
		estilo.border_color = Color(0.34, 0.30, 0.22, 0.8) if not iluminado else Color(0.76, 0.59, 0.30, 0.95)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 16
	estilo.content_margin_right = 16
	return estilo

func _make_options_panel() -> Panel:
	# Mismo panel de opciones que el menu principal (se guarda y se aplica al instante)
	var panel := _make_panel("OPCIONES", [])
	var panel_size: Vector2 = panel.get_meta("tamano_panel")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(30, 82)
	scroll.size = Vector2(panel_size.x - 60, panel_size.y - 160)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(scroll)
	var options := OptionsPanel.new()
	options.mostrar_opciones_hud = true
	options.custom_minimum_size = Vector2(panel_size.x - 78, 0)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(options)
	var back := Button.new()
	back.text = "VOLVER"
	back.position = Vector2(30, panel_size.y - 64)
	back.size = Vector2(panel_size.x - 60, 44)
	back.pressed.connect(_hide_subpanels)
	panel.add_child(back)
	return panel

func _make_controls_panel() -> Panel:
	var panel := _make_panel("CONTROLES", [])
	var panel_size: Vector2 = panel.get_meta("tamano_panel")
	var info := Label.new()
	info.name = "InfoControles"
	info.text = _texto_controles()
	info.position = Vector2(30, 95)
	info.add_theme_font_size_override("font_size", 16)
	panel.add_child(info)
	var back := Button.new()
	back.text = "VOLVER"
	back.position = Vector2(30, panel_size.y - 68)
	back.size = Vector2(panel_size.x - 60, 44)
	back.pressed.connect(_hide_subpanels)
	panel.add_child(back)
	return panel


func _on_input_device_changed(using_gamepad: bool) -> void:
	if (pause_panel.visible or options_panel.visible or controls_panel.visible or game_over_activo):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if using_gamepad else Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(pause_footer):
		pause_footer.text = _texto_ayuda_pausa()
	if controls_panel.visible:
		var info := controls_panel.get_node_or_null("InfoControles") as Label
		if info:
			info.text = _texto_controles()


func _texto_ayuda_pausa() -> String:
	if ControllerInput.using_gamepad:
		return "%s PAUSAR  ·  %s VOLVER" % [ControllerInput.active_button_label(JOY_BUTTON_START), ControllerInput.active_button_label(JOY_BUTTON_B)]
	return "ESC  PAUSAR / VOLVER"


func _texto_controles() -> String:
	var teclado := func(accion: StringName) -> String:
		return ControllerInput.key_label(accion)
	var mando := func(accion: StringName) -> String:
		return ControllerInput.active_button_label(ControllerInput.get_button_binding(accion))
	return "TECLADO Y MOUSE\n%s %s %s %s mover · Mouse mirar · %s correr · %s usar\n%s linterna · %s señuelo · %s espejo · %s perspectiva · %s pausa\n\nMANDO\nStick izquierdo mover · Stick derecho mirar / desplazar opciones y notas\n%s correr · %s usar · %s linterna · %s señuelo · %s espejo\n%s perspectiva · %s pausa / volver\n\nReasigna teclas y botones por separado en Opciones.\nLas estatuas solo se mueven cuando NO las miras." % [teclado.call(&"move_forward"), teclado.call(&"move_left"), teclado.call(&"move_back"), teclado.call(&"move_right"), teclado.call(&"game_sprint"), teclado.call(&"game_interact"), teclado.call(&"game_flashlight"), teclado.call(&"game_decoy"), teclado.call(&"game_mirror"), teclado.call(&"game_view"), teclado.call(&"game_pause"), mando.call(&"game_sprint"), mando.call(&"game_interact"), mando.call(&"game_flashlight"), mando.call(&"game_decoy"), mando.call(&"game_mirror"), mando.call(&"game_view"), ControllerInput.active_button_label(JOY_BUTTON_START)]

func _toggle_pause() -> void:
	if note_viewer.abierto:
		note_viewer.cerrar()
		return
	if code_lock.abierto:
		code_lock.cerrar()
		return
	if game_over_activo:
		game_over_ui._al_menu()
		return
	if options_panel.visible or controls_panel.visible:
		_hide_subpanels()
		return
	if pause_panel.visible:
		_resume()
	else:
		pause_panel.visible = true
		pause_backdrop.visible = true
		mouse_captured = false
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if ControllerInput.using_gamepad else Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true
		pause_continue_button.call_deferred("grab_focus")

func _retroceder_menu_mando() -> void:
	if note_viewer.abierto:
		note_viewer.cerrar()
	elif code_lock.abierto:
		code_lock.cerrar()
	elif game_over_activo:
		game_over_ui._al_menu()
	elif options_panel.visible or controls_panel.visible:
		_hide_subpanels()
	elif pause_panel.visible:
		_resume()

func _resume() -> void:
	_hide_subpanels()
	pause_panel.visible = false
	pause_backdrop.visible = false
	mouse_captured = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = false

func _show_options() -> void:
	pause_panel.visible = false
	options_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if ControllerInput.using_gamepad else Input.MOUSE_MODE_VISIBLE
	_enfocar_primer_control(options_panel)

func _show_controls() -> void:
	pause_panel.visible = false
	controls_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if ControllerInput.using_gamepad else Input.MOUSE_MODE_VISIBLE
	_enfocar_primer_control(controls_panel)

func _hide_subpanels() -> void:
	options_panel.visible = false
	controls_panel.visible = false
	pause_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if ControllerInput.using_gamepad else Input.MOUSE_MODE_VISIBLE
	pause_continue_button.grab_focus()


func _enfocar_primer_control(root: Control) -> void:
	for nodo in root.find_children("*", "Control", true, false):
		var control := nodo as Control
		if control.focus_mode != Control.FOCUS_NONE and control.is_visible_in_tree():
			control.call_deferred("grab_focus")
			return

func _back_to_menu() -> void:
	Sfx.zumbido(false)
	pause_backdrop.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if ControllerInput.using_gamepad else Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
