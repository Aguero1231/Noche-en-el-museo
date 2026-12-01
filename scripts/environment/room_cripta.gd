extends "res://scripts/environment/room_base.gd"

## PISO 4 / SOTANO: cripta antigua. Tres momias despiertan cuando Alex entra al recinto.
##
## La raiz se coloca en (0, -9, -13.5): la cripta queda JUSTO DEBAJO de la Sala Egipcia y su
## altar cae bajo el Pedestal de Sellado (0, 0, -6.5). Un pozo de luz turquesa en el techo lo cuenta.
## Se entra por el muro norte (z local 31), desde el pasillo apuntalado del sotano tecnico
## (scripts/environment/room_sotano.gd), sobre el eje procesional que lleva al altar.
## Coordenadas locales: x de -11 a 11, z de 3 a 31, suelo en y = 0.

const EstatuaEnemiga = preload("res://scripts/enemies/estatua_enemiga.gd")

const ANCHO := 22.0
const FONDO := 28.0
const ALTURA := 4.8
const Z_ALTAR := 7.0
const HUECO := 1.35          # medio ancho de la brecha de entrada (eje x = 0)
const HUECO_H := 2.9
const POZO := 0.8            # medio lado del pozo de luz sobre el altar

var region_momias := Rect2()


func build() -> void:
	var piedra := u.stone(Color(0.27, 0.25, 0.23), 0.34)
	var losa := u.stone(Color(0.37, 0.34, 0.29), 0.25)
	var bronce := u.metal(Color(0.34, 0.24, 0.12))
	var vendaje := u.mat(Color(0.55, 0.47, 0.34), 0.92)
	var sombra_vendaje := u.mat(Color(0.25, 0.22, 0.19), 0.95)
	# La region de las momias se calcula con la posicion real del nodo (coordenadas del mundo).
	region_momias = Rect2(-9.0 + position.x, 3.0 + position.z, 18.0, 26.0)

	u.box(self, Vector3(0, -0.25, 17.0), Vector3(ANCHO, 0.5, FONDO), u.marble(Color(0.24, 0.23, 0.25), 0.18), true, Vector3.ZERO, "SueloCripta")
	_techo(piedra)
	wall_z(-11.0, 3.0, 31.0, 0.5, ALTURA, piedra)
	wall_z(11.0, 3.0, 31.0, 0.5, ALTURA, piedra)
	wall_x(3.0, -11.0, 11.0, 0.5, ALTURA, piedra)
	wall_x(31.0, -11.0, 11.0, 0.5, ALTURA, piedra, [{"a": -HUECO, "b": HUECO, "h": HUECO_H}])
	_zocalo_piedra(losa)
	_brecha(piedra)
	_columnata(piedra, losa, bronce)
	_muros_decorados(piedra, bronce)
	_suelo_procesional(bronce)
	_sarcofagos(losa, bronce, vendaje)
	_altar(losa, bronce)
	_pozo_de_luz(bronce)
	_luces(bronce)
	_crear_momia("MomiaCriptaA", Vector3(-6.2, 0, 8.4), vendaje, sombra_vendaje, 1.0)
	_crear_momia("MomiaCriptaB", Vector3(6.2, 0, 14.0), vendaje, sombra_vendaje, 1.15)
	_crear_momia("MomiaCriptaC", Vector3(-6.2, 0, 21.6), vendaje, sombra_vendaje, 1.05)
	_crear_momia("MomiaCriptaD", Vector3(6.2, 0, 27.3), vendaje, sombra_vendaje, 1.1)
	_fragmento4(vendaje, bronce)


## Colision invisible para volumenes bajos (estrado, braseros): asi las momias los rodean.
func _bloque(pos: Vector3, tam: Vector3) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.position = pos
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tam
	cs.shape = forma
	cuerpo.add_child(cs)
	add_child(cuerpo)


# ---------------------------------------------------------------- estructura

