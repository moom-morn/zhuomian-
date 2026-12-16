import bpy as b, math, os
from mathutils import Vector
from math import sin, cos, pi, sqrt
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=24
s.cycles.use_denoising=True
s.render.film_transparent=True
s.render.resolution_x=640
s.render.resolution_y=960
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.world=b.data.worlds.new('Studio')
s.world.color=(.42,.36,.4)

def material(name,color,rough=.46,metal=0):
    m=b.data.materials.new(name)
    m.use_nodes=True
    shader=m.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=(*color,1)
    shader.inputs['Roughness'].default_value=rough
    shader.inputs['Metallic'].default_value=metal
    return m
skin=material('Peach porcelain',(1,.54,.36))
hair=material('Espresso',(.038,.018,.017),.34)
strand=material('Chestnut',(.074,.035,.024),.36)
white=material('Silk',(.95,.91,.86))
ink=material('Liner',(.009,.003,.004))
iris=material('Amber',(.15,.053,.023),.28)
rose=material('Lip tint',(.63,.083,.085))
blush=material('Rouge',(1,.31,.24))
gold=material('Champagne',(1,.57,.19),.23,.83)
black=material('Midnight',(.018,.018,.029),.6)
patent=material('Patent',(.012,.008,.014),.23)
trim=material('Stitch',(.064,.051,.06))
head=None

def finish(o,m):
    o.name=m.name
    o.data.materials.append(m)
    if head: o.parent=head
    if o.type=='MESH':
        for p in o.data.polygons:p.use_smooth=True
    return o

def ball(p,r,m):
    b.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=32,location=p)
    o=b.context.object
    o.scale=r
    return finish(o,m)

def line(points,r,m,radii=None):
    c=b.data.curves.new('Sculpt','CURVE'); c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=5;c.use_fill_caps=True
    path=c.splines.new('BEZIER');path.bezier_points.add(len(points)-1)
    for i,(v,p) in enumerate(zip(path.bezier_points,points)):
        v.co=p;v.handle_left_type=v.handle_right_type='AUTO';v.radius=radii[i] if radii else 1
    o=b.data.objects.new('Curve',c);s.collection.objects.link(o)
    return finish(o,m)

def form(rows,m):
    verts=[];faces=[];n=48
    for j,(x,y,z,w,d) in enumerate(rows):
        for i in range(n):
            a=i*2*pi/n;verts.append((x+w*cos(a),y+d*sin(a),z))
            if j:
                k=(j-1)*n+i;l=(j-1)*n+(i+1)%n;faces.append((k,l,l+n,k+n))
    faces+=[tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))]
    mesh=b.data.meshes.new('Shape');mesh.from_pydata(verts,[],faces)
    o=b.data.objects.new('Figure',mesh);s.collection.objects.link(o)
    o.modifiers.new('Soft edges','SUBSURF').render_levels=2
    return finish(o,m)

def box(p,d,r,m):
    b.ops.mesh.primitive_cube_add(size=1,location=p);o=b.context.object;o.dimensions=d
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    mod=o.modifiers.new('Piping','BEVEL');mod.width=r;mod.segments=6
    o.modifiers.new('Normals','WEIGHTED_NORMAL');return finish(o,m)

for side in [-1,1]:
    x=side*.216
    form([(x,0,z,w,w) for z,w in [(.15,.1),(.35,.104),(.78,.155),(1,.134),(1.28,.18),(1.75,.19)]],skin)
    ball((x,-.104,.18),(.175,.315,.144),patent)
    ball((x,-.065,.249),(.137,.194,.1),skin)
    ball((x,-.11,.25),(.16,.038,.08),patent)
    ball((x,-.151,.3),(.034,.023,.031),gold)
    form([(x,0,z,w,d) for z,w,d in [(1.445,.224,.29),(1.47,.233,.3),(1.7,.23,.32),(1.95,.17,.24)]],black)
form([(0,0,z,w,d) for z,w,d in [(1.68,.43,.31),(1.94,.371,.26),(1.98,.371,.26)]],black)
form([(0,0,z,w,d) for z,w,d in [(1.93,.35,.245),(2.01,.416,.28),(2.22,.412,.321),(2.52,.44,.27),(2.6,.15,.19)]],white)
ball((0,0,2.65),(.163,.17,.275),skin)
for side in [-1,1]:
    line([(side*.135,-.14,2.57),(side*.2,-.24,2.47),(side*.11,-.31,2.31)],.095,white,[.76,1,.04])
    x=side*.46
    form([(x+side*dx,y,z,w,w) for dx,y,z,w in [(.107,-.11,1.74,.085),(.12,-.09,1.83,.1),(.14,-.043,1.89,.19),(.1,.01,2.12,.161),(.04,0,2.38,.142),(-.04,0,2.52,.153),(-.12,0,2.56,.055)]],white)
    ball((side*.57,-.115,1.642),(.102,.102,.16),skin)
    ball((side*.502,-.182,1.667),(.052,.05,.086),skin)
