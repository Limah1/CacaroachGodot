"""Execute com blender --background --factory-startup --python tools/arte/gerar_bandido.py."""

import math
import random
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game/taverna/arte/bandido"
PREVIEWS = ROOT / "docs/gothic-tavern/previas"
SOURCE = ROOT / "docs/gothic-tavern/fonte"
SIZE = 128
STATES = ("neutral", "hit", "angry", "stunned")


def polygon(points, x, y):
    return sum(
        (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1])
    ) % 2


def face_layers(state):
    layers = [
        ((69, 62, 73), [(16, 79), (44, 88), (56, 76), (49, 64), (25, 62)]),
        ((66, 59, 71), [(73, 76), (92, 88), (115, 79), (103, 63), (79, 63)]),
        ((151, 140, 128), [(15, 59), (44, 68), (54, 61), (38, 51)]),
        ((137, 122, 115), [(75, 61), (94, 68), (114, 59), (94, 53)]),
        ((69, 56, 61), [(51, 56), (65, 49), (77, 54), (68, 58)]),
        ((57, 51, 60), [(24, 28), (48, 15), (77, 13), (102, 29), (84, 21), (51, 22)]),
    ]
    for center, side in [(36, -1), (91, 1)]:
        tilt = side * (5 if state == "angry" else 2)
        gap = {"neutral": 5, "hit": 1, "angry": 4, "stunned": 8}[state]
        y = 76 + (3 if side == 1 else 0)
        layers.append(((32, 27, 35), [(center-18, y-4-tilt), (center-8, y+9),
                                      (center+9, y+10), (center+18, y+tilt),
                                      (center+6, y-8), (center-8, y-8)]))
        layers.append(((207, 199, 176), [(center-15, y-tilt), (center-6, y+gap),
                                         (center+6, y+gap), (center+14, y+tilt),
                                         (center+5, y-gap//2), (center-7, y-gap//2)]))
        if gap > 1:
            iris = center + (4 if state != "stunned" else side * 3)
            layers.append(((31, 24, 25), [(iris-4, y-gap//2), (iris-5, y+gap-1),
                                         (iris+4, y+gap-1), (iris+4, y-gap//2)]))
            layers.append(((233, 218, 185), [(iris-3, y+1), (iris, y+1),
                                            (iris, y+3), (iris-3, y+3)]))
    mouths = {
        "neutral": [(36, 40), (57, 35), (80, 37), (94, 46), (87, 31), (71, 26), (50, 28)],
        "hit": [(41, 42), (62, 45), (88, 36), (75, 28), (53, 29)],
        "angry": [(39, 32), (49, 41), (72, 43), (88, 34), (78, 31), (56, 33)],
        "stunned": [(52, 39), (73, 41), (83, 34), (76, 23), (57, 24), (47, 31)],
    }
    layers.append(((33, 23, 28), mouths[state]))
    start, count, bottom = {"neutral": (48, 6, 30), "hit": (49, 5, 36),
                            "angry": (49, 5, 35), "stunned": (55, 3, 33)}[state]
    for i in range(count):
        x = start + i * 6
        y = bottom + (int(abs(i-2) * 0.8) if state == "neutral" else 0)
        layers.append(((187-i*4, 169-i*3, 134-i*2),
                       [(x, y), (x+4, y), (x+5, y+4), (x, y+5)]))
    return layers


def texture(name, color, layers=()):
    rng = random.Random(971)
    blocks = [[rng.randrange(-15, 16) for _ in range(32)] for _ in range(32)]
    pixels = []
    for y in range(SIZE):
        for x in range(SIZE):
            rgb = color
            for paint, points in layers:
                if polygon(points, x, y):
                    rgb = paint
            grain = blocks[y//4][x//4] + rng.randrange(-8, 9) + (x+y)%2 * 4
            pixels.extend(max(0, min(255, c + grain)) / 255 for c in rgb)
            pixels.append(1.0)
    image = bpy.data.images.new(name, width=SIZE, height=SIZE, alpha=False)
    image.pixels.foreach_set(pixels)
    image.filepath_raw = str(OUT / (name + ".png"))
    image.file_format = "PNG"
    image.save()
    image.pack()
    return image


def material(name, image):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 1
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.interpolation = "Closest"
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    return mat, tex


def empty(name, parent=None, z=0):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.location.z = z
    return obj


def mesh(name, parent, vertices, faces, mat, uvs):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    data.materials.append(mat)
    layer = data.uv_layers.new()
    for loop in data.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    return obj


def form(name, parent, mat, pos, scale, rotation=0, detail=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = pos
    obj.scale = scale
    obj.rotation_euler.y = rotation
    obj.data.materials.append(mat)
    return obj


def build():
    skin = {state: texture(state, (116, 110, 113), face_layers(state)) for state in STATES}
    face, face_tex = material("Pele pintada", skin["neutral"])
    hood, _ = material("Lã carbonizada", texture("la", (58, 54, 53)))
    cloth, _ = material("Linho envelhecido", texture("linho", (100, 94, 81)))
    leather, _ = material("Couro", texture("couro", (63, 43, 38)))
    iron, _ = material("Ferro oxidado", texture("ferro", (123, 97, 68)))
    hands, _ = material("Pele das mãos", texture("maos", (109, 101, 98)))
    root = empty("Bandido")
    torso = empty("Torso", root, -0.75)
    pivot = empty("PivoCabeca", torso, 1.13)
    head = empty("Cabeca", pivot)
    cowl = empty("Capuz", head)

    rows = [(-.66,.30,.37),(-.55,.47,.52),(-.38,.54,.58),(-.18,.64,.56),
            (.02,.61,.60),(.20,.60,.54),(.39,.55,.52),(.54,.45,.43),(.63,.27,.34)]
    columns = [-1,-.75,-.5,-.25,0,.25,.5,.75,1]
    vertices, uvs, faces = [], [], []
    for z, width, depth in rows:
        for t in columns:
            ridge = (.18 if z == .02 else .08 if z == .20 else .03 if z == -.18 else 0)
            vertices.append((t*width, -depth + .24*abs(t)**1.7 - ridge*max(1-abs(t)*4, 0), z))
            uvs.append(((t+1)/2, (z+.66)/1.29))
    stride = len(columns)
    for row in range(len(rows)-1):
        for col in range(stride-1):
            a = row*stride + col
            faces.extend([(a,a+1,a+stride+1),(a,a+stride+1,a+stride)])
    front_faces = len(faces)
    rings = []
    for row, (z, width, depth) in enumerate(rows):
        ring = list(range(row*stride, (row+1)*stride))
        for step in range(1, 6):
            angle = math.pi*step/6
            rear_depth = .79 - .53*abs(z)/.66
            ring.append(len(vertices))
            vertices.append((width*math.cos(angle), .24-depth+rear_depth*math.sin(angle), z))
            uvs.append((step/6, (z+.66)/1.29))
        rings.append(ring)
    for lower, upper in zip(rings, rings[1:]):
        for i in range(stride-1, len(lower)):
            following = (i+1) % len(lower)
            faces.append((lower[i], lower[following], upper[following], upper[i]))
    faces.extend((rings[0][::-1], rings[-1]))
    skull = mesh("Rosto", head, vertices, faces, face, uvs)
    skull.data.materials.append(hands)
    for polygon in skull.data.polygons[front_faces:]:
        polygon.material_index = 1

    n = 16
    rings = [(.64,.72,-.405,.035),(.78,.88,-.25,.08),(.71,.84,.19,.10),(.50,.65,.48,.12),(.10,.13,.67,.09)]
    vertices, uvs, faces = [], [], []
    for i, (width, height, depth, lift) in enumerate(rings):
        for j in range(n):
            a = j*math.tau/n
            vertices.append((math.cos(a)*width, depth-.12*max(0, math.sin(a)), math.sin(a)*height+lift))
            uvs.append((j/n,i/(len(rings)-1)))
    for i in range(len(rings)-1):
        for j in range(n):
            a, b = i*n+j, i*n+(j+1)%n
            faces.extend([(a,a+n,b+n),(a,b+n,b)])
    faces.append(tuple(range(len(vertices)-n,len(vertices)))[::-1])
    mesh("Lã do capuz", cowl, vertices, faces, hood, uvs)

    form("Gibão", torso, leather, (0,.08,-.42), (.94,.53,1.01), detail=2)
    form("Gola", torso, hood, (0,-.13,.12), (.66,.41,.29), detail=2)
    for side in (-1, 1):
        arm = empty("Braco_E" if side < 0 else "Braco_D", torso)
        arm.location.x = side*.73
        form("Manga", arm, cloth, (side*.13,-.04,-.33), (.38,.45,.63), side*.28, detail=2)
        form("Antebraço", arm, cloth, (side*.18,-.40,-.78), (.28,.55,.26), -side*.18)
        form("Punho", arm, leather, (side*.15,-.76,-.82), (.26,.20,.23))
        form("Mão", arm, hands, (side*.12,-.93,-.83), (.24,.27,.17), detail=2)
        form("Presilha", torso, iron, (side*.40,-.39,-.35), (.075,.057,.094))
        for finger in range(3):
            form("Nó do dedo", arm, hands, (side*.12-.12+finger*.12,-1.03,-.76),
                 (.061,.113,.078))
    form("Fecho", torso, iron, (.19,-.45,-.72), (.14,.076,.13))
    return head, torso, face_tex, skin


def animate(head, torso):
    for name, keys in {
        "idle": [(1,0,0,0),(20,.03,-.04,.02),(40,0,0,0)],
        "slap_reaction": [(1,0,0,0),(3,.1,.44,-.22),(6,.07,.32,-.14)],
        "recover": [(1,.07,.32,-.14),(9,-.04,-.09,.04),(15,0,0,0)],
    }.items():
        for obj, strength in [(head,1),(torso,.38)]:
            for frame, x, z, y in keys:
                obj.rotation_euler = (x*strength,y*strength,z*strength)
                obj.keyframe_insert("rotation_euler", frame=frame)
            action = obj.animation_data.action
            action.name = name + "_" + obj.name
            track = obj.animation_data.nla_tracks.new()
            track.name = name
            track.strips.new(action.name, 1, action)
            track.mute = True
            obj.animation_data.action = None
            obj.rotation_euler = (0,0,0)


def render_previews(face_tex, skin):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 600
    scene.render.resolution_y = 600
    scene.render.resolution_percentage = 100
    scene.world.color = (.10,.10,.10)
    scene.view_settings.view_transform = "Standard"
    for pos, color, energy in [((-3,-5,4),(1,.74,.53),450),((3,-2,2),(.54,.64,1),240)]:
        bpy.ops.object.light_add(type="AREA", location=pos)
        lamp = bpy.context.object
        lamp.rotation_euler = (-lamp.location).to_track_quat("-Z","Y").to_euler()
        lamp.data.color, lamp.data.energy, lamp.data.shape, lamp.data.size = color,energy,"DISK",3
    bpy.ops.object.camera_add()
    camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 3.75
    scene.camera = camera
    for name, angle, state in [("frontal",0,"neutral"),("perfil",90,"neutral"),
                               ("tres-quartos",32,"neutral"),("impacto",0,"hit"),
                               ("irritado",0,"angry"),("atordoado",0,"stunned")]:
        a = math.radians(angle)
        camera.location = (math.sin(a)*7,-math.cos(a)*7,.18)
        camera.rotation_euler = (Vector((0,0,-.26))-camera.location).to_track_quat("-Z","Y").to_euler()
        face_tex.image = skin[state]
        scene.render.filepath = str(PREVIEWS / (name+".png"))
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    SOURCE.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    head, torso, face_tex, skin = build()
    animate(head, torso)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / "bandido.blend"))
    for obj in (head, torso):
        for track in obj.animation_data.nla_tracks:
            track.mute = False
    bpy.ops.export_scene.gltf(filepath=str(OUT / "bandido.glb"), export_format="GLB",
                             export_animation_mode="NLA_TRACKS", export_yup=True)
    for obj in (head, torso):
        for track in obj.animation_data.nla_tracks:
            track.mute = True
        obj.rotation_euler = (0,0,0)
    bpy.context.view_layer.update()
    render_previews(face_tex, skin)
