"""blender -b -t 2 --factory-startup --python-exit-code 1 -P art/living.py
Animated low-poly humans and chital. Blender -Y becomes Godot +Z.
"""
import bpy
from math import sin, cos, tau
from mathutils import Vector, Quaternion
from pathlib import Path

out = Path(__file__).resolve().parents[1]/'assets'/'models'
out.mkdir(parents=True,exist_ok=True)
skin, cloth, hair = 'ab603f','ff9826','271a29'
red, gold, white, ink = 'ae2531','ffc748','fff3ce','251824'
coat, dark = 'ca7132','86452a'


def begin():
    global rig, verts, faces, colors, groups
    bpy.ops.wm.read_factory_settings(use_empty=True)
    verts,faces,colors,groups = [],[],[],{}
    bpy.ops.object.armature_add(enter_editmode=True)
    rig = bpy.context.object
    rig.name = 'Armature'
    bones = rig.data.edit_bones
    bones.remove(bones[0])


def joint(name, point, parent=None):
    global active
    b = rig.data.edit_bones.new(name)
    b.head = point
    b.tail = b.head+Vector((0,0,.1))
    if parent:
        b.parent = rig.data.edit_bones[parent]
    active = groups[name] = []


def face(ids,c):
    faces.append(ids)
    colors.append(c)


def loft(rings,c,n=9):
    start = len(verts)
    for k,(x,y,z,w,d) in enumerate(rings):
        for i in range(n):
            a = tau*i/n
            active.append(len(verts))
            verts.append((x+w*cos(a),y+d*sin(a),z))
        if k:
            for i in range(n):
                p = start+(k-1)*n+i
                q = start+(k-1)*n+(i+1)%n
                face([p,q,q+n,p+n],c)
    face(list(reversed(range(start,start+n))),c)
    face(list(range(len(verts)-n,len(verts))),c)


def oval(x,y,z,w,d,h,c,n=8):
    loft([(x,y,z+a*h,w*b,d*b) for a,b in
          [(-1,.26),(-.6,.82),(.12,1),(.69,.77),(1,.32)]],c,n)


def stem(p,q,r,s,c,n=7):
    # Tip is above the base. Horizontal sections keep stacked pieces flush.
    loft([(*p,r,r),(*q,s,s)],c,n)


