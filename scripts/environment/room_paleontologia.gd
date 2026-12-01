extends "res://scripts/environment/room_base.gd"

## PISO 3: Pabellon de Paleontologia y Boveda de Contencion (nodo en y = 18; x/z del mundo).
## La lamina del microscopio revela el orden de los tres sellos: craneo, costillas y cola.
##
## Recorrido: se entra por el este (torre desde la Galeria, z 8-11) y el esqueleto del T. rex,
## bajo el lucernario, ocupa el eje. Al oeste, el laboratorio de la doctora (mampara de vidrio).
## Al norte, la Boveda de Contencion: un recinto cerrado (muros, techo y reja) con las tres placas
## en su fachada. La salida de emergencia (noreste, x 4.4-6.0) baja al vestibulo y al sotano;
## su cerrojo lo controla room_sotano.gd.

const EstatuaEnemiga = preload("res://scripts/enemies/estatua_enemiga.gd")
const RAPTOR_BLEND := "res://assets/enemies/velociraptor.blend"

const X0 := -9.0
const X1 := 9.0
const Z0 := 3.5
const Z1 := 30.5
const ALTURA := 5.6
# Region global X/Z: cubre el pabellón completo, no solo el centro del esqueleto.
const REGION_FOSIL := Rect2(-8.5, 3.8, 17.0, 26.0)
const SECUENCIA_SEGURO := [0, 1, 2]
const Z_REX := 10.6
const Z_BOVEDA := 21.8
const X_BOVEDA := 3.9
const ALTO_BOVEDA := 4.2
const SALIDA_A := 4.4
const SALIDA_B := 6.0

var _progreso_seguro := 0
var _reja_boveda: MeshInstance3D
var _ojos_fosil: Array[StandardMaterial3D] = []


func build() -> void:
	var piedra := u.stone(Color(0.35, 0.39, 0.46), 0.34)
	var oscuro := u.stone(Color(0.13, 0.16, 0.21), 0.36)
	var laton := u.gold()
	var hueso := u.mat(Color(0.72, 0.66, 0.51), 0.82)
	var hueso_sombra := u.mat(Color(0.36, 0.32, 0.25), 0.9)

	u.box(self, Vector3(0, -0.25, 17.0), Vector3(19.0, 0.5, 28.0), u.marble(Color(0.30, 0.34, 0.40), 0.16), true, Vector3.ZERO, "PisoPaleontologia")
	u.box(self, Vector3(0, ALTURA + 0.2, 17.0), Vector3(19.0, 0.4, 28.0), oscuro, true, Vector3.ZERO, "TechoPaleontologia")
	wall_z(-9.25, Z0, Z1, 0.5, ALTURA, piedra)
	# Vano ancho y a ras de suelo para recibir el rellano de la escalera sin un borde que bloquee el paso.
	wall_z(9.25, Z0, Z1, 0.5, ALTURA, piedra, [{"a": 8.0, "b": 11.0, "h": 3.0}])
	wall_x(Z0, X0, X1, 0.5, ALTURA, piedra)
	# Salida de emergencia en el muro norte, fuera de la boveda (la puerta la crea room_sotano.gd).
	wall_x(Z1, X0, X1, 0.5, ALTURA, piedra, [{"a": SALIDA_A, "b": SALIDA_B, "h": 2.4}])
	zocalo_z(X0, 1.0, Z0, Z1, [], 1.0)
	zocalo_z(X1, -1.0, Z0, Z1, [{"a": 8.0, "b": 11.0}], 1.0)
	zocalo_x(Z0, 1.0, X0, X1, [], 1.0)
	zocalo_x(Z1, -1.0, X0, X1, [{"a": SALIDA_A - 0.1, "b": SALIDA_B + 0.1}], 1.0)
	_friso(laton)
	_pilastras(piedra, laton)
	_techo_y_lucernario(laton)
	_luces(laton)
	_senaletica_y_recorrido(laton)
	_gran_esqueleto(hueso, hueso_sombra, laton)
	_vitrinas_murales(laton)
	_laboratorio(laton)
	_replicas(hueso, hueso_sombra, laton)
	_seguro_boveda(piedra, laton)
	_crear_fosil(hueso, hueso_sombra, "FosilRaptor", Vector3(0.0, 0.0, 14.0))
	_crear_fosil(hueso, hueso_sombra, "FosilRaptorOeste", Vector3(-4.6, 0.0, 18.0))
	_crear_fosil(hueso, hueso_sombra, "FosilRaptorEste", Vector3(4.6, 0.0, 8.8))
	_fragmento(hueso, laton)


## Colision invisible: volumenes bajos (zocalos, bancas) que las criaturas deben rodear.
func _bloque(pos: Vector3, tam: Vector3) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.position = pos
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tam
	cs.shape = forma
	cuerpo.add_child(cs)
	add_child(cuerpo)


## Cilindro entre dos puntos (huesos, varillas). r_a en "a", r_b en "b".
func _hueso(padre: Node3D, a: Vector3, b: Vector3, r_a: float, r_b: float, m: Material) -> MeshInstance3D:
	var d := b - a
	var largo := d.length()
	var mi := u.cyl(padre, (a + b) * 0.5, r_b, r_a, largo, m, Vector3.ZERO, 8)
	var dir := d / largo
	if dir.dot(Vector3.UP) < -0.9999:
		mi.basis = Basis(Vector3.RIGHT, PI)
	else:
		mi.basis = Basis(Quaternion(Vector3.UP, dir))
	return mi


# ---------------------------------------------------------------- estructura

func _friso(laton: Material) -> void:
	var friso := u.mat(Color(0.08, 0.12, 0.17), 0.8)
	for lado in [[X0 + 0.03, 90.0], [X1 - 0.03, -90.0]]:
		var panel := u.node3d(self, "FrisoFosiles", Vector3(float(lado[0]), 4.65, 17.0), float(lado[1]))
		u.box(panel, Vector3.ZERO, Vector3(26.4, 0.42, 0.04), friso)
		u.box(panel, Vector3(0, 0.23, 0.02), Vector3(26.4, 0.045, 0.05), laton)
		u.box(panel, Vector3(0, -0.23, 0.02), Vector3(26.4, 0.045, 0.05), laton)


func _pilastras(piedra: Material, laton: Material) -> void:
	# Ritmo de pilastras que deja libres la entrada este (z 8-11) y las vitrinas murales.
	for lado in [-1.0, 1.0]:
		var x: float = float(lado) * 8.82
		for z in [5.5, 13.0, 20.5, 28.0]:
			u.box(self, Vector3(x, 2.1, float(z)), Vector3(0.24, 4.2, 0.34), piedra)
			u.box(self, Vector3(x, 0.16, float(z)), Vector3(0.38, 0.22, 0.48), laton)
			u.box(self, Vector3(x, 4.18, float(z)), Vector3(0.42, 0.18, 0.52), laton)