func _techo(piedra: Material) -> void:
	# Techo en cuatro piezas que dejan un hueco cuadrado sobre el altar (pozo de luz).
	var y := ALTURA + 0.2
	var z_a := Z_ALTAR - POZO
	var z_b := Z_ALTAR + POZO
	u.box(self, Vector3(0, y, (3.0 + z_a) * 0.5), Vector3(ANCHO, 0.4, z_a - 3.0), piedra, true, Vector3.ZERO, "TechoCripta")
	u.box(self, Vector3(0, y, (z_b + 31.0) * 0.5), Vector3(ANCHO, 0.4, 31.0 - z_b), piedra, true, Vector3.ZERO, "TechoCripta")
	u.box(self, Vector3((-11.0 - POZO) * 0.5, y, Z_ALTAR), Vector3(11.0 - POZO, 0.4, POZO * 2.0), piedra, true)
	u.box(self, Vector3((11.0 + POZO) * 0.5, y, Z_ALTAR), Vector3(11.0 - POZO, 0.4, POZO * 2.0), piedra, true)


func _zocalo_piedra(losa: Material) -> void:
	# Basamento de sillares en vez del zocalo de madera de los pisos de exhibicion.
	var h := 0.55
	u.box(self, Vector3(-10.68, h * 0.5, 17.0), Vector3(0.14, h, 27.5), losa)
	u.box(self, Vector3(10.68, h * 0.5, 17.0), Vector3(0.14, h, 27.5), losa)
	u.box(self, Vector3(0, h * 0.5, 3.32), Vector3(21.5, h, 0.14), losa)
	for lado in [-1.0, 1.0]:
		var s: float = lado
		var largo := 10.75 - HUECO - 0.6
		u.box(self, Vector3(s * (HUECO + 0.6 + largo * 0.5), h * 0.5, 30.68), Vector3(largo, h, 0.14), losa)


func _brecha(piedra: Material) -> void:
	# La entrada no es una puerta: es un boquete abierto en los sillares, con bloques sueltos.
	var bloque := u.stone(Color(0.33, 0.3, 0.26), 0.3)
	var bordes := [
		[-1.55, 0.35, 0.5, 0.7], [-1.62, 1.15, 0.6, 0.55], [-1.5, 1.95, 0.45, 0.6], [-1.58, 2.65, 0.55, 0.5],
		[1.52, 0.45, 0.45, 0.8], [1.6, 1.3, 0.6, 0.6], [1.48, 2.05, 0.4, 0.5], [1.56, 2.7, 0.55, 0.45],
		[-0.9, 3.0, 0.7, 0.3], [0.1, 3.05, 0.8, 0.25], [0.95, 2.98, 0.6, 0.32],
	]
	for k in bordes.size():
		var b: Array = bordes[k]
		var caja := u.box(self, Vector3(float(b[0]), float(b[1]), 30.72), Vector3(float(b[2]), float(b[3]), 0.62), bloque)
		caja.rotation_degrees = Vector3(0, 0, float(k % 3 - 1) * 6.0)
	# Escombro caido hacia dentro, pegado a los lados para no cerrar el paso.
	var escombro := [Vector3(-2.1, 0.18, 29.9), Vector3(-2.6, 0.12, 29.2), Vector3(2.2, 0.2, 30.0), Vector3(2.8, 0.1, 29.4), Vector3(-1.8, 0.08, 28.8)]
	for k in escombro.size():
		var p: Vector3 = escombro[k]
		var e := u.box(self, Vector3(p.x, p.y, p.z), Vector3(0.5, p.y * 2.0, 0.42), bloque)
		e.rotation_degrees.y = float(k) * 41.0
	u.box(self, Vector3(0, 0.005, 30.0), Vector3(2.6, 0.01, 1.4), u.mat(Color(0.42, 0.37, 0.3), 1.0))


