extends "res://scripts/environment/room_base.gd"

const EstatuaEnemiga = preload("res://scripts/enemies/estatua_enemiga.gd")
const Modelos = preload("res://scripts/environment/estatua_modelos.gd")

## ESCALERA DE EMERGENCIA Y SOTANO TECNICO (el nodo va en el origen: coordenadas del mundo).
##
## Pozo cerrado de hormigon pegado a la fachada sur, entre el vestibulo y el patio.
## Seis tramos de 4.5 m (26 peldaños de 17 cm, ~34°) en "U", separados por un muro central (alma):
##   descanso norte 18.0  -> Piso 3, puerta cortafuegos hacia Paleontologia
##   descanso sur   13.5
##   descanso norte  9.0  -> Piso 2, acceso tapiado (no se puede salir)
##   descanso sur    4.5
##   descanso norte  0.0  -> Planta baja, salida de emergencia al vestibulo (atajo)
##   descanso sur   -4.5
##   descanso norte -9.0  -> Sotano: cuarto de maquinas y pasillo hacia la cripta
## Las dos puertas tienen cerrojo electromagnetico ligado a la Boveda de Contencion:
## se liberan cuando Alex toma el tercer fragmento (flag "frag3").
## Cada tramo tiene una rampa de colision continua bajo los peldaños (como la escalera de servicio).

const X_OESTE := 3.0          # cara interior del muro oeste
const X_ESTE := 7.4           # cara interior del muro este
const X_ALMA_A := 5.1         # muro central entre carriles
const X_ALMA_B := 5.3
const Z_NORTE := 31.0         # cara interior del muro norte (lado del museo)
const Z_SUR := 41.4
const Z_TRAMO_N := 32.8       # borde del descanso norte
const PELDANOS := 26
const SUBIDA := 4.5
const HUELLA := 0.26
const Z_TRAMO_S := Z_TRAMO_N + PELDANOS * HUELLA   # 39.56
const Z_BORDE_N := Z_TRAMO_N + HUELLA * 0.5         # fin de los descansos norte / inicio del alma
const Z_BORDE_S := Z_TRAMO_S - HUELLA * 0.5
const Y_TECHO := 22.0
const Y_FONDO := -9.0
const T := 0.4
const PUERTA_A := 4.4         # hueco de las puertas del muro norte (x)
const PUERTA_B := 6.0
const PUERTA_H := 2.4
const Z_PUERTA := 30.62       # plano de la hoja (dentro del muro doble museo/pozo)

# Sotano tecnico (cuarto de maquinas) y pasillo a la cripta
const CM_X0 := -2.0
const CM_X1 := 8.6
const CM_Z0 := 24.2
const CM_Z1 := 30.6
const CM_TECHO := -5.6
const PAS_X := 1.4            # medio ancho del pasillo (centrado en x = 0, eje de la cripta)
const PAS_Z0 := 17.75         # muro de la cripta (cara exterior)
const PAS_TECHO := -6.0

var _puerta_p3: Dictionary = {}
var _puerta_pb: Dictionary = {}
var _liberadas := false
var _carril_w := (X_OESTE + X_ALMA_A) / 2.0
var _carril_e := (X_ALMA_B + X_ESTE) / 2.0
var _ancho_carril := X_ALMA_A - X_OESTE


func build() -> void:
	var muro := u.stone(Color(0.46, 0.47, 0.50), 0.3)
	var peldano := u.stone(Color(0.34, 0.34, 0.36), 0.45)
	var losa := u.stone(Color(0.27, 0.27, 0.29), 0.35)
	_pozo(muro, losa)
	_construir_tramos(peldano, losa)
	_descansos(losa)
	_puertas()
	_acceso_tapiado_p2()
	_senaletica()
	_luces_pozo()
	_cuarto_maquinas()
	_pasillo_cripta()
	_crear_anput_sotano()


func _crear_anput_sotano() -> void:
	var enemigo := EstatuaEnemiga.new()
	enemigo.name = "AnputPasilloTecnico"
	enemigo.tipo = "ANPUT"
	enemigo.velocidad = 1.35
	enemigo.distancia_aviso = 7.0
	# Incluye el cuarto técnico y la zona accesible junto al pie de la escalera.
	enemigo.region = Rect2(-1.6, 23.8, 10.0, 6.6)
	enemigo.position = Vector3(6.6, -8.9, 27.6)
	enemigo.add_to_group("wake_sotano")
	enemigo.set_meta("enemy_type", "ANPUT")
	enemigo.set_meta("activar_por_cercania", true)
	enemigo.set_meta("distancia_activacion", 11.0)
	add_child(enemigo)
	Modelos.anput(enemigo, 0.78)


func _procesar(_delta: float) -> void:
	if not _liberadas and estado != null and estado.flag("frag3"):
		_liberar_cerrojos()


# ---------------------------------------------------------------- utilidades locales

