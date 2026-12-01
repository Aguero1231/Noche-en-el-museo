"""Anubis, jefe final para Turno de Noche: El Museo.

Ejecuta este archivo completo desde el editor de texto de Blender. Crea una
escena nueva sin escenario, cámara ni luces y guarda anubis_jefe.blend/.glb.
El .glb se exporta para Godot. Frente del personaje: -Y.
"""
import bpy
import math
from pathlib import Path
from mathutils import Vector


def output_dir():
    folder = Path(__file__).resolve().parent
    folder.mkdir(parents=True, exist_ok=True)
    return folder


OUT = output_dir()
PARTS = None


def material(name, color, rough=0.7, metallic=0.0, emission=None, emission_strength=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1.0)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metallic
        if emission is not None:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            elif "Emission" in bsdf.inputs:
                bsdf.inputs["Emission"].default_value = (*emission, 1.0)
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emission_strength
    return m


def finish(obj, name, mat, bevel=0.0):
    obj.name = name
    obj.data.materials.append(mat)
    if bevel and obj.type == "MESH":
        mod = obj.modifiers.new("Bordes tallados", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        norm = obj.modifiers.new("Normales ponderadas", "WEIGHTED_NORMAL")
        bpy.ops.object.modifier_apply(modifier=norm.name)
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    PARTS.objects.link(obj)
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


def cyl(name, loc, radius, depth, mat, vertices=20, rot=None, radius_top=None):
    if radius_top is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius_top,
                                        depth=depth, location=loc)
    obj = bpy.context.object
    if rot:
        obj.rotation_euler = [math.radians(a) for a in rot]
    return finish(obj, name, mat, min(0.01, radius * 0.12))


def torus(name, loc, major, minor, mat, rot=(90, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor,
                                    major_segments=32, minor_segments=8, location=loc)
    obj = bpy.context.object
    obj.rotation_euler = [math.radians(a) for a in rot]
    return finish(obj, name, mat)


def mesh(name, verts, faces, mat):
    data = bpy.data.meshes.new(name + "Mesh")
    data.from_pydata(verts, [], faces)
    data.validate()
    data.update()
    obj = bpy.data.objects.new(name, data)
    PARTS.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def make_skirt(mat):
    # Faldellín trapezoidal pesado, con caída acampanada.
    verts = [
        (-0.39, -0.22, 0.76), (0.39, -0.22, 0.76), (0.39, 0.22, 0.76), (-0.39, 0.22, 0.76),
        (-0.25, -0.17, 1.30), (0.25, -0.17, 1.30), (0.25, 0.17, 1.30), (-0.25, 0.17, 1.30),
    ]
    faces = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (0, 3, 2, 1)]
    return mesh("Faldellin real", verts, faces, mat)