func _columnata(piedra: Material, losa: Material, bronce: Material) -> void:
	# Dos filas de columnas papiriformes: eje procesional, puntos ciegos y escala monumental.
	var capitel := u.stone(Color(0.4, 0.35, 0.27), 0.3)
	for z_c in [11.0, 16.5, 22.0, 27.0]:
		var z: float = z_c
		for lado in [-1.0, 1.0]:
			var x: float = float(lado) * 4.5
			var c := u.node3d(self, "ColumnaCripta", Vector3(x, 0, z))
			u.box(c, Vector3(0, 0.15, 0), Vector3(1.1, 0.3, 1.1), losa)
			u.cyl(c, Vector3(0, 2.1, 0), 0.4, 0.46, 3.6, piedra, Vector3.ZERO, 10, true)
			for k in 3:
				u.cyl(c, Vector3(0, 1.0 + float(k) * 1.1, 0), 0.47, 0.47, 0.06, bronce, Vector3.ZERO, 10)
			u.cyl(c, Vector3(0, 4.1, 0), 0.62, 0.42, 0.4, capitel, Vector3.ZERO, 10)
			u.box(c, Vector3(0, 4.45, 0), Vector3(1.0, 0.3, 1.0), losa)
		# Dintel de piedra entre columnas y muros.
		u.box(self, Vector3(0, ALTURA - 0.2, z), Vector3(ANCHO - 0.5, 0.4, 0.45), losa)
	# Pilares adosados a los muros, entre los nichos.
	for x_p in [-10.3, 10.3]:
		for z_p in [11.0, 18.0, 25.0]:
			u.box(self, Vector3(float(x_p), 1.5, float(z_p)), Vector3(0.45, 3.0, 0.45), piedra, true, Vector3.ZERO, "PilarCripta")
			u.box(self, Vector3(float(x_p), 3.08, float(z_p)), Vector3(0.62, 0.16, 0.62), bronce)


func _muros_decorados(piedra: Material, bronce: Material) -> void:
	# Bandas de jeroglificos (la misma textura de la Sala Egipcia): la cripta pertenece al mismo relato.
	banda(Vector3(-10.738, 3.55, 17.0), 90.0, 27.0, 0.5)
	banda(Vector3(10.738, 3.55, 17.0), -90.0, 27.0, 0.5)
	banda(Vector3(0, 3.95, 3.262), 0.0, 21.0, 0.5)
	banda(Vector3(0, 3.6, 30.738), 180.0, 21.0, 0.5)
	for lado in [-1.0, 1.0]:
		var x: float = float(lado) * 10.72
		u.box(self, Vector3(x, 3.22, 17.0), Vector3(0.06, 0.08, 27.0), bronce)
		u.box(self, Vector3(x, 3.88, 17.0), Vector3(0.06, 0.08, 27.0), bronce)
	# Estela del fondo, apoyada en el muro sur detras del altar.
	var estela := u.node3d(self, "EstelaDelSello", Vector3(0, 0, 3.36))
	u.box(estela, Vector3(0, 1.3, 0), Vector3(2.8, 2.6, 0.18), u.stone(Color(0.31, 0.28, 0.24), 0.4), true)
	u.box(estela, Vector3(0, 2.68, 0.02), Vector3(3.0, 0.18, 0.22), bronce)
	u.text3d(estela, "EL SELLO\nDEBE CERRARSE", Vector3(0, 1.55, 0.1), 0.0, 30, Color(0.86, 0.7, 0.42), 0.003)
	var ojo := u.mat(Color(0.1, 0.25, 0.24), 0.3, 0.0, Color(0.15, 0.9, 0.75), 0.9)
	u.box(estela, Vector3(0, 2.3, 0.1), Vector3(0.5, 0.12, 0.02), ojo)
	# Polvo y arena acumulados contra los muros.
	var arena := u.mat(Color(0.42, 0.37, 0.29), 1.0)
	for datos in [Vector3(-10.2, 0, 14.0), Vector3(10.2, 0, 20.0), Vector3(-10.2, 0, 27.0), Vector3(10.2, 0, 6.0)]:
		var p: Vector3 = datos
		u.box(self, Vector3(p.x, 0.012, p.z), Vector3(0.9, 0.025, 3.5), arena)
	# Telarañas en las esquinas altas.
	var tela := u.mat(Color(0.85, 0.85, 0.82, 0.16), 1.0)
	tela.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tela.cull_mode = BaseMaterial3D.CULL_DISABLED
	for datos in [[-10.3, 3.7, 0.0, 45.0], [10.3, 3.7, 0.0, -45.0], [-10.3, 30.3, 180.0, -45.0], [10.3, 30.3, 180.0, 45.0]]:
		var d: Array = datos
		var q := u.quad(self, Vector3(float(d[0]), ALTURA - 0.45, float(d[1])), Vector2(1.2, 0.9), tela, float(d[3]))
		q.rotation_degrees.x = 20.0