## Caja cuyo borde superior central va de p0 a p1 (para rampas, losas inclinadas y pasamanos).
## visible = false crea solo la colision.
func _caja_inclinada(p0: Vector3, p1: Vector3, ancho: float, grosor: float, m: Material, solid: bool, visible_mesh: bool = true, nombre: String = "") -> void:
	var d := p1 - p0
	var largo := d.length()
	var eje_z := d / largo
	var eje_x := Vector3(1, 0, 0)
	var eje_y := eje_z.cross(eje_x)
	if eje_y.y < 0.0:
		eje_x = -eje_x
		eje_y = -eje_y
	var base := Basis(eje_x, eje_y, eje_z)
	var centro := (p0 + p1) * 0.5 - eje_y * (grosor * 0.5)
	var raiz: Node3D
	if visible_mesh:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(ancho, grosor, largo)
		mi.mesh = bm
		mi.material_override = m
		raiz = mi
	else:
		raiz = Node3D.new()
	if nombre != "":
		raiz.name = nombre
	raiz.transform = Transform3D(base, centro)
	add_child(raiz)
	if solid:
		var cuerpo := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = Vector3(ancho, grosor, largo)
		cs.shape = forma
		cuerpo.add_child(cs)
		raiz.add_child(cuerpo)


## Colision invisible (para que las criaturas y el jugador respeten volumenes bajos o decorativos).
func _bloque(pos: Vector3, tam: Vector3) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.position = pos
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tam
	cs.shape = forma
	cuerpo.add_child(cs)
	add_child(cuerpo)


func _caja_min_max(a: Vector3, b: Vector3, m: Material, solid: bool = true, nombre: String = "") -> MeshInstance3D:
	return u.box(self, (a + b) * 0.5, (b - a).abs(), m, solid, Vector3.ZERO, nombre)


# ---------------------------------------------------------------- pozo (muros, techo, alma)

func _pozo(muro: Material, losa: Material) -> void:
	var x0 := X_OESTE - T
	var x1 := X_ESTE + T
	var zn := Z_NORTE - T
	var zs := Z_SUR + T
	var y0 := Y_FONDO - 0.5
	var y1 := Y_TECHO + 0.3
	_caja_min_max(Vector3(x0, y0, zn), Vector3(x1, Y_FONDO, zs), losa, true, "SueloPozo")
	_caja_min_max(Vector3(x0, Y_TECHO, zn), Vector3(x1, y1, zs), u.stone(Color(0.2, 0.2, 0.22), 0.3), true, "TechoPozo")
	_caja_min_max(Vector3(x0, y0, Z_NORTE), Vector3(X_OESTE, y1, zs), muro, true, "MuroOestePozo")
	_caja_min_max(Vector3(X_ESTE, y0, Z_NORTE), Vector3(x1, y1, zs), muro, true, "MuroEstePozo")
	_caja_min_max(Vector3(x0, y0, Z_SUR), Vector3(x1, y1, zs), muro, true, "MuroSurPozo")
	# Muro norte: macizo a los lados y, en el centro, solo entre los huecos de las tres puertas.
	_caja_min_max(Vector3(x0, y0, zn), Vector3(PUERTA_A, y1, Z_NORTE), muro, true, "MuroNortePozoO")
	_caja_min_max(Vector3(PUERTA_B, y0, zn), Vector3(x1, y1, Z_NORTE), muro, true, "MuroNortePozoE")
	var cortes := [y0, Y_FONDO, Y_FONDO + PUERTA_H, 0.0, PUERTA_H, 18.0, 18.0 + PUERTA_H, y1]
	for i in range(0, cortes.size(), 2):
		var a: float = cortes[i]
		var b: float = cortes[i + 1]
		if b - a > 0.001:
			_caja_min_max(Vector3(PUERTA_A, a, zn), Vector3(PUERTA_B, b, Z_NORTE), muro, true, "DintelPozo")
	# Alma central: separa los dos carriles en toda la altura; nadie puede caer al hueco.
	_caja_min_max(Vector3(X_ALMA_A, Y_FONDO, Z_BORDE_N), Vector3(X_ALMA_B, Y_TECHO, Z_BORDE_S), muro, true, "AlmaPozo")
	# Franja pintada a media altura (lectura de pozo tecnico) en cada nivel de descanso.
	var franja := u.mat(Color(0.4, 0.34, 0.13), 0.8)
	for nivel in [18.0, 13.5, 9.0, 4.5, 0.0, -4.5, -9.0]:
		var y: float = float(nivel) + 1.05
		u.box(self, Vector3(X_OESTE + 0.012, y, (Z_NORTE + Z_SUR) / 2.0), Vector3(0.02, 0.12, Z_SUR - Z_NORTE), franja)
		u.box(self, Vector3(X_ESTE - 0.012, y, (Z_NORTE + Z_SUR) / 2.0), Vector3(0.02, 0.12, Z_SUR - Z_NORTE), franja)


# ---------------------------------------------------------------- tramos

