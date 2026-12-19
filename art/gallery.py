from mathutils import Matrix

def cover(scene, camera, groups, aim, render):
    for _,parts in groups:
        for obj,_ in parts:
            obj.hide_render=True
    for index,cx,cy,angle in [(1,.5,-.5,.29),(9,-.5,.5,.2),(11,1.5,.5,.3),(6,-1.5,1.5,0),(8,2.5,1.5,0)]:
        x,parts=groups[index]
        place=Matrix.Translation((cx,cy,0)) @ Matrix.Rotation(angle,4,'Z') @ Matrix.Translation((-x,0,0))
        for obj,world in parts:
            obj.matrix_world=place @ world
            obj.hide_render=False
    camera.data.type='PERSP'
    camera.data.lens=62
    camera.location=(1.35,-6.85,2.43)
    aim(camera,(.5,-.5,.32))
    samples=scene.cycles.samples
    scene.cycles.samples=36
    render('cover',1398,1398)
    scene.cycles.samples=samples
    for _,parts in groups:
        for obj,world in parts:
            obj.matrix_world=world