func _suelo_procesional(bronce: Material) -> void:
	# Camino de losas oscuras desde la brecha hasta el altar.
	var oscuro := u.stone(Color(0.16, 0.15, 0.15), 0.3)
	u.box(self, Vector3(0, 0.006, 19.6), Vector3(2.2, 0.012, 21.6), oscuro)
	for lado in [-1.0, 1.0]:
		u.box(self, Vector3(float(lado) * 1.13, 0.01, 19.6), Vector3(0.05, 0.016, 21.6), bronce)
	for k in 10:
		u.box(self, Vector3(0, 0.011, 9.6 + float(k) * 2.2), Vector3(2.2, 0.014, 0.04), bronce)


# ---------------------------------------------------------------- sarcofagos, altar y pozo

func _sarcofagos(losa: Material, bronce: Material, vendaje: Material) -> void:
	# Tres sarcofagos abiertos (uno por momia, con la tapa apoyada en el muro) y uno aun sellado.
	var hueco := u.mat(Color(0.03, 0.025, 0.02), 1.0)
	var datos := [[-8.4, 8.0, true], [8.4, 14.0, true], [-8.4, 22.0, true], [8.4, 28.0, false]]
	for d in datos:
		var x: float = d[0]
		var z: float = d[1]
		var abierto: bool = d[2]
		var lado := signf(x)
		u.box(self, Vector3(x, 0.04, z), Vector3(3.3, 0.08, 4.0), u.stone(Color(0.22, 0.2, 0.19), 0.3), true, Vector3.ZERO, "BaseNicho")
		var sarco := u.node3d(self, "Sarcofago", Vector3(x, 0.08, z))
		u.box(sarco, Vector3(0, 0.42, 0), Vector3(2.1, 0.85, 3.2), losa, true)
		u.box(sarco, Vector3(0, 0.83, 0), Vector3(2.18, 0.06, 3.28), bronce)
		if abierto:
			u.box(sarco, Vector3(0, 0.865, 0), Vector3(1.7, 0.012, 2.8), hueco)
			for k in 3:
				var tira := u.box(sarco, Vector3(-lado * 0.95, 0.6, -0.9 + float(k) * 0.85), Vector3(0.05, 0.55, 0.14), vendaje)
				tira.rotation_degrees.z = lado * 12.0
			var tapa := u.node3d(self, "TapaSarcofago", Vector3(lado * 10.38, 1.06, z))
			var t := u.box(tapa, Vector3.ZERO, Vector3(2.18, 0.14, 3.28), losa)
			t.rotation_degrees.z = lado * 75.0
			var t2 := u.box(tapa, Vector3(0, 0, 0), Vector3(1.15, 0.2, 0.72), losa)
			t2.position = Vector3(-lado * 0.05, 0.25, -0.7)
			t2.rotation_degrees.z = lado * 75.0
		else:
			u.box(sarco, Vector3(0, 0.95, 0), Vector3(2.18, 0.14, 3.28), losa, true)
			u.box(sarco, Vector3(0, 1.1, -0.7), Vector3(1.15, 0.2, 0.72), losa)
			u.sphere(sarco, Vector3(0, 1.24, -1.05), 0.26, losa, Vector3(0.8, 0.55, 1.15))
			for k in 3:
				u.box(sarco, Vector3(0, 1.03, -0.2 + float(k) * 0.38), Vector3(0.9, 0.025, 0.055), bronce)
			examinar(sarco, "Examinar sarcófago sellado", "Este sarcófago sigue cerrado. Las otras tres tapas están en el suelo, apoyadas contra el muro... Alex: «Por ahora.»", sarco, Vector3(0, 1.3, 0))
	# Ofrendas: vasos canopos y vasijas junto a los nichos vacios.
	var barro := u.mat(Color(0.45, 0.3, 0.18), 0.9)
	for g in [Vector3(8.6, 0, 7.6), Vector3(-8.6, 0, 28.0), Vector3(8.8, 0, 21.0)]:
		var c: Vector3 = g
		for k in 4:
			var off := Vector3(float(k % 2) * 0.45 - 0.22, 0, floorf(float(k) / 2.0) * 0.45 - 0.22)
			u.cyl(self, c + off + Vector3(0, 0.28, 0), 0.12, 0.16, 0.56, barro, Vector3.ZERO, 10)
			u.sphere(self, c + off + Vector3(0, 0.62, 0), 0.11, losa, Vector3(1, 0.9, 1))


