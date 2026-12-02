"""Blender 4.5 --background --factory-startup --python tools/arte/gerar_duelo_gotico.py"""
import runpy
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np

BASE = Path(__file__).resolve().parents[2]
SOURCE = BASE / "docs/gothic-tavern/fonte/duelo_gotico"
OUT = BASE / "game/taverna/arte/duelo_gotico"
rig = runpy.run_path(str(Path(__file__).with_name("gerar_bandido.py")))


def frames(name, cols, rows):
    image = bpy.data.images.load(str(SOURCE / name))
    w, h = image.size
    array = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(array)
    array = array.reshape(h, w, 4)[::-1].copy()
    r, g, b = array[:, :, :3].transpose(2, 0, 1)
    array[:, :, 3] = ~((g > r * 1.38 + .035) & (g > b * 1.38 + .035))
    if cols == 3:
        # Os figurantes e a mão ocupam larguras diferentes na prancha.
        gaps = [round(w * 240 / 640), round(w * 456 / 640)]
        return np.split(array, gaps, axis=1)
    return [cell.copy() for row in np.array_split(array, rows) for cell in np.array_split(row, cols, axis=1)]


def bounds(frame):
    y, x = np.where(frame[:, :, 3] > .5)
    return x.min(), y.min(), x.max()+1, y.max()+1


def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def seal_diagonal_contacts(occupied, coverage):
    # Cells that touch only at a corner would share a vertical edge with four faces.
    changed = True
    while changed:
        changed = False
        for y in range(coverage.shape[0] - 1):
            for x in range(coverage.shape[1] - 1):
                a, b, c, d = (x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)
                square = {a, b, c, d}
                if (square & occupied) in ({a, d}, {b, c}):
                    occupied.add(max(sorted(square - occupied), key=lambda p: coverage[p[1], p[0]]))
                    changed = True


def fill_texture_edges(pixels, alpha, padding):
    colors = pixels.copy()
    # Remove green-screen spill even on pixels within the opaque silhouette.
    red, green, blue = colors[:, :, :3].transpose(2, 0, 1)
    np.minimum(green, .86*red + .14*blue, out=green)
    filled = alpha.copy()
    h, w = alpha.shape
    for _ in range(padding):
        mask = np.pad(filled, 1)
        rgb = np.pad(colors[:, :, :3], ((1, 1), (1, 1), (0, 0)))
        for y, x in ((0, 1), (2, 1), (1, 0), (1, 2)):
            new = mask[y:y+h, x:x+w] & ~filled
            colors[new, :3] = rgb[y:y+h, x:x+w][new]
            filled |= new
    colors[~filled, :3] = (.17, .09, .08)
    colors[:, :, 3] = 1.0
    return colors


def relief(name, frame, height, bottom, parent, solid=False):
    pixels = np.pad(frame, ((2,2),(2,2),(0,0)))
    h,w = pixels.shape[:2]
    nx, ny = max(12,round(64*w/h)), 64
    xs = np.linspace(0,w-1,nx+1).astype(int)
    ys = np.linspace(0,h-1,ny+1).astype(int)
    alpha = pixels[:,:,3] > .5
    if solid:
        alpha &= pixels[:,:,1] <= pixels[:,:,0] * .99 + .008
    texture = fill_texture_edges(pixels, alpha, 3 * math.ceil(max(w/nx,h/ny))) if solid else pixels
    image = bpy.data.images.new(name, width=w, height=h, alpha=not solid)
    image.pixels.foreach_set(np.ascontiguousarray(texture[::-1]).ravel())
    image.pack()
    mat, tex = rig["material"](name, image)
    shader = mat.node_tree.nodes.get("Principled BSDF")
    if solid:
        mat.use_backface_culling = True
    else:
        mat.node_tree.links.new(tex.outputs["Alpha"], shader.inputs["Alpha"])
        mat.surface_render_method = "DITHERED"
    coverage = np.array([[alpha[ys[y]:ys[y+1]+1,xs[x]:xs[x+1]+1].mean()
                          for x in range(nx)] for y in range(ny)])
    occupied = {(x,y) for y in range(ny) for x in range(nx)
                if coverage[y,x] > (.42 if solid else 0)}
    if solid:
        seal_diagonal_contacts(occupied, coverage)
    inside = alpha[np.ix_(ys,xs)]
    depth = inside.astype(float)
    for _ in range(12):
        padded = np.pad(inside,1)
        inside = inside & padded[:-2,1:-1] & padded[2:,1:-1] & padded[1:-1,:-2] & padded[1:-1,2:]
        depth += inside
    vertices, faces, uvs, indices = [], [], [], {}
    side_uvs = {}

    def vertex(x,y,side):
        key = x,y,side
        if key not in indices:
            u,v = x/nx, 1-y/ny
            rim = np.interp(v, [0, .24, .45, .62, .78, 1], [.040, .038, .047, .035, .027, .022]) if solid else .012
            thickness = height*(rim + (.014 if solid else .018)*depth[y,x]**.65)
            indices[key] = len(vertices)
            vertices.append(((u-.5)*height*w/h,side*thickness,bottom+height*v))
            uvs.append((u,v))
        return indices[key]

    for x,y in sorted(occupied):
        corners = [(x,y),(x,y+1),(x+1,y+1),(x+1,y)]
        front = [vertex(i,j,-1) for i,j in corners]
        back = [vertex(i,j,1) for i,j in corners]
        faces.extend([front,back[::-1]])
        for i,neighbor in enumerate(((x-1,y),(x,y+1),(x+1,y),(x,y-1))):
            if neighbor not in occupied:
                j = (i+1)%4
                faces.append([front[j],front[i],back[i],back[j]])
                if solid:
                    # The side uses an inward strip of the same skin or cuff texture.
                    du = (x - neighbor[0]) * .8/nx
                    dv = (neighbor[1] - y) * .8/ny
                    u, v = uvs[front[i]]
                    s, t = uvs[front[j]]
                    side_uvs[len(faces)-1] = [(s,t),(u,v),(u+du,v+dv),(s+du,t+dv)]
    obj = rig["mesh"](name,parent,vertices,faces,mat,uvs)
    layer = obj.data.uv_layers.active.data
    for face, coords in side_uvs.items():
        for loop, uv in zip(obj.data.polygons[face].loop_indices, coords):
            layer[loop].uv = uv
    return obj


