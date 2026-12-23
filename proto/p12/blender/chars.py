import os; HERE=os.path.dirname(os.path.abspath(__file__)).replace("\\","/")+"/"; os.makedirs(HERE+"out",exist_ok=True)
import bpy, math, sys
from mathutils import Vector
O=HERE+"out/"
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
C={"skin":((.80,.50,.36),.42),"skin2":((.87,.60,.46),.42),"blush":((.84,.46,.35),.5),"skin_v":((.90,.635,.485),.46),"nose":((.90,.56,.43),.45),"black":((.022,.022,.03),.75),"mask":((.012,.012,.02),.35),"cream":((.80,.76,.68),.85),"stripe":((.035,.035,.06),.85),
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
RU=5
def tube(par,pts,rad,mat,res=5):
    cu=bpy.data.curves.new("t","CURVE"); cu.dimensions="3D"; cu.bevel_depth=1; cu.bevel_resolution=res; cu.use_fill_caps=True; cu.resolution_u=RU
    s=cu.splines.new("NURBS"); s.points.add(len(pts)-1); s.use_endpoint_u=True; s.order_u=min(4,len(pts))
    for q,(p,r) in enumerate(zip(pts,rad)): s.points[q].co=(*p,1); s.points[q].radius=r
    o=bpy.data.objects.new("t",cu); sc.collection.objects.link(o); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
    me.materials.clear(); me.materials.append(M[mat]); me.shade_smooth(); return link(bpy.data.objects.new("t",me),par)
def face(h,z,skin,iris,angry):   # the thief's head; z = centre of the head
    head(h,z,"skin_v",True)
    for x in(-1,1):
        ell(h,(x*.082,-.158,z+.012),(.062,.055,.066),"white"); ell(h,(x*.074,-.196,z+.008),(.033,.022,.037),iris); ell(h,(x*.074,-.212,z+.008),(.018,.010,.021),"mask"); ell(h,(x*.062,-.219,z+.024),(.008,.005,.009),"white",seg=12)
        ell(h,(x*.083,-.152,z+.040),(.069,.058,.046),"mask",(0,x*16,0))
    ell(h,(0,-.225,z-.045),(.050,.052,.044),"nose")
def grin(par,c,z,w,deep,mat,lift,top=0.0,bot=1.0,n=16,rows=5):   # open smile laid on the face: corners up; top..bot picks a band of it
    v=[];f=[]
    for k in range(n+1):
        u=-1+2*k/n; x=u*w; zt=z+.020*u*u; d=deep*max(0,1-u*u)**.55
        for j in range(rows+1): zz=zt-d*(top+(bot-top)*j/rows); v.append((x,skin_y(x,zz,c)-lift,zz))
    for k in range(n):
        for j in range(rows): a=k*(rows+1)+j; f.append((a+1,a+rows+2,a+rows+1,a))
    me=bpy.data.meshes.new("g"); me.from_pydata(v,[],f); me.materials.append(M[mat]); me.shade_smooth(); return link(bpy.data.objects.new("g",me),par)
from mathutils.bvhtree import BVHTree
def head(h,z,skin,old=False):   # one seamless skull: skull and cheeks melted together, blush painted into the vertices
    n,m=56,40; v=[];f=[];c=[]
    for i in range(m+1):
        t=math.pi*i/m
        for k in range(n): a=2*math.pi*k/n; d=Vector((math.sin(a)*math.sin(t),-math.cos(a)*math.sin(t),math.cos(t))); r=_ray(d); p=d*r; v.append((p.x,p.y,p.z+z)); g=lambda x,q,s:math.exp(-((abs(p.x)-x)**2+(p.z-q)**2)/s**2)*(p.y<-.05); b=min(1,g(.128,-.082,.042)*.95+g(0,-.040,.034)*.35); c.append((1,1-.30*b,1-.32*b,1))
    for i in range(m):
        for k in range(n): f.append((i*n+k,(i+1)*n+k,(i+1)*n+(k+1)%n,i*n+(k+1)%n))
    me=bpy.data.meshes.new("h"); me.from_pydata(v,[],f); me.materials.append(M[skin]); me.shade_smooth(); at=me.color_attributes.new("Col","FLOAT_COLOR","POINT"); at.data.foreach_set("color",[q for w in c for q in w]); link(bpy.data.objects.new("h",me),h)
    s=1.18 if old else 1.0; ell(h,(0,skin_y(0,z-.046,z)-.006*s,z-.046),(.025*s,.024*s,.021*s),"nose",seg=20)
    for x in(-1,1): ell(h,(x*.226,.012,z-.034),(.032,.046,.058),skin,seg=20); ell(h,(x*.241,-.006,z-.034),(.014,.026,.036),"nose",seg=14)
def _f(x,y,z):   # below 0 inside; z from the centre of the head
    a=math.sqrt((x/.228)**2+(y/.216)**2+(z/.232)**2)-1; b=math.sqrt((x/.198)**2+((y+.022)/.182)**2+((z+.088)/.140)**2)-1; k=.16; h=max(0,min(1,.5+.5*(b-a)/k)); return b*(1-h)+a*h-k*h*(1-h)
def _ray(d):
    lo,hi=.05,.4
    for _ in range(26):
        q=(lo+hi)/2
        if _f(d.x*q,d.y*q,d.z*q)<0: lo=q
        else: hi=q
    return lo
def skin_y(x,z,c):
    lo,hi=0,.4
    if _f(x,0,z-c)>0: return 0
    for _ in range(26):
        q=(lo+hi)/2
        if _f(x,-q,z-c)<0: lo=q
        else: hi=q
    return -lo
def finish(root,rays=14,far=.30,power=.62):   # soft contact shade baked into the vertices: folds, under the chin, under the hair
    ms=[o for o in root.children_recursive if o.type=="MESH"]; vs=[];ps=[]
    for o in ms:
        if o.parent and o.parent.name.split(".")[0] in("glaugh","goh"): continue
        k=len(vs); mw=o.matrix_world; vs+=[mw@q.co for q in o.data.vertices]; ps+=[[k+i for i in p.vertices] for p in o.data.polygons]
    tree=BVHTree.FromPolygons(vs,ps); gold=math.pi*(3-math.sqrt(5)); dirs=[]
    for i in range(rays): z=(i+.5)/rays; r=math.sqrt(1-z*z); dirs.append((math.cos(i*gold)*r,math.sin(i*gold)*r,z))
    def kind(n):   # four finishes for everything a person wears; the colour itself lives in the vertices, so a guest costs few draw calls
        n=n.split(".")[0]
        if n in("barcode","visor_"): return n
        if n.startswith(("hood","pants","tweed","whitehair","cream","stripe","black","sack","rope","shirt","white2","cap_","tie_","flower")): return "fab"
        if n.startswith(("skin","nose","blush")): return "skinm"
        return "hairm" if n.startswith("hair") else "gloss"
    for k,q in(("fab",.86),("skinm",.48),("hairm",.46),("gloss",.22)):
        if k not in M: m=bpy.data.materials.new(k); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value=(1,1,1,1); b.inputs["Roughness"].default_value=q; M[k]=m
    enc=lambda c: 12.92*c if c<=.0031308 else 1.055*min(1,c)**(1/2.4)-.055
    for o in ms:
        me=o.data; at=me.color_attributes.get("Col"); base=None
        if at: base=[0.0]*(4*len(me.vertices)); at.data.foreach_get("color",base); me.color_attributes.remove(at)
        flat=o.parent and o.parent.name.split(".")[0] in("glaugh","goh","gsmile","geyeL","geyeR","gbrow"); sh=[]; mw=o.matrix_world; m3=mw.to_3x3()
        for i,q in enumerate(me.vertices):
            s=1.0
            if not flat:
                n=(m3@q.normal).normalized(); t=n.orthogonal().normalized(); b=n.cross(t); p=mw@q.co+n*.006; hit=0
                for d in dirs:
                    r=tree.ray_cast(p,t*d[0]+b*d[1]+n*d[2],far)
                    if r[0] is not None: hit+=1-r[3]/far
                s=1-power*min(1,hit/rays*1.25)
                if o.parent and o.parent.name.split(".")[0].endswith(("legL","legR","shinL","shinR","foreL","foreR","armL","armR","ghips")): s=max(s,.80)   # these move: no dark ring at a bent knee
            c=base[4*i:4*i+3] if base else (1,1,1); sh.append((c[0]*s**.90,c[1]*s,c[2]*s))   # shade leans warm
        names=[m.name for m in me.materials]; cols=[]
        for m in me.materials: b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED"); cols.append((1,1,1) if m.name=="barcode" else tuple(b.inputs["Base Color"].default_value)[:3])
        at=me.color_attributes.new("Col","FLOAT_COLOR","CORNER"); out=[0.0]*(4*len(me.loops))
        for p in me.polygons:
            bc=cols[p.material_index]
            for l in p.loop_indices: c=sh[me.loops[l].vertex_index]; out[4*l:4*l+4]=[enc(c[0]*bc[0]),enc(c[1]*bc[1]),enc(c[2]*bc[2]),1]
        at.data.foreach_set("color",out); me.color_attributes.active_color=at; me.color_attributes.render_color_index=me.color_attributes.find("Col")
        new=[kind(n) for n in names]; uniq=sorted(set(new)); idx=[uniq.index(new[p.material_index]) for p in me.polygons]; me.materials.clear(); [me.materials.append(M[u]) for u in uniq]; me.polygons.foreach_set("material_index",idx)
def tris(r): return sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in r.children_recursive if o.type=="MESH")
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
for o in sc.objects:
    if o.type=='MESH' and not o.data.uv_layers: o.data.uv_layers.new(name='UVMap').data.foreach_set('uv',[0.0]*(2*len(o.data.loops)))