func _altar(losa: Material, bronce: Material) -> void:
	var estrado := u.node3d(self, "EstradoAltar", Vector3(0, 0, Z_ALTAR))
	u.box(estrado, Vector3(0, 0.1, 0), Vector3(4.0, 0.2, 3.6), u.stone(Color(0.25, 0.23, 0.21), 0.3))
	u.box(estrado, Vector3(0, 0.3, 0), Vector3(3.0, 0.2, 2.6), losa)
	u.box(estrado, Vector3(0, 0.8, 0), Vector3(2.0, 0.8, 1.4), u.stone(Color(0.27, 0.25, 0.22), 0.28))
	u.box(estrado, Vector3(0, 1.24, 0), Vector3(2.2, 0.08, 1.6), bronce)
	u.box(estrado, Vector3(0, 0.8, 0.705), Vector3(1.4, 0.5, 0.02), u.mat(Color(0.1, 0.25, 0.24), 0.3, 0.0, Color(0.15, 0.9, 0.75), 0.35))
	_bloque(Vector3(0, 0.7, Z_ALTAR), Vector3(4.0, 1.4, 3.6))
	# Vasos canopos en las esquinas del estrado.
	var barro := u.mat(Color(0.5, 0.36, 0.2), 0.85)
	for sx in [-1.25, 1.25]:
		for sz in [-1.05, 1.05]:
			var p := Vector3(float(sx), 0.4, Z_ALTAR + float(sz))
			u.cyl(self, p + Vector3(0, 0.22, 0), 0.1, 0.13, 0.44, barro, Vector3.ZERO, 10)
			u.sphere(self, p + Vector3(0, 0.5, 0), 0.1, bronce, Vector3(1, 0.9, 1))
	var hoja := hoja_papel(estrado, Vector3(0.72, 1.29, 0.35), -12.0, Vector2(0.35, 0.25))
	var cuerpo := "[b]REGISTRO DE LA CRIPTA[/b]\n\n"
	cuerpo += "Los cuatro fragmentos no son un tesoro: son las piezas de un sello. Este altar está exactamente debajo del Pedestal de Sellado; la luz que baja por el pozo es la de la reliquia.\n\n"
	cuerpo += "La estatua de Anubis guarda la entrada al recinto y reaccionará cuando el amuleto vuelva a estar completo.\n\n"
	cuerpo += "Las momias protegen el último fragmento. Para salir: el pasillo del sótano y la escalera de emergencia, que sube al vestíbulo."
	nota(hoja, "Leer registro de la cripta", "Registro de la cripta", cuerpo, "papel", "— Archivo del museo", hoja)


