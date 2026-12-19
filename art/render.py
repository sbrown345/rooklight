import bpy as b, math, os, json
from mathutils import Matrix, Vector
from math import sin,cos,pi
from bpy_extras.object_utils import world_to_camera_view
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=5
s.cycles.use_denoising=True
s.cycles.max_bounces=3
s.render.film_transparent=True
s.render.resolution_percentage=100
s.world=b.data.worlds.new("Gallery")
s.world.color=(.28,.31,.4)
s.view_settings.view_transform='AgX'
def material(name,color,metal=0,rough=.26,grain=False):
    m=b.data.materials.new(name)
    m.use_nodes=True
    tree=m.node_tree
    shader=tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=(*color,1)
    shader.inputs['Metallic'].default_value=metal
    shader.inputs['Roughness'].default_value=rough
    if grain:
        n=tree.nodes.new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value=5
        n.inputs['Distortion'].default_value=2
        ramp=tree.nodes.new('ShaderNodeValToRGB')
        for e,v,f in zip(ramp.color_ramp.elements,[.32,.68],[.55,1.22]):
            e.position=v
            e.color=(*(x*f for x in color),1)
        tree.links.new(n.outputs[0],ramp.inputs[0])
        tree.links.new(ramp.outputs[0],shader.inputs[0])
    return m
gold=material('Brass',(.92,.47,.11),.82)
oak=material('Walnut',(.11,.035,.012),.12,.32,True)
tiles=[material('Celadon',(.47,.57,.45),0,.48,True),material('Jade',(.021,.112,.09),.12,.44,True)]
ivory=material('Ivory',(.97,.78,.51),.13)
onyx=material('Obsidian',(.012,.019,.042),.38,.21)
def finish(o,m,bevel=0):
    o.data.materials.append(m)
    if bevel:
        mod=o.modifiers.new("Edge","BEVEL")
        mod.width=bevel
        mod.segments=3
    return o
def box(x,y,z,w,d,h,m,r=.01):
    b.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
    o=b.context.object
    o.dimensions=(w,d,h)
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,m,r)
for z,w,h,m in [(-.26,8.46,.16,oak),(-.18,8.51,.05,gold),(-.118,8.55,.1,oak),(-.066,8.44,.025,gold),(-.045,8.37,.03,oak),(-.029,8.09,.02,gold)]:
    box(0,0,z,w,w,h,m)