def human():
    begin()
    joint('Root',(0,0,.87))
    oval(0,0,.886,.181,.148,.133,cloth)
    joint('Chest',(0,0,.925),'Root')
    loft([(0,0,z,w,d) for z,w,d in [(.86,.198,.16),(1.05,.149,.128),
          (1.31,.214,.154),(1.385,.222,.122),(1.425,.092,.09)]],cloth,12)
    stem((0,0,1.39),(0,0,1.52),.086,.072,skin)
    for z,h,c in [(.89,.074,red),(.962,.021,gold)]:
        loft([(0,0,z,.204,.166),(0,0,z+h,.198,.157)],c,12)
    # Uttariya crossing the tunic, bordered by a thread of gold.
    for shift,w,c in [(0,.081,red),(.068,.009,gold),(-.064,.007,gold)]:
        loft([(x+shift,y,z,w,.038) for x,y,z in
              [(-.13,-.105,.968),(-.03,-.138,1.12),(.106,-.135,1.302),(.156,-.057,1.411)]],c,8)
    oval(.006,-.168,.924,.039,.017,.041,gold)
    for i in (-1,1):
        side = 'L' if i<0 else 'R'
        joint('Arm'+side,(i*.224,0,1.305),'Chest')
        stem((i*.282,0,1.024),(i*.225,0,1.326),.057,.077,skin)
        oval(.231*i,0,1.287,.096,.102,.109,cloth)
        stem((.254*i,0,1.183),(.25*i,0,1.214),.086,.088,gold)
        joint('Elbow'+side,(.282*i,0,1.042),'Arm'+side)
        loft([(.3*i,-.063,.80,.041,.044),(.3*i,-.012,.998,.063,.06),
              (.282*i,0,1.075,.057,.056)],skin)
        stem((.3*i,-.059,.819),(.3*i,-.05,.846),.052,.054,gold)
        oval(.298*i,-.078,.747,.047,.055,.079,skin)
        oval(.271*i,-.116,.76,.027,.033,.04,skin,5)
        x=.103*i
        joint('Thigh'+side,(x,0,.87),'Root')
        loft([(x,0,.431,.086,.106),(x,0,.59,.106,.129),(x,0,.79,.113,.146),
              (x,0,.914,.084,.109)],cloth)
        joint('Knee'+side,(x,0,.47),'Thigh'+side)
        stem((x,0,.083),(x,0,.49),.041,.076,skin)
        loft([(x,0,.248,.066,.065),(x,0,.409,.093,.103),(x,0,.511,.085,.101)],cloth)
        stem((x,0,.235),(x,0,.293),.073,.08,red)
        stem((x,0,.235),(x,0,.256),.074,.078,gold)
        joint('Foot'+side,(x,0,.099),'Knee'+side)
        oval(x,-.041,.077,.067,.119,.059,skin)
        oval(x,-.046,.029,.078,.137,.029,dark)
        oval(x,-.083,.107,.065,.029,.022,dark)
    joint('Head',(0,0,1.458),'Chest')
    loft([(0,y,z,w,d) for y,z,w,d in [(-.035,1.447,.06,.067),(-.025,1.482,.097,.109),
          (-.012,1.568,.135,.143),(0,1.694,.138,.148),(0,1.77,.082,.089)]],skin,12)
    oval(0,.036,1.692,.157,.175,.13,hair,12)
    oval(.012,.113,1.811,.090,.095,.08,hair)
    oval(0,.107,1.762,.095,.097,.024,gold)
    oval(0,-.149,1.544,.023,.022,.03,skin)
    oval(0,-.141,1.502,.031,.01,.006,red)
    oval(0,-.152,1.641,.009,.009,.023,white)
    for i in (-1,1):
        oval(.132*i,.008,1.56,.03,.03,.047,skin,6)
        oval(.139*i,0,1.506,.014,.014,.021,gold,6)
        oval(.053*i,-.143,1.582,.016,.009,.014,ink,6)
        oval(.052*i,-.143,1.609,.034,.009,.007,hair,6)
    export('human')


def deer():
    begin()
    joint('Root',(0,0,.79))
    oval(0,0,.762,.239,.516,.235,coat,12)
    oval(0,-.044,.662,.193,.411,.164,white)
    oval(0,.465,.828,.099,.115,.148,white)
    stem((0,.486,.888),(0,.644,1.02),.056,.014,coat)
    for i in (-1,1):
        for j in range(7):
            y = -.32+j*.102
            oval(i*(.222-y*y*.49),y,.837+.032*(j%2),.018,.029,.022,white,5)
        for end in (-1,1):
            x,y=i*.132,end*.318
            side = ('L' if i<0 else 'R')+('Fore' if end<0 else 'Hind')
            joint('Thigh'+side,(x,y,.797),'Root')
            oval(x,y,.699,.109,.154,.259,coat)
            stem((x,y-.04,.367),(x,y,.617),.042,.099,coat)
            joint('Knee'+side,(x,y-.04,.393),'Thigh'+side)
            stem((x,y,.059),(x,y-.04,.424),.027,.043,dark)
            oval(x,y-.015,.049,.047,.062,.049,ink,6)
    joint('Head',(0,-.31,.82),'Root')
    stem((0,-.32,.711),(0,-.567,1.223),.171,.099,coat,9)
    oval(0,-.615,1.218,.126,.189,.153,coat,10)
    oval(0,-.778,1.145,.085,.149,.078,white)
    oval(0,-.816,1.184,.073,.128,.062,coat)
    oval(0,-.924,1.16,.059,.047,.041,ink)
    for i in (-1,1):
        oval(.104*i,-.703,1.255,.017,.029,.028,ink,6)
        stem((.08*i,-.579,1.261),(.247*i,-.512,1.412),.07,.009,coat)
        stem((.073*i,-.561,1.329),(.153*i,-.441,1.589),.026,.018,dark)
        stem((.153*i,-.441,1.586),(.2*i,-.243,1.779),.018,.002,dark)
        stem((.153*i,-.441,1.586),(.21*i,-.489,1.749),.018,.002,dark)
        stem((.114*i,-.494,1.464),(.146*i,-.568,1.649),.016,.002,dark)
    export('deer')


