extends Node

## Estado compartido de la partida: inventario, banderas, reloj del juego y mensajes.
## Lo crea museum.gd y se lo pasan a todos los escenarios. Tambien es el "bus" por
## donde los escenarios le piden cosas a la interfaz (notas, candado, radio, sonidos).

signal mensaje(texto: String)
signal radio(texto: String)
@warning_ignore("unused_signal") # Se emite desde room_base.gd y office_builder.gd.
signal nota(datos: Dictionary)           # {titulo, texto, estilo, firma}
@warning_ignore("unused_signal") # Se emite desde room_base.gd y se conecta en museum.gd.
signal pedir_codigo(datos: Dictionary)   # {titulo, correcto, longitud, pista, al_resolver}
signal inventario_cambio(item: String)
signal checkpoint_solicitado(id_checkpoint: String)
signal sonido(nombre: String)
@warning_ignore("unused_signal") # Se emite desde room_base.gd y museum_builder.gd.
signal recargar_bateria(porcentaje: float)
@warning_ignore("unused_signal") # Lo emiten distintos cuartos; museum.gd escucha este bus.
signal despertar(grupo: String)          # despierta a las estatuas de un grupo ("wake_galeria"...)

const MINUTOS_JUEGO_POR_SEGUNDO := 0.25   # 1 min del juego = 4 s reales (00:00 -> 06:00 en 24 min)
const FRAGMENTOS_TOTALES := 4

var items: Dictionary = {}
var flags: Dictionary = {}
var minutos := 0.0
var secuencia_vitrinas := ""
var estatuas_observadas: Dictionary = {}
var notas_recogidas: Array[Dictionary] = []
var intentos_vitrina_fallidos := 0
var codigos_candado: Dictionary = {}
var golpes_jefe := 0


func codigo_aleatorio(id: String, digitos: int = 4) -> String:
	var minimo := int(pow(10.0, maxf(0.0, float(digitos - 1))))
	var maximo := int(pow(10.0, float(digitos))) - 1
	if not codigos_candado.has(id):
		codigos_candado[id] = str(randi_range(minimo, maximo))
	return String(codigos_candado[id])


func codigo_actual(id: String) -> String:
	return String(codigos_candado.get(id, ""))


func tiene(item: String) -> bool:
	return int(items.get(item, 0)) > 0


func cantidad(item: String) -> int:
	return int(items.get(item, 0))


func dar(item: String, n: int = 1) -> void:
	items[item] = cantidad(item) + n
	inventario_cambio.emit(item)


func quitar(item: String, n: int = 1) -> void:
	items[item] = maxi(0, cantidad(item) - n)
	inventario_cambio.emit(item)


func flag(nombre: String) -> bool:
	return bool(flags.get(nombre, false))


func poner_flag(nombre: String, valor: bool = true) -> void:
	flags[nombre] = valor


func guardar_secuencia_vitrinas(secuencia: String) -> void:
	secuencia_vitrinas = secuencia
	poner_flag("secuencia_vitrinas_lista")


func registrar_estatua(nombre: String, tipo: String) -> void:
	estatuas_observadas[nombre] = tipo


func guardar_nota(datos: Dictionary) -> bool:
	var titulo := String(datos.get("titulo", "Documento"))
	for nota_guardada in notas_recogidas:
		if String(nota_guardada.get("titulo", "")) == titulo:
			return false
	notas_recogidas.append(datos.duplicate(true))
	return true


## Recoger un objeto del mundo: lo mete al inventario y avisa.
func recoger(item: String, n: int, texto: String) -> void:
	dar(item, n)
	sonido.emit("pickup")
	if texto != "":
		mensaje.emit(texto)


## Dice una vez (y solo una) una frase por radio.
func radio_una_vez(id: String, texto: String) -> void:
	if flag("radio_" + id):
		return
	poner_flag("radio_" + id)
	radio.emit(texto)


func avanzar_reloj(delta: float) -> void:
	minutos = minf(minutos + delta * MINUTOS_JUEGO_POR_SEGUNDO, 360.0)


func hora_texto() -> String:
	var m := int(minutos)
	return "%02d:%02d" % [floori(float(m) / 60.0), m % 60]


func hora_con_segundos() -> String:
	var total := int(minutos * 60.0)
	return "%02d:%02d:%02d" % [floori(float(total) / 3600.0), floori(float(total) / 60.0) % 60, total % 60]


func faltan_texto() -> String:
	var resto := int(360.0 - minutos)
	return "%02d:%02d" % [floori(float(resto) / 60.0), resto % 60]


func fragmentos_total() -> int:
	return cantidad("fragmento") + cantidad("fragmento_colocado")