## Un tramo: y_lo en z_lo (extremo bajo), y_hi en z_hi (extremo alto).
func _tramo(x: float, z_lo: float, z_hi: float, y_lo: float, y_hi: float, peldano: Material, losa: Material) -> void:
	var s := signf(z_hi - z_lo)
	var subida := (y_hi - y_lo) / PELDANOS
	var amarillo := u.mat(Color(0.62, 0.5, 0.14), 0.7)
	for i in PELDANOS:
		var z_c := z_lo + s * HUELLA * (float(i) + 0.5)
		var top := y_lo + subida * float(i + 1)
		u.box(self, Vector3(x, top - subida * 0.5, z_c), Vector3(_ancho_carril, subida, HUELLA + 0.01), peldano)
		# Nariz pintada de amarillo: los peldaños se leen aun con la linterna apagada.
		u.box(self, Vector3(x, top + 0.004, z_lo + s * HUELLA * float(i) + s * 0.03), Vector3(_ancho_carril - 0.12, 0.012, 0.06), amarillo)
	# Rampa de colision por el centro de las huellas: se apoya a ras en ambos descansos.
	var p0 := Vector3(x, y_lo, z_lo - s * HUELLA * 0.5)
	var p1 := Vector3(x, y_hi, z_hi - s * HUELLA * 0.5)
	_caja_inclinada(p0, p1, _ancho_carril - 0.02, 0.2, null, true, false, "ColisionRampaEmergencia")
	# Losa inferior (intrados) visible desde el tramo de abajo.
	_caja_inclinada(Vector3(x, y_lo, z_lo), Vector3(x, y_hi, z_hi), _ancho_carril, 0.28, losa, false)
	# Pasamanos a ambos lados (en el muro exterior y en el alma) con soportes.
	var metal := u.metal(Color(0.22, 0.23, 0.25))
	for lado in [-1.0, 1.0]:
		var xr: float = x + float(lado) * (_ancho_carril * 0.5 - 0.07)
		_caja_inclinada(Vector3(xr, y_lo + 0.92, z_lo), Vector3(xr, y_hi + 0.92, z_hi), 0.05, 0.05, metal, false)
		for k in 4:
			var t: float = (float(k) + 0.5) / 4.0
			var yk := lerpf(y_lo, y_hi, t) + 0.86
			u.box(self, Vector3(xr + float(lado) * 0.035, yk, lerpf(z_lo, z_hi, t)), Vector3(0.07, 0.1, 0.03), metal)


func _construir_tramos(peldano: Material, losa: Material) -> void:
	for k in 6:
		var y_alto := 18.0 - SUBIDA * float(k)
		var y_bajo := y_alto - SUBIDA
		if k % 2 == 0:
			# Carril oeste: baja de norte a sur.
			_tramo(_carril_w, Z_TRAMO_S, Z_TRAMO_N, y_bajo, y_alto, peldano, losa)
		else:
			# Carril este: baja de sur a norte.
			_tramo(_carril_e, Z_TRAMO_N, Z_TRAMO_S, y_bajo, y_alto, peldano, losa)


# ---------------------------------------------------------------- descansos y protecciones

func _descansos(losa: Material) -> void:
	var piso := u.stone(Color(0.38, 0.38, 0.40), 0.4)
	# Cada descanso termina donde la rampa del tramo que llega por arriba alcanza su cota
	# (media huella antes del ultimo peldaño): asi no queda un canto que frene al subir.
	for nivel in [18.0, 9.0, 0.0]:
		var y: float = nivel
		_caja_min_max(Vector3(X_OESTE - 0.05, y - 0.3, Z_NORTE - 0.05), Vector3(X_ESTE + 0.05, y, Z_BORDE_N), piso, true, "DescansoNorte")
	for nivel in [13.5, 4.5, -4.5]:
		var y: float = nivel
		_caja_min_max(Vector3(X_OESTE - 0.05, y - 0.3, Z_BORDE_S), Vector3(X_ESTE + 0.05, y, Z_SUR + 0.05), piso, true, "DescansoSur")
	var metal := u.metal(Color(0.24, 0.25, 0.27))
	# Piso 3: el carril este no tiene tramo hacia arriba; baranda maciza sobre el vacio del pozo.
	var zb := Z_BORDE_N + 0.04
	u.box(self, Vector3(_carril_e, 18.0 + 1.02, zb), Vector3(_ancho_carril, 0.07, 0.07), metal)
	u.box(self, Vector3(_carril_e, 18.0 + 0.1, zb), Vector3(_ancho_carril, 0.2, 0.07), metal)
	for i in 6:
		var xb := X_ALMA_B + 0.15 + float(i) * (_ancho_carril - 0.3) / 5.0
		u.box(self, Vector3(xb, 18.0 + 0.55, zb), Vector3(0.04, 0.9, 0.04), metal)
	_bloque(Vector3(_carril_e, 18.0 + 0.9, zb), Vector3(_ancho_carril, 1.8, 0.1))
	# Sotano: el carril oeste bajo el ultimo tramo queda cerrado con una jaula de almacen.
	var malla := u.mat(Color(0.2, 0.21, 0.22), 0.6, 0.6)
	var zj := Z_BORDE_N + 0.06
	for i in 8:
		var xj := X_OESTE + 0.1 + float(i) * (_ancho_carril - 0.2) / 7.0
		u.box(self, Vector3(xj, Y_FONDO + 1.3, zj), Vector3(0.035, 2.6, 0.035), malla)
	for y_m in [0.1, 1.3, 2.55]:
		u.box(self, Vector3(_carril_w, Y_FONDO + float(y_m), zj), Vector3(_ancho_carril, 0.05, 0.04), malla)
	_bloque(Vector3(_carril_w, Y_FONDO + 1.4, zj), Vector3(_ancho_carril, 2.8, 0.1))
	var caja_madera := u.mat(Color(0.32, 0.22, 0.12), 0.85)
	for datos in [Vector3(3.6, 0.0, 34.2), Vector3(4.3, 0.0, 35.3), Vector3(3.7, 0.55, 34.4)]:
		var p: Vector3 = datos
		u.box(self, Vector3(p.x, Y_FONDO + 0.27 + p.y, p.z), Vector3(0.6, 0.54, 0.6), caja_madera)


# ---------------------------------------------------------------- puertas

