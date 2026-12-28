"""Rebuild AVYAKTA's five mesh assets with Blender 4.3+.
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/build.py
The front is -Y in Blender (+Z after glTF export). Units are meters.
"""
from math import sin, cos, pi, tau
from mathutils import Vector
from pathlib import Path
from random import Random
import bpy
import bmesh

out = Path(__file__).resolve().parents[1] / 'assets' / 'models'
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
v, f, pigment = [], [], []
gold, amber, sun, sand, red, deep = 'ffb932', 'cc6a1c', 'ffec98', 'f4b370', 'b05632', '692f2c'
aqua = '50ffff'
rng = Random(178)
r = rng.uniform


def face(ids, c):
    f.append(ids)
    pigment.append(c)


def save(name):
    m = bpy.data.meshes.new(name)
    m.from_pydata(v, [], f)
    colors = m.color_attributes.new(name='Tint', type='BYTE_COLOR', domain='CORNER')
    for p,c in zip(m.polygons,pigment):
        p.material_index = int(c == aqua)
        rgba = [int(c[i:i+2],16)/255 for i in (0,2,4)] + [1]
        for loop in p.loop_indices:
            colors.data[loop].color_srgb = rgba
    for i in range(1 + (aqua in pigment)):
        mat = bpy.data.materials.new('Luminous' if i else 'Mineral')
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get('Principled BSDF')
        bsdf.inputs['Roughness'].default_value = .76
        mat.use_backface_culling = name != 'lotus'
        if i:
            bsdf.inputs['Emission Color'].default_value = (.06, .92, 1, 1)
            bsdf.inputs['Emission Strength'].default_value = 2.3
        tint = mat.node_tree.nodes.new('ShaderNodeVertexColor')
        tint.layer_name='Tint'
        mat.node_tree.links.new(tint.outputs['Color'], bsdf.inputs['Base Color'])
        m.materials.append(mat)
    obj = bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    print(name, sum(len(t)-2 for t in f), 'tris',tuple(obj.dimensions))
    bpy.ops.export_scene.gltf(filepath=str(out / (name+'.glb')), use_selection=True,
                              export_format='GLB', export_yup=True, export_extras=False)
    bpy.data.objects.remove(obj,do_unlink=True)
    v.clear()
    f.clear()
    pigment.clear()


def turn(x,y,z,a):
    return (x*cos(a)-y*sin(a), y*cos(a)+x*sin(a), z)


def band(c,start,n):
    for i in range(n):
        j = (i+1)%n
        face([start+i,start+j,start+n+j,start+n+i],c)


def tower(x,y,levels,c,n=4,aspect=1,a=0):
    # Pairs of height and radius. Squares use half-width.
    first = len(v)
    for k,(z,w) in enumerate(levels):
        for i in range(n):
            angle = i*tau/n
            if n==4:
                u,h = [(1,-1),(1,1),(-1,1),(-1,-1)][i]
            else:
                u,h = cos(angle),sin(angle)
            v.append(turn(x+w*u,y+w*h*aspect,z,a))
        if k:
            band(c if isinstance(c,str) else c[k-1],first+(k-1)*n,n)
    face(list(reversed(range(first,first+n))),c if isinstance(c,str) else c[0])
    face(list(range(len(v)-n,len(v))),c if isinstance(c,str) else c[-1])


def box(x,y,z,w,d,h,c,a=0):
    tower(x,y,[(z,w*.5),(z+h,w*.5)],c,4,d/w,a)


def tube(points,radii,c,n=6):
    pts = [Vector(p) for p in points]
    first = len(v)
    prev = (pts[1]-pts[0]).normalized().orthogonal().normalized()
    for k,(p,w) in enumerate(zip(pts,radii)):
        axis = (pts[min(k+1,len(pts)-1)]-pts[max(0,k-1)]).normalized()
        side = axis.cross(prev).normalized()
        prev = side.cross(axis)
        for i in range(n):
            v.append(tuple(p+w*(prev*cos(i*tau/n)+side*sin(i*tau/n))))
        if k:
            band(c,first+(k-1)*n,n)
    face(list(reversed(range(first,first+n))),c)
    face(list(range(len(v)-n,len(v))),c)