## Texto del objetivo actual (HUD), segun lo que lleva el jugador y el nivel en que va.
func objetivo_actual() -> String:
	var l := "[x]" if tiene("linterna") else "[ ]"
	var e := "[x]" if tiene("espejo") else "[ ]"
	var w := "[x]" if tiene("walkie") else "[ ]"
	var fila := "%s Linterna  %s Espejo  %s Walkie   |   Fragmentos: %d/%d" % [l, e, w, fragmentos_total(), FRAGMENTOS_TOTALES]
	var obj := ""
	if not (tiene("linterna") and tiene("espejo") and tiene("walkie")):
		obj = "Equípate en la oficina: linterna, espejo y walkie-talkie."
	elif not flag("oficina_elena_abierta"):
		obj = "Sal al vestíbulo. Abre la oficina de la Dra. Torres (candado)."
	elif not tiene("tarjeta_dorada") and not flag("restauracion_abierta"):
		obj = "Busca la tarjeta de acceso en la oficina de la Dra. Torres."
	elif not flag("restauracion_abierta"):
		obj = "Abre la Sala de Restauración con la tarjeta dorada."
	elif flag("boss_anubis_activo"):
		if cantidad("fragmento") < FRAGMENTOS_TOTALES:
			var secuencia := secuencia_vitrinas if secuencia_vitrinas != "" else "Consulta el pedestal"
			obj = "Jefe final · Secuencia del pedestal: %s · Fragmentos %d/4. Ábrelas en orden y esquiva a Anubis." % [secuencia, cantidad("fragmento")]
		else:
			obj = "Vuelve al pedestal con los cuatro fragmentos y cierra el sello."
	elif flag("boss_anubis_derrotado"):
		obj = "El sello está cerrado. Sobreviviste al turno de noche."
	elif not flag("escalera_abierta"):
		# Nivel 1: primer fragmento y tarjeta azul
		if fragmentos_total() < 1:
			obj = "Encuentra el primer fragmento del amuleto."
		elif cantidad("fragmento") > 0:
			obj = "Coloca el fragmento en el Pedestal de Sellado (Sala Egipcia)."
		elif not tiene("tarjeta_azul"):
			obj = "Toma la tarjeta de acceso Nivel 1 del pedestal."
		else:
			obj = "Abre la escalera de servicio (junto a la entrada) con la tarjeta azul."
	elif not flag("piso2_visitado"):
		obj = "Sube por la escalera de servicio al Nivel 2 (Galería Medieval)."
	elif cantidad("fragmento_colocado") < 2:
		# Nivel 2 aporta un unico fragmento; la Armeria guarda el acceso al piso 3.
		if not flag("frag2"):
			obj = "Nivel 2: encuentra el fragmento 2 en la tumba de Sir Edric."
		elif cantidad("fragmento") > 0:
			obj = "Regresa al Pedestal de Sellado y coloca el fragmento 2."
		elif not flag("armeria_abierta"):
			obj = "Abre la reja de la Armería. Busca el año de fundación de la Orden."
		elif not tiene("tarjeta_roja"):
			obj = "Busca en la cámara norte de la Armería la tarjeta del piso 3."
		else:
			obj = "Vuelve al Pedestal de Sellado y coloca el fragmento 2."
	elif not tiene("tarjeta_roja"):
		obj = "Busca la tarjeta de acceso al piso 3 en la cámara norte de la Armería."
	elif not flag("piso3_abierto"):
		obj = "Usa la tarjeta roja para abrir la escalera al piso 3."
	elif cantidad("fragmento_colocado") < 3:
		if not flag("frag3"):
			obj = "Piso 3: encuentra el tercer fragmento en la Bóveda de Contención."
		elif cantidad("fragmento") > 0:
			obj = "Regresa a la Sala Egipcia y coloca el tercer fragmento."
		else:
			obj = "Regresa al Pedestal de Sellado para continuar al piso 4."
	elif not flag("frag4"):
		if not flag("piso4_visitado"):
			obj = "Baja por la escalera de Paleontología hasta la cripta del piso 4."
		else:
			obj = "Piso 4: encuentra el cuarto fragmento y evita a las momias."
	elif cantidad("fragmento") > 0:
		obj = "Regresa a la Sala Egipcia y coloca el cuarto fragmento en el pedestal."
	elif cantidad("fragmento_colocado") >= FRAGMENTOS_TOTALES:
		obj = "El sello está completo. Algo despierta en la Sala Egipcia..."
	else:
		obj = "Regresa a la Sala Egipcia y reúne las cuatro piezas en el pedestal."
	return "OBJETIVO: %s\n%s" % [obj, fila]