func _techo_y_lucernario(laton: Material) -> void:
	# Vigas en cuadricula: el techo deja de ser una losa plana y oscura.
	var viga := u.stone(Color(0.2, 0.23, 0.28), 0.34)
	for z in [7.5, 13.0, 18.5, 24.0]:
		u.box(self, Vector3(0, ALTURA - 0.1, float(z)), Vector3(18.0, 0.22, 0.35), viga)
	for x in [-6.2, 6.2]:
		u.box(self, Vector3(float(x), ALTURA - 0.1, 17.0), Vector3(0.35, 0.22, 26.5), viga)
	# Lucernario sobre el esqueleto: la luna lo recorta desde arriba.
	var marco := u.metal(Color(0.16, 0.17, 0.19))
	var cristal := u.mat(Color(0.16, 0.26, 0.45), 0.1, 0.0, Color(0.32, 0.48, 0.9), 0.7)
	var lx := 4.6
	var lz := 2.4
	u.box(self, Vector3(0, ALTURA - 0.015, Z_REX), Vector3(lx, 0.02, lz), cristal)
	for k in 5:
		u.box(self, Vector3(-lx * 0.5 + float(k) * lx / 4.0, ALTURA - 0.04, Z_REX), Vector3(0.07, 0.06, lz), marco)
	for k in 3:
		u.box(self, Vector3(0, ALTURA - 0.04, Z_REX - lz * 0.5 + float(k) * lz / 2.0), Vector3(lx, 0.06, 0.07), marco)
	luz_fija(u.spot(self, Vector3(0, ALTURA - 0.1, Z_REX), Vector3(-90, 0, 0), Color(0.58, 0.7, 1.0), 1.8, 9.0, 40.0))


func _luces(laton: Material) -> void:
	# Rieles de museo con focos alternados: relleno frio y acentos calidos en las piezas.
	var vidrio_azul := u.mat(Color(0.22, 0.42, 0.68), 0.6, 0.0, Color(0.14, 0.34, 0.72), 0.55)
	var vidrio_calido := u.mat(Color(0.64, 0.43, 0.20), 0.5, 0.0, Color(0.9, 0.42, 0.12), 0.45)
	for lado in [-1.0, 1.0]:
		var x: float = float(lado) * 3.2
		u.box(self, Vector3(x, ALTURA - 0.3, 17.0), Vector3(0.1, 0.1, 22.0), laton)
		for indice in range(3):
			var z: float = 9.0 + float(indice) * 8.0
			var lampara := u.node3d(self, "ProyectorMuseo", Vector3(x, ALTURA - 0.5, z))
			var cristal_l: Material = vidrio_azul if indice % 2 == 0 else vidrio_calido
			u.box(lampara, Vector3(0, 0.08, 0), Vector3(0.5, 0.16, 0.42), laton)
			u.box(lampara, Vector3(0, -0.02, 0), Vector3(0.36, 0.04, 0.3), cristal_l)
			var tono: Color = Color(0.60, 0.74, 1.0) if indice % 2 == 0 else Color(1.0, 0.68, 0.38)
			luz_fija(u.spot(lampara, Vector3(0, -0.06, 0), Vector3(-90, 0, 0), tono, 1.45, 9.0, 54.0))


func _senaletica_y_recorrido(laton: Material) -> void:
	# Rotulo grande en el muro oeste: es lo primero que se ve al entrar desde la torre.
	var placa := u.node3d(self, "PlacaPabellon", Vector3(X0 + 0.04, 3.55, Z_REX), 90.0)
	u.box(placa, Vector3.ZERO, Vector3(4.4, 0.66, 0.05), u.wood())
	u.box(placa, Vector3(0, 0.35, 0.01), Vector3(4.5, 0.04, 0.06), laton)
	u.box(placa, Vector3(0, -0.35, 0.01), Vector3(4.5, 0.04, 0.06), laton)
	u.text3d(placa, "PABELLÓN DE PALEONTOLOGÍA", Vector3(0, 0, 0.035), 0.0, 48, Color(0.9, 0.78, 0.5), 0.004)
	# Camino de pizarra: entrada -> esqueleto -> boveda.
	var pizarra := u.stone(Color(0.14, 0.15, 0.17), 0.3)
	u.box(self, Vector3(6.45, 0.006, 9.5), Vector3(5.1, 0.012, 1.1), pizarra)
	u.box(self, Vector3(0, 0.006, (12.95 + Z_BOVEDA - 0.25) * 0.5), Vector3(1.3, 0.012, Z_BOVEDA - 0.25 - 12.95), pizarra)
	for z_b in [8.95, 10.05]:
		u.box(self, Vector3(6.45, 0.01, float(z_b)), Vector3(5.1, 0.014, 0.04), laton)
	# Atril de bienvenida junto a la entrada (cuenta la historia del pabellon).
	var atril := u.node3d(self, "AtrilBienvenida", Vector3(6.9, 0, 6.3), 90.0)
	u.box(atril, Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12), u.metal(Color(0.15, 0.15, 0.17)), true)
	var tabla := u.box(atril, Vector3(0, 1.15, 0.05), Vector3(0.75, 0.5, 0.04), u.mat(Color(0.82, 0.76, 0.6), 0.9))
	tabla.rotation_degrees.x = -30.0
	var texto := "[b]PABELLÓN DE PALEONTOLOGÍA[/b]\n\n"
	texto += "Del Paleozoico al Cretácico: amonites, peces de los mares interiores y el gran T. rex del museo, reconstruido a partir de 61 piezas originales.\n\n"
	texto += "La [b]Bóveda de Contención[/b] (al fondo) guarda las piezas que no pueden exhibirse. Su acceso responde a una secuencia de placas óseas.\n\n"
	texto += "En caso de emergencia: escalera de evacuación en la esquina noreste. Baja al vestíbulo."
	nota(tabla, "Leer panel de bienvenida", "Pabellón de Paleontología", texto, "papel", "", tabla, Callable(), 3.0, Vector3.ZERO, false)
	# Banca frente al esqueleto.
	var banca := u.node3d(self, "Banca", Vector3(0, 0, 5.4))
	u.box(banca, Vector3(0, 0.42, 0), Vector3(2.6, 0.08, 0.55), u.wood_light())
	for sx in [-1.1, 1.1]:
		u.box(banca, Vector3(float(sx), 0.2, 0), Vector3(0.1, 0.4, 0.5), u.metal(Color(0.15, 0.15, 0.17)))
	_bloque(Vector3(0, 0.6, 5.4), Vector3(2.6, 1.2, 0.55))
	# Salida de emergencia: letrero verde y plano de evacuacion.
	var verde := u.mat(Color(0.05, 0.3, 0.12), 0.5, 0.0, Color(0.15, 1.0, 0.4), 1.4)
	var zs := Z1 - 0.27
	u.box(self, Vector3((SALIDA_A + SALIDA_B) * 0.5, 2.75, zs), Vector3(0.9, 0.28, 0.06), verde)
	u.text3d(self, "SALIDA", Vector3((SALIDA_A + SALIDA_B) * 0.5, 2.75, zs - 0.035), 180.0, 40, Color(0.9, 1.0, 0.92), 0.0035)
	luz_fija(u.omni(self, Vector3((SALIDA_A + SALIDA_B) * 0.5, 2.6, zs - 0.4), Color(0.2, 1.0, 0.45), 0.35, 3.5))
	var plano := u.node3d(self, "PlanoEvacuacion", Vector3(X_BOVEDA + 0.03, 1.6, 28.6), 90.0)
	u.box(plano, Vector3.ZERO, Vector3(0.7, 0.5, 0.02), u.mat(Color(0.85, 0.85, 0.8), 0.9))
	u.box(plano, Vector3(0, 0.21, 0.012), Vector3(0.7, 0.08, 0.005), u.mat(Color(0.1, 0.5, 0.2), 0.8))
	var cuerpo := "[b]PLANO DE EVACUACIÓN — PISO 3[/b]\n\n"
	cuerpo += "Usted está aquí: Pabellón de Paleontología.\n\n"
	cuerpo += "Escalera de emergencia (esquina noreste) → [b]PB: vestíbulo[/b], junto a las puertas principales.\n"
	cuerpo += "El acceso al piso 2 por esta escalera está [b]clausurado[/b].\n"
	cuerpo += "Nivel inferior: [b]sótano técnico[/b] (solo personal de mantenimiento).\n\n"
	cuerpo += "[i]Las puertas se bloquean automáticamente cuando la Bóveda de Contención está sellada.[/i]"
	nota(plano, "Leer plano de evacuación", "Plano de evacuación", cuerpo, "papel", "", plano, Callable(), 3.0, Vector3.ZERO, false)