def orb(x,y,z,sx,sy,sz,c,n=8):
    tower(x,y,[(z+sz*h,sx*w) for h,w in [(-1,.21),(-.64,.79),(0,1),(.68,.77),(1,.18)]],c,n,sy/sx)


def finial(x,y,z,s):
    tower(x,y,[(z+h*s,w*s) for h,w in [(0,.31),(.15,.32),(.26,.19),(.44,.36),(.68,.24),(.76,.15),(.84,.18),(1.3,.015)]],[gold,amber,sun,gold,amber,gold,sun],10)


def shrine():
    tower(0,0,[(0,6),(.28,6),(.45,5.72),(.58,5.85),(1.1,5.65),(1.23,5.94),(1.34,6),(1.52,5.9)],
          [red,sand,gold,red,deep,gold,sand])
    for i in range(8):
        box(0,-7.9+i*.32,0,4.3,.34,.19*(i+1),sand)
        box(0,-8+i*.32,.19*(i+1)-.045,4.38,.16,.05,gold)
    box(0,0,1.5,8,8,4.3,red)
    for k in range(4):
        a = k*pi/2
        for j in [-4.96,-2.93,2.93,4.96]:
            x,y,_=turn(j,-4.96,0,a)
            if k == 0 or abs(j)<4:
                tower(x,y,[(1.5,.6),(1.82,.6),(2,.47),(2.14,.52),(2.24,.4),(4.8,.35),(4.98,.52),(5.22,.43),(5.55,.66)],
                      [red,gold,sand,gold,sand,gold,red,sand])
                tower(x,y,[(2.35,.54),(2.5,.5),(4.4,.49),(4.55,.54)], [amber,gold,amber],8)
        box(0,-4.07,1.5,4.2,.25,4.05,deep,a)
        box(0,-4.27,1.5,3.5,.2,3.85,gold,a)
        box(0,-4.44,1.5,3,.17,3.55,'114b59',a)
        box(0,-4.56,1.5,2.36,.1,3.35,aqua,a)
        for j in [-1,1]:
            box(1.75*j,-4.7,1.52,.34,.48,3.4,sand,a)
            box(1.75*j,-4.72,4.6,.51,.6,.34,gold,a)
        for i in range(16):
            angle = tau*i/16
            x,y,z=turn(1.38*cos(angle),-4.82,4.15+1.38*sin(angle),a)
            orb(x,y,z,.16,.16,.16,sun,6)
    tower(0,0,[(5.48,5.56),(5.69,5.97),(5.8,5.97),(6.04,5.61)],
          [red,sun,amber])
    for tier in range(5):
        w = 4.63-.72*tier
        z = 6+tier*1.72
        tower(0,0,[(z,w),(z+.18,w+.19),(z+.29,w+.19),(z+.43,w),(z+1.18,w-.12),(z+1.34,w+.33),(z+1.46,w+.33),(z+1.73,w-.33)],
              [red,gold,amber,sand,red,sun,gold])
        for k in range(4):
            a = k*pi/2
            for j in range(tier-4,5-tier):
                x = j*.94
                box(x,-w,z+.4,.62,.33,.8,red,a)
                box(x,-w-.13,z+.5,.39,.16,.58,deep,a)
                box(x,-w-.24,z+.53,.11,.09,.51,gold,a)
            for t in [-1,1]:
                box(.52*t,-w-.2,z+.31,.23,.51,1.12,gold,a)
            # Chamfered miniature rooflets on projecting central bays.
            x,y,_=turn(0,-w,0,a)
            tower(x,y,[(z+1.28,.89),(z+1.44,.91),(z+1.89,.45),(z+2,.35)],[sun,gold,sun],8)
            x,y,_=turn(w,-w,0,a)
            tower(x,y,[(z,.41),(z+1.3,.37),(z+1.45,.54),(z+1.9,.16)], [gold,sun,amber])
            finial(x,y,z+1.84,.55)
    tower(0,0,[(14.57,1.23),(14.9,1.4),(15.16,1.4),(15.4,1.84),(15.62,1.93),(16.43,1.46),(16.94,.67),(17,.47)],
          [red,sand,amber,sun,gold,gold,amber],16)
    for i in range(16):
        a = tau*i/16
        tube([turn(1.92,0,15.61,a),turn(1.48,0,16.43,a),turn(.68,0,16.93,a)],[.08,.065,.025],sun,4)
    finial(0,0,17,1.6)

    # Plinth guardians and side rails.
    for side in [-1,1]:
        x = side*3.83
        tower(x,-6.5,[(0,1.12),(.27,1.12),(.44,.97),(1.18,.97),(1.28,1.09),(1.4,1.09)],
              [red,sand,red,gold,sand],4,1.34)
        for i in range(8):
            box(side*2.45,-7.9+i*.32,0,.56,.33,.19*(i+1)+.36,red)
            box(side*2.45,-7.9+i*.32,.19*(i+1)+.36,.61,.33,.17,sand)
        stone='dc9971'
        orb(x,-6.43,2,.57,.84,.57,stone)
        orb(x,-7.05,2.14,.41,.51,.49,stone)
        for t in [-1,1]:
            for dy in [-.47,.47]:
                tower(x+t*.29,-6.5+dy,[(1.4,.17),(1.94,.2)],stone,6)
            orb(x+t*.425,-6.96,2.22,.23,.13,.32,sand,6)
            tube([(x+.18*t,-7.39,2),(x+.22*t,-7.64,1.78)], [.067,.015],sun)
            orb(x+t*.25,-7.445,2.21,.042,.042,.045,deep,5)
        tube([(x,-7.27,2.25),(x,-7.55,2.08),(x,-7.64,1.63),(x,-7.83,1.59)],
             [.23,.15,.1,.075],stone)
    save('shrine')


