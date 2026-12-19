import math
from mathutils import Matrix, Vector
from animation import SWEEP_INTERVALS, FALL_ANGLES

def portrait(camera, parts, x, side, aim, render):
    camera.data.ortho_scale = 224/120
    for j in range(SWEEP_INTERVALS+1):
        progress = j/SWEEP_INTERVALS
        pitch = math.radians(55.5-22.5*progress)
        yaw = math.radians(79*progress*(1 if side==0 else -1))
        focus = Vector((0,0,56/120/math.cos(pitch)))
        camera.location = focus + Vector((0,-20*math.cos(pitch),20*math.sin(pitch)))
        aim(camera, focus)
        rest = Matrix.Rotation(-yaw,4,'Z') @ Matrix.Translation((-x,0,0))
        for obj, original in parts:
            obj.matrix_world = rest @ original
            obj.hide_render = False
        render('king%d_%d'%(side,j),144,224)
    for obj,_ in parts:
        obj.hide_render = True


def bake(scene, camera, board, groups, aim, render):
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 9
    camera.location = (0, 0, 20)
    camera.rotation_euler = (0, 0, 0)
    for _, parts in groups:
        for obj, _ in parts:
            obj.hide_render = True
    render('marble', 1080, 1080)
    for obj in board:
        obj.hide_render = True
    for idx in range(-SWEEP_INTERVALS, SWEEP_INTERVALS+1):
        yaw = math.radians(79*idx/SWEEP_INTERVALS)
        pitch = math.radians(55.5 - 22.5*abs(idx)/SWEEP_INTERVALS)
        camera.data.ortho_scale = 18
        camera.location = (0,-20*math.cos(pitch),20*math.sin(pitch)+.45)
        aim(camera, (0,0,.45))
        for x, parts in groups:
            pivot = Matrix.Translation((x,0,0))
            rotation = pivot @ Matrix.Rotation(-yaw,4,'Z') @ pivot.inverted()
            for obj, original in parts:
                obj.matrix_world = rotation @ original
                obj.hide_render = False
        render('sweep%d'%idx,2160,240)
    for _, parts in groups:
        for obj, _ in parts:
            obj.hide_render=True
    samples = scene.cycles.samples
    scene.cycles.samples = 10
    camera.data.ortho_scale = 304/122
    focus = Vector(((152-72)/122,0,(166-108)/122/math.cos(pitch)))
    camera.location = focus + Vector((0,-20*math.cos(pitch),20*math.sin(pitch)))
    aim(camera,focus)
    for side, index in enumerate([5,11]):
        x, parts = groups[index]
        yaw = math.radians(79 if side==0 else -79)
        rest = Matrix.Rotation(-yaw,4,'Z') @ Matrix.Translation((-x,0,0))
        body = [rest @ world @ v.co for obj,world in parts for v in obj.data.vertices]
        for frame, degrees in enumerate(FALL_ANGLES):
            angle = math.radians(degrees)
            tilt = Matrix.Rotation(angle,4,'Y')
            z = -min((tilt @ vertex).z for vertex in body)
            place = Matrix.Translation((.395*(1-math.cos(angle)),0,z))
            for obj,original in parts:
                obj.matrix_world = place @ tilt @ rest @ original
                obj.hide_render = False
            render('fall%d_%d'%(side,frame),608,432)
        for obj,_ in parts:
            obj.hide_render=True
    for side, index in enumerate([5,11]):
        x, parts = groups[index]
        portrait(camera, parts, x, side, aim, render)
    scene.cycles.samples = samples