func _pozo_de_luz(bronce: Material) -> void:
	# Pozo de sillares que sube hacia la Sala Egipcia; arriba brilla el mismo turquesa de la reliquia.
	var piedra := u.stone(Color(0.22, 0.21, 0.2), 0.3)
	var alto := 2.4
	var y := ALTURA + alto * 0.5
	u.box(self, Vector3(-POZO - 0.1, y, Z_ALTAR), Vector3(0.2, alto, POZO * 2.0 + 0.4), piedra)
	u.box(self, Vector3(POZO + 0.1, y, Z_ALTAR), Vector3(0.2, alto, POZO * 2.0 + 0.4), piedra)
	u.box(self, Vector3(0, y, Z_ALTAR - POZO - 0.1), Vector3(POZO * 2.0, alto, 0.2), piedra)
	u.box(self, Vector3(0, y, Z_ALTAR + POZO + 0.1), Vector3(POZO * 2.0, alto, 0.2), piedra)
	var turquesa := u.mat(Color(0.05, 0.3, 0.28), 0.3, 0.0, Color(0.2, 1.0, 0.85), 2.2)
	u.box(self, Vector3(0, ALTURA + alto - 0.05, Z_ALTAR), Vector3(POZO * 2.0, 0.1, POZO * 2.0), turquesa)
	for k in 5:
		u.box(self, Vector3(-POZO + 0.27 * float(k + 1), ALTURA + 0.06, Z_ALTAR), Vector3(0.04, 0.05, POZO * 2.0), bronce)
	var luz := u.omni(self, Vector3(0, ALTURA - 0.25, Z_ALTAR), Color(0.25, 1.0, 0.85), 1.0, 6.5)
	luz_fija(luz)
	parpadear(luz, 1.4)
	var obj := u.node3d(self, "PozoDeLuz", Vector3(0, 2.4, Z_ALTAR + 1.9))
	examinar(obj, "Mirar el pozo de luz", "Un pozo de piedra sube por el techo. Arriba está la Sala Egipcia: ese brillo turquesa es el Pedestal de Sellado, justo encima del altar.")
	# Polvo suspendido en el haz.
	var polvo := CPUParticles3D.new()
	polvo.name = "PolvoPozo"
	polvo.position = Vector3(0, 2.4, Z_ALTAR)
	polvo.amount = 36
	polvo.lifetime = 7.0
	polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	polvo.emission_box_extents = Vector3(0.75, 2.2, 0.75)
	polvo.gravity = Vector3(0, -0.02, 0)
	polvo.initial_velocity_min = 0.01
	polvo.initial_velocity_max = 0.05
	polvo.scale_amount_min = 0.6
	polvo.scale_amount_max = 1.2
	var mota := QuadMesh.new()
	mota.size = Vector2(0.025, 0.025)
	var m_mota := StandardMaterial3D.new()
	m_mota.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_mota.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m_mota.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_mota.albedo_color = Color(0.6, 1.0, 0.9, 0.55)
	mota.material = m_mota
	polvo.mesh = mota
	add_child(polvo)


