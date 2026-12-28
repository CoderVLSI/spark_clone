"""blender -b -t 2 --factory-startup --python-exit-code 1 -P art/living.py
Animated low-poly humans and chital. Blender -Y becomes Godot +Z.
"""
import bpy
import sys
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


def panel(points, tint):
    """Front-facing inlay, facing local -Y, winding checked after mirroring."""
    start = len(verts)
    signed = sum(a[0]*b[2] - a[2]*b[0] for a,b in zip(points, points[1:]+points[:1]))
    for v in points:
        active.append(len(verts))
        verts.append(v)
    ids = list(range(start,len(verts)))
    face(ids if signed>0 else ids[::-1], tint)


def hoop(x,y,z,radius,rim,tint):
    for i in range(10):
        a,b=tau*i/10,tau*(i+1)/10
        panel([(x+r*cos(t),y,z+r*sin(t)) for r,t in
               [(radius,a),(radius,b),(radius-rim,b),(radius-rim,a)]], tint)


def portrait(style):
    # The same head pivot and eye line serve all hairstyles and the avatar halo.
    joint('Head',(0,0,1.458),'Chest')
    width=[1,.96,1.035][style]
    loft([(0,y,z,w*width,d) for y,z,w,d in [
        (-.052,1.445,.047,.058),(-.046,1.461,.074,.085),
        (-.026,1.489,.102,.116),(-.018,1.53,.119,.128),
        (-.013,1.568,.134,.142),(-.009,1.595,.135,.14),
        (-.003,1.645,.134,.151),(.003,1.689,.134,.145),
        (.011,1.748,.112,.116),(.01,1.784,.067,.07)]],skin,16)
    # Tapered bridge merging into the cheek, raised nostrils and cupid's bow.
    loft([(0,-.144,1.531,.016,.008),(0,-.155,1.541,.021,.015),
          (0,-.161,1.551,.016,.019),(0,-.148,1.59,.009,.01),
          (0,-.143,1.607,.014,.009)],skin,8)
    for side in [-1,1]:
        def mark(y,pts,tint):
            panel([(x*side,y + max(0,x-.024)*.31,z) for x,z in pts],tint)
        mark(-.153,[(0,1.503),(.012,1.506),(.036,1.499),(.017,1.498),(0,1.497)],'893641')
        mark(-.152,[(0,1.497),(.036,1.499),(.016,1.49),(0,1.489)],'c46555')
        mark(-.167,[(.008,1.536),(.013,1.54),(.021,1.537),(.017,1.535)],'663835')
        # Almond-shaped eye sockets, dark upper lid, iris, pupil and catchlight.
        mark(-.158,[(.021,1.581),(.033,1.592),(.052,1.598),(.077,1.593),
                    (.094,1.598),(.081,1.58),(.06,1.57),(.039,1.573)],ink)
        mark(-.159,[(.025,1.581),(.043,1.592),(.062,1.593),
                    (.083,1.586),(.061,1.572),(.042,1.574)],'fff2d9')
        for rad,xx,zz,tint,depth in [
                (.011,.053,1.583,'6c3825',-.160),
                (.008,.053,1.584,ink,-.161),
                (.003,.050,1.589,'fff9e4',-.162)]:
            mark(depth,[(xx+rad*cos(tau*j/8),zz+rad*sin(tau*j/8)) for j in range(8)],tint)
        mark(-.16,[(.019,1.608),(.031,1.617),(.064,1.623),(.088,1.612),
                   (.095,1.605),(.064,1.614),(.034,1.606)],hair)
        oval(.133*side,.002,1.558,.029,.031,.049,skin,7)
        oval(.148*side,-.018,1.556,.011,.009,.025,'915139',5)
        hoop(.147*side,-.035,1.496,.024,.005,gold)
        oval(.147*side,-.035,1.47,.009,.009,.013,'35cab4',5)
    # Hairline sweeps high across the forehead, dropping behind the ears.
    loft([(0,.086,1.521,.10,.063),(0,.066,1.603,.144,.102),
          (0,.022,1.69,.152,.175),(0,.03,1.756,.141,.165),
          (0,.023,1.799,.101,.115),(0,.014,1.816,.036,.055)],hair,16)
    for sign in (-1,1):
        loft([(.126*sign,-.015,1.56,.008,.022),(.122*sign,-.028,1.666,.029,.068),
              (.096*sign,-.052,1.733,.049,.061)],hair,7)
    if style==0:
        oval(0,.096,1.814,.087,.093,.079,hair,10)
        stem((0,.095,1.765),(0,.095,1.785),.094,.093,gold,10)
        for sign in [-1,1]:
            panel([(sign*x,-.157,z) for x,z in [(.002,1.615),(.013,1.634),
                   (.017,1.665),(.01,1.665),(.007,1.637),(0,1.622)]],white)
        oval(0,-.16,1.642,.004,.004,.016,red,5)
    elif style==1:
        # Braided loop and jasmine flowers.
        oval(0,-.156,1.631,.008,.005,.009,red,6)
        for i in range(8):
            a=tau*i/8.
            oval(.063*cos(a),.172+.017*sin(a),1.607+.043*sin(a),.023,.02,.022,white,5)
        oval(0,.128,1.64,.088,.082,.087,hair,8)
        for i in range(6):
            r=.052-i*.004
            oval(.014*(-1)**i,.165,1.564-.056*i,r,r,.054,hair,6)
        stem((0,.165,1.264),(0,.165,1.284),.037,.038,gold)
        oval(0,.165,1.23,.023,.027,.045,red,6)
        for i in range(7):
            oval(0,-.154+i*.002,1.662+i*.01,.006,.006,.008,gold,5)
    else:
        # Two colored layers of a wrapped turban, edged in gold.
        for j in range(2):
            lo=len(verts)
            base=1.684+j*.071
            loft([(0,.016,base+z,w,w*1.12) for z,w in [(0,.145),(.013,.17),
                  (.082,.17),(.11,.159),(.145,.116),(.152,.064)]],red if j==0 else cloth,12)
            for idx in range(lo,len(verts)):
                x,y,z=verts[idx]
                verts[idx]=(x,y,z+(.22 if j else -.18)*x)
        oval(-.052,-.172,1.773,.028,.014,.034,gold,7)
        oval(-.052,-.184,1.773,.018,.009,.022,'1c937c',7)
        panel([(-.009,-.158,1.642),(0,-.158,1.619),(.009,-.158,1.642),(0,-.158,1.671)],gold)