# ---------------------------------------------------------------- esqueleto central

func _gran_esqueleto(hueso: Material, sombra: Material, laton: Material) -> void:
	var zocalo := u.node3d(self, "ZocaloTRex", Vector3(0, 0, Z_REX))
	u.box(zocalo, Vector3(0, 0.25, 0), Vector3(6.4, 0.5, 3.4), u.stone(Color(0.22, 0.25, 0.3), 0.32))
	u.box(zocalo, Vector3(0, 0.51, 0), Vector3(6.5, 0.04, 3.5), laton)
	_bloque(Vector3(0, 0.7, Z_REX), Vector3(6.4, 1.4, 3.4))
	var rotulo := u.node3d(zocalo, "RotuloTRex", Vector3(3.21, 0.27, 0), 90.0)
	u.box(rotulo, Vector3.ZERO, Vector3(2.4, 0.34, 0.02), laton)
	u.text3d(rotulo, "TYRANNOSAURUS REX · RECONSTRUCCIÓN", Vector3(0, 0, 0.015), 0.0, 22, Color(0.12, 0.08, 0.03), 0.0028)
	# Postes con cordon alrededor del zocalo (decorativos).
	var poste := u.metal(Color(0.62, 0.5, 0.22))
	var cordon := u.mat(Color(0.4, 0.05, 0.06), 0.8)
	var esquinas := [Vector2(-3.8, -2.3), Vector2(0, -2.3), Vector2(3.8, -2.3), Vector2(3.8, 2.3), Vector2(0, 2.3), Vector2(-3.8, 2.3)]
	for p in esquinas:
		var e: Vector2 = p
		u.cyl(zocalo, Vector3(e.x, 0.48, e.y), 0.03, 0.03, 0.96, poste)
		u.cyl(zocalo, Vector3(e.x, 0.02, e.y), 0.14, 0.16, 0.04, poste)
		u.sphere(zocalo, Vector3(e.x, 0.98, e.y), 0.045, poste)
	for k in esquinas.size():
		var a: Vector2 = esquinas[k]
		var b: Vector2 = esquinas[(k + 1) % esquinas.size()]
		if absf(a.x - b.x) > 0.1 and absf(a.y - b.y) < 0.1:
			u.box(zocalo, Vector3((a.x + b.x) * 0.5, 0.86, a.y), Vector3(absf(b.x - a.x), 0.035, 0.035), cordon)
		elif absf(a.y - b.y) > 0.1:
			u.box(zocalo, Vector3(a.x, 0.86, (a.y + b.y) * 0.5), Vector3(0.035, 0.035, absf(b.y - a.y)), cordon)

	var rex := u.node3d(self, "EsqueletoTRex", Vector3(0, 0.53, Z_REX))
	var varilla := u.metal(Color(0.12, 0.12, 0.13))
	# Columna vertebral: de la punta de la cola (oeste) al cuello (este).
	var columna: Array[Vector2] = [
		Vector2(-3.7, 1.05), Vector2(-3.25, 1.25), Vector2(-2.8, 1.47), Vector2(-2.35, 1.7), Vector2(-1.9, 1.93),
		Vector2(-1.45, 2.13), Vector2(-1.0, 2.3), Vector2(-0.55, 2.42), Vector2(-0.1, 2.47), Vector2(0.35, 2.45),
		Vector2(0.8, 2.38), Vector2(1.2, 2.3), Vector2(1.55, 2.36), Vector2(1.85, 2.52), Vector2(2.1, 2.7), Vector2(2.3, 2.84),
	]
	for i in columna.size():
		var p := columna[i]
		var t := float(i) / float(columna.size() - 1)
		var r := lerpf(0.055, 0.14, minf(t / 0.5, 1.0)) if t < 0.55 else lerpf(0.14, 0.1, (t - 0.55) / 0.45)
		u.sphere(rex, Vector3(p.x, p.y, 0), r, hueso, Vector3(1.0, 0.85, 0.9))
		if i > 0:
			var q := columna[i - 1]
			_hueso(rex, Vector3(q.x, q.y, 0), Vector3(p.x, p.y, 0), r * 0.55, r * 0.55, sombra)
		if i >= 3 and i <= 12:
			var alto := 0.16 + 0.16 * (1.0 - absf(float(i) - 7.5) / 4.5)
			u.box(rex, Vector3(p.x, p.y + r + alto * 0.5 - 0.03, 0), Vector3(0.05, alto, 0.12), hueso)
	# Cadera.
	for sz in [-0.16, 0.16]:
		var ilion := u.box(rex, Vector3(-0.45, 2.28, float(sz)), Vector3(1.1, 0.38, 0.06), hueso)
		ilion.rotation_degrees.z = 4.0
		_hueso(rex, Vector3(-0.2, 2.1, float(sz) * 0.75), Vector3(0.3, 1.3, float(sz) * 0.5), 0.06, 0.08, hueso)
		_hueso(rex, Vector3(-0.65, 2.1, float(sz) * 0.75), Vector3(-1.05, 1.5, float(sz) * 0.4), 0.06, 0.04, hueso)
	u.sphere(rex, Vector3(0.32, 1.26, 0), 0.12, hueso, Vector3(1.6, 0.7, 1.0))
	# Patas traseras.
	for lado in [-1.0, 1.0]:
		var z: float = float(lado) * 0.34
		_hueso(rex, Vector3(-0.45, 2.15, z), Vector3(0.05, 1.25, z), 0.1, 0.085, hueso)
		u.sphere(rex, Vector3(0.05, 1.25, z), 0.1, hueso)
		_hueso(rex, Vector3(0.05, 1.25, z), Vector3(-0.35, 0.42, z), 0.075, 0.06, hueso)
		u.sphere(rex, Vector3(-0.35, 0.42, z), 0.07, hueso)
		_hueso(rex, Vector3(-0.35, 0.42, z), Vector3(-0.05, 0.08, z), 0.055, 0.045, hueso)
		for dedo in [-0.12, 0.0, 0.12]:
			var punta := Vector3(0.32, 0.03, z + float(dedo))
			_hueso(rex, Vector3(-0.05, 0.08, z), punta, 0.035, 0.02, hueso)
			_hueso(rex, punta, punta + Vector3(0.1, -0.02, 0), 0.02, 0.003, sombra)
	# Costillas: arcos de dos segmentos por lado entre cadera y hombros.
	for x_c in [-0.3, 0.0, 0.3, 0.6, 0.9, 1.15]:
		var x: float = x_c
		var ys := 2.44 - absf(x - 0.2) * 0.08
		var f := 1.0 - absf(x - 0.45) * 0.32
		for lado in [-1.0, 1.0]:
			var s: float = lado
			var a := Vector3(x, ys - 0.06, s * 0.08)
			var b := Vector3(x + 0.05, ys - 0.48 * f, s * 0.44 * f)
			var c := Vector3(x + 0.16, ys - 1.0 * f, s * 0.2 * f)
			_hueso(rex, a, b, 0.032, 0.028, hueso)
			_hueso(rex, b, c, 0.028, 0.018, hueso)
	# Brazos cortos y escapulas.
	for lado in [-1.0, 1.0]:
		var z: float = float(lado) * 0.3
		var esc := u.box(rex, Vector3(1.0, 2.15, z), Vector3(0.55, 0.08, 0.05), hueso)
		esc.rotation_degrees.z = -35.0
		_hueso(rex, Vector3(1.15, 2.0, z), Vector3(1.35, 1.72, z * 1.15), 0.035, 0.03, hueso)
		_hueso(rex, Vector3(1.35, 1.72, z * 1.15), Vector3(1.55, 1.64, z * 1.1), 0.028, 0.022, hueso)
		for g in 2:
			var base := Vector3(1.55, 1.64, z * 1.1 + (float(g) - 0.5) * 0.05)
			_hueso(rex, base, base + Vector3(0.09, -0.05, 0), 0.015, 0.002, sombra)
	# Craneo con mandibula entreabierta.
	var craneo := u.node3d(rex, "CraneoTRex", Vector3(2.35, 2.86, 0))
	craneo.rotation_degrees.z = -10.0
	var oscuro := u.mat(Color(0.05, 0.04, 0.035), 1.0)
	u.box(craneo, Vector3(0.2, 0.05, 0), Vector3(0.62, 0.46, 0.44), hueso)
	u.box(craneo, Vector3(0.85, -0.02, 0), Vector3(0.78, 0.3, 0.3), hueso)
	u.box(craneo, Vector3(0.25, 0.28, 0), Vector3(0.42, 0.08, 0.46), sombra)
	for lado in [-1.0, 1.0]:
		var s: float = lado
		u.sphere(craneo, Vector3(0.3, 0.12, s * 0.2), 0.085, oscuro)
		u.box(craneo, Vector3(0.64, 0.03, s * 0.152), Vector3(0.26, 0.12, 0.02), oscuro)
		for k in 7:
			var xd := 0.5 + float(k) * 0.1
			u.cyl(craneo, Vector3(xd, -0.215, s * 0.12), 0.022, 0.0, 0.11, hueso, Vector3.ZERO, 6)
	var mandibula := u.node3d(craneo, "Mandibula", Vector3(0.05, -0.2, 0))
	mandibula.rotation_degrees.z = -14.0
	u.box(mandibula, Vector3(0.55, -0.05, 0), Vector3(1.15, 0.12, 0.28), hueso)
	for lado in [-1.0, 1.0]:
		for k in 6:
			u.cyl(mandibula, Vector3(0.5 + float(k) * 0.1, 0.05, float(lado) * 0.1), 0.0, 0.018, 0.09, hueso, Vector3.ZERO, 6)
	# Armadura de montaje (varillas de acero hasta el zocalo), como en un museo real.
	for datos in [Vector2(-0.45, 2.2), Vector2(1.0, 2.25), Vector2(-2.35, 1.62), Vector2(2.05, 2.55)]:
		var d: Vector2 = datos
		_hueso(rex, Vector3(d.x, 0.0, 0), Vector3(d.x, d.y, 0), 0.025, 0.025, varilla)
		u.box(rex, Vector3(d.x, 0.01, 0), Vector3(0.2, 0.02, 0.2), varilla)


