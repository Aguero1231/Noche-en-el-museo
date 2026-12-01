"""Generador de Anput, guardiana funeraria para Turno de Noche: El Museo.

Ejecutar desde Blender. Crea una escena limpia de Anput, sin escenario, cámara
ni luces; guarda anput.blend y anput.glb en assets/enemies del proyecto si lo
encuentra, o en Documentos/Anput si no encuentra la carpeta del proyecto.
Frente del personaje: -Y.
"""
import bpy
import math
from pathlib import Path
from mathutils import Vector


def output_directory():
    folder = Path(__file__).resolve().parent
    folder.mkdir(parents=True, exist_ok=True)
    return folder


OUT = output_directory()
CHAR_COL = None


def mat(name, color, rough=0.75, metallic=0.0, emission=None, emission_power=0.0):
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
                bsdf.inputs["Emission Strength"].default_value = emission_power
    return m


def finish(obj, name, material, bevel=0.0):
    obj.name = name
    obj.data.materials.append(material)
    if bevel and obj.type == "MESH":
        mod = obj.modifiers.new("Bordes trabajados", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        norm = obj.modifiers.new("Normales ponderadas", "WEIGHTED_NORMAL")
        bpy.ops.object.modifier_apply(modifier=norm.name)
    for old_col in list(obj.users_collection):
        old_col.objects.unlink(obj)
    CHAR_COL.objects.link(obj)
    return obj


def box(name, loc, dims, material, bevel=0.02, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rot:
        obj.rotation_euler = [math.radians(a) for a in rot]
    return finish(obj, name, material, min(bevel, min(dims) * 0.22))


def orb(name, loc, scale, material, segments=20, rings=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    obj = bpy.context.object
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for face in obj.data.polygons:
        face.use_smooth = True
    return finish(obj, name, material)


def cyl(name, loc, radius, depth, material, vertices=20, rot=None, radius_top=None):
    if radius_top is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius_top,
                                        depth=depth, location=loc)
    obj = bpy.context.object
    if rot:
        obj.rotation_euler = [math.radians(a) for a in rot]
    return finish(obj, name, material, min(0.01, radius * 0.12))


def mesh_object(name, verts, faces, material):
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.validate()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    CHAR_COL.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def make_robe(material):
    # Túnica trapezoidal abierta en la parte inferior.
    verts = [
        (-0.29, -0.19, 0.12), (0.29, -0.19, 0.12), (0.29, 0.19, 0.12), (-0.29, 0.19, 0.12),
        (-0.205, -0.145, 1.04), (0.205, -0.145, 1.04), (0.205, 0.145, 1.04), (-0.205, 0.145, 1.04),
    ]
    faces = [
        (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (0, 3, 2, 1)
    ]
    return mesh_object("Tunica funeraria", verts, faces, material)


def create_anput():
    global CHAR_COL

    # Escena nueva y vacía: preserva cualquier escena existente en Blender.
    scene = bpy.data.scenes.new("Anput - Guardiana funeraria")
    if bpy.context.window:
        bpy.context.window.scene = scene
    scene.unit_settings.system = "METRIC"
    engines = {e.identifier for e in scene.render.bl_rna.properties["engine"].enum_items}
    if "BLENDER_EEVEE_NEXT" in engines:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    elif "BLENDER_EEVEE" in engines:
        scene.render.engine = "BLENDER_EEVEE"

    CHAR_COL = bpy.data.collections.new("ANPUT_PERSONAJE")
    scene.collection.children.link(CHAR_COL)

    # Paleta: piedra oscura, lino funerario, oro envejecido y turquesa apagado.
    stone = mat("Piedra negra de chacal", (0.025, 0.035, 0.045), 0.46, 0.25)
    stone_mid = mat("Piedra sombreada", (0.075, 0.09, 0.10), 0.58, 0.18)
    linen = mat("Lino antiguo", (0.68, 0.58, 0.39), 0.92)
    linen_light = mat("Lino claro", (0.82, 0.73, 0.54), 0.9)
    gold = mat("Oro envejecido", (0.52, 0.31, 0.095), 0.36, 0.68)
    gold_light = mat("Bordes dorados", (0.77, 0.55, 0.19), 0.32, 0.55)
    teal = mat("Lapislazuli oscuro", (0.035, 0.19, 0.22), 0.42, 0.35)
    eye = mat("Ojos de brasa", (0.45, 0.055, 0.012), 0.25, 0.1, (0.9, 0.08, 0.008), 1.4)
    dark = mat("Interior de ojos y hocico", (0.008, 0.012, 0.014), 0.5)

    # Pies, sandalias y faldón de lino.
    for side in (-1, 1):
        x = side * 0.145
        box("Pie de piedra", (x, -0.07, 0.105), (0.22, 0.34, 0.16), stone, 0.035)
        box("Suela de sandalia", (x, -0.075, 0.035), (0.23, 0.36, 0.035), gold, 0.008)
        box("Tira de sandalia", (x, -0.16, 0.145), (0.20, 0.035, 0.025), linen_light, 0.007)

    make_robe(linen)
    # Paneles verticales dan lectura de estatua y separan la silueta de la túnica.
    for side in (-1, 1):
        box("Pliegue frontal de tunica", (side * 0.11, -0.202, 0.60), (0.055, 0.018, 0.78), linen_light, 0.008,
            (0, 0, side * 3))
    box("Banda inferior", (0, -0.205, 0.20), (0.48, 0.026, 0.055), gold, 0.008)

    # Cintura y torso estilizados con silueta ceremonial.
    box("Faja", (0, 0, 1.04), (0.39, 0.27, 0.13), teal, 0.025)
    box("Hebilla de la faja", (0, -0.145, 1.04), (0.105, 0.025, 0.09), gold, 0.012)
    box("Torso bajo la tunica", (0, 0, 1.34), (0.43, 0.29, 0.53), stone_mid, 0.075)
    # Banda diagonal de lino cruzando el pecho.
    box("Banda ceremonial", (0.015, -0.157, 1.34), (0.12, 0.028, 0.48), linen, 0.012, (0, 0, -18))
    cyl("Cuello", (0, 0, 1.66), 0.105, 0.13, stone, 16)

    # Dos brazos con diseño por capas; sus piezas comparten eje y se solapan para
    # formar una silueta continua, sin codos desplazados ni brazos adicionales.
    for side in (-1, 1):
        arm_x = side * 0.34
        orb("Hombro redondeado", (arm_x, 0, 1.50), (0.13, 0.14, 0.145), stone_mid)
        orb("Manga de lino", (arm_x, 0, 1.37), (0.11, 0.12, 0.24), linen, 18, 12)
        # El antebrazo empieza dentro de la manga para que no aparezca una separación.
        orb("Antebrazo de piedra", (arm_x, -0.005, 1.015), (0.085, 0.092, 0.19), stone, 18, 12)
        cyl("Brazalete de manga", (arm_x, -0.005, 1.16), 0.105, 0.045, gold, 16)
        cyl("Banda tallada del antebrazo", (arm_x, -0.005, 1.045), 0.09, 0.026, gold_light, 16)
        cyl("Brazalete de muneca", (arm_x, -0.005, 0.89), 0.08, 0.032, gold, 16)
        orb("Mano unida al brazo", (side * 0.34, -0.025, 0.835), (0.075, 0.07, 0.078), stone, 16, 10)

        # Cuatro dígitos en total: tres dedos cortos y un pulgar.
        for finger in range(3):
            fx = side * 0.34 + (finger - 1) * 0.038
            orb("Dedo corto", (fx, -0.045, 0.765), (0.019, 0.026, 0.029), stone_mid, 12, 8)
            cyl("Garra corta", (fx, -0.05, 0.736), 0.009, 0.016, gold, 8, radius_top=0.003)
        # El pulgar cruza hacia adentro, en dirección al centro de la palma.
        orb("Pulgar hacia adentro", (side * 0.285, -0.03, 0.82), (0.045, 0.033, 0.028), stone_mid, 12, 8)

    # Cabeza de chacal: cráneo estrecho, hocico largo, orejas altas y ojos encendidos.
    orb("Cabeza de chacal", (0, 0, 1.93), (0.18, 0.17, 0.22), stone, 24, 16)
    for side in (-1, 1):
        # Orejas puntiagudas.
        cyl("Oreja alta de chacal", (side * 0.115, 0.015, 2.185), 0.075, 0.40, stone, 12,
            rot=(0, side * 9, 0), radius_top=0.012)
        orb("Ojo hundido", (side * 0.075, -0.151, 1.98), (0.043, 0.018, 0.036), dark, 16, 10)
        orb("Ojo de brasa", (side * 0.075, -0.17, 1.98), (0.019, 0.009, 0.017), eye, 14, 8)
        box("Ceja de piedra", (side * 0.075, -0.169, 2.025), (0.09, 0.025, 0.026), stone_mid, 0.009,
            (0, 0, side * -8))
    orb("Hocico", (0, -0.19, 1.865), (0.105, 0.17, 0.09), stone_mid, 20, 12)
    orb("Nariz negra", (0, -0.34, 1.88), (0.055, 0.04, 0.045), dark, 14, 8)
    box("Boca tallada", (0, -0.24, 1.795), (0.11, 0.018, 0.014), dark, 0.004)

    # Tocado posterior tipo nemes, con franjas funerarias.
    orb("Tocado posterior", (0, 0.105, 1.99), (0.225, 0.12, 0.235), teal, 20, 12)
    for side in (-1, 1):
        box("Caida lateral del tocado", (side * 0.19, 0.015, 1.78), (0.09, 0.16, 0.47), teal, 0.025,
            (0, 0, side * 5))
        for z in (1.62, 1.75, 1.88):
            box("Franja dorada del tocado", (side * 0.195, -0.071, z), (0.085, 0.014, 0.025), gold_light, 0.005)
    box("Diadema", (0, -0.01, 2.105), (0.34, 0.12, 0.045), gold, 0.012)
    orb("Escarabajo frontal", (0, -0.085, 2.11), (0.045, 0.025, 0.04), gold_light, 14, 8)

    # Collar ancho ceremonial en capas, propio de una figura divina funeraria.
    for z, width, material in ((1.61, 0.46, gold), (1.56, 0.43, teal), (1.51, 0.38, gold_light)):
        box("Pectoral ceremonial", (0, -0.17, z), (width, 0.055, 0.045), material, 0.014)
    orb("Amuleto central", (0, -0.211, 1.48), (0.075, 0.025, 0.10), gold, 16, 10)
    box("Simbolo del amuleto", (0, -0.237, 1.48), (0.018, 0.008, 0.075), teal, 0.004)

    # Estandarte alto con emblema de chacal negro, iconografía asociada a Anput.
    staff_x = -0.39
    cyl("Baston del estandarte", (staff_x, 0.02, 1.55), 0.025, 1.52, gold, 12)
    cyl("Regaton del baston", (staff_x, 0.02, 0.78), 0.038, 0.08, gold_light, 12)
    box("Travesano del estandarte", (staff_x, 0.02, 2.27), (0.42, 0.055, 0.045), gold, 0.012)
    # Estandarte de tela rígida, en tono azul oscuro y borde dorado.
    box("Tela del estandarte", (staff_x, 0.055, 2.08), (0.34, 0.035, 0.31), teal, 0.012)
    box("Borde superior del estandarte", (staff_x, 0.03, 2.245), (0.36, 0.045, 0.025), gold_light, 0.006)
    box("Borde inferior del estandarte", (staff_x, 0.03, 1.92), (0.36, 0.045, 0.025), gold_light, 0.006)
    # Pequeño chacal recostado como silueta sobre la tela.
    orb("Emblema chacal", (staff_x, 0.005, 2.085), (0.105, 0.055, 0.045), stone, 16, 10)
    orb("Hocico del emblema", (staff_x, -0.052, 2.075), (0.09, 0.035, 0.025), stone, 14, 8)
    for side in (-1, 1):
        cyl("Oreja del emblema", (staff_x + side * 0.06, 0.0, 2.15), 0.025, 0.12, stone, 8,
            rot=(0, side * 10, 0), radius_top=0.003)

    # Raíz única para mover/exportar el conjunto completo como personaje.
    root = bpy.data.objects.new("ANPUT_Guardiana_Funeraria", None)
    CHAR_COL.objects.link(root)
    root.empty_display_type = "PLAIN_AXES"
    for obj in list(CHAR_COL.objects):
        if obj != root and obj.type == "MESH":
            obj.parent = root

    # Vista inicial centrada sobre el personaje en cualquier viewport abierto.
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                region = area.spaces.active.region_3d
                region.view_location = (0, 0, 1.2)
                region.view_distance = 4.4
                look = Vector((2.8, -6.0, 2.5)) - Vector((0, 0, 1.2))
                region.view_rotation = look.to_track_quat("-Z", "Y")

    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for obj in root.children_recursive:
        if obj.type == "MESH":
            obj.select_set(True)
    bpy.context.view_layer.objects.active = root

    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "anput.blend"))
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / "anput.glb"),
        export_format="GLB",
        use_selection=True,
        export_cameras=False,
        export_lights=False,
        export_apply=True
    )


create_anput()