func _puertas() -> void:
	var hoja := u.mat(Color(0.30, 0.10, 0.08), 0.55, 0.35)
	_puerta_p3 = crear_puerta("PuertaEmergenciaP3", Vector3(PUERTA_A, 18.0, Z_PUERTA), 0.0, PUERTA_B - PUERTA_A, PUERTA_H, 90.0, hoja, "sellada", {
		"msg_falta": "Puerta de emergencia: cerrojo electromagnético activo. El panel dice «BLOQUEO DE CONTENCIÓN — PISO 3».",
	})
	lector_tarjeta(_puerta_p3, Vector3(PUERTA_B + 0.3, 18.0 + 1.3, 30.22), 180.0)
	_puerta_pb = crear_puerta("PuertaEmergenciaPB", Vector3(PUERTA_A, 0.0, Z_PUERTA), 0.0, PUERTA_B - PUERTA_A, PUERTA_H, 90.0, hoja, "sellada", {
		"msg_falta": "Salida de emergencia bloqueada. Panel: «CERROJO LIGADO A LA BÓVEDA DE CONTENCIÓN (PISO 3)».",
	})
	lector_tarjeta(_puerta_pb, Vector3(PUERTA_B + 0.3, 1.3, 30.22), 180.0)
	# Barras antipanico del lado del pozo (solo decoracion).
	var barra := u.metal(Color(0.6, 0.6, 0.62))
	for d in [_puerta_p3, _puerta_pb]:
		var bis := (d as Dictionary)["hinge"] as Node3D
		u.box(bis, Vector3((PUERTA_B - PUERTA_A) * 0.5, 1.0, 0.07), Vector3(1.2, 0.06, 0.06), barra)
	# Marcos metalicos de las tres puertas, vistos desde el pozo.
	var marco := u.metal(Color(0.18, 0.18, 0.2))
	for nivel in [18.0, 0.0, Y_FONDO]:
		var y: float = nivel
		for xm in [PUERTA_A - 0.05, PUERTA_B + 0.05]:
			u.box(self, Vector3(float(xm), y + PUERTA_H * 0.5, Z_NORTE + 0.03), Vector3(0.1, PUERTA_H, 0.06), marco)
		u.box(self, Vector3((PUERTA_A + PUERTA_B) * 0.5, y + PUERTA_H + 0.05, Z_NORTE + 0.03), Vector3(PUERTA_B - PUERTA_A + 0.2, 0.1, 0.06), marco)


func _liberar_cerrojos() -> void:
	_liberadas = true
	for d in [_puerta_p3, _puerta_pb]:
		var p := d as Dictionary
		if p.is_empty() or not bool(p["bloqueada"]):
			continue
		p["bloqueada"] = false
		if p["led"] != null:
			var led := p["led"] as StandardMaterial3D
			led.albedo_color = Color(0, 0.3, 0)
			led.emission = Color(0.1, 1.0, 0.2)
		(p["it"] as Dictionary)["texto"] = _texto_puerta(p)
	estado.radio_una_vez("cerrojos_emergencia", "ROBERTO (radio): «Alex, el panel acaba de liberar los cerrojos de la escalera de emergencia. Está al fondo del pabellón: baja por ahí, sale directo al vestíbulo... y sigue hasta el sótano.»")


func _acceso_tapiado_p2() -> void:
	# Piso 2: el hueco existe pero se tapio con ladrillo. Cuenta la historia y evita un callejon confuso.
	var y := 9.0
	var ladrillo := u.mat(Color(0.42, 0.2, 0.14), 0.9)
	var mortero := u.mat(Color(0.5, 0.48, 0.44), 0.95)
	var zc := Z_NORTE + 0.02
	u.box(self, Vector3((PUERTA_A + PUERTA_B) * 0.5, y + PUERTA_H * 0.5, zc), Vector3(PUERTA_B - PUERTA_A, PUERTA_H, 0.02), mortero)
	var filas := 14
	var alto_f := PUERTA_H / float(filas)
	for f in filas:
		var desfase := 0.0 if f % 2 == 0 else 0.2
		var xl := PUERTA_A + 0.02 - desfase
		while xl < PUERTA_B - 0.02:
			var a := maxf(xl, PUERTA_A + 0.02)
			var b := minf(xl + 0.38, PUERTA_B - 0.02)
			if b - a > 0.05:
				u.box(self, Vector3((a + b) * 0.5, y + alto_f * (float(f) + 0.5), zc + 0.025), Vector3(b - a, alto_f - 0.025, 0.04), ladrillo)
			xl += 0.4
	var marco := u.metal(Color(0.18, 0.18, 0.2))
	for xm in [PUERTA_A - 0.05, PUERTA_B + 0.05]:
		u.box(self, Vector3(float(xm), y + PUERTA_H * 0.5, Z_NORTE + 0.03), Vector3(0.1, PUERTA_H, 0.06), marco)
	u.box(self, Vector3((PUERTA_A + PUERTA_B) * 0.5, y + PUERTA_H + 0.05, Z_NORTE + 0.03), Vector3(PUERTA_B - PUERTA_A + 0.2, 0.1, 0.06), marco)
	u.text3d(self, "CLAUSURADA · 1987", Vector3((PUERTA_A + PUERTA_B) * 0.5, y + 1.3, Z_NORTE + 0.075), 0.0, 30, Color(0.92, 0.9, 0.82), 0.0032)
	var obj := u.node3d(self, "AccesoTapiadoP2", Vector3((PUERTA_A + PUERTA_B) * 0.5, y + 1.2, Z_NORTE + 0.2))
	examinar(obj, "Examinar acceso tapiado", "Ladrillo viejo donde debía estar la puerta del piso 2. Alguien escribió encima: «CLAUSURADA · 1987». Toca seguir bajando.")


# ---------------------------------------------------------------- señaletica