def validate_palm(obj):
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    assert all(edge.is_manifold and edge.is_contiguous for edge in mesh.edges), "Aresta aberta ou invertida na palma"
    assert all(vertex.is_manifold for vertex in mesh.verts), "Vértice não manifold na palma"
    assert all(face.calc_area() > 1e-10 for face in mesh.faces), "Face degenerada na palma"
    assert mesh.calc_volume(signed=True) > 0, "Normais da palma orientadas para dentro"
    uv_layer = mesh.loops.layers.uv.active
    for face in mesh.faces:
        coords = [loop[uv_layer].uv for loop in face.loops]
        assert abs(sum(a.x*b.y - a.y*b.x for a,b in zip(coords, coords[1:] + coords[:1]))) > 1e-10, "UV degenerado na palma"
    print(f"Palma validada: {len(mesh.verts)} vértices, {len(mesh.edges)} arestas, {len(mesh.faces)} faces")
    mesh.free()


def save(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/(name+".blend")))
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")), export_animation_mode="NLA_TRACKS")


def render_palm(obj):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 1020, 640
    scene.render.resolution_percentage = 100
    scene.world.color = (.10,.10,.10)
    scene.view_settings.view_transform = "Standard"
    for x, degrees in [(-1.5, 0), (0, -48), (1.38, -90)]:
        copy = obj.copy()
        bpy.context.collection.objects.link(copy)
        copy.location.x = x
        copy.rotation_euler.z = math.radians(degrees)
    bpy.data.objects.remove(obj, do_unlink=True)
    for position, color, energy in [((-3,-4,4),(1,.79,.60),510),((4,-3,1),(.60,.74,1),280)]:
        bpy.ops.object.light_add(type="AREA", location=position)
        light = bpy.context.object
        light.rotation_euler = (-light.location).to_track_quat("-Z","Y").to_euler()
        light.data.color, light.data.energy, light.data.size = color, energy, 4
    bpy.ops.object.camera_add(location=(0,-7,.175), rotation=(math.pi/2,0,0))
    scene.camera = bpy.context.object
    scene.camera.data.type = "ORTHO"
    scene.camera.data.ortho_scale = 4.7
    scene.render.filepath = str(SOURCE.parents[1] / "previas/palma-vistas.png")
    bpy.ops.render.render(write_still=True)


def build_extras(palm_only):
    extras = frames("figurantes_mao.png",3,1)
    for name,p,height,base in zip(("campones","camponesa","palma"),extras,(2.6,2.6,2.45),(-2,-2,-1.05)):
        if palm_only and name != "palma":
            continue
        reset()
        x,y,r,b = bounds(p)
        obj = relief(name,p[y:b,x:r],height,base,None,solid=name == "palma")
        if name == "palma":
            validate_palm(obj)
        save(name)
        if palm_only:
            render_palm(obj)


bpy.context.preferences.filepaths.save_version = 0
if "--" in sys.argv and sys.argv[sys.argv.index("--")+1:] == ["palma"]:
    build_extras(palm_only=True)
    sys.exit(0)

reset()
poses = frames("bustos.png",2,2)
ph, pw = poses[0].shape[:2]
portrait = poses[0][int(ph*.04):int(ph*.56),int(pw*.31):int(pw*.66)]
portrait = np.ascontiguousarray(portrait[::-1])
image = bpy.data.images.new("Retrato",width=portrait.shape[1],height=portrait.shape[0],alpha=True)
image.pixels.foreach_set(portrait.ravel())
image.filepath_raw = str(OUT/"retrato.png")
image.file_format = "PNG"
image.save()
boxes = [bounds(p) for p in poses]
left, top = min(b[0] for b in boxes), min(b[1] for b in boxes)
right, bottom = max(b[2] for b in boxes), max(b[3] for b in boxes)
torso = rig["empty"]("Torso")
head = rig["empty"]("Cabeca",torso,.42)
hood = rig["empty"]("Capuz",head)
for name,p in zip(("neutral","angry","hit","stunned"),poses):
    relief(name,p[top:bottom,left:right],4.1,-2.65,hood)
rig["animate"](head,torso)
for obj in (head,torso):
    for track in obj.animation_data.nla_tracks:
        track.mute = False
save("bandido")

build_extras(palm_only=False)