def tree():
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm,subdivisions=1,radius=1)
    bm.verts.index_update()
    def tuft(x,y,z,w,c):
        start=len(v)
        for p in bm.verts:
            v.append(tuple(Vector((x,y,z))+Vector((p.co.x,p.co.y,p.co.z*.54))*w*r(.87,1.16)))
        for poly in bm.faces:
            face([start+p.index for p in poly.verts],c)
    bark = '703c30'
    tube([(0,0,-.33),(.12,0,.7),(-.27,.1,2.8),(.45,-.17,4.6),(0,0,7.6)],[1.15,.78,.57,.53,.12],bark,8)
    for i in range(9):
        a = tau*i/9
        d = r(2.65,3.94)
        h = r(4.9,6.95)
        tube([turn(x,y,z,a) for x,y,z in [(2.6,.3,-.12),(1.3,0,.32),(.6,.12,1.2),(.18,0,2.8),(1,.2,h-1.65),(d,-.5,h)]],
             [.06,.27,.48,.42,.33,.13],'864d34',6)
        for j in range(2):
            length = r(1.1,3.4) if i%3 or j else h
            dist = d-.5*j
            tube([turn(dist+y,0,z,a) for y,z in [(-.4,h),(-.19,h-.86),(-.1,h-length)]],[.095,.07,.018],bark,4)
        for dx,dy,dz,s,c in [(0,0,0,1.92,'12605b'),(.3,1,.26,1.32,'19816c'),(-.22,0,1.05,1.66,'309967'),(-.7,.3,1.36,1.18,'82ba62')]:
            tuft(*turn(d+dx,dy,h+dz,a),s,c)
    tuft(0,0,7.4,3,'207961')
    tuft(-.5,-.35,8.18,2.25,'65b965')
    bm.free()
    save('tree')


def rock():
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1)
    bm.verts.index_update()
    for vert in bm.verts:
        x,y,z = vert.co*r(.83,1.15)
        v.append((x,y*.82,z*.78+.24))
    for poly in bm.faces:
        face([p.index for p in poly.verts],'baaaa0' if poly.normal.z>.55 else '887a78')
    bm.free()
    save('rock')


