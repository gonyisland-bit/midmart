import os; HERE=os.path.dirname(os.path.abspath(__file__)).replace("\\","/")+"/"; os.makedirs(HERE+"out",exist_ok=True)
import bpy, math, sys
from mathutils import Vector
O=HERE+"out/"
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
C={"skin":((.80,.50,.36),.42),"skin2":((.87,.60,.46),.42),"blush":((.84,.46,.35),.5),"black":((.022,.022,.03),.75),"mask":((.012,.012,.02),.35),"cream":((.80,.76,.68),.85),"stripe":((.035,.035,.06),.85),
 "pants":((.05,.06,.10),.85),"shoe":((.55,.09,.06),.4),"sole":((.85,.84,.80),.6),"white":((.92,.92,.90),.12),"iris":((.10,.05,.025),.08),"iris2":((.05,.16,.12),.08),"mouth":((.22,.04,.05),.5),"lip":((.13,.035,.03),.6),"tongue":((.72,.22,.22),.5),"sack":((.42,.27,.14),.9),"rope":((.65,.48,.28),.9),
 "hair":((.035,.02,.018),.38),"hood":((.055,.23,.20),.88),"hood2":((.045,.18,.16),.9),"red":((.62,.05,.07),.3),"glove":((.10,.10,.13),.6),"metal":((.7,.7,.72),.25)}