func _senaletica() -> void:
	var blanco := Color(0.92, 0.9, 0.84)
	var niveles := [[18.0, "3", "PISO 3 · PALEONTOLOGÍA"], [9.0, "2", "PISO 2 · SIN ACCESO"], [0.0, "PB", "PLANTA BAJA · VESTÍBULO"], [Y_FONDO, "S", "SÓTANO · ÁREA TÉCNICA"]]
	for n in niveles:
		var y: float = n[0]
		# Numero gigante en el muro este del descanso: se lee al llegar por cualquiera de los dos tramos.
		u.text3d(self, String(n[1]), Vector3(X_ESTE - 0.02, y + 1.75, 32.0), -90.0, 200, blanco, 0.006)
		u.text3d(self, String(n[2]), Vector3(X_ESTE - 0.02, y + 0.85, 32.0), -90.0, 26, blanco, 0.0032)
	for n in [[13.5, "↑ 3     ↓ PB · SÓTANO"], [4.5, "↑ 3     ↓ PB · SÓTANO"], [-4.5, "↑ PB     ↓ SÓTANO"]]:
		var y: float = n[0]
		u.text3d(self, String(n[1]), Vector3((X_OESTE + X_ESTE) * 0.5, y + 1.9, Z_SUR - 0.02), 180.0, 30, blanco, 0.0035)
	# Letreros verdes de SALIDA sobre las puertas, del lado del pozo.
	var verde := u.mat(Color(0.05, 0.3, 0.12), 0.5, 0.0, Color(0.15, 1.0, 0.4), 1.4)
	for y_s in [18.0, 0.0]:
		var ys: float = float(y_s) + PUERTA_H + 0.32
		u.box(self, Vector3((PUERTA_A + PUERTA_B) * 0.5, ys, Z_NORTE + 0.05), Vector3(0.7, 0.24, 0.06), verde)
		u.text3d(self, "SALIDA", Vector3((PUERTA_A + PUERTA_B) * 0.5, ys, Z_NORTE + 0.085), 0.0, 34, Color(0.9, 1.0, 0.92), 0.0035)
	# Ventanas altas en los descansos sur que todavia estan sobre el suelo: luna y orientacion.
	var vidrio := u.mat(Color(0.12, 0.2, 0.35), 0.15, 0.0, Color(0.25, 0.4, 0.8), 0.55)
	var reja := u.metal(Color(0.12, 0.12, 0.13))
	for y_v in [13.5, 4.5]:
		var yv: float = float(y_v) + 2.2
		u.box(self, Vector3((X_OESTE + X_ESTE) * 0.5, yv, Z_SUR + 0.01), Vector3(1.6, 1.1, 0.04), vidrio)
		for k in 5:
			u.box(self, Vector3(X_OESTE + 1.6 + float(k) * 0.3, yv, Z_SUR - 0.02), Vector3(0.03, 1.1, 0.03), reja)
		luz_fija(u.omni(self, Vector3((X_OESTE + X_ESTE) * 0.5, yv, Z_SUR - 0.6), Color(0.45, 0.58, 1.0), 0.45, 4.0))
	# Bajo tierra: muro humedo con tuberia que gotea.
	var mancha := u.mat(Color(0.06, 0.07, 0.07), 0.08, 0.3)
	for k in 3:
		u.box(self, Vector3(X_OESTE + 0.9 + float(k) * 1.3, -4.5 + 1.4, Z_SUR - 0.012), Vector3(0.5 + float(k) * 0.2, 2.6, 0.02), mancha)
	u.cyl(self, Vector3(X_ESTE - 0.25, -4.5 + 1.8, (Z_TRAMO_S + Z_SUR) * 0.5), 0.07, 0.07, 6.0, u.metal(Color(0.3, 0.22, 0.16)), Vector3(0, 0, 0))
	u.box(self, Vector3(5.0, -4.5 + 0.005, 40.6), Vector3(1.2, 0.01, 0.7), mancha)


func _luces_pozo() -> void:
	var caja := u.metal(Color(0.2, 0.2, 0.2))
	# De arriba hacia abajo la luz pasa de fluorescente frio a emergencia roja: se siente la profundidad.
	var fijos := [
		[18.0, true, Color(0.82, 0.9, 1.0), 1.15, false],
		[13.5, false, Color(0.82, 0.9, 1.0), 0.9, false],
		[9.0, true, Color(0.82, 0.9, 1.0), 0.75, true],
		[4.5, false, Color(1.0, 0.86, 0.66), 0.75, false],
		[0.0, true, Color(1.0, 0.8, 0.58), 0.95, false],
		[-4.5, false, Color(1.0, 0.55, 0.3), 0.55, true],
		[Y_FONDO, true, Color(1.0, 0.16, 0.1), 1.1, false],
	]
	for f in fijos:
		var y: float = f[0]
		var norte: bool = f[1]
		var color: Color = f[2]
		var energia: float = f[3]
		var falla: bool = f[4]
		var z: float = Z_NORTE + 0.12 if norte else Z_SUR - 0.12
		var x: float = (PUERTA_A + PUERTA_B) * 0.5 if norte else X_OESTE + 1.0
		var alto: float = y + PUERTA_H + 0.85 if norte else y + 3.1
		u.box(self, Vector3(x, alto, z), Vector3(0.5, 0.16, 0.2), caja)
		var vidrio := u.mat(color * 0.5, 0.3, 0.0, color, 1.4)
		u.box(self, Vector3(x, alto - 0.07, z + (0.03 if norte else -0.03)), Vector3(0.42, 0.04, 0.14), vidrio)
		# Alcance corto en los descansos norte: estas luces no proyectan sombra y atravesarian el muro
		# hacia el vestibulo, la galeria o el sotano.
		var luz := u.omni(self, Vector3(x, alto - 0.3, z + (0.9 if norte else -0.5)), color, energia, 5.2 if norte else 7.0)
		luz_fija(luz)
		if falla:
			parpadear(luz, 6.0, true)