def export(name):
    bpy.ops.object.mode_set(mode='OBJECT')
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    assert not mesh.validate()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent=rig
    obj.modifiers.new('Rig','ARMATURE').object=rig
    for bone,indices in groups.items():
        obj.vertex_groups.new(name=bone).add(indices,1,'REPLACE')
    slots = {'Detail':'ffffff'}
    if name=='human':
        slots.update({'Attire':cloth,'Mantle':red,'Locks':hair,'Skin':skin})
    attr=mesh.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='CORNER')
    for label,c in slots.items():
        m=bpy.data.materials.new(label)
        m.use_nodes=True
        m.use_backface_culling=True
        nodes=m.node_tree.nodes
        base=nodes.get('Principled BSDF')
        base.inputs['Roughness'].default_value=.784
        if label=='Detail':
            tint=nodes.new('ShaderNodeVertexColor')
            tint.layer_name='Tint'
            m.node_tree.links.new(tint.outputs['Color'],base.inputs['Base Color'])
        else:
            base.inputs['Base Color'].default_value=[(int(c[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
        mesh.materials.append(m)
    for p,c in zip(mesh.polygons,colors):
        p.material_index=list(slots.values()).index(c) if c in slots.values() else 0
        rgba = [int(c[i:i+2],16)/255 for i in (0,2,4)] + [1] if p.material_index==0 else [1,1,1,1]
        for j in p.loop_indices:
            attr.data[j].color_srgb=rgba
    anim=rig.animation_data_create()
    bpy.context.scene.render.fps=24
    for label,length in [('Walk',24),('Idle',72)]:
        walk = label=='Walk'
        anim.action=bpy.data.actions.new(label)
        for frame in range(0,length+1,3 if walk else 9):
            t=tau*frame/length
            for b in rig.pose.bones:
                sign = -1 if 'L' in b.name or 'Hind' in b.name else 1
                cycle=sign*cos(t)
                a=yaw=0
                if b.name=='Root':
                    b.location.y = -.03*cycle**2 if walk else 0
                    b.keyframe_insert('location',frame=frame)
                elif b.name=='Head':
                    a=.048*sin(t*2) if walk else .055*sin(t)
                    yaw=.043*cycle if walk else .17*sin(t)
                elif b.name=='Chest':
                    yaw=.105*cycle if walk else .037*sin(t)
                    a=.051 if walk else .022*cos(t)
                elif walk:
                    lift=max(0,-sign*sin(t))
                    if b.name.startswith('Thigh'):
                        a=-.37*cycle-.15*lift
                    elif b.name.startswith('Knee'):
                        a=.073+.59*lift
                    elif b.name.startswith('Foot'):
                        a=.37*cycle-.093
                    elif b.name.startswith('Arm'):
                        a=.39*cycle
                    elif b.name.startswith('Elbow'):
                        a=-.17+.13*cycle
                b.rotation_quaternion=Quaternion((1,0,0),a)@Quaternion((0,1,0),yaw)
                b.keyframe_insert('rotation_quaternion',frame=frame)
        anim.action=None
    bpy.context.scene.frame_set(0)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',
        export_yup=True,export_animations=True,export_animation_mode='ACTIONS',
        export_force_sampling=True,export_frame_range=False)


human()
deer()