M={}
for k,(c,r) in C.items():
    m=bpy.data.materials.new(k); m.use_nodes=True; b=next(n for n in m.node_tree.nodes if n.type=="BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value=(*c,1); b.inputs["Roughness"].default_value=r; M[k]=m
def link(o,par):
    if o.name not in sc.collection.objects: sc.collection.objects.link(o)
    if par: o.parent=par; o.matrix_parent_inverse=par.matrix_world.inverted()
    return o
def joint(n,loc,par=None):
    o=bpy.data.objects.new(n,None); o.location=loc; sc.collection.objects.link(o); bpy.context.view_layer.update()
    if par: o.parent=par; o.matrix_parent_inverse=par.matrix_world.inverted()
    bpy.context.view_layer.update(); return o
def lathe(par,prof,mats,at=(0,0,0),sy=1,seg=36,bend=0,sub=0):
    v=[];f=[];mi=[]; names=sorted(set(mats))
    for r,z in prof:
        for k in range(seg):
            a=2*math.pi*k/seg; v.append((at[0]+math.sin(a)*r,at[1]-math.cos(a)*r*sy+bend*z*z,at[2]+z))
    for i in range(len(prof)-1):
        for k in range(seg): f.append((i*seg+k,i*seg+(k+1)%seg,(i+1)*seg+(k+1)%seg,(i+1)*seg+k)); mi.append(names.index(mats[i%len(mats)] if len(mats)<len(prof)-1 else mats[i]))
    f.append(tuple(range(seg))[::-1]); mi.append(mi[0]); f.append(tuple((len(prof)-1)*seg+k for k in range(seg))); mi.append(mi[-1])
    me=bpy.data.meshes.new("l"); me.from_pydata(v,[],f); [me.materials.append(M[n]) for n in names]; me.polygons.foreach_set("material_index",mi); me.shade_smooth()
    return link(bpy.data.objects.new("l",me),par)
def ell(par,at,s,mat,rot=(0,0,0),seg=28):
    prof=[(math.sin(math.pi*i/(seg//2)),-math.cos(math.pi*i/(seg//2))) for i in range(seg//2+1)]; prof[0]=(.001,-1); prof[-1]=(.001,1)
    v=[];f=[]
    from mathutils import Euler
    R=Euler([math.radians(x) for x in rot]).to_matrix()
    for r,z in prof:
        for k in range(seg):
            a=2*math.pi*k/seg; v.append(tuple(Vector(at)+R@Vector((math.sin(a)*r*s[0],-math.cos(a)*r*s[1],z*s[2]))))
    for i in range(len(prof)-1):
        for k in range(seg): f.append((i*seg+k,i*seg+(k+1)%seg,(i+1)*seg+(k+1)%seg,(i+1)*seg+k))
    me=bpy.data.meshes.new("e"); me.from_pydata(v,[],f); me.materials.append(M[mat]); me.shade_smooth(); return link(bpy.data.objects.new("e",me),par)
def tube(par,pts,rad,mat,res=5):
    cu=bpy.data.curves.new("t","CURVE"); cu.dimensions="3D"; cu.bevel_depth=1; cu.bevel_resolution=res; cu.use_fill_caps=True; cu.resolution_u=5
    s=cu.splines.new("NURBS"); s.points.add(len(pts)-1); s.use_endpoint_u=True; s.order_u=min(4,len(pts))
    for q,(p,r) in enumerate(zip(pts,rad)): s.points[q].co=(*p,1); s.points[q].radius=r
    o=bpy.data.objects.new("t",cu); sc.collection.objects.link(o); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
    me.materials.clear(); me.materials.append(M[mat]); me.shade_smooth(); return link(bpy.data.objects.new("t",me),par)
def face(h,z,skin,iris,angry):   # everything on the head; z = centre of the head
    ell(h,(0,0,z),(.225,.215,.235),skin,seg=40); ell(h,(0,-.03,z-.11),(.175,.165,.13),skin,seg=36)
    for x in(-1,1):
        ell(h,(x*.222,.01,z-.03),(.035,.05,.062),skin); ell(h,(x*.238,-.01,z-.03),(.016,.03,.04),"blush")
        if angry:
            ell(h,(x*.082,-.158,z+.012),(.062,.055,.066),"white"); ell(h,(x*.074,-.196,z+.008),(.033,.022,.037),iris); ell(h,(x*.074,-.212,z+.008),(.018,.010,.021),"mask"); ell(h,(x*.062,-.219,z+.024),(.008,.005,.009),"white",seg=12)
            ell(h,(x*.083,-.152,z+.040),(.069,.058,.046),"mask",(0,x*16,0))
        else:   # the guest: no lids (they read as sad or puffy), big dark eyes on their own joint so they can blink
            e=joint("geye"+("L" if x>0 else "R"),(x*.082,-.158,z+.006),h); ell(e,(x*.082,-.160,z+.006),(.054,.050,.064),"white"); ell(e,(x*.077,-.186,z+.004),(.040,.028,.049),iris); ell(e,(x*.075,-.203,z+.002),(.026,.013,.033),"mask")
            ell(e,(x*.075-.014,-.213,z+.022),(.011,.006,.013),"white",seg=14); ell(e,(x*.075+.013,-.213,z-.014),(.006,.004,.007),"white",seg=12)
        ell(h,(x*.118,-.148,z-.078),(.036,.028,.022),"blush")
    ell(h,(0,-.225,z-.045),(.038,.042,.036) if not angry else (.056,.062,.050),skin); 
def skin_y(x,z,c):   # front of the face (skull and jaw) at x, z; c = centre of the head
    q=lambda x,z,cy,cz,a,b,d: cy-b*math.sqrt(max(0,1-(x/a)**2-((z-cz)/d)**2))
    return min(q(x,z,0,c,.225,.215,.235),q(x,z,-.03,c-.11,.175,.165,.13))
def grin(par,c,z,w,deep,mat,lift,top=0.0,bot=1.0,n=16,rows=5):   # open smile laid on the face: corners up; top..bot picks a band of it
    v=[];f=[]
    for k in range(n+1):
        u=-1+2*k/n; x=u*w; zt=z+.020*u*u; d=deep*max(0,1-u*u)**.55
        for j in range(rows+1): zz=zt-d*(top+(bot-top)*j/rows); v.append((x,skin_y(x,zz,c)-lift,zz))
    for k in range(n):
        for j in range(rows): a=k*(rows+1)+j; f.append((a+1,a+rows+2,a+rows+1,a))
    me=bpy.data.meshes.new("g"); me.from_pydata(v,[],f); me.materials.append(M[mat]); me.shade_smooth(); return link(bpy.data.objects.new("g",me),par)
G={}
# ------------------------------------------------ the thief
t=joint("thief",(0,0,0)); hip=joint("hips",(0,0,.46),t); tor=joint("torso",(0,0,.50),hip)
prof=[(.02,.40),(.20,.42)]; n=9
prof=[(.02,-.10),(.17,-.09)]+[( .17+.135*math.sin(math.pi*(i/n)**.8*.93)+.02*(1-i/n), -.06+.60*i/n) for i in range(n+1)]+[(.09,.57),(.02,.58)]
full=[]; mats=[]
for i in range(len(prof)-1):   # sharp stripes: split each ring in two
    a,b=prof[i],prof[i+1]; full+= [a,((a[0]+b[0])/2,(a[1]+b[1])/2)]
full.append(prof[-1])
for i in range(len(full)-1): mats.append("cream" if (i//2)%2==0 else "stripe")
lathe(tor,full,mats,(0,0,.46),.90,40)
lathe(hip,[(.05,-.12),(.17,-.11),(.225,-.03),(.235,.05),(.20,.10)],["pants"],(0,0,.44),.9)
hd=joint("head",(0,0,1.02),tor); face(hd,1.20,"skin","iris",True)
# mask band
lathe(hd,[(.215,-.055),(.231,-.045),(.234,0),(.231,.05),(.212,.062)],["mask"],(0,0,1.205),.955,40)
for x in(-1,1): ell(hd,(x*.082,-.172,1.212),(.052,.048,.052),"white"); ell(hd,(x*.070,-.211,1.206),(.022,.012,.025),"iris"); ell(hd,(x*.070,-.221,1.206),(.012,.006,.014),"mask"); ell(hd,(x*.084,-.165,1.250),(.066,.062,.034),"mask",(0,x*18,0))
tube(hd,[(-.07,-.186,1.075),(-.03,-.198,1.098),(.03,-.198,1.098),(.07,-.186,1.075)],[.010,.014,.014,.010],"mouth")
tube(hd,[(.10,.05,1.44),(.10,.12,1.46),(.13,.17,1.40)],[.012,.01,.012],"rope")
lathe(hd,[(.236,0),(.238,.03),(.225,.10),(.185,.165),(.11,.215),(.04,.23),(.002,.232)],["black"],(0,.01,1.25),.97,40)
lathe(hd,[(.225,-.03),(.252,-.025),(.262,.005),(.262,.035),(.250,.062),(.225,.066)],["stripe"],(0,.008,1.265),.97,40); ell(hd,(0,.01,1.51),(.05,.05,.048),"cream")
for s,x in(("L",1),("R",-1)):
    a=joint("arm"+s,(x*.235,0,.93),tor); e=[(x*.235,0,.93),(x*.27,0,.84),(x*.285,0,.74)]; tube(a,e,[.078,.072,.062],"cream"); ell(a,(x*.22,0,.93),(.085,.085,.085),"stripe")
    tube(a,[(x*.262,0,.865),(x*.272,0,.835)],[.0755,.0735],"stripe"); f=joint("fore"+s,(x*.285,0,.74),a); ell(f,(x*.285,0,.74),(.063,.063,.063),"stripe"); tube(f,[(x*.285,0,.74),(x*.285,-.01,.65),(x*.285,-.015,.57)],[.062,.056,.05],"cream")
    ell(f,(x*.285,-.02,.51),(.062,.058,.07),"glove"); tube(f,[(x*.285,-.015,.575),(x*.285,-.015,.555)],[.06,.06],"black")
    for q in range(3): ell(f,(x*.285+(q-1)*.034,-.035,.455),(.021,.026,.036),"glove",seg=14)
    ell(f,(x*.24,-.045,.51),(.022,.026,.038),"glove",(0,x*25,0),14)
    l=joint("leg"+s,(x*.115,0,.40),hip); tube(l,[(x*.115,0,.40),(x*.12,-.005,.31),(x*.12,0,.23)],[.10,.088,.072],"pants")
    k=joint("shin"+s,(x*.12,0,.23),l); ell(k,(x*.12,0,.23),(.074,.074,.074),"pants"); tube(k,[(x*.12,0,.23),(x*.12,.005,.15),(x*.12,.01,.08)],[.072,.063,.060],"pants")
    ell(k,(x*.125,-.05,.052),(.072,.125,.055),"shoe"); ell(k,(x*.125,-.05,.018),(.076,.13,.022),"sole")
sk=joint("sack",(-.12,.16,.98),tor); lathe(sk,[(.02,-.36),(.16,-.345),(.27,-.26),(.31,-.12),(.29,.03),(.20,.15),(.10,.22),(.075,.26),(.12,.31),(.14,.33)],["sack"],(-.10,.34,.98),.92,32); lathe(sk,[(.082,.235),(.095,.245),(.095,.265),(.082,.275)],["rope"],(-.10,.34,.98),.92)
mm=bpy.data.materials.new("barcode"); M["barcode"]=mm
def patch(par,at,w,h,r,z0):
    v=[];f=[];u=[];n=12
    for k in range(n+1):
        a=(k/n-.5)*w/r
        for zz in(-h/2,h/2): v.append((at[0]-math.sin(a)*r,at[1]+math.cos(a)*r*.92+.004,z0+zz))
    for k in range(n): f.append((2*k,2*k+2,2*k+3,2*k+1)); u+=[(k/n,0),((k+1)/n,0),((k+1)/n,1),(k/n,1)]
    me=bpy.data.meshes.new("pp"); me.from_pydata(v,[],f); l=me.uv_layers.new(name="UVMap"); l.data.foreach_set("uv",[c for q in u for c in q]); me.materials.append(mm); return link(bpy.data.objects.new("pp",me),par)
patch(sk,(-.10,.34),.34,.19,.316,.88)
# ------------------------------------------------ the guest
g=joint("guest",(0,0,0)); g.location=(0,0,0); gt=joint("gtorso",(0,0,.6),g)
lathe(gt,[(.02,.50),(.215,.505),(.232,.53),(.215,.56),(.222,.70),(.235,.85),(.225,.98),(.17,1.07),(.085,1.12),(.02,1.13)],["hood"],(0,0,0),.72,40)
lathe(gt,[(.10,1.045),(.150,1.055),(.170,1.09),(.150,1.13),(.10,1.135)],["hood2"],(0,.015,0),.95,36); ell(gt,(0,.12,1.08),(.15,.09,.12),"hood2",(-25,0,0)); lathe(gt,[(.07,1.02),(.066,1.18)],["skin2"],(0,0,0),1)
tube(gt,[(-.05,-.155,1.08),(-.055,-.175,1.0),(-.05,-.175,.90)],[.009,.009,.009],"cream"); tube(gt,[(.05,-.155,1.08),(.055,-.175,1.0),(.058,-.172,.93)],[.009,.009,.009],"cream")
tube(gt,[(-.13,-.150,.60),(-.10,-.172,.72),(.10,-.172,.72),(.13,-.150,.60)],[.007]*4,"hood2")
gh=joint("ghead",(0,0,1.14),gt); face(gh,1.34,"skin2","iris2",False)
sm=joint("gsmile",(0,-.19,1.232),gh); tube(sm,[(u*.062,skin_y(u*.062,1.224+.026*u*u,1.34)-.002,1.224+.026*u*u) for u in (-1,-.6,-.2,.2,.6,1)],[.0035,.005,.0055,.0055,.005,.0035],"lip")
lg=joint("glaugh",(0,-.19,1.238),gh); grin(lg,1.34,1.238,.052,.046,"mouth",.003); grin(lg,1.34,1.238,.036,.045,"tongue",.005,.62,.97,rows=2)
oh=joint("goh",(0,-.19,1.215),gh); ell(oh,(0,skin_y(0,1.215,1.34),1.215),(.024,.010,.030),"mouth")
bw=joint("gbrow",(0,-.2,1.44),gh)
for x in(-1,1): tube(bw,[(x*q,skin_y(x*q,w,1.34)-.006,w) for q,w in ((.045,1.436),(.080,1.450),(.118,1.438))],[.007,.009,.006],"hair")
ell(gh,(0,.035,1.40),(.238,.215,.205),"hair",seg=40); import random; random.seed(4)
for i in range(15):   # fringe and crown locks
    a=-1.25+2.5*i/14; x=math.sin(a); y=-math.cos(a); l=.035+.045*random.random()
    tube(gh,[(x*.10,y*.08,1.60),(x*.20,y*.19-.0,1.565),(x*.237,y*.228,1.50-.0),(x*.225+.03*random.uniform(-1,1),y*.226,1.50-l)],[.05,.052,.040,.004],"hair",3)
for i in range(9): a=6.28*i/9; tube(gh,[(0,.03,1.60),(math.sin(a)*.09,.03+math.cos(a)*.09,1.645),(math.sin(a+.5)*.17,.03+math.cos(a+.5)*.16,1.60)],[.05,.045,.004],"hair",3)
lathe(gh,[(.0,0)],["red"]) if False else None
tube(gh,[(-.243,.02,1.33),(-.262,.03,1.50),(-.12,.035,1.645),(.12,.035,1.645),(.262,.03,1.50),(.243,.02,1.33)],[.013]*6,"metal")
for x in(-1,1): ell(gh,(x*.248,.015,1.32),(.045,.075,.085),"red"); ell(gh,(x*.225,.015,1.32),(.03,.082,.092),"black")
for s,x in(("L",1),("R",-1)):
    a=joint("garm"+s,(x*.215,0,1.0),gt); ell(a,(x*.20,0,.995),(.085,.082,.085),"hood"); tube(a,[(x*.215,0,1.0),(x*.27,.0,.88),(x*.285,-.01,.76)],[.078,.07,.064],"hood")
    f=joint("gfore"+s,(x*.285,-.01,.76),a); ell(f,(x*.285,-.01,.76),(.065,.065,.065),"hood"); tube(f,[(x*.285,-.01,.76),(x*.28,-.02,.66),(x*.275,-.03,.56)],[.063,.056,.052],"hood"); tube(f,[(x*.275,-.03,.565),(x*.275,-.03,.53)],[.056,.054],"hood2")
    ell(f,(x*.275,-.035,.485),(.045,.036,.055),"skin2"); [ell(f,(x*.275+(q-1.5)*.021,-.045,.43),(.0125,.014,.036),"skin2",seg=12) for q in range(4)]; ell(f,(x*.235,-.055,.485),(.015,.017,.034),"skin2",(0,x*28,0),12)
def tris(r): return sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in r.children_recursive if o.type=="MESH")
for o in sc.objects:
    if o.type=='MESH' and not o.data.uv_layers: o.data.uv_layers.new(name='UVMap').data.foreach_set('uv',[0.0]*(2*len(o.data.loops)))
for r,n in((t,"thief"),(g,"guest")):
    for o in sc.objects: o.select_set(o is r or o in r.children_recursive)
    # one mesh per joint keeps the draw calls low
    for j in [r]+[x for x in r.children_recursive if x.type=="EMPTY"]:
        ms=[c for c in j.children if c.type=="MESH"]
        if len(ms)>1:
            for o in sc.objects: o.select_set(o in ms)
            bpy.context.view_layer.objects.active=ms[0]; bpy.ops.object.join(); ms[0].name=j.name+"_mesh"
    for o in sc.objects: o.select_set(o is r or o in r.children_recursive)
    bpy.ops.export_scene.gltf(filepath=O+n+".glb",use_selection=True,export_format="GLB"); print("CHAR",n,tris(r))
if "fast" in sys.argv: sys.exit()
g.location=(1.0,0,-.1)
def lamp(loc,e,col,s):
    l=bpy.data.lights.new("l","AREA"); l.energy=e; l.color=col; l.size=s; o=bpy.data.objects.new("l",l); o.location=loc; o.rotation_euler=(Vector((.5,0,.9))-Vector(loc)).to_track_quat("-Z","Y").to_euler(); sc.collection.objects.link(o)
lamp((-1.5,-2.5,2.6),90,(1,.85,.7),1.2); lamp((2.6,1.2,2),110,(.5,.8,1),1); lamp((-1.6,1.8,1.6),70,(1,.4,.7),1); lamp((.5,-3,.6),14,(1,1,1),2)
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; next(n for n in w.node_tree.nodes if n.type=="BACKGROUND").inputs[0].default_value=(.02,.022,.04,1)
cam=bpy.data.cameras.new("c"); co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); sc.camera=co; co.location=(.5,-4.2,1.15); co.rotation_euler=(math.radians(87),0,0); cam.lens=62
sc.render.engine="CYCLES"; sc.cycles.device="CPU"; sc.cycles.samples=24; sc.cycles.use_denoising=True; sc.view_settings.view_transform="AgX"; sc.render.resolution_x,sc.render.resolution_y=900,760; sc.render.filepath=O+"chars.png"; bpy.ops.render.render(write_still=True)