def create_anubis():
    global PARTS

    # Scene nueva: conserva intactas las otras escenas del archivo de Blender.
    scene = bpy.data.scenes.new("Anubis - Jefe final")
    if bpy.context.window:
        bpy.context.window.scene = scene
    scene.unit_settings.system = "METRIC"
    engines = {e.identifier for e in scene.render.bl_rna.properties["engine"].enum_items}
    if "BLENDER_EEVEE_NEXT" in engines:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    elif "BLENDER_EEVEE" in engines:
        scene.render.engine = "BLENDER_EEVEE"

    PARTS = bpy.data.collections.new("ANUBIS_JEFE_FINAL")
    scene.collection.children.link(PARTS)

    # Paleta propia del jefe: obsidiana, azul lapislázuli, oro y brasa.
    obsidian = material("Obsidiana de Anubis", (0.018, 0.026, 0.039), 0.38, 0.28)
    black_stone = material("Piedra negra mate", (0.045, 0.06, 0.075), 0.62, 0.12)
    blue = material("Lapislazuli real", (0.018, 0.085, 0.19), 0.35, 0.52)
    blue_light = material("Azul de los bordes", (0.07, 0.27, 0.43), 0.32, 0.48)
    gold = material("Oro antiguo", (0.62, 0.36, 0.075), 0.3, 0.72)
    gold_light = material("Oro pulido", (0.9, 0.64, 0.18), 0.24, 0.58)
    linen = material("Lino ceremonial marfil", (0.77, 0.69, 0.52), 0.88)
    eye = material("Ojos rojos del jefe", (0.38, 0.012, 0.004), 0.22, 0.05,
                   (1.0, 0.025, 0.006), 2.2)
    dark = material("Huecos de la mascara", (0.004, 0.006, 0.009), 0.5)

    # Sandalias y piernas robustas con grebas ornamentadas.
    for side in (-1, 1):
        x = side * 0.19
        box("Sandalia de obsidiana", (x, -0.07, 0.12), (0.29, 0.43, 0.19), obsidian, 0.045)
        box("Suela dorada", (x, -0.075, 0.035), (0.30, 0.44, 0.045), gold, 0.01)
        box("Tira de sandalia", (x, -0.17, 0.20), (0.27, 0.045, 0.035), gold_light, 0.008)
        orb("Muslo blindado", (x, 0.0, 0.60), (0.17, 0.19, 0.31), black_stone, 18, 12)
        orb("Greba", (x, -0.015, 0.34), (0.15, 0.18, 0.25), obsidian, 18, 12)
        box("Placa frontal de greba", (x, -0.184, 0.37), (0.16, 0.025, 0.27), gold, 0.018)
        box("Incrustacion azul de greba", (x, -0.201, 0.38), (0.075, 0.012, 0.20), blue, 0.008)

    make_skirt(blue)
    box("Ribete inferior del faldellin", (0, -0.229, 0.80), (0.70, 0.035, 0.075), gold, 0.014)
    for side in (-1, 1):
        box("Panel colgante del faldellin", (side * 0.15, -0.247, 1.01), (0.17, 0.035, 0.40), linen, 0.018,
            (0, 0, side * 4))
        box("Ribete panel real", (side * 0.15, -0.269, 1.01), (0.025, 0.012, 0.36), gold_light, 0.005)

    # Cinturón ancho y torso grande: Anubis supera claramente la escala de Anput.
    box("Cintura blindada", (0, 0, 1.31), (0.67, 0.39, 0.22), black_stone, 0.045)
    box("Cinturon real", (0, -0.215, 1.34), (0.73, 0.075, 0.12), gold, 0.018)
    box("Hebilla de escamas", (0, -0.26, 1.34), (0.18, 0.035, 0.15), gold_light, 0.018)
    orb("Corazon de la balanza", (0, -0.283, 1.34), (0.052, 0.018, 0.06), blue, 14, 8)
    box("Torso monumental", (0, 0, 1.72), (0.78, 0.43, 0.72), black_stone, 0.095)
    box("Peto central", (0, -0.228, 1.73), (0.38, 0.055, 0.53), obsidian, 0.035)
    box("Placa solar del peto", (0, -0.267, 1.82), (0.19, 0.035, 0.22), gold, 0.025)
    orb("Gema del peto", (0, -0.291, 1.82), (0.07, 0.018, 0.09), blue_light, 16, 10)
    for z in (1.48, 1.55, 1.62, 1.97, 2.04):
        box("Nervadura del peto", (0, -0.264, z), (0.53, 0.022, 0.025), gold, 0.008)

    # Dos brazos grandes por capas, todos sus centros comparten el mismo eje X.
    for side in (-1, 1):
        ax = side * 0.48
        orb("Hombrera exterior", (ax, 0, 1.91), (0.245, 0.26, 0.23), obsidian, 20, 14)
        orb("Copa dorada de hombrera", (ax, -0.205, 1.92), (0.20, 0.07, 0.16), gold, 18, 12)
        box("Incrustacion de hombrera", (ax, -0.268, 1.92), (0.08, 0.018, 0.12), blue, 0.012)
        orb("Brazo superior", (ax, -0.005, 1.64), (0.16, 0.17, 0.31), black_stone, 18, 12)
        orb("Brazal de lapislazuli", (ax, -0.005, 1.43), (0.145, 0.155, 0.17), blue, 18, 12)
        orb("Antebrazo de obsidiana", (ax, -0.005, 1.19), (0.13, 0.14, 0.23), obsidian, 18, 12)
        cyl("Aro de oro del codo", (ax, -0.005, 1.35), 0.15, 0.055, gold, 18)
        cyl("Aro de oro de muneca", (ax, -0.005, 1.00), 0.125, 0.06, gold_light, 18)
        # Palma centrada bajo el antebrazo; el solape elimina la separación en la muñeca.
        orb("Mano de Anubis", (ax, -0.025, 0.91), (0.12, 0.105, 0.12), black_stone, 16, 10)
        # Tres dedos y un pulgar, cortos y gruesos, con garras pequeñas.
        for finger in range(3):
            fx = ax + (finger - 1) * 0.052
            orb("Dedo de piedra", (fx, -0.06, 0.79), (0.027, 0.038, 0.055), black_stone, 12, 8)
            cyl("Garra de oro", (fx, -0.065, 0.738), 0.014, 0.025, gold_light, 8, radius_top=0.003)
        # Pulgar ancho, orientado hacia el centro de la palma y del cuerpo.
        orb("Pulgar de Anubis hacia adentro", (side * 0.40, -0.045, 0.88), (0.065, 0.05, 0.035), black_stone, 12, 8)

    # Cuello y collar ancho, en capas de oro y azul.
    cyl("Cuello de obsidiana", (0, 0, 2.12), 0.15, 0.25, obsidian, 20)
    torus("Collar real exterior", (0, -0.02, 1.99), 0.43, 0.075, gold)
    torus("Collar azul interior", (0, -0.045, 2.005), 0.34, 0.045, blue)
    for side in (-1, 1):
        for i in range(4):
            x = side * (0.10 + i * 0.075)
            box("Placa del collar", (x, -0.24, 1.91 - abs(x) * 0.13), (0.07, 0.035, 0.11), gold_light, 0.012,
                (0, 0, side * (10 + i * 4)))

    # Cabeza de chacal grande, con hocico largo y ojos encendidos.
    orb("Cráneo de chacal", (0, 0, 2.30), (0.225, 0.21, 0.27), obsidian, 24, 16)
    for side in (-1, 1):
        cyl("Oreja alta", (side * 0.145, 0.015, 2.64), 0.09, 0.52, obsidian, 14,
            rot=(0, side * 8, 0), radius_top=0.012)
        orb("Cuenca del ojo", (side * 0.095, -0.19, 2.35), (0.052, 0.022, 0.045), dark, 16, 10)
        orb("Ojo incandescente", (side * 0.095, -0.214, 2.35), (0.026, 0.012, 0.022), eye, 14, 8)
        box("Ceja de oro", (side * 0.095, -0.218, 2.405), (0.12, 0.035, 0.035), gold, 0.012,
            (0, 0, side * -8))
    orb("Hocico alargado", (0, -0.22, 2.20), (0.13, 0.22, 0.105), black_stone, 20, 12)
    orb("Nariz de obsidiana", (0, -0.418, 2.215), (0.068, 0.045, 0.052), dark, 16, 10)
    box("Mandibula", (0, -0.265, 2.105), (0.16, 0.15, 0.055), obsidian, 0.018)
    box("Boca tallada", (0, -0.345, 2.139), (0.13, 0.012, 0.012), dark, 0.003)

    # Nemes real con bandas, más ancho y alto que el tocado de Anput.
    orb("Nemes posterior", (0, 0.13, 2.34), (0.29, 0.16, 0.30), blue, 22, 14)
    for side in (-1, 1):
        orb("Aleta lateral del nemes", (side * 0.245, 0.025, 2.03), (0.115, 0.15, 0.36), blue, 18, 12)
        for z in (1.79, 1.94, 2.09, 2.24):
            box("Raya dorada del nemes", (side * 0.25, -0.116, z), (0.11, 0.025, 0.035), gold_light, 0.008)
    box("Frontal de la corona", (0, -0.04, 2.52), (0.40, 0.13, 0.07), gold, 0.018)
    # Disco solar y creciente entre las orejas, motivo presente en algunas imágenes de Anubis.
    torus("Creciente solar", (0, 0.12, 2.68), 0.16, 0.027, gold_light)
    cyl("Disco solar", (0, 0.105, 2.68), 0.095, 0.045, gold, 24, rot=(90, 0, 0))
    orb("Serpiente uraeus", (0, -0.115, 2.535), (0.045, 0.035, 0.075), gold_light, 16, 10)

    # Capa corta sobre la espalda para ensanchar la silueta sin ocultar los brazos.
    # Paño como malla plana con bordes dorados.
    cape_verts = [(-0.36, 0.225, 1.90), (0.36, 0.225, 1.90), (0.62, 0.25, 0.94),
                  (-0.62, 0.25, 0.94), (-0.30, 0.24, 1.87), (0.30, 0.24, 1.87)]
    cape_faces = [(0, 1, 2, 3)]
    cape = mesh("Manto de la necropolis", cape_verts, cape_faces, obsidian)
    cape.data.materials.append(gold)
    # Asigna el dorado al borde inferior de la capa mediante una cinta separada.
    box("Ribete trasero de capa", (0, 0.255, 0.97), (1.20, 0.035, 0.055), gold, 0.01)

    # Báculo de juicio con remate curvo; distintivo del jefe y diferente al estandarte de Anput.
    staff_x = -0.405
    cyl("Bastón negro de juicio", (staff_x, 0.02, 1.77), 0.035, 1.92, obsidian, 16)
    cyl("Aro inferior del baston", (staff_x, 0.02, 0.86), 0.052, 0.075, gold, 16)
    cyl("Aro superior del baston", (staff_x, 0.02, 2.66), 0.052, 0.075, gold_light, 16)
    # El gancho forma una curva angulosa con segmentos que se solapan.
    orb("Nudo del baculo", (staff_x, 0.02, 2.77), (0.085, 0.085, 0.09), gold, 14, 8)
    box("Gancho del baculo vertical", (staff_x + 0.07, 0.02, 2.88), (0.055, 0.07, 0.23), gold_light, 0.016,
        (0, 0, -20))
    box("Gancho del baculo horizontal", (staff_x + 0.15, 0.02, 2.99), (0.19, 0.07, 0.055), gold_light, 0.016)
    orb("Punta del gancho", (staff_x + 0.245, 0.02, 2.94), (0.06, 0.07, 0.08), gold, 12, 8)
    orb("Gema del baculo", (staff_x + 0.04, -0.03, 2.78), (0.038, 0.025, 0.045), blue_light, 14, 8)

    # La mano izquierda queda alrededor del bastón; sus coordenadas se alinean con el agarre.
    # Raíz del personaje para moverlo como una sola unidad.
    root = bpy.data.objects.new("ANUBIS_Jefe_Final", None)
    PARTS.objects.link(root)
    root.empty_display_type = "PLAIN_AXES"
    for obj in list(PARTS.objects):
        if obj != root and obj.type == "MESH":
            obj.parent = root

    # Sin escenario, suelo, cámara ni luces. Solo las mallas del personaje.
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                region = area.spaces.active.region_3d
                region.view_location = (0, 0, 1.45)
                region.view_distance = 5.0
                look = Vector((2.5, -7.0, 3.0)) - Vector((0, 0, 1.45))
                region.view_rotation = look.to_track_quat("-Z", "Y")

    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for obj in root.children_recursive:
        if obj.type == "MESH":
            obj.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "anubis_jefe.blend"))
    bpy.ops.export_scene.gltf(filepath=str(OUT / "anubis_jefe.glb"), export_format="GLB",
                              use_selection=True, export_cameras=False, export_lights=False,
                              export_apply=True)


create_anubis()