for i in range(64):
    box(i%8-3.5,3.5-i//8,-.015,.998,.998,.03,tiles[(i+i//8)%2])
board=list(s.objects)
def lathe(x,profile,m):
    v=[(x+r*cos(i*pi/24),r*sin(i*pi/24),z) for r,z in profile for i in range(48)]
    faces=[]
    for j in range(len(profile)-1):
        for i in range(48):
            a=j*48+i
            c=j*48+(i+1)%48
            faces.append((a,c,c+48,a+48))
    mesh=b.data.meshes.new('Turned')
    mesh.from_pydata(v,[],faces)
    o=b.data.objects.new('Piece',mesh)
    s.collection.objects.link(o)
    for p in mesh.polygons:p.use_smooth=True
    finish(o,m)
def ball(x,y,z,r,m):
    b.ops.mesh.primitive_uv_sphere_add(radius=r,location=(x,y,z))
    finish(b.context.object,m)
groups=[]
for i in range(12):
    before=set(s.objects)
    x=(i-5.5)*1.5
    m=ivory if i<6 else onyx
    k=i%6
    h=[.39,.36,.57,.55,.65,.7][k]
    r=.32 if not k else .395
    lathe(x,[(0,0),(r,0),(r,.06),(r*.9,.12),(r*.79,.14),(.245,.18),(.19,.23),(.125,h-.08),(.13,h-.04),(.245,h),(.24,h+.04),(0,h+.04)],m)
    lathe(x,[(r,.065),(r,.095),(r*.85,.12)],gold)
    if k==0:ball(x,0,h+.155,.184,m)
    if k==1:
        outline=[(-.27,.35),(-.14,.56),(-.34,.6),(-.39,.74),(-.18,.98),(-.14,1.16),(.01,1.03),(.18,.95),(.31,.71),(.29,.35)]
        mesh=b.data.meshes.new('Horse')
        mesh.from_pydata([(x+a,y,z) for y in [-.146,.146] for a,z in outline],[],[tuple(range(10)),tuple(reversed(range(10,20)))]+[(j,j+10,(j+1)%10+10,(j+1)%10) for j in range(10)])
        o=b.data.objects.new("Knight",mesh)
        s.collection.objects.link(o)
        finish(o,m,.047)
        ball(x-.145,-.15,.856,.043,gold)
        for j in range(4):box(x+.13+j*.045,0,.97-j*.089,.105,.305,.105,gold,.03)
    if k==2:
        lathe(x,[(.14,h),(.235,h+.14),(.17,h+.31),(.03,h+.49),(0,h+.5)],m)
        ball(x,0,h+.49,.06,gold)
        box(x+.075,-.173,h+.26,.052,.056,.274,gold).rotation_euler.y=.55
    if k==3:
        lathe(x,[(.22,.41),(.24,.63),(.32,.69),(.32,.81),(0,.81)],m)
        for j in range(6):
            a=j*pi/3
            box(x+.248*cos(a),.248*sin(a),.86,.15,.14,.14,m).rotation_euler.z=a
    if k==4:
        lathe(x,[(.13,h),(.27,.95),(.28,1),(0,1)],m)
        for j in range(8):
            a=j*pi/4
            ball(x+.24*cos(a),.24*sin(a),1.03,.068,gold)
        ball(x,0,1.08,.112,m)
    if k==5:
        lathe(x,[(.14,h),(.25,.91),(.17,1),(0,1)],m)
        box(x,0,1.15,.114,.115,.43,gold)
        box(x,0,1.18,.36,.12,.113,gold)
    b.context.view_layer.update()
    groups.append((x,[(obj,obj.matrix_world.copy()) for obj in s.objects if obj not in before]))
pieces=[o for o in s.objects if o not in board]
b.ops.object.camera_add()
cam=s.camera=b.context.object
def aim(o,pt):
    o.rotation_euler=(Vector(pt)-o.location).to_track_quat('-Z','Y').to_euler()
for pos,power,size,color in [((-5,-6,10),1250,5,(1,.87,.72)),((4,5,7),1500,4,(.72,.88,1)),((0,-4,4),175,3,(1,.84,.65))]:
    b.ops.object.light_add(type='AREA',location=pos)
    light=b.context.object
    light.data.energy=power
    light.data.shape='DISK'
    light.data.size=size
    light.data.color=color
    aim(light,(0,0,0))
def render(name,w,h):
    s.render.resolution_x=w
    s.render.resolution_y=h
    s.render.filepath=os.path.abspath('out/'+name+'.png')
    b.ops.render.render(write_still=True)
import sys
sys.path.insert(0,os.path.dirname(__file__))
from gallery import cover
cover(s,cam,groups,aim,render)
if '--cover-only' in sys.argv:
    sys.exit(0)
from finale import bake
bake(s,cam,board,groups,aim,render)
if '--finale-only' in sys.argv:
    sys.exit(0)
for o in board:o.hide_render=True
cam.data.type='ORTHO'
cam.data.ortho_scale=18
for j in [0,4,8,12,16]:
    a=math.radians(73-35*j/16)
    cam.location=(0,-20*cos(a),.45-20*sin(a))
    aim(cam,(0,0,.45))
    render('mirror%d'%j,2160,240)
frames={}
for j in [8,0,16,17,18]+[v for v in range(17) if v%8]:
    yaw=math.radians((j-8)*1.5 if j<=16 else 0)
    a=math.radians(73 if j==17 else 38 if j==18 else 55.5)
    scale=41 if j==18 else 37
    for o in pieces:o.hide_render=True
    for o in board:o.hide_render=False
    dist=24
    cam.data.type='PERSP' if j==18 else 'ORTHO'
    cam.data.ortho_scale=466/scale
    cam.data.lens=36*dist*scale/466
    cam.location=(dist*cos(a)*sin(yaw),-dist*cos(a)*cos(yaw),dist*sin(a))
    aim(cam,(0,0,0))
    render('board%d'%j,932,932)
    def project(x,y):
        p=world_to_camera_view(s,cam,Vector((x,y,0)))
        return [round(466*p.x),round(466*(1-p.y))]
    frames[j]=dict(corners=[project(x-4,4-y) for y in range(9) for x in range(9)],
                   centers=[project(x-3.5,3.5-y) for y in range(8) for x in range(8)],
                   elevation=a,scale=scale)
    for x,parts in groups:
        pivot=Matrix.Translation((x,0,0))
        rotate=pivot @ Matrix.Rotation(-yaw,4,'Z') @ pivot.inverted()
        for obj,original in parts:
            obj.matrix_world=rotate @ original
            obj.hide_render=False
    for o in board:o.hide_render=True
    cam.data.type='ORTHO'
    cam.data.ortho_scale=18
    cam.location=(0,-20*cos(a),20*sin(a)+.45)
    aim(cam,(0,0,.45))
    render('men%d'%j,2160,240)
    json.dump(frames,open('out/poses.json','w'))