# ---------------------------------------------------------------- vitrinas murales

func _vitrinas_murales(laton: Material) -> void:
	_vitrina_mural(Vector3(X0, 0, 9.25), 90.0, 4.0, 0, "AMONITES · JURÁSICO", laton)
	_vitrina_mural(Vector3(X0, 0, 24.25), 90.0, 4.0, 1, "PECES FÓSILES · CRETÁCICO", laton)
	_vitrina_mural(Vector3(X1, 0, 16.75), -90.0, 4.0, 2, "TRILOBITES · PALEOZOICO", laton)
	_vitrina_mural(Vector3(X1, 0, 24.25), -90.0, 4.0, 3, "VELOCIRAPTOR · GARRAS", laton)


## Vitrina empotrada: mueble bajo, estratos pintados al fondo, vidrio al frente y luz interior.
## El nodo va en la cara del muro y su +z local mira hacia la sala.
func _vitrina_mural(pos: Vector3, rot_y: float, largo: float, tipo: int, rotulo: String, laton: Material) -> void:
	var v := u.node3d(self, "VitrinaMural", pos, rot_y)
	var prof := 1.2
	u.box(v, Vector3(0, 0.45, prof * 0.5), Vector3(largo, 0.9, prof), u.wood(), true)
	u.box(v, Vector3(0, 0.91, prof * 0.5), Vector3(largo + 0.04, 0.03, prof + 0.04), laton)
	# Estratos geologicos al fondo.
	var capas := [[0.35, Color(0.3, 0.24, 0.18)], [0.25, Color(0.55, 0.45, 0.32)], [0.3, Color(0.4, 0.31, 0.22)], [0.2, Color(0.62, 0.54, 0.4)], [0.4, Color(0.34, 0.27, 0.2)]]
	var y := 0.93
	for c in capas:
		var h: float = c[0]
		u.box(v, Vector3(0, y + h * 0.5, 0.03), Vector3(largo - 0.06, h, 0.04), u.mat(c[1] as Color, 0.95))
		y += h
	var vidrio := u.glass()
	u.box(v, Vector3(0, 1.68, prof - 0.02), Vector3(largo, 1.5, 0.03), vidrio, true)
	for sx in [-1.0, 1.0]:
		u.box(v, Vector3(float(sx) * (largo * 0.5 - 0.015), 1.68, prof * 0.5), Vector3(0.03, 1.5, prof - 0.04), vidrio)
	u.box(v, Vector3(0, 2.48, prof * 0.5), Vector3(largo + 0.06, 0.12, prof + 0.04), u.wood())
	var tira := u.mat(Color(0.9, 0.95, 1.0), 0.3, 0.0, Color(0.85, 0.92, 1.0), 1.3)
	u.box(v, Vector3(0, 2.4, prof * 0.75), Vector3(largo - 0.2, 0.025, 0.06), tira)
	# Rotulo en el frente del mueble.
	u.box(v, Vector3(0, 0.62, prof + 0.005), Vector3(1.9, 0.22, 0.01), laton)
	u.text3d(v, rotulo, Vector3(0, 0.62, prof + 0.015), 0.0, 22, Color(0.12, 0.08, 0.03), 0.0026)
	var piedra := u.mat(Color(0.62, 0.56, 0.44), 0.9)
	var fosil := u.mat(Color(0.42, 0.33, 0.22), 0.85)
	match tipo:
		0:
			for datos in [Vector3(-1.1, 1.35, 0.28), Vector3(0.1, 1.5, 0.38), Vector3(1.15, 1.3, 0.22)]:
				var d: Vector3 = datos
				u.box(v, Vector3(d.x, 0.97, 0.5), Vector3(0.2, 0.1, 0.2), u.dark())
				u.cyl(v, Vector3(d.x, (0.97 + d.y) * 0.5, 0.5), 0.015, 0.015, d.y - 0.97, u.dark())
				var am := MeshInstance3D.new()
				var toro := TorusMesh.new()
				toro.inner_radius = d.z * 0.35
				toro.outer_radius = d.z
				am.mesh = toro
				am.material_override = fosil
				am.position = Vector3(d.x, d.y + d.z, 0.5)
				am.rotation_degrees = Vector3(90, 0, 0)
				v.add_child(am)
				u.sphere(v, Vector3(d.x, d.y + d.z, 0.5), d.z * 0.42, piedra, Vector3(1, 1, 0.5))
		1:
			var losa := u.node3d(v, "LosaPeces", Vector3(0, 1.45, 0.45))
			losa.rotation_degrees.x = -15.0
			u.box(losa, Vector3.ZERO, Vector3(2.6, 0.9, 0.08), piedra)
			for datos in [Vector3(-0.6, 0.1, 1.0), Vector3(0.55, -0.15, 0.8)]:
				var d: Vector3 = datos
				u.box(losa, Vector3(d.x, d.y, 0.045), Vector3(0.9 * d.z, 0.025, 0.01), fosil)
				u.sphere(losa, Vector3(d.x + 0.48 * d.z, d.y, 0.045), 0.07 * d.z, fosil, Vector3(1.3, 1, 0.3))
				for k in 7:
					var xk := d.x - 0.35 * d.z + float(k) * 0.1 * d.z
					u.box(losa, Vector3(xk, d.y, 0.045), Vector3(0.015, 0.2 * d.z, 0.01), fosil)
		2:
			u.box(v, Vector3(0, 1.08, 0.5), Vector3(2.8, 0.3, 0.6), piedra)
			for k in 4:
				var x := -1.05 + float(k) * 0.7
				var tri := u.node3d(v, "Trilobite", Vector3(x, 1.25, 0.5), float(k) * 25.0 - 30.0)
				u.sphere(tri, Vector3.ZERO, 0.12, fosil, Vector3(0.9, 0.35, 1.5))
				for s in 5:
					u.box(tri, Vector3(0, 0.035, -0.12 + float(s) * 0.06), Vector3(0.2, 0.012, 0.012), u.dark())
		3:
			var craneo := u.node3d(v, "CraneoRaptor", Vector3(-0.7, 1.35, 0.5), 15.0)
			u.box(craneo, Vector3(0, 0.1, 0), Vector3(0.24, 0.16, 0.5), fosil)
			u.box(craneo, Vector3(0, 0.0, 0.05), Vector3(0.2, 0.05, 0.45), fosil)
			u.box(craneo, Vector3(0, 0.95 - 1.35 + 0.35, 0), Vector3(0.3, 0.08, 0.3), u.dark())
			for k in 3:
				var x := 0.4 + float(k) * 0.45
				var g := u.node3d(v, "GarraRaptor", Vector3(x, 1.3, 0.5), 0.0)
				u.box(g, Vector3(0, -0.35, 0), Vector3(0.14, 0.06, 0.14), u.dark())
				for s in 4:
					var seg := u.box(g, Vector3(0.03 * float(s), float(s) * 0.07, 0), Vector3(0.05 - float(s) * 0.008, 0.08, 0.04), fosil)
					seg.rotation_degrees.z = -float(s) * 18.0