# ---------------------------------------------------------------- sotano: cuarto de maquinas

func _cuarto_maquinas() -> void:
	var hormigon := u.stone(Color(0.4, 0.41, 0.42), 0.32)
	var suelo := u.stone(Color(0.3, 0.3, 0.31), 0.4)
	var y0 := Y_FONDO
	var t := 0.4
	_caja_min_max(Vector3(CM_X0 - t, y0 - 0.5, CM_Z0 - t), Vector3(CM_X1 + t, y0, CM_Z1), suelo, true, "SueloSotano")
	_caja_min_max(Vector3(CM_X0 - t, CM_TECHO, CM_Z0 - t), Vector3(CM_X1 + t, CM_TECHO + 0.3, CM_Z1), u.stone(Color(0.22, 0.22, 0.23), 0.3), true, "TechoSotano")
	_caja_min_max(Vector3(CM_X0 - t, y0 - 0.5, CM_Z0 - t), Vector3(CM_X0, CM_TECHO + 0.3, Z_NORTE), hormigon, true, "MuroOesteSotano")
	_caja_min_max(Vector3(CM_X1, y0 - 0.5, CM_Z0 - t), Vector3(CM_X1 + t, CM_TECHO + 0.3, Z_NORTE), hormigon, true, "MuroEsteSotano")
	# Muro sur: el tramo central lo pone el pozo de la escalera.
	_caja_min_max(Vector3(CM_X0 - t, y0 - 0.5, CM_Z1), Vector3(X_OESTE - T, CM_TECHO + 0.3, Z_NORTE), hormigon, true)
	_caja_min_max(Vector3(X_ESTE + T, y0 - 0.5, CM_Z1), Vector3(CM_X1 + t, CM_TECHO + 0.3, Z_NORTE), hormigon, true)
	# Muro norte con el paso al pasillo de la cripta.
	_caja_min_max(Vector3(CM_X0 - t, y0 - 0.5, CM_Z0 - t), Vector3(-PAS_X, CM_TECHO + 0.3, CM_Z0), hormigon, true)
	_caja_min_max(Vector3(PAS_X, y0 - 0.5, CM_Z0 - t), Vector3(CM_X1 + t, CM_TECHO + 0.3, CM_Z0), hormigon, true)
	_caja_min_max(Vector3(-PAS_X, PAS_TECHO, CM_Z0 - t), Vector3(PAS_X, CM_TECHO + 0.3, CM_Z0), hormigon, true)

	var metal := u.metal(Color(0.32, 0.3, 0.28))
	var oxido := u.metal(Color(0.36, 0.2, 0.1))
	# Caldera vieja y tuberias por el techo.
	var caldera := u.node3d(self, "Caldera", Vector3(7.2, y0, 25.7))
	u.cyl(caldera, Vector3(0, 1.15, 0), 0.8, 0.85, 2.3, oxido, Vector3.ZERO, 16, true)
	u.cyl(caldera, Vector3(0, 2.4, 0), 0.25, 0.25, 0.3, metal)
	u.box(caldera, Vector3(-0.82, 0.8, 0), Vector3(0.06, 0.5, 0.5), u.dark())
	var brasa := u.mat(Color(0.3, 0.05, 0.0), 0.5, 0.0, Color(1.0, 0.25, 0.05), 0.6)
	u.box(caldera, Vector3(-0.86, 0.8, 0), Vector3(0.02, 0.18, 0.36), brasa)
	for datos in [[0.9, 7.6, -5.95], [1.6, 7.6, -5.85], [2.3, 7.6, -5.95]]:
		var d: Array = datos
		u.cyl(self, Vector3((CM_X0 + CM_X1) * 0.5, float(d[2]), 24.6 + float(d[0])), 0.08, 0.08, CM_X1 - CM_X0, metal, Vector3(0, 0, 90))
	u.cyl(self, Vector3(7.2, -6.6, 25.7), 0.12, 0.12, 2.4, metal)
	for xv in [1.0, 4.0, 6.5]:
		u.cyl(self, Vector3(float(xv), -6.1, 25.5), 0.11, 0.11, 0.1, u.mat(Color(0.5, 0.06, 0.05), 0.5), Vector3(90, 0, 0))
	# Tablero electrico con LEDs y la bitacora de mantenimiento colgada.
	var tablero := u.node3d(self, "TableroSotano", Vector3(CM_X1 - 0.05, y0 + 1.5, 28.4), -90.0)
	u.box(tablero, Vector3.ZERO, Vector3(1.1, 1.3, 0.25), u.mat(Color(0.35, 0.38, 0.35), 0.5, 0.4), true)
	for k in 6:
		var led := u.mat(Color(0.1, 0.1, 0.1), 0.4, 0.0, Color(0.1, 1.0, 0.2) if k % 3 != 1 else Color(1.0, 0.1, 0.05), 2.0)
		u.box(tablero, Vector3(-0.35 + float(k) * 0.14, 0.45, 0.13), Vector3(0.05, 0.05, 0.02), led)
	u.text3d(tablero, "TABLERO SÓTANO", Vector3(0, 0.25, 0.13), 0.0, 22, Color(0.9, 0.85, 0.2), 0.0028)
	var hoja := hoja_papel(tablero, Vector3(0.0, -0.25, 0.135), 0.0, Vector2(0.3, 0.4))
	hoja.rotation_degrees.x = 90.0
	var cuerpo := "[b]BITÁCORA DE MANTENIMIENTO — SÓTANO[/b]\n\n"
	cuerpo += "03/09  Al cambiar la tubería norte apareció un muro de sillares que no sale en ningún plano. Detrás: aire frío y olor a resina.\n\n"
	cuerpo += "05/09  La Dra. Torres bajó con dos ayudantes. Dice que es una cámara funeraria mucho más vieja que el museo, justo debajo de la Sala Egipcia.\n\n"
	cuerpo += "12/09  Orden de la doctora: apuntalar la brecha y [b]no entrar[/b]. Nadie del turno quiere bajar de todas formas: se oye raspar del otro lado.\n\n"
	cuerpo += "La escalera de emergencia es la única salida del sótano. Sube a la planta baja (vestíbulo)."
	nota(hoja, "Leer bitácora de mantenimiento", "Bitácora de mantenimiento", cuerpo, "papel", "— Mantenimiento, turno de noche", hoja)
	# Estanteria con cajas de inventario y unas pilas.
	var estante := u.node3d(self, "EstanteSotano", Vector3(CM_X0 + 0.35, y0, 27.6), 90.0)
	for yv in [0.05, 0.75, 1.45, 2.15]:
		u.box(estante, Vector3(0, float(yv), 0), Vector3(2.6, 0.04, 0.55), metal)
	for sx in [-1.25, 1.25]:
		u.box(estante, Vector3(float(sx), 1.1, 0), Vector3(0.05, 2.2, 0.55), metal, true)
	var carton := u.mat(Color(0.45, 0.34, 0.2), 0.95)
	for k in 7:
		var fila := k % 3
		var xk := -0.9 + floorf(float(k) / 3.0) * 0.85 + float(fila) * 0.07
		u.box(estante, Vector3(xk, 0.27 + float(fila) * 0.7, 0.0), Vector3(0.6, 0.42, 0.45), carton)
	u.text3d(estante, "INVENTARIO 1987", Vector3(0, 2.4, 0.3), 0.0, 22, Color(0.85, 0.8, 0.6), 0.003)
	_bloque(Vector3(CM_X0 + 0.35, y0 + 1.1, 27.6), Vector3(0.6, 2.2, 2.6))
	var pilas := u.box(self, Vector3(CM_X0 + 0.35, y0 + 1.5, 28.4), Vector3(0.12, 0.05, 0.07), u.mat(Color(0.1, 0.35, 0.2), 0.4, 0.2, Color(0.3, 1.0, 0.5), 0.3))
	pickup(pilas, "Tomar pilas AA", "baterias", "Pilas AA: la linterna recupera carga.", 1)
	# Cajas de madera apiladas en la esquina suroeste.
	var madera := u.mat(Color(0.34, 0.24, 0.13), 0.85)
	for datos in [Vector3(-1.3, 0.0, 29.8), Vector3(-0.5, 0.0, 29.9), Vector3(-1.2, 0.7, 29.85)]:
		var p: Vector3 = datos
		u.box(self, Vector3(p.x, y0 + 0.35 + p.y, p.z), Vector3(0.75, 0.7, 0.75), madera, true)
	# Charcos: humedad que anuncia lo que hay del otro lado.
	var charco := u.mat(Color(0.04, 0.05, 0.06), 0.04, 0.4)
	for datos in [Vector3(3.2, 0, 26.0), Vector3(0.4, 0, 25.0), Vector3(5.6, 0, 29.0)]:
		var p: Vector3 = datos
		u.box(self, Vector3(p.x, y0 + 0.004, p.z), Vector3(1.1, 0.006, 0.8), charco)
	# Foco de obra en tripode, apuntando al pasillo de la cripta.
	var tripode := u.node3d(self, "FocoObra", Vector3(4.4, y0, 25.0), 34.0)
	for k in 3:
		var pata := u.cyl(tripode, Vector3(0, 0.7, 0), 0.015, 0.02, 1.45, u.dark())
		pata.rotation_degrees = Vector3(12.0, float(k) * 120.0, 0)
	u.box(tripode, Vector3(0, 1.48, 0), Vector3(0.36, 0.28, 0.16), u.mat(Color(0.75, 0.6, 0.1), 0.5))
	var foco_vidrio := u.mat(Color(1.0, 0.95, 0.8), 0.2, 0.0, Color(1.0, 0.9, 0.7), 2.4)
	u.box(tripode, Vector3(0, 1.48, -0.085), Vector3(0.3, 0.22, 0.01), foco_vidrio)
	luz_fija(u.spot(tripode, Vector3(0, 1.48, -0.12), Vector3(-6, 0, 0), Color(1.0, 0.9, 0.72), 2.2, 14.0, 26.0))
	# Bombilla enjaulada del cuarto (falla) y luz roja sobre la puerta de la escalera.
	u.cyl(self, Vector3(3.3, CM_TECHO - 0.2, 28.0), 0.01, 0.01, 0.4, u.dark())
	var bombilla := u.mat(Color(1.0, 0.8, 0.5), 0.3, 0.0, Color(1.0, 0.72, 0.4), 2.2)
	u.sphere(self, Vector3(3.3, CM_TECHO - 0.45, 28.0), 0.07, bombilla)
	var luz := u.omni(self, Vector3(3.3, CM_TECHO - 0.55, 28.0), Color(1.0, 0.72, 0.42), 0.8, 7.0)
	luz_fija(luz)
	parpadear(luz, 9.0, true)
	u.text3d(self, "ESCALERA DE EMERGENCIA  ↑", Vector3((PUERTA_A + PUERTA_B) * 0.5, y0 + PUERTA_H + 0.3, CM_Z1 - 0.02), 180.0, 26, Color(0.92, 0.9, 0.82), 0.0032)