func _luces(bronce: Material) -> void:
	var llama := u.mat(Color(0.67, 0.31, 0.12), 0.5, 0.0, Color(1.0, 0.35, 0.06), 1.6)
	# Braseros a los lados del altar (luz calida principal).
	for lado in [-1.0, 1.0]:
		var p := Vector3(float(lado) * 2.9, 0, Z_ALTAR + 2.4)
		var b := u.node3d(self, "Brasero", p)
		for k in 3:
			var pata := u.cyl(b, Vector3(0, 0.45, 0), 0.025, 0.03, 0.95, bronce)
			pata.rotation_degrees = Vector3(10.0, float(k) * 120.0, 0)
		u.cyl(b, Vector3(0, 0.95, 0), 0.38, 0.22, 0.22, bronce, Vector3.ZERO, 14)
		u.sphere(b, Vector3(0, 1.1, 0), 0.24, llama, Vector3(1.0, 0.7, 1.0))
		var luz := u.omni(b, Vector3(0, 1.45, 0), Color(1.0, 0.48, 0.18), 1.25, 7.5)
		luz_fija(luz)
		parpadear(luz, 9.0)
		_bloque(p + Vector3(0, 0.7, 0), Vector3(0.8, 1.4, 0.8))
	# Antorchas a ambos lados de la brecha: se ven desde el pasillo y marcan la entrada.
	for lado in [-1.0, 1.0]:
		var a := u.node3d(self, "AntorchaEntrada", Vector3(float(lado) * 2.7, 2.2, 30.62))
		u.box(a, Vector3(0, 0, 0), Vector3(0.12, 0.3, 0.12), bronce)
		u.cyl(a, Vector3(0, 0.25, -0.12), 0.05, 0.035, 0.45, u.wood(), Vector3(-25, 0, 0))
		u.sphere(a, Vector3(0, 0.5, -0.24), 0.1, llama, Vector3(0.8, 1.4, 0.8))
		var luz := u.omni(a, Vector3(0, 0.55, -0.45), Color(1.0, 0.45, 0.16), 0.8, 6.0)
		luz_fija(luz)
		parpadear(luz, 11.0)
	# Dos lamparas de aceite colgadas sobre el eje: islas de luz entre las columnas.
	for z_l in [14.0, 24.0]:
		var z: float = z_l
		u.cyl(self, Vector3(0, ALTURA - 0.55, z), 0.012, 0.012, 1.1, u.dark())
		var lampara := u.node3d(self, "LamparaColgante", Vector3(0, ALTURA - 1.2, z))
		u.cyl(lampara, Vector3(0, 0, 0), 0.26, 0.12, 0.16, bronce, Vector3.ZERO, 12)
		u.sphere(lampara, Vector3(0, 0.12, 0), 0.08, llama, Vector3(0.8, 1.3, 0.8))
		var luz_c := u.omni(lampara, Vector3(0, -0.15, 0), Color(1.0, 0.55, 0.25), 0.75, 7.0)
		luz_fija(luz_c)
		parpadear(luz_c, 5.0)
	# Apliques tenues en los pilares laterales: siluetas de los sarcofagos sin aclarar la sala.
	for datos in [[-10.0, 11.0, 1.0], [-10.0, 25.0, 1.0], [10.0, 18.0, -1.0], [10.0, 11.0, -1.0], [10.0, 25.0, -1.0]]:
		var d: Array = datos
		var s: float = d[2]
		var ap := u.node3d(self, "ApliqueCripta", Vector3(float(d[0]), 2.6, float(d[1])))
		u.box(ap, Vector3(s * 0.05, 0, 0), Vector3(0.24, 0.1, 0.18), bronce)
		u.sphere(ap, Vector3(s * 0.2, 0.06, 0), 0.08, llama, Vector3(0.8, 1.4, 0.8))
		luz_fija(u.omni(ap, Vector3(s * 0.35, 0.05, 0), Color(1.0, 0.52, 0.24), 0.6, 5.5))


# ---------------------------------------------------------------- momias y fragmento

