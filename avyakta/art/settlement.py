"""Rebuild the three settlement props.
blender -b --factory-startup --python-exit-code 1 -P art/settlement.py
"""
from math import cos, sin, pi, tau
from mathutils import Vector
from pathlib import Path

import bpy

out = Path(__file__).resolve().parents[1] / 'assets' / 'models'
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
v, f, pigment = [], [], []
wood, bark, shade = 'ae5b36','6a3126','37202d'
straw, thatch, strawlight = 'ecaf42', 'c67a2e', 'ffcf67'
clay, plaster, limestone = 'c45731', 'ffdfaa', 'e0a36f'
red, gold, mint = 'c42441', 'ffb42c', '34aaaa'


def save(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(v, [], f)
    attr = mesh.color_attributes.new(name='Tint', type='BYTE_COLOR', domain='CORNER')
    for p,c in zip(mesh.polygons,pigment):
        rgba = [int(c[i:i+2],16)/255 for i in (0,2,4)] + [1]
        for loop in p.loop_indices:
            attr.data[loop].color_srgb = rgba
    mat = bpy.data.materials.new(name + '_paint')
    mat.use_nodes = True
    mat.use_backface_culling = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = .82
    tint = mat.node_tree.nodes.new('ShaderNodeVertexColor')
    tint.layer_name='Tint'
    mat.node_tree.links.new(tint.outputs['Color'],bsdf.inputs['Base Color'])
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    print(name, sum(len(t)-2 for t in f), 'tris',tuple(obj.dimensions))
    assert not mesh.validate()
    bpy.ops.export_scene.gltf(filepath=str(out / (name+'.glb')), use_selection=True,
                             export_format='GLB', export_yup=True)
    bpy.data.objects.remove(obj,do_unlink=True)
    v.clear()
    f.clear()
    pigment.clear()


def face(ids, c):
    f.append(ids)
    pigment.append(c)


def frustum(p,q,r,s,c,n=4):
    """Make beams, columns and layered roofs with rectangular or round sections."""
    vec = (Vector(q)-Vector(p)).normalized()
    x = Vector((1,0,0)) if abs(vec.z)>.98 else Vector((0,0,1))
    y = vec.cross(x).normalized()
    x = y.cross(vec)
    start = len(v)
    for center,w in [(p,r),(q,s)]:
        for i in range(n):
            if n==4:
                a,b = [(-1,-1),(1,-1),(1,1),(-1,1)][i]
            else:
                a,b = cos(tau*i/n),sin(tau*i/n)
            v.append(tuple(Vector(center)+w*(a*x+b*y)))
    for j in range(n):
        a = start+j
        b = start+(j+1)%n
        face([a,b,b+n,a+n], c if isinstance(c,str) else c[j%len(c)])
    color = c if isinstance(c,str) else c[0]
    face(list(reversed(range(start,start+n))),color)
    face(list(range(start+n,start+n+n)),color)


def pillar(x,y,z,h,r,c,n=4,tip=None):
    frustum((x,y,z),(x,y,z+h),r,r if tip is None else tip,c,n)


def box(x,y,z,w,d,h,c):
    first=len(v)
    pillar(x,y,z,h,w/2,c)
    for i in range(first,len(v)):
        sx,sy,sz=v[i]
        v[i]=(sx,y+(sy-y)*d/w,sz)


def beam(p,q,w,c):
    frustum(p,q,w,w,c)


def hut():
    # Earthen base, lime plaster, dark doorway and bamboo frame.
    for z,h,w,c in [(0,.17,1.81,limestone),(.17,.3,1.53,clay),
                    (.47,1.41,1.53,plaster),(1.88,.16,1.58,bark)]:
        pillar(0,0,z,h,w,c,16)
    for i in range(12):
        a = i*tau/12
        pillar(1.5*cos(a),1.5*sin(a),.16,1.91,.064,wood,6)
    box(0,-1.55,.17,1.05,.23,1.62,bark)
    box(0,-1.69,.17,.81,.07,1.48,shade)
    box(0,-1.67,1.65,1.29,.32,.16,clay)
    for side in (-1,1):
        box(side*1.52,0,.76,.14,.84,.85,bark)
        box(side*1.6,0,.85,.05,.67,.67,shade)
        for dy in (-.14,.14):
            box(side*1.64,dy,.85,.05,.06,.67,wood)
        pillar(side*.68,-1.63,.13,1.91,.061,wood,6)
    for i in range(3):
        radius=2.03-.55*i
        z=1.92+.41*i
        pillar(0,0,z,.1,radius,thatch,20)
        pillar(0,0,z+.1,.5,radius,[straw,strawlight,straw,thatch,straw],20,radius-.7)
    pillar(0,0,3.34,.29,.27,bark,8,.09)
    save('hut')


def hall():
    # Open pillared gathering space with a clerestory and clay tile roofs.
    for z,h,w,c in [(0,.22,2.96,limestone),(.22,.12,2.83,clay),(.34,.12,2.89,plaster)]:
        pillar(0,0,z,h,w,c)
    for i in range(3):
        box(0,-3.34+i*.18,0,2.4,.19,.145*(i+1),limestone)
    for x in (-2.39,-.87,.87,2.39):
        for y in (-2.39,-.87,.87,2.39):
            if abs(x)<2 and abs(y)<2:
                continue
            for z,h,w,c in [(.46,.26,.22,limestone),(.72,.13,.18,clay),
                            (.85,1.82,.125,bark),(2.67,.12,.17,gold),(2.79,.19,.22,wood)]:
                pillar(x,y,z,h,w,c)
    for side in (-1,1):
        box(0,2.44*side,2.96,5.53,.32,.28,wood)
        box(2.44*side,0,2.96,.32,5.52,.28,wood)
        box(2.41*side,0,.46,.26,4.89,.68,clay)
        box(2.41*side,0,1.14,.32,4.89,.095,limestone)
    box(0,2.44,.46,4.88,.27,.89,clay)
    for z,w,top in [(3.2,3,1.38),(4.7,1.92,.3)]:
        pillar(0,0,z,.13,w,bark)
        pillar(0,0,z+.13,.08,w,gold)
        for i in range(4):
            width=w-i*.405
            pillar(0,0,z+.21+i*.23,.23,width,clay,4,width-.405)
            pillar(0,0,z+.21+i*.23,.048,width+.017,'e38238')
        for a in (-1,1):
            for b in (-1,1):
                beam((w*a,w*b,z+.21),(top*a,top*b,z+1.13),.057,gold)
    pillar(0,0,4.3,.42,1.42,mint)
    pillar(0,0,5.82,.17,.34,gold,8,.13)
    pillar(0,0,5.99,.32,.17,strawlight,8,.01)
    save('hall')


def watchtower():
    for i in range(4):
        a=i*pi/2
        def pt(x,y,z):
            return (x*cos(a)-y*sin(a),y*cos(a)+x*sin(a),z)
        pillar(*pt(1.11,1.11,0),.45,.21,limestone)
        pillar(*pt(1.11,1.11,.38),4.74,.13,bark)
        for z in (.68,3.25,4.4,5):
            pillar(*pt(1.11,1.11,z),.09,.15,straw)
        for z in (.53,3.18,4.43):
            beam(pt(-1.28,1.11,z),pt(1.28,1.11,z),.084,wood)
        for d in (-1,1):
            beam(pt(-d,1.13,.59),pt(d,1.13,3.21),.083,wood)
        for j in range(-2,3):
            pillar(*pt(j*.38,1.12,3.53),.88,.04,wood)
    pillar(0,0,3.33,.22,1.42,bark)
    pillar(0,0,5,.18,1.53,wood)
    pillar(0,0,5.18,.98,1.53,thatch,4,.12)
    pillar(0,0,6.14,1.62,.061,bark,8)
    pillar(0,0,7.74,.23,.1,gold,8,.01)
    # Two elongated triangular prisms form a folded pennant.
    for z,h,w,c in [(7.28,.66,1.46,red),(7.28,.315,.76,gold)]:
        k=len(v)
        for y in (-.046,.046):
            y*=1.1 if c==gold else 1
            v.extend([(.04,y,z-h*.5),(w,y,z+.13),(.04,y,z+h*.5)])
        face([k,k+1,k+2],c)
        face([k+5,k+4,k+3],c)
        for i in range(3):
            p=k+i
            q=k+(i+1)%3
            face([q,p,p+3,q+3],c)
    save('watchtower')


hut()
hall()
watchtower()