# ---------------------------------------------------------------- laboratorio

func _laboratorio(laton: Material) -> void:
	# Mampara baja de madera con vidrio: se ve hacia la sala mientras se usa el microscopio.
	var xe := -4.6
	var zs := 13.0
	var zn := 20.5
	_mampara(Vector3(xe, 0, zs), Vector3(xe, 0, 15.9), laton)
	_mampara(Vector3(xe, 0, 17.7), Vector3(xe, 0, zn), laton)
	_mampara(Vector3(-8.7, 0, zs), Vector3(xe, 0, zs), laton)
	_mampara(Vector3(-8.7, 0, zn), Vector3(xe, 0, zn), laton)
	u.box(self, Vector3(xe, 2.66, 16.8), Vector3(0.12, 0.12, 1.8), u.metal(Color(0.16, 0.17, 0.19)))
	u.text3d(self, "LABORATORIO · SOLO PERSONAL", Vector3(xe + 0.07, 2.9, 16.8), 90.0, 24, Color(0.85, 0.78, 0.6), 0.003)
	# Mesa de trabajo contra el muro oeste: microscopio, notas y lampara.
	var mesa := u.node3d(self, "MesaAnalisis", Vector3(X0 + 0.45, 0, 16.8), 90.0)
	u.box(mesa, Vector3(0, 0.89, 0), Vector3(5.4, 0.06, 0.9), u.wood_light(), true)
	u.box(mesa, Vector3(0, 0.43, -0.05), Vector3(5.3, 0.86, 0.75), u.wood(), true)
	# Microscopio de inspeccion construido con piezas simples.
	var micro := u.node3d(self, "Microscopio", Vector3(X0 + 0.5, 0.92, 16.4), 90.0)
	u.cyl(micro, Vector3(0, 0.02, 0), 0.16, 0.16, 0.035, laton)
	u.cyl(micro, Vector3(0.0, 0.27, 0.0), 0.055, 0.045, 0.42, u.metal(Color(0.18, 0.22, 0.27)), Vector3(-22, 0, 0))
	u.cyl(micro, Vector3(0.0, 0.46, 0.09), 0.075, 0.065, 0.11, laton, Vector3(-22, 0, 0))
	u.sphere(micro, Vector3(0, 0.16, -0.15), 0.06, u.metal(Color(0.18, 0.22, 0.27)))
	u.box(micro, Vector3(0, 0.05, 0.12), Vector3(0.24, 0.035, 0.34), u.metal(Color(0.2, 0.23, 0.28)))
	reg(micro, "microscopio", "Observar la lámina en el microscopio", {"nodo": micro}, 3.0, Vector3(0, 0.2, 0), micro)
	var d := hoja_papel(self, Vector3(X0 + 0.5, 0.925, 17.35), 82.0, Vector2(0.34, 0.23))
	var texto := "[b]NOTAS DE LABORATORIO — DRA. ELENA TORRES[/b]\n\n"
	texto += "La tarjeta del piso 3 solo permite entrar al pabellón. La reja de contención responde a tres placas óseas, en la fachada de la bóveda.\n\n"
	texto += "Bajo el microscopio, las marcas del auténtico sello aparecen en este orden: [b]cráneo → costillas → cola[/b]. Las réplicas frente a la bóveda no conservan el mismo polvo azul.\n\n"
	texto += "El esqueleto del centro es una reconstrucción; la pieza auténtica está bajo llave, en la bóveda.\n\n"
	texto += "Si la criatura despierta, no dejes que desaparezca de tu vista mientras revisas las muestras."
	nota(d, "Leer notas del laboratorio", "Notas de la Dra. Torres", texto, "papel", "— Elena Torres", d)
	var lampara := u.node3d(self, "LamparaLab", Vector3(X0 + 0.45, 0.92, 15.1))
	lampara_escritorio(lampara, Vector3.ZERO, 0.75)
	# Repisas con frascos de muestras y tablero de corcho.
	var repisa := u.metal(Color(0.2, 0.2, 0.22))
	var colores := [Color(0.3, 0.45, 0.35), Color(0.5, 0.4, 0.2), Color(0.25, 0.35, 0.5), Color(0.55, 0.5, 0.42)]
	for y_r in [1.6, 2.1]:
		var yr: float = y_r
		u.box(self, Vector3(X0 + 0.16, yr, 16.8), Vector3(0.3, 0.03, 5.0), repisa)
		for k in 9:
			var zf := 14.6 + float(k) * 0.52
			var h := 0.16 + float((k * 3 + int(yr * 10.0)) % 4) * 0.03
			u.cyl(self, Vector3(X0 + 0.16, yr + 0.015 + h * 0.5, zf), 0.055, 0.055, h, u.mat(colores[k % colores.size()], 0.3), Vector3.ZERO, 10)
	var corcho := u.node3d(self, "TableroCorcho", Vector3(X0 + 0.03, 3.0, 16.8), 90.0)
	u.box(corcho, Vector3.ZERO, Vector3(2.4, 0.9, 0.03), u.mat(Color(0.55, 0.4, 0.25), 1.0))
	for k in 6:
		var foto := u.box(corcho, Vector3(-0.9 + float(k) * 0.36, 0.1 - float(k % 2) * 0.3, 0.02), Vector3(0.24, 0.3, 0.005), u.mat(Color(0.85, 0.82, 0.72), 0.9))
		foto.rotation_degrees.z = float(k % 3 - 1) * 6.0
	u.text3d(corcho, "¿POLVO AZUL?", Vector3(0.0, -0.36, 0.025), 0.0, 22, Color(0.15, 0.2, 0.55), 0.003)
	# Mesa auxiliar con un hueso bajo una tela y herramientas.
	var aux := escritorio(Vector3(-6.4, 0, 14.25), 0.0, 1.8, 0.9, 0.8)
	u.box(aux, Vector3(0, 0.86, 0), Vector3(1.2, 0.08, 0.55), u.mat(Color(0.75, 0.73, 0.68), 1.0))
	u.cyl(aux, Vector3(0.4, 0.83, 0.25), 0.012, 0.012, 0.22, u.wood_light(), Vector3(0, 0, 80))
	u.box(aux, Vector3(-0.55, 0.81, 0.2), Vector3(0.2, 0.02, 0.06), u.metal(Color(0.5, 0.5, 0.52)))
	silla(Vector3(-6.4, 0, 15.25), 0.0, Color(0.15, 0.17, 0.2))
	# Fluorescente del laboratorio (falla de vez en cuando).
	var tubo := u.mat(Color(0.85, 0.92, 1.0), 0.3, 0.0, Color(0.85, 0.93, 1.0), 1.6)
	u.box(self, Vector3(-6.8, ALTURA - 0.45, 16.8), Vector3(0.3, 0.06, 1.6), tubo)
	u.box(self, Vector3(-6.8, ALTURA - 0.4, 16.8), Vector3(0.36, 0.05, 1.7), u.metal(Color(0.2, 0.2, 0.2)))
	var fluor := u.omni(self, Vector3(-6.8, ALTURA - 1.0, 16.8), Color(0.82, 0.9, 1.0), 0.75, 6.5)
	luz_fija(fluor)
	parpadear(fluor, 8.0, true)


