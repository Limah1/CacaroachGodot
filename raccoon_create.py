import bpy, math, random, os
from mathutils import Vector

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
random.seed(42)

# A small pixel atlas, painted procedurally with ordered dithering.
colors = [(0.88,0.61,0.06), (0.35,0.38,0.39), (0.15,0.18,0.20), (0.72,0.70,0.61), (0.025,0.03,0.035), (0.98,0.94,0.79), (0.56,0.36,0.04), (0.24,0.26,0.26)]
img = bpy.data.images.new('Raccoon_Atlas_64', width=64, height=64, alpha=True)
pixels=[]
for y in range(64):
    for x in range(64):
        c=colors[x//8]
        d=(0.045 if (x+y)%2==0 else -0.045) + (random.random()-0.5)*0.012
        pixels.extend([max(0,min(1,v+d)) for v in c]+[1])
img.pixels = pixels
img.filepath_raw = os.path.join(os.getcwd(), 'raccoon_texture.png')
img.file_format = 'PNG'
img.save()
img.pack()
mat=bpy.data.materials.new('Pixel atlas')
mat.use_nodes=True
nodes=mat.node_tree.nodes
tex=nodes.new('ShaderNodeTexImage')
tex.image=img
tex.interpolation='Closest'
mat.node_tree.links.new(tex.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])

parts=[]
def box(name, loc, scale, color, bone, rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o=bpy.context.object
    o.name=name
    o.scale=scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for v in o.data.vertices:
        v.co.x=round(v.co.x*32)/32
        v.co.y=round(v.co.y*32)/32
        v.co.z=round(v.co.z*32)/32
    o.data.materials.append(mat)
    uv=o.data.uv_layers.active or o.data.uv_layers.new(name='UVMap')
    for p in o.data.polygons:
        p.use_smooth=False
        for li in p.loop_indices:
            vert=o.data.vertices[o.data.loops[li].vertex_index].co
            uv.data[li].uv=((color*8+1+(abs(vert.x*5+vert.y*3)%6))/64, (1+(abs(vert.z*7+vert.x*3)%62))/64)
    vg=o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))),1.0,'REPLACE')
    parts.append(o)
    return o

# Character faces toward -Y; the raised arm is a welcoming presenter pose.
box('Jacket',(0,0,1.30),(.80,.44,.87),0,'Spine')
box('Suit collar',(0,-.245,1.64),(.40,.08,.13),6,'Spine')
box('Head',(0,0,2.04),(.86,.55,.67),1,'Head')
box('Left ear',(-.34,0,2.45),(.23,.22,.28),1,'Head',rot=(0,-.22,0))
box('Right ear',(.34,0,2.45),(.23,.22,.28),1,'Head',rot=(0,.22,0))
box('Left ear inside',(-.34,-.125,2.45),(.12,.04,.16),7,'Head')
box('Right ear inside',(.34,-.125,2.45),(.12,.04,.16),7,'Head')
box('Eye mask',(0,-.286,2.09),(.77,.06,.23),2,'Head')
box('Left eye',(-.22,-.327,2.10),(.09,.04,.09),5,'Head')
box('Right eye',(.22,-.327,2.10),(.09,.04,.09),5,'Head')
box('Muzzle',(0,-.345,1.92),(.38,.20,.19),3,'Head')
box('Nose',(0,-.461,1.98),(.13,.06,.09),4,'Head')
box('Left arm',(-.55,0,1.36),(.25,.31,.66),0,'Arm.L',rot=(0,-.30,0))
box('Left paw',(-.65,-.02,1.02),(.23,.29,.20),2,'Arm.L')
box('Right arm',(.57,0,1.55),(.25,.31,.68),0,'Arm.R',rot=(0,-.95,0))
box('Right paw',(.86,0,1.76),(.22,.27,.20),2,'Arm.R')
box('Left leg',(-.22,0,.57),(.30,.34,.68),0,'Leg.L')
box('Right leg',(.22,0,.57),(.30,.34,.68),0,'Leg.R')
box('Left shoe',(-.22,-.09,.19),(.34,.52,.17),2,'Leg.L')
box('Right shoe',(.22,-.09,.19),(.34,.52,.17),2,'Leg.R')
box('Tail base',(0,.35,.82),(.30,.48,.30),1,'Tail',rot=(.28,0,0))
box('Tail band',(0,.60,.91),(.32,.23,.31),2,'Tail',rot=(.28,0,0))
box('Tail tip',(0,.78,.98),(.28,.20,.27),1,'Tail',rot=(.28,0,0))

bpy.ops.object.select_all(action='DESELECT')
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active=parts[0]
bpy.ops.object.join()
mesh=bpy.context.object
mesh.name='Raccoon_Mesh'

bpy.ops.object.armature_add(enter_editmode=True, location=(0,0,0))
rig=bpy.context.object
rig.name='Raccoon_Rig'
eb=rig.data.edit_bones
eb.remove(eb[0])
def bone(name, head, tail, parent=None):
    b=eb.new(name); b.head=head; b.tail=tail
    if parent: b.parent=eb[parent]
    return b
bone('Root',(0,0,.15),(0,0,.75))
bone('Spine',(0,0,.75),(0,0,1.70),'Root')
bone('Head',(0,0,1.70),(0,0,2.42),'Spine')
bone('Arm.L',(-.37,0,1.63),(-.65,0,1.03),'Spine')
bone('Arm.R',(.37,0,1.63),(.86,0,1.76),'Spine')
bone('Leg.L',(-.22,0,.90),(-.22,0,.20),'Root')
bone('Leg.R',(.22,0,.90),(.22,0,.20),'Root')
bone('Tail',(0,.20,.75),(0,.85,1.0),'Root')
bpy.ops.object.mode_set(mode='OBJECT')
mod=mesh.modifiers.new('Armature','ARMATURE'); mod.object=rig
mesh.parent=rig

world=scene.world
world.color=(.09,.09,.09)
bpy.ops.object.light_add(type='AREA', location=(-3,-4,6))
bpy.context.object.data.energy=450
bpy.context.object.data.shape='DISK'
bpy.context.object.data.size=4
bpy.ops.object.camera_add(location=(4,-7,3.0))
camera=bpy.context.object
camera.rotation_euler=(Vector((0,0,1.30))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO'; camera.data.ortho_scale=3.15
scene.camera=camera
scene.render.engine='BLENDER_EEVEE'
scene.render.resolution_x=270; scene.render.resolution_y=480; scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG'
scene.render.filepath='//raccoon_preview.png'
scene.render.filter_size=0.01
scene.view_settings.view_transform='Standard'
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.getcwd(), 'raccoon_explainer.blend'))
bpy.ops.render.render(write_still=True)