for r,n in((t,"thief"),):
    finish(r)
    for o in sc.objects: o.select_set(o is r or o in r.children_recursive)
    # one mesh per joint keeps the draw calls low
    for j in [r]+[x for x in r.children_recursive if x.type=="EMPTY"]:
        ms=[c for c in j.children if c.type=="MESH"]
        if len(ms)>1:
            for o in sc.objects: o.select_set(o in ms)
            bpy.context.view_layer.objects.active=ms[0]; bpy.ops.object.join(); ms[0].name=j.name+"_mesh"
    for o in sc.objects: o.select_set(o is r or o in r.children_recursive)
    bpy.ops.export_scene.gltf(filepath=O+n+".glb",use_selection=True,export_format="GLB",export_image_format="NONE",export_vertex_color="ACTIVE"); print("CHAR",n,tris(r))
if "fast" in sys.argv: sys.exit()
def lamp(loc,e,col,s):
    l=bpy.data.lights.new("l","AREA"); l.energy=e; l.color=col; l.size=s; o=bpy.data.objects.new("l",l); o.location=loc; o.rotation_euler=(Vector((.5,0,.9))-Vector(loc)).to_track_quat("-Z","Y").to_euler(); sc.collection.objects.link(o)
lamp((-1.5,-2.5,2.6),90,(1,.85,.7),1.2); lamp((2.6,1.2,2),110,(.5,.8,1),1); lamp((-1.6,1.8,1.6),70,(1,.4,.7),1); lamp((.5,-3,.6),14,(1,1,1),2)
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; next(n for n in w.node_tree.nodes if n.type=="BACKGROUND").inputs[0].default_value=(.02,.022,.04,1)
cam=bpy.data.cameras.new("c"); co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); sc.camera=co; co.location=(.5,-4.2,1.15); co.rotation_euler=(math.radians(87),0,0); cam.lens=62
sc.render.engine="CYCLES"; sc.cycles.device="CPU"; sc.cycles.samples=24; sc.cycles.use_denoising=True; sc.view_settings.view_transform="AgX"; sc.render.resolution_x,sc.render.resolution_y=900,760; sc.render.filepath=O+"chars.png"; bpy.ops.render.render(write_still=True)