# ---------------------------------------------------------------- sotano: pasillo a la cripta

func _pasillo_cripta() -> void:
	var y0 := Y_FONDO
	var t := 0.4
	var hormigon := u.stone(Color(0.4, 0.41, 0.42), 0.32)
	var sillar := u.stone(Color(0.3, 0.27, 0.23), 0.34)
	var z_mitad := 21.0
	# Del hormigon del museo a los sillares de la cripta: el pasillo cambia de material a mitad de camino.
	_caja_min_max(Vector3(-PAS_X - t, y0 - 0.5, PAS_Z0 - 0.25), Vector3(PAS_X + t, y0, CM_Z0 - t), u.stone(Color(0.28, 0.27, 0.26), 0.4), true, "SueloPasilloCripta")
	_caja_min_max(Vector3(-PAS_X - t, PAS_TECHO, PAS_Z0), Vector3(PAS_X + t, PAS_TECHO + 0.3, CM_Z0 - t), u.stone(Color(0.2, 0.19, 0.18), 0.3), true, "TechoPasilloCripta")
	for lado in [-1.0, 1.0]:
		var s: float = lado
		var xa := s * PAS_X
		var xb := s * (PAS_X + t)
		_caja_min_max(Vector3(minf(xa, xb), y0 - 0.5, z_mitad), Vector3(maxf(xa, xb), PAS_TECHO + 0.3, CM_Z0 - t), hormigon, true)
		_caja_min_max(Vector3(minf(xa, xb), y0 - 0.5, PAS_Z0), Vector3(maxf(xa, xb), PAS_TECHO + 0.3, z_mitad), sillar, true)
	# Apuntalamiento de madera (marcos) y escombro a los lados.
	var viga := u.mat(Color(0.3, 0.2, 0.11), 0.9)
	for zm in [18.6, 20.4]:
		for lado in [-1.0, 1.0]:
			u.box(self, Vector3(float(lado) * (PAS_X - 0.12), y0 + 1.5, float(zm)), Vector3(0.18, 3.0, 0.18), viga)
		u.box(self, Vector3(0, PAS_TECHO - 0.1, float(zm)), Vector3(PAS_X * 2.0, 0.2, 0.2), viga)
	var escombro := u.stone(Color(0.32, 0.29, 0.25), 0.5)
	var piedras := [Vector3(-1.1, 0.12, 18.3), Vector3(1.05, 0.1, 19.2), Vector3(-1.15, 0.08, 19.9), Vector3(1.1, 0.15, 18.1), Vector3(0.95, 0.07, 20.9)]
	for k in piedras.size():
		var p: Vector3 = piedras[k]
		var b := u.box(self, Vector3(p.x, y0 + p.y, p.z), Vector3(0.36, p.y * 2.0, 0.3), escombro)
		b.rotation_degrees.y = float(k) * 37.0
	# Valla de la doctora, derribada en el suelo (no estorba al paso).
	var valla := u.node3d(self, "VallaDerribada", Vector3(0.2, y0 + 0.06, 22.6), 18.0)
	var franja_a := u.mat(Color(0.9, 0.75, 0.1), 0.6)
	var franja_n := u.mat(Color(0.05, 0.05, 0.05), 0.6)
	for k in 8:
		u.box(valla, Vector3(-1.05 + float(k) * 0.3, 0, 0), Vector3(0.3, 0.05, 0.16), franja_a if k % 2 == 0 else franja_n)
	var cartel := u.node3d(self, "CartelProhibido", Vector3(-PAS_X + 0.03, y0 + 1.6, 22.9), 90.0)
	u.box(cartel, Vector3.ZERO, Vector3(0.9, 0.5, 0.02), u.mat(Color(0.85, 0.82, 0.75), 0.9))
	u.text3d(cartel, "PROHIBIDO EL PASO\nORDEN DRA. E. TORRES", Vector3(0, 0, 0.015), 0.0, 22, Color(0.6, 0.05, 0.03), 0.0028)
	var charco := u.mat(Color(0.04, 0.05, 0.06), 0.04, 0.4)
	u.box(self, Vector3(-0.3, y0 + 0.004, 19.6), Vector3(1.4, 0.006, 1.0), charco)
	# Una bombilla fria y debil a la mitad: la cripta se ve al fondo, mas calida.
	u.cyl(self, Vector3(0, PAS_TECHO - 0.15, 21.6), 0.01, 0.01, 0.3, u.dark())
	var bombilla := u.mat(Color(0.7, 0.8, 1.0), 0.3, 0.0, Color(0.7, 0.85, 1.0), 1.4)
	u.sphere(self, Vector3(0, PAS_TECHO - 0.35, 21.6), 0.06, bombilla)
	luz_fija(u.omni(self, Vector3(0, PAS_TECHO - 0.45, 21.6), Color(0.7, 0.82, 1.0), 0.45, 4.5))
