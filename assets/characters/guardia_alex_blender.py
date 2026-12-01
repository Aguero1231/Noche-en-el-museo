"""Genera a Alex, guardia de 21 años con expresión de miedo, sin escenario.

Pegar/ejecutar en Blender. Guarda el .blend y el .glb en Documentos/GuardiaAlex.
El personaje mira hacia -Y. El script crea una escena nueva y conserva las demás.
"""
import bpy
import math
from pathlib import Path
from mathutils import Vector

OUT_DIR = Path(__file__).resolve().parent
OUT_DIR.mkdir(parents=True, exist_ok=True)
CHAR_COLLECTION = None


def material(name, color, roughness=0.75, metallic=0.0):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def finish(obj, name, mat, bevel=0.0):
    obj.name = name
    obj.data.materials.append(mat)
    if bevel and obj.type == "MESH":
        mod = obj.modifiers.new("Bordes suaves", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        norm = obj.modifiers.new("Normales ponderadas", "WEIGHTED_NORMAL")
        bpy.ops.object.modifier_apply(modifier=norm.name)
    for col in list(obj.users_collection):
        col.objects.unlink(obj)
    CHAR_COLLECTION.objects.link(obj)
    return obj


def box(name, loc, dims, mat, bevel=0.02, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rot:
        obj.rotation_euler = [math.radians(a) for a in rot]
    return finish(obj, name, mat, min(bevel, min(dims) * 0.22))


def orb(name, loc, scale, mat, segments=20, rings=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    obj = bpy.context.object
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for face in obj.data.polygons:
        face.use_smooth = True
    return finish(obj, name, mat)


def cylinder(name, loc, radius, depth, mat, vertices=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc)
    return finish(bpy.context.object, name, mat, 0.006)


def move_to_collection(obj, collection):
    for col in list(obj.users_collection):
        col.objects.unlink(obj)
    collection.objects.link(obj)


def build():
    global CHAR_COLLECTION

    scene = bpy.data.scenes.new("Alex - Guardia del museo")
    if bpy.context.window:
        bpy.context.window.scene = scene
    scene.unit_settings.system = "METRIC"
    engines = {item.identifier for item in scene.render.bl_rna.properties["engine"].enum_items}
    if "BLENDER_EEVEE_NEXT" in engines:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    elif "BLENDER_EEVEE" in engines:
        scene.render.engine = "BLENDER_EEVEE"

    CHAR_COLLECTION = bpy.data.collections.new("PERSONAJE_ALEX")
    scene.collection.children.link(CHAR_COLLECTION)

    navy = material("Uniforme azul marino", (0.035, 0.075, 0.17), 0.86)
    panel = material("Paneles azul oscuro", (0.07, 0.13, 0.25), 0.88)
    pants = material("Pantalon grafito", (0.075, 0.085, 0.105), 0.9)
    boot = material("Botas negras", (0.035, 0.03, 0.028), 0.68)
    skin = material("Piel", (0.68, 0.43, 0.31), 0.86)
    skin_light = material("Piel clara", (0.78, 0.53, 0.39), 0.83)
    hair = material("Cabello castano oscuro", (0.055, 0.035, 0.028), 0.95)
    cap = material("Gorra azul de servicio", (0.025, 0.055, 0.12), 0.82)
    gold = material("Insignia dorada", (0.68, 0.39, 0.09), 0.4, 0.35)
    black = material("Equipo negro", (0.025, 0.028, 0.035), 0.55)
    white = material("Blanco de ojos", (0.94, 0.87, 0.78), 0.6)
    iris = material("Iris cafe", (0.17, 0.105, 0.07), 0.45)
    pupil = material("Pupilas", (0.018, 0.012, 0.01), 0.35)
    metal = material("Metal y lente", (0.3, 0.33, 0.36), 0.3, 0.62)
    mouth_mat = material("Linea de boca", (0.18, 0.07, 0.055), 0.9)
    crease = material("Pliegues de expresion", (0.43, 0.25, 0.19), 0.9)

    # Botas, suelas y cordones colocados sobre el empeine.
    for side in (-1, 1):
        x = side * 0.115
        box("Bota", (x, -0.065, 0.105), (0.19, 0.34, 0.17), boot, 0.04, (0, 0, side * -3))
        box("Suela", (x, -0.07, 0.035), (0.195, 0.35, 0.045), black, 0.01)
        box("Lengueta", (x, -0.13, 0.192), (0.065, 0.14, 0.012), black, 0.004)
        for j in range(3):
            y = -0.16 + j * 0.035
            box("Cordones cruzados", (x - 0.012, y, 0.198), (0.038, 0.009, 0.008), metal, 0.002, (0, 0, 22))
            box("Cordones cruzados", (x + 0.012, y, 0.198), (0.038, 0.009, 0.008), metal, 0.002, (0, 0, -22))
        box("Pantalon", (x, 0, 0.49), (0.19, 0.25, 0.61), pants, 0.04, (side * 2, 0, side * -1))
        box("Pliegue de rodilla", (x, -0.131, 0.51), (0.17, 0.018, 0.10), panel, 0.008)

    # Cintura, camisa y cuello.
    box("Cintura", (0, 0, 0.91), (0.43, 0.27, 0.21), pants, 0.035)
    box("Cinturon", (0, -0.145, 0.94), (0.45, 0.045, 0.075), black, 0.012)
    box("Hebilla", (0, -0.174, 0.94), (0.095, 0.025, 0.07), gold, 0.01)
    box("Torso de camisa", (0, 0, 1.23), (0.53, 0.31, 0.57), navy, 0.075)
    box("Panel frontal", (0, -0.161, 1.23), (0.30, 0.025, 0.48), panel, 0.015)
    cylinder("Cuello", (0, 0, 1.54), 0.082, 0.13, skin, 16)
    box("Cuello de camisa izquierdo", (-0.09, -0.177, 1.49), (0.15, 0.035, 0.13), navy, 0.015, (0, 0, -20))
    box("Cuello de camisa derecho", (0.09, -0.177, 1.49), (0.15, 0.035, 0.13), navy, 0.015, (0, 0, 20))

    # Brazos proporcionados y manos redondeadas, de estilo caricaturesco.
    for side in (-1, 1):
        orb("Hombro", (side * 0.335, 0, 1.40), (0.115, 0.135, 0.14), navy)
        box("Manga", (side * 0.355, -0.005, 1.23), (0.145, 0.19, 0.34), navy, 0.04, (0, 0, side * 6))
        box("Puño de manga", (side * 0.36, -0.01, 1.075), (0.15, 0.20, 0.06), panel, 0.014)
        box("Antebrazo", (side * 0.375, -0.012, 0.91), (0.105, 0.13, 0.28), skin, 0.035, (0, 0, -side * 4))
        orb("Palma caricaturesca", (side * 0.375, -0.03, 0.73), (0.072, 0.07, 0.075), skin_light, 16, 10)
        for finger in range(4):
            fx = side * 0.375 + (finger - 1.5) * 0.021
            orb("Dedo redondeado", (fx, -0.04, 0.675), (0.016, 0.027, 0.031), skin_light, 12, 8)
        # El eje largo y la posición apuntan el pulgar hacia el centro de la mano.
        orb("Pulgar hacia adentro", (side * 0.31, -0.027, 0.725), (0.043, 0.028, 0.027), skin_light, 12, 8)

    # Rostro de adulto joven con expresión de miedo: ojos abiertos,
    # cejas elevadas en el centro y boca abierta.
    orb("Cabeza", (0, 0, 1.685), (0.17, 0.155, 0.225), skin, 28, 18)
    for side in (-1, 1):
        orb("Oreja", (side * 0.166, -0.002, 1.675), (0.027, 0.038, 0.055), skin, 16, 10)
        orb("Ojo muy abierto", (side * 0.062, -0.139, 1.713), (0.039, 0.022, 0.034), white, 18, 12)
        orb("Iris", (side * 0.062, -0.16, 1.721), (0.011, 0.008, 0.014), iris, 14, 10)
        orb("Pupila", (side * 0.062, -0.168, 1.722), (0.0055, 0.004, 0.009), pupil, 12, 8)
        # El extremo interior de cada ceja sube y se aproxima al centro de la frente.
        box("Ceja levantada por miedo", (side * 0.064, -0.151, 1.765), (0.072, 0.014, 0.012), hair, 0.004, (0, side * 24, 0))
        orb("Patilla", (side * 0.153, -0.005, 1.76), (0.022, 0.05, 0.09), hair, 14, 8)
        # Arrugas pequeñas de tensión debajo de las cejas levantadas.
        box("Pliegue de frente", (side * 0.025, -0.135, 1.792), (0.026, 0.006, 0.005), crease, 0.001, (0, 0, side * 8))
    orb("Nariz", (0, -0.158, 1.674), (0.024, 0.04, 0.042), skin_light, 18, 12)
    # Boca cerrada, corta y apretada; sin caída en las comisuras para evitar tristeza.
    box("Boca cerrada y tensa", (0, -0.157, 1.615), (0.043, 0.007, 0.006), mouth_mat, 0.002)

    # Cabello visible bajo la gorra.
    orb("Cabello nuca", (0, 0.055, 1.76), (0.16, 0.13, 0.14), hair)
    for side in (-1, 1):
        orb("Mechon lateral", (side * 0.13, -0.02, 1.82), (0.035, 0.06, 0.048), hair, 14, 8)
    orb("Mechon frontal", (-0.055, -0.125, 1.825), (0.044, 0.028, 0.034), hair, 14, 8)

    # Gorra de servicio con copa redondeada, banda y visera curva.
    orb("Copa de gorra", (0, 0.005, 1.91), (0.192, 0.17, 0.085), cap, 28, 14)
    cylinder("Banda de gorra", (0, 0, 1.875), 0.176, 0.038, panel, 32)
    orb("Visera curva", (0, -0.165, 1.874), (0.205, 0.145, 0.022), cap, 28, 12)
    orb("Borde inferior de visera", (0, -0.15, 1.857), (0.18, 0.12, 0.009), panel, 24, 10)
    orb("Insignia de gorra", (0, -0.165, 1.914), (0.042, 0.012, 0.032), gold, 16, 10)
    box("Marca de insignia", (0, -0.178, 1.914), (0.009, 0.006, 0.022), cap, 0.002)

    # Placa, identificación y radio.
    box("Placa de seguridad", (0.155, -0.174, 1.34), (0.105, 0.018, 0.12), gold, 0.01)
    box("Centro de placa", (0.155, -0.187, 1.34), (0.065, 0.009, 0.075), navy, 0.006)
    box("Portagafete", (-0.12, -0.179, 1.30), (0.11, 0.035, 0.15), black, 0.01)
    box("Radio", (-0.245, -0.03, 0.91), (0.09, 0.12, 0.19), black, 0.016)
    cylinder("Antena de radio", (-0.26, -0.025, 1.025), 0.009, 0.10, metal, 8)

    # Linterna vertical, encajada en una funda pegada al costado del cinturón.
    box("Funda lateral de linterna", (0.235, -0.005, 0.84), (0.085, 0.12, 0.19), black, 0.014)
    box("Presilla de cinturón", (0.225, -0.005, 0.925), (0.065, 0.30, 0.045), black, 0.008)
    box("Correa de funda", (0.235, -0.067, 0.86), (0.09, 0.018, 0.035), panel, 0.006)
    cylinder("Linterna sujeta al costado", (0.235, 0, 0.84), 0.034, 0.24, black, 16)
    cylinder("Lente de linterna", (0.235, 0, 0.714), 0.032, 0.018, metal, 16)

    # Un único nodo raíz para mover el personaje completo.
    root = bpy.data.objects.new("Alex_Guardia_21", None)
    CHAR_COLLECTION.objects.link(root)
    root.empty_display_type = "PLAIN_AXES"
    for obj in list(CHAR_COLLECTION.objects):
        if obj != root and obj.type == "MESH":
            obj.parent = root

    # No se añaden suelo, cámara ni luces: la escena queda con el personaje solamente.
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                region = area.spaces.active.region_3d
                region.view_location = (0, 0, 1.0)
                region.view_distance = 3.2
                mirada = Vector((3.1, -5.5, 2.45)) - Vector((0, 0, 1.0))
                region.view_rotation = mirada.to_track_quat("-Z", "Y")

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_DIR / "guardia_alex_miedo.blend"))

    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for obj in root.children_recursive:
        if obj.type == "MESH":
            obj.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(
        filepath=str(OUT_DIR / "guardia_alex_miedo.glb"),
        export_format="GLB",
        use_selection=True,
        export_cameras=False,
        export_lights=False,
        export_apply=True
    )


build()