func _crear_momia(nombre: String, pos: Vector3, vendaje: Material, sombra: Material, rapidez: float) -> void:
	var enemigo := EstatuaEnemiga.new()
	enemigo.name = nombre
	enemigo.tipo = "MOMIA"
	enemigo.velocidad = rapidez
	enemigo.distancia_aviso = 7.5
	enemigo.region = region_momias
	enemigo.position = pos
	enemigo.add_to_group("wake_cripta")
	enemigo.set_meta("enemy_type", "MOMIA")
	enemigo.set_meta("activar_por_cercania", true)
	enemigo.set_meta("distancia_activacion", 12.0)
	add_child(enemigo)
	var visual := Node3D.new()
	visual.name = "Visual"
	enemigo.add_child(visual)
	# Envoltura de tela con silueta encorvada, piezas de venda y brazos extendidos.
	u.cyl(visual, Vector3(0, 0.91, 0), 0.25, 0.36, 0.95, sombra, Vector3.ZERO, 10)
	u.sphere(visual, Vector3(0, 1.43, 0.02), 0.23, vendaje, Vector3(0.9, 1.1, 0.86))
	u.cyl(visual, Vector3(0, 0.28, -0.05), 0.19, 0.24, 0.48, sombra, Vector3.ZERO, 9)
	for y_value in [0.52, 0.72, 0.92, 1.12, 1.31]:
		var y: float = float(y_value)
		var faja := u.cyl(visual, Vector3(0, y, 0), 0.29 - (y - 0.52) * 0.08, 0.30 - (y - 0.52) * 0.08, 0.075, vendaje, Vector3.ZERO, 10)
		faja.rotation_degrees.y = 8.0 if int(y * 100.0) % 2 == 0 else -8.0
	for lado in [-1.0, 1.0]:
		u.cyl(visual, Vector3(lado * 0.38, 1.0, 0.08), 0.12, 0.10, 0.66, sombra, Vector3(0, 0, lado * 48.0), 9)
		u.cyl(visual, Vector3(lado * 0.56, 0.73, 0.12), 0.085, 0.07, 0.53, vendaje, Vector3(0, 0, lado * -22.0), 9)
		for i in 3:
			u.box(visual, Vector3(lado * (0.55 + i * 0.014), 0.46, 0.22 + i * 0.045), Vector3(0.035, 0.48, 0.035), vendaje, false, Vector3(0, 0, lado * 5.0))
	# Ojos hundidos bajo las vendas: se iluminan cuando la momia empieza a avanzar.
	var ojos := u.mat(Color(0.33, 0.012, 0.004), 0.18, 0.0, Color(1.0, 0.015, 0.002), 0.0)
	for lado in [-1.0, 1.0]:
		u.sphere(visual, Vector3(lado * 0.09, 1.48, 0.19), 0.038, ojos)
	visual.set_meta("ojos", [ojos])


func _fragmento4(vendaje: Material, bronce: Material) -> void:
	# El fragmento descansa sobre el altar, bajo el pozo de luz.
	var pieza := u.node3d(self, "Fragmento4", Vector3(0, 1.32, Z_ALTAR), -14.0)
	u.box(pieza, Vector3.ZERO, Vector3(0.25, 0.06, 0.18), vendaje)
	var glifo := u.mat(Color(0.12, 0.08, 0.03), 0.32, 0.0, Color(1.0, 0.49, 0.1), 2.0)
	u.box(pieza, Vector3(0, 0.034, 0), Vector3(0.04, 0.008, 0.13), glifo)
	luz_fija(u.omni(pieza, Vector3(0, 0.3, 0), Color(1.0, 0.42, 0.12), 0.82, 4.2))
	pickup(pieza, "Tomar el cuarto fragmento", "fragmento", "Fragmento del amuleto (4/4). Ya puedes reunir las cuatro piezas en el pedestal de la Sala Egipcia.", 1, Callable(self, "_tomo_fragmento4"), Vector3(0, 0.1, 0))


func _tomo_fragmento4() -> void:
	estado.poner_flag("frag4")
	estado.poner_flag("piso4_fragmento_obtenido")
	Sfx.tocar("golpe")
	estado.mensaje.emit("El amuleto está completo. Sube por la escalera de emergencia al vestíbulo y llévalo al pedestal de la Sala Egipcia.")