def human(style):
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
    oval(.006,-.186,.924,.021,.009,.023,'148477',7)
    # Curved shoulder chain and a central pendant.
    for sign in [-1,1]:
        chain=[(0,-.194,1.232),(.054*sign,-.19,1.28),(.092*sign,-.173,1.343),
               (.114*sign,-.126,1.414)]
        for left,right in zip(chain,chain[1:]):
            stem(left,right,.007,.007,gold,5)
    oval(0,-.195,1.226,.026,.013,.032,gold,6)
    oval(0,-.207,1.226,.016,.009,.021,'179984',6)
    # Rear fold of the uttariya, visible when following the avatar.
    for shift,w,c in [(0,.074,red),(.065,.008,gold),(-.064,.008,gold)]:
        loft([(x+shift,y,z,w,.023) for x,y,z in
              [(-.13,.10,.944),(-.045,.133,1.11),(.095,.135,1.294),(.155,.048,1.40)]],c,7)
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
        if style==1:
            # A split ankle-length garment attached to each leg.
            loft([(x,0,.132,.103,.116),(x,0,.298,.094,.106),
                  (x,0,.504,.087,.106)],red,9)
            stem((x,0,.14),(x,0,.169),.115,.112,gold,9)
        elif style==2:
            stem((x,0,.307),(x,0,.333),.09,.093,gold,9)
        joint('Foot'+side,(x,0,.099),'Knee'+side)
        oval(x,-.041,.077,.067,.119,.059,skin)
        oval(x,-.046,.029,.078,.137,.029,dark)
        oval(x,-.083,.107,.065,.029,.022,dark)
    portrait(style)
    export(['human','human_braid','human_wrap'][style])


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
    if name.startswith('human'):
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
        if name.startswith('human') and c in (skin,hair):
            p.use_smooth=True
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


for style in range(3):
    human(style)
if '--people-only' not in sys.argv:
    deer()