## Mampara de laboratorio entre dos puntos alineados con un eje (x o z).
func _mampara(a: Vector3, b: Vector3, laton: Material) -> void:
	var centro := (a + b) * 0.5
	var largo := (b - a).length()
	var en_x := absf(b.x - a.x) > absf(b.z - a.z)
	var tam_bajo := Vector3(largo, 1.0, 0.12) if en_x else Vector3(0.12, 1.0, largo)
	var tam_vidrio := Vector3(largo, 1.55, 0.03) if en_x else Vector3(0.03, 1.55, largo)
	u.box(self, centro + Vector3(0, 0.5, 0), tam_bajo, u.wood(), true)
	u.box(self, centro + Vector3(0, 1.025, 0), tam_bajo * Vector3(1, 0.05, 1.2), laton)
	u.box(self, centro + Vector3(0, 1.8, 0), tam_vidrio, u.glass(), true)
	u.box(self, centro + Vector3(0, 2.6, 0), Vector3(largo, 0.06, 0.08) if en_x else Vector3(0.08, 0.06, largo), u.metal(Color(0.16, 0.17, 0.19)))
	var n := int(ceil(largo / 1.4))
	for k in n + 1:
		var p := a.lerp(b, float(k) / float(n))
		u.box(self, Vector3(p.x, 1.8, p.z), Vector3(0.05, 1.6, 0.05), u.metal(Color(0.16, 0.17, 0.19)))


# ---------------------------------------------------------------- replicas

func _replicas(hueso: Material, sombra: Material, laton: Material) -> void:
	var base := u.stone(Color(0.3, 0.32, 0.37), 0.35)
	var craneo := u.node3d(self, "CraneoFosil", Vector3(-2.6, 0, 17.2))
	u.box(craneo, Vector3(0, 0.45, 0), Vector3(2.0, 0.9, 1.1), base, true)
	u.box(craneo, Vector3(0, 0.91, 0), Vector3(2.06, 0.03, 1.16), laton)
	u.sphere(craneo, Vector3(0, 1.22, 0.05), 0.34, hueso, Vector3(1.25, 0.72, 0.95))
	u.box(craneo, Vector3(0.38, 1.08, 0.05), Vector3(0.5, 0.18, 0.4), sombra)
	u.text3d(craneo, "RÉPLICA · NO AUTÉNTICO", Vector3(0, 0.6, -0.565), 180.0, 20, Color(0.82, 0.76, 0.6), 0.0028)
	var cadera := u.node3d(self, "ReplicaCadera", Vector3(2.6, 0, 17.2))
	u.box(cadera, Vector3(0, 0.45, 0), Vector3(2.0, 0.9, 1.1), base, true)
	u.box(cadera, Vector3(0, 0.91, 0), Vector3(2.06, 0.03, 1.16), laton)
	u.sphere(cadera, Vector3(0, 1.2, 0), 0.36, hueso, Vector3(1.4, 0.7, 0.65))
	u.text3d(cadera, "RÉPLICA · NO AUTÉNTICA", Vector3(0, 0.6, -0.565), 180.0, 20, Color(0.82, 0.76, 0.6), 0.0028)


# ---------------------------------------------------------------- boveda

func interactuar(it: Dictionary) -> void:
	match String(it.get("tipo", "")):
		"microscopio":
			_observar_microscopio()
		"placa_osea":
			_activar_placa(int(it.get("pieza", -1)))
		_:
			super.interactuar(it)


func _observar_microscopio() -> void:
	estado.mensaje.emit("Ajustas el ocular y dejas de vigilar la sala por un instante...")
	await get_tree().create_timer(1.4).timeout
	estado.mensaje.emit("La muestra autentica revela tres marcas: cráneo, costillas y cola.")