def lotus():
    for i in range(3):
        for j in range(9):
            a = tau*j/9+i*.36
            start = len(v)
            for k in range(6):
                t=k/5
                s=sin(t*pi)
                for y in [-1,0,1]:
                    v.append(turn(.11+t*(.95-i*.22),y*(.29*s+.005),.04+t*t*(.28+i*.24)+.09*abs(y)*s,a))
                if k:
                    for l in range(2):
                        p=start+(k-1)*3+l
                        ids=[p,p+3,p+4,p+1]
                        face(ids,['bf2860','ff4875','ff76a5','ffabc5','fff2e3'][k-1])

    orb(0,0,.15,.23,.23,.18,gold)
    for i in range(10):
        orb(*turn(.18,0,.34,tau*i/10),.039,.039,.073,sun,6)
    save('lotus')


def jiva():
    skin = 'a45230'
    hair = '281721'
    robe = 'f26a14'
    for i in [-1,1]:
        orb(i*.12,-.04,.065,.083,.15,.065,skin,6)
        tube([(i*.21,0,1.27),(i*.3,0,1.02),(i*.3,-.12,.79)],[.09,.071,.052],skin)
        orb(i*.305,-.12,.765,.056,.063,.1,skin,6)
        tower(i*.3,-.105,[(.844,.063),(.885,.061)],gold,8)
    tower(0,0,[(.1,.307),(.135,.306),(.19,.298),(.77,.224),(.9,.18),(.99,.183),(1.3,.273),(1.38,.112)],
          [red,sun,robe,amber,gold,robe,'ff9e22'],12,.76)
    tube([(-.2,.02,.18),(-.13,-.14,.78),(-.15,-.1,.97),(.19,-.131,1.31),(.17,.1,1.3)],
         [.104,.094,.09,.119,.105],red,6)
    orb(0,0,1.415,.099,.093,.146,skin)
    orb(0,0,1.574,.157,.152,.19,skin,10)
    orb(0,.032,1.658,.17,.17,.142,hair)
    orb(0,.1,1.753,.092,.106,.1,hair)
    for i in [-1,1]:
        orb(.057*i,-.146,1.571,.021,.012,.013,hair,6)
        orb(.157*i,0,1.519,.025,.022,.044,gold,6)
    box(0,-.15,1.613,.016,.022,.065,sun)
    tube([(.38,-.12,.015),(.38,-.12,1.46)],[.023,.029],hair,7)
    orb(.38,-.12,1.46,.04,.04,.055,gold,6)
    save('jiva')


if __name__ == "__main__":
    shrine()
    tree()
    rock()
    lotus()
    jiva()


def kit_sheet():
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 16
    scene.cycles.max_bounces = 2
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 960
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'JPEG'
    scene.render.image_settings.quality = 94
    scene.render.filepath = str(Path(__file__).resolve().parent / 'kit.jpg')
    scene.world = bpy.data.worlds.new('Daylight')
    scene.world.color=(.72,.82,1.0)
    scene.view_settings.view_transform='Khronos PBR Neutral'
    for name,x,y,s,a in [('shrine',-10,3,.95,.37),('tree',8,31,1.24,-.5),
                         ('jiva',1.1,-2,3,-.5),('rock',15.45,0,2.63,.32),('lotus',8,-1,3,.5)]:
        bpy.ops.import_scene.gltf(filepath=str(out/(name+'.glb')))
        obj=bpy.context.selected_objects[0]
        obj.location=(x,y,0)
        obj.rotation_euler.z=a
        obj.scale=(s,s,s)
    bpy.ops.mesh.primitive_plane_add(size=250,location=(0,0,-.01))
    floor=bpy.data.materials.new('Ground')
    floor.diffuse_color=(.83,.77,.67,1)
    bpy.context.object.data.materials.append(floor)
    bpy.ops.object.light_add(type='SUN', rotation=(.45,.58,.6))
    sun = bpy.context.object.data
    sun.energy=3
    sun.angle=.27
    sun.color=(1,.89,.73)
    target=Vector((0,0,10.35))
    bpy.ops.object.camera_add(location=target+Vector((0,-80,25)))
    scene.camera=bpy.context.object
    scene.camera.rotation_euler=(target-scene.camera.location).to_track_quat('-Z','Y').to_euler()
    scene.camera.data.type='ORTHO'
    scene.camera.data.ortho_scale=39
    scene.camera.data.clip_end=300
    bpy.ops.render.render(write_still=True)


if '--kit' in __import__('sys').argv:
    kit_sheet()