for z,y in [(2.32,-.315),(2.17,-.315),(2.035,-.289),(1.894,-.273)]:ball((0,y,z),(.033,.021,.033),gold)
# Leather handbag and gold chain
for i in range(21):
    t=i/20
    ball((.36+.31*t,-.227-.16*t,2.526-.87*t),(.026,.025,.033),gold)
box((.594,-.354,1.44),(.59,.232,.426),.074,patent)
box((.594,-.468,1.53),(.566,.06,.199),.029,black)
for i in range(6):
    x=.34+i*.084
    for direction in [-1,1]:line([(x,-.501,1.46 if direction==1 else 1.605),(x+.084,-.501,1.605 if direction==1 else 1.46)],.005,trim)
box((.594,-.51,1.45),(.124,.032,.088),.014,gold)
# head local space
b.ops.object.empty_add(location=(0,-.026,3.42));head=b.context.object;head.rotation_euler[1]=-.09
ball((0,.329,.105),(1.043,.87,1.035),hair)
ball((0,.06,0),(.94,.81,.896),skin)
for side in [-1,1]:
    for i in range(4):
        x=.28+i*.197
        line([(side*x,.42,.43),(side*(x+.084),.45,-.48),(side*(x+.098),.34,-1.13),(side*(x+.19),.29,-1.45),(side*(x+.05),.22,-1.78)],.278,hair,[1,1,.86,.54,.04])
    ball((side*.888,-.135,-.252),(.142,.137,.193),skin)
    ball((side*.934,-.278,-.41),(.062,.057,.065),gold)
    ball((side*.934,-.274,-.503),(.054,.054,.07),white)
    for i in range(3):
        line([(side*.32,.016,.93),(side*(.88+.057*i),-.13,.37),(side*(.81+.097*i),-.11,-.28),(side*(.74+.12*i),-.02,-.84),(side*(.8+.12*i),-.12,-1.23),(side*(.61+.13*i),-.16,-1.59+i*.12)],.166,hair if i!=1 else strand,[.85,1,.94,.81,.53,.015])
    # swept fringe
    for i in range(4):
        line([(.095,-.37,.904),(side*(.24+.055*i),-.516,.675+i*.043),(side*(.645+.052*i),-.506,.407+i*.049),(side*(.794+.045*i),-.42,-.033+i*.051),(side*(.76+.054*i),-.39,-.455+i*.05)],.128,hair if i!=2 else strand,[.65,1,1,.68,.015])
    line([(side*.618,-.522,.48),(side*.762,-.48,-.131),(side*.685,-.353,-.619),(side*.816,-.336,-.98),(side*.73,-.36,-1.14)],.086,hair,[.92,1,.7,.48,.01])
    def surface(x,z):return .06-.81*sqrt(max(.01,1-(x/.94)**2-(z/.896)**2))
    def detail(points,r,m,rs,depth=.014):
        line([(side*x,surface(x,z)-depth,z) for x,z in points],r,m,rs)
    detail([(.182,.165),(.367,.236),(.527,.223),(.615,.183)],.028,hair,[.21,.98,.69,.05])
    x=side*.359
    for y,z,w,d,h,m in [(-.672,-.115,.211,.077,.181,white),(-.71,-.109,.166,.068,.183,ink),(-.725,-.125,.151,.061,.158,iris),(-.753,-.076,.126,.05,.139,ink)]:
        o=ball((x,y,z),(w,d,h),m);o.rotation_euler[2]=side*.3
    ball((x-.035,-.81,-.03),(.044,.017,.044),white)
    ball((x+.06,-.796,-.183),(.018,.014,.018),white)
    line([(side*.149,-.747,-.099),(side*.24,-.765,.033),(side*.38,-.723,.075),(side*.531,-.656,.01),(side*.621,-.602,.049)],.029,ink,[.07,.75,1.21,1,.015])
    for i in range(3):
        detail([(.443+i*.05,-.34),(.462+i*.05,-.293)],.013,blush,[.72,.66])
# Five-petal enamel pin
for i in range(5):
    angle=i*2*pi/5
    ball((.742+.079*cos(angle),-.633,.388+.079*sin(angle)),(.064,.035,.065),white)
ball((.742,-.676,.388),(.048,.031,.048),gold)
ball((0,-.707,-.277),(.055,.043,.045),skin)
line([(-.16,-.613,-.445),(-.073,-.63,-.478),(0,-.633,-.483),(.073,-.63,-.478),(.16,-.613,-.445)],.023,rose,[.05,.8,1,.8,.05])
head=None

def aim(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for p,power,size,color in [((-4,-5,7),680,4,(1,.85,.78)),((4,-4,4),385,4,(.83,.9,1)),((3,2,6),885,3,(1,.75,.51)),((-4,1,4),490,3,(.69,.78,1))]:
    b.ops.object.light_add(type='AREA',location=p);o=b.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=color;aim(o,(0,0,2.55))
b.ops.object.camera_add(location=(0,-15,3.42));s.camera=b.context.object;aim(s.camera,(0,0,2.28));s.camera.data.type='ORTHO';s.camera.data.ortho_scale=4.95
s.render.filepath=os.path.abspath('figurine/doll.png');b.ops.wm.save_as_mainfile(filepath=os.path.abspath('figurine/Mochi.blend'));b.ops.render.render(write_still=True)