func _seguro_boveda(piedra: Material, laton: Material) -> void:
	# Recinto cerrado por los cuatro lados (el muro norte del pabellon es el fondo) y con techo:
	# solo se entra por la reja. Antes era un muro suelto y se podia rodear.
	var acero := u.metal(Color(0.2, 0.22, 0.25))
	var t := 0.35
	wall_x(Z_BOVEDA, -X_BOVEDA, X_BOVEDA, t, ALTO_BOVEDA, piedra, [{"a": -1.15, "b": 1.15, "h": 2.75}])
	wall_z(-X_BOVEDA + t * 0.5, Z_BOVEDA + t * 0.5, Z1 - 0.25, t, ALTO_BOVEDA, piedra)
	wall_z(X_BOVEDA - t * 0.5, Z_BOVEDA + t * 0.5, Z1 - 0.25, t, ALTO_BOVEDA, piedra)
	u.box(self, Vector3(0, ALTO_BOVEDA + 0.12, (Z_BOVEDA - t * 0.5 + Z1 - 0.25) * 0.5), Vector3(X_BOVEDA * 2.0, 0.24, Z1 - 0.25 - Z_BOVEDA + t * 0.5), acero, true, Vector3.ZERO, "TechoBoveda")
	# Fachada blindada: paneles de acero, remaches y franjas de advertencia alrededor de la reja.
	var zf := Z_BOVEDA - t * 0.5 - 0.02
	u.box(self, Vector3((-X_BOVEDA - 1.15) * 0.5, ALTO_BOVEDA * 0.5, zf), Vector3(X_BOVEDA - 1.15, ALTO_BOVEDA, 0.04), acero)
	u.box(self, Vector3((X_BOVEDA + 1.15) * 0.5, ALTO_BOVEDA * 0.5, zf), Vector3(X_BOVEDA - 1.15, ALTO_BOVEDA, 0.04), acero)
	u.box(self, Vector3(0, (2.75 + ALTO_BOVEDA) * 0.5, zf), Vector3(2.3, ALTO_BOVEDA - 2.75, 0.04), acero)
	var remache := u.metal(Color(0.45, 0.45, 0.47))
	for k in 9:
		var xr := -X_BOVEDA + 0.3 + float(k) * 0.9
		for y_r in [0.35, 4.0]:
			if absf(xr) < 1.4 and float(y_r) < 2.75:
				continue
			u.sphere(self, Vector3(xr, float(y_r), zf - 0.025), 0.03, remache)
	var amarillo := u.mat(Color(0.85, 0.66, 0.1), 0.6)
	var negro := u.mat(Color(0.04, 0.04, 0.04), 0.6)
	for k in 11:
		var y := 0.125 + float(k) * 0.25
		for lado in [-1.0, 1.0]:
			u.box(self, Vector3(float(lado) * 1.26, y, zf - 0.03), Vector3(0.18, 0.25, 0.02), amarillo if k % 2 == 0 else negro)
	for k in 10:
		u.box(self, Vector3(-1.125 + float(k) * 0.25, 2.87, zf - 0.03), Vector3(0.25, 0.2, 0.02), amarillo if k % 2 == 0 else negro)
	u.text3d(self, "BÓVEDA DE CONTENCIÓN", Vector3(0, 3.4, zf - 0.035), 180.0, 30, Color(0.95, 0.8, 0.45), 0.003)
	var entrada := u.node3d(self, "EntradaSellada", Vector3(0, 0, Z_BOVEDA))
	_reja_boveda = u.box(entrada, Vector3(0, 1.375, 0), Vector3(2.28, 2.75, 0.22), u.metal(Color(0.18, 0.2, 0.23)), true, Vector3.ZERO, "RejaBoveda")
	for x in [-0.92, -0.46, 0.0, 0.46, 0.92]:
		u.box(_reja_boveda, Vector3(float(x), 0.0, -0.13), Vector3(0.045, 2.70, 0.035), laton)
	u.box(_reja_boveda, Vector3(0, 1.1, -0.15), Vector3(1.7, 0.08, 0.05), laton)
	# Consola de las tres placas, en la fachada (a la izquierda de la reja).
	var consola := u.node3d(self, "ConsolaPlacas", Vector3(-2.6, 1.3, zf - 0.03), 180.0)
	u.box(consola, Vector3.ZERO, Vector3(2.5, 1.25, 0.04), u.mat(Color(0.1, 0.11, 0.13), 0.5, 0.4))
	u.box(consola, Vector3(0, 0.64, 0.02), Vector3(2.5, 0.04, 0.06), laton)
	u.box(consola, Vector3(0, -0.64, 0.02), Vector3(2.5, 0.04, 0.06), laton)
	u.text3d(consola, "SECUENCIA DE APERTURA", Vector3(0, 0.46, 0.03), 0.0, 22, Color(0.82, 0.73, 0.54), 0.0026)
	var iconos := ["CRANEO", "COSTILLAS", "COLA"]
	for i in 3:
		var placa := u.node3d(consola, "PlacaOsea" + str(i), Vector3(-0.85 + float(i) * 0.85, -0.05, 0.05))
		u.box(placa, Vector3.ZERO, Vector3(0.66, 0.46, 0.08), u.metal(Color(0.19, 0.21, 0.25)))
		u.box(placa, Vector3(0, 0.05, 0.045), Vector3(0.28, 0.12, 0.02), laton)
		u.text3d(placa, iconos[i], Vector3(0, -0.14, 0.045), 0.0, 17, Color(0.86, 0.78, 0.58), 0.002)
		reg(placa, "placa_osea", "Presionar placa: " + iconos[i], {"pieza": i}, 3.0, Vector3.ZERO, placa)
	luz_fija(u.omni(self, Vector3(-2.6, 2.3, Z_BOVEDA - 1.6), Color(0.3, 0.5, 1.0), 0.4, 3.8))
	# Interior: estanterias con cajas de muestras y un foco frio desde el techo.
	var estante := u.metal(Color(0.22, 0.23, 0.26))
	var caja := u.mat(Color(0.5, 0.42, 0.28), 0.9)
	for lado in [-1.0, 1.0]:
		var x: float = float(lado) * (X_BOVEDA - t - 0.3)
		for y_e in [0.05, 0.85, 1.65]:
			u.box(self, Vector3(x, float(y_e), 27.2), Vector3(0.5, 0.04, 4.2), estante)
		_bloque(Vector3(x, 0.9, 27.2), Vector3(0.5, 1.8, 4.2))
		for k in 4:
			u.box(self, Vector3(x, 0.25 + float(k % 2) * 0.8, 25.7 + float(k) * 0.95), Vector3(0.42, 0.36, 0.6), caja)
		u.text3d(self, "MUESTRAS · NO TOCAR", Vector3(x - float(lado) * 0.26, 2.1, 27.2), -90.0 * float(lado), 18, Color(0.85, 0.82, 0.7), 0.0026)
	luz_fija(u.spot(self, Vector3(0, ALTO_BOVEDA - 0.05, 26.0), Vector3(-90, 0, 0), Color(0.62, 0.78, 1.0), 1.3, 6.0, 50.0))


func _activar_placa(pieza: int) -> void:
	if _progreso_seguro >= SECUENCIA_SEGURO.size():
		return
	if pieza != SECUENCIA_SEGURO[_progreso_seguro]:
		_progreso_seguro = 0
		Sfx.tocar("beep_no")
		estado.mensaje.emit("El seguro rechaza la secuencia. Revisa las notas y la muestra del microscopio.")
		return
	_progreso_seguro += 1
	Sfx.tocar("beep_ok")
	if _progreso_seguro < SECUENCIA_SEGURO.size():
		estado.mensaje.emit("Placa aceptada (%d/3)." % _progreso_seguro)
		return
	estado.poner_flag("boveda_piso3_abierta")
	estado.mensaje.emit("Las tres placas encajan. La reja de la bóveda se eleva.")
	if is_instance_valid(_reja_boveda):
		var tween := create_tween()
		tween.tween_property(_reja_boveda, "position:y", 4.2, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_callback(_reja_boveda.queue_free)


func _fragmento(hueso: Material, laton: Material) -> void:
	var pedestal := u.node3d(self, "PedestalFragmento3", Vector3(0, 0, 26.0))
	u.box(pedestal, Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 1.0), u.stone(Color(0.27, 0.29, 0.34), 0.32), true)
	u.box(pedestal, Vector3(0, 0.93, 0), Vector3(1.2, 0.08, 1.2), laton)
	var pieza := u.node3d(pedestal, "Fragmento3", Vector3(0, 1.02, 0), 18.0)
	u.box(pieza, Vector3(0, 0.03, 0), Vector3(0.22, 0.055, 0.14), hueso)
	var glifo := u.mat(Color(0.05, 0.23, 0.22), 0.35, 0.0, Color(0.12, 0.85, 0.72), 2.4)
	for i in 3:
		u.box(pieza, Vector3(-0.055 + i * 0.055, 0.061, 0), Vector3(0.012, 0.004, 0.09), glifo)
	luz_fija(u.omni(pieza, Vector3(0, 0.25, 0), Color(0.2, 0.8, 0.7), 0.65, 3.2))
	pickup(pieza, "Tomar el tercer fragmento", "fragmento", "Fragmento del amuleto (3/4). El registro de la doctora termina aquí.", 1, Callable(self, "_tomo_fragmento3"), Vector3(0, 0.1, 0))
	var diario := hoja_papel(pedestal, Vector3(0.4, 1.0, 0.2), -14.0, Vector2(0.24, 0.18))
	var cierre := "[b]ULTIMA NOTA — ELENA TORRES[/b]\n\n"
	cierre += "Si encontraste el tercer fragmento, el cuarto sigue bajo el museo, en la cripta que hallamos al reparar el sótano. Las momias no son guardianes del amuleto: protegen la cripta que lo alimentaba.\n\n"
	cierre += "Al retirar esta pieza, la bóveda libera los cerrojos de la escalera de emergencia (esquina noreste). Baja al vestíbulo y, desde ahí, al sótano.\n\n"
	cierre += "No lleves la reliquia a la luz del amanecer sin cerrar antes el sello. La sala principal es el único lugar donde las cuatro piezas pueden reunirse."
	nota(diario, "Leer la última nota de Elena", "Última nota de la Dra. Torres", cierre, "papel", "— Elena", diario)


func _tomo_fragmento3() -> void:
	estado.poner_flag("frag3")
	estado.poner_flag("piso3_fragmento_obtenido")
	Sfx.tocar("golpe")
	estado.mensaje.emit("El tercer fragmento está contigo. Un cerrojo se libera al fondo del pabellón: la escalera de emergencia.")


func _crear_fosil(hueso: Material, sombra: Material, nombre: String, pos: Vector3) -> void:
	var enemigo := EstatuaEnemiga.new()
	enemigo.name = nombre
	enemigo.tipo = "FOSIL"
	enemigo.velocidad = 1.45
	enemigo.distancia_aviso = 7.0
	enemigo.region = REGION_FOSIL
	enemigo.position = pos
	enemigo.add_to_group("wake_paleontologia")
	enemigo.set_meta("enemy_type", "FOSIL")
	enemigo.set_meta("activar_por_cercania", true)
	enemigo.set_meta("distancia_activacion", 11.0)
	add_child(enemigo)
	var visual := Node3D.new()
	visual.name = "Visual"
	enemigo.add_child(visual)
	# El modelo del equipo se usa si Godot ya importó el .blend; si no, queda el fósil procedural.
	if ResourceLoader.exists(RAPTOR_BLEND):
		var recurso := load(RAPTOR_BLEND) as PackedScene
		if recurso != null:
			var modelo := recurso.instantiate() as Node3D
			if modelo != null:
				modelo.name = "VelociraptorImportado"
				modelo.scale = Vector3.ONE * 0.55
				visual.add_child(modelo)
				visual.set_meta("ojos", [])
				return
	u.sphere(visual, Vector3(0, 1.04, -0.02), 0.35, sombra, Vector3(0.9, 0.82, 1.65))
	# Vértebras expuestas y costillas del depredador.
	for i in 7:
		var z := -0.48 + i * 0.16
		u.sphere(visual, Vector3(0, 1.36, z), 0.085, hueso, Vector3(0.85, 0.75, 0.8))
	for i in 5:
		var z := -0.28 + i * 0.15
		for lado in [-1.0, 1.0]:
			var costilla := u.cyl(visual, Vector3(lado * 0.25, 1.12, z), 0.032, 0.025, 0.43, hueso, Vector3(0, 0, lado * -32.0))
			costilla.rotation_degrees.x = 90.0
			u.sphere(visual, Vector3(lado * 0.34, 0.91, z), 0.045, hueso)
	# Piernas digitígradas, pies y garras.
	for lado in [-1.0, 1.0]:
		u.cyl(visual, Vector3(lado * 0.2, 0.67, -0.22), 0.12, 0.085, 0.44, hueso, Vector3(0, 0, lado * -11.0))
		u.cyl(visual, Vector3(lado * 0.22, 0.34, -0.03), 0.075, 0.06, 0.38, hueso, Vector3(0, 0, lado * 18.0))
		u.box(visual, Vector3(lado * 0.22, 0.14, 0.18), Vector3(0.16, 0.09, 0.34), hueso)
		for garra in 3:
			u.cyl(visual, Vector3(lado * 0.22 - 0.045 + garra * 0.045, 0.1, 0.36), 0.0, 0.035, 0.15, sombra, Vector3(-80, 0, 0), 6)
	# Brazos cortos y cola segmentada hacia atrás.
	for lado in [-1.0, 1.0]:
		u.cyl(visual, Vector3(lado * 0.31, 1.05, 0.28), 0.055, 0.045, 0.28, hueso, Vector3(0, 0, lado * 20.0))
		u.sphere(visual, Vector3(lado * 0.34, 0.92, 0.39), 0.06, hueso)
		for garra in 2:
			u.cyl(visual, Vector3(lado * 0.34 + (garra - 0.5) * 0.045, 0.88, 0.48), 0.0, 0.022, 0.11, sombra, Vector3(70, 0, 0), 6)
	for i in 5:
		var z := -0.48 - i * 0.22
		var radio := 0.12 - i * 0.015
		u.cyl(visual, Vector3(0, 1.05 - i * 0.045, z), radio * 0.65, radio, 0.26, hueso, Vector3(-90, 0, 0))
	# Cabeza pivotable, dientes y ojos que se encienden al avanzar.
	var cabeza := Node3D.new()
	cabeza.name = "Cabeza"
	cabeza.position = Vector3(0, 1.25, 0.48)
	visual.add_child(cabeza)
	u.sphere(cabeza, Vector3(0, 0.04, 0.16), 0.20, hueso, Vector3(0.95, 0.76, 1.25))
	u.box(cabeza, Vector3(0, -0.075, 0.39), Vector3(0.24, 0.10, 0.38), hueso)
	var ojo := u.mat(Color(0.45, 0.015, 0.004), 0.2, 0.0, Color(1.0, 0.018, 0.003), 0.0)
	for lado in [-1.0, 1.0]:
		u.sphere(cabeza, Vector3(lado * 0.12, 0.09, 0.25), 0.045, ojo)
		for diente in 3:
			u.cyl(cabeza, Vector3(lado * (0.055 + diente * 0.035), -0.13, 0.48), 0.0, 0.018, 0.09, hueso, Vector3(180, 0, 0), 6)
	_ojos_fosil.append(ojo)
	visual.set_meta("ojos", _ojos_fosil)
