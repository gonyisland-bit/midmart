# Grandpa Park, little Doyun, the shopping basket, and the dawn delivery (truck, roller ramp, carton).
import os; HERE=os.path.dirname(os.path.abspath(__file__)).replace("\\","/")+"/"; os.makedirs(HERE+"out",exist_ok=True)
exec(open(HERE+"chars.py",encoding="utf8").read().split("# ------------------------------------------------ the thief")[0])
import bmesh
def paint(k,c,r):
    m=bpy.data.materials.new(k); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value=(*c,1); b.inputs["Roughness"].default_value=r; M[k]=m
for k,c,r in(("barcode",(1,1,1),.6),("hood_g",(.23,.115,.05),.9),("hood2_g",(.15,.07,.03),.9),("shirt",(.72,.66,.54),.8),("tweed",(.21,.19,.16),.95),("whitehair",(.80,.79,.76),.8),("frame",(.03,.025,.03),.3),("button",(.65,.45,.20),.4),
 ("hood_k",(.74,.25,.03),.88),("hood2_k",(.58,.17,.02),.9),("hair_k",(.075,.032,.015),.4),("cap_k",(.86,.50,.03),.7),("strap",(.04,.16,.48),.6),("plaster",(.80,.58,.38),.7),
 ("tbody",(.80,.79,.76),.35),("tpink",(.80,.12,.26),.35),("tin",(.55,.56,.60),.5),("tdark",(.03,.03,.045),.6),("tyellow",(.85,.55,.03),.4),("lampred",(.9,.05,.04),.3),("lampgreen",(.10,.95,.35),.3),("lampwarm",(1,.85,.6),.3),("alu",(.30,.32,.37),.30),("rail",(.10,.20,.52),.4),
 ("carton",(.50,.30,.14),.85),("carton2",(.40,.23,.10),.85),("tape",(.78,.64,.42),.4),("basket",(.66,.06,.09),.4)): paint(k,c,r)
P=open(HERE+"props.py",encoding="utf8").read(); exec(P[P.index("def mesh(par"):P.index("def pillow(")])   # mesh, wrap, rbox, eyes, code
def person(kind):
    old=kind=="grandpa"; a1,a2=("hood_g","hood2_g") if old else ("hood_k","hood2_k"); hair="whitehair" if old else "hair_k"
    g=joint(kind,(0,0,0)); gt=joint("gtorso",(0,0,.6),g)
    lathe(gt,[(.02,.50),(.215,.505),(.232,.53),(.215,.56),(.228,.70),(.245 if old else .235,.85),(.225,.98),(.17,1.07),(.085,1.12),(.02,1.13)],[a1],(0,0,0),.76 if old else .72,40); lathe(gt,[(.07,1.02),(.066,1.18)],["skin2"],(0,0,0),1)
    if old:   # cardigan over a shirt
        ell(gt,(0,-.085,1.035),(.085,.095,.10),"shirt"); [tube(gt,[(x*.12,-.075,1.10),(x*.085,-.165,1.03),(x*.018,-.188,.90),(x*.012,-.190,.62)],[.020,.018,.013,.012],a2) for x in(-1,1)]
        for z in(.87,.78,.69): ell(gt,(0,-.200,z),(.012,.007,.012),"button",seg=14)
    else:
        lathe(gt,[(.10,1.045),(.150,1.055),(.170,1.09),(.150,1.13),(.10,1.135)],[a2],(0,.015,0),.95,36)
        for x in(-1,1): tube(gt,[(x*.12,.10,1.12),(x*.135,-.06,1.095),(x*.135,-.165,.98),(x*.14,-.165,.80)],[.020,.021,.021,.020],"strap")
        rbox(gt,(-.17,.14,.66),(.17,.30,1.06),"strap",.05,None,4)
    gh=joint("ghead",(0,0,1.14),gt); face(gh,1.34,"skin2","iris" if not old else "iris2",False)
    sm=joint("gsmile",(0,-.19,1.232),gh); w=.046 if old else .066; z0=1.208 if old else 1.226
    tube(sm,[(u*w,skin_y(u*w,z0+.026*u*u,1.34)-.002,z0+.026*u*u) for u in(-1,-.6,-.2,.2,.6,1)],[.0035,.005,.0055,.0055,.005,.0035],"lip")
    lg=joint("glaugh",(0,-.19,1.238),gh); z0=1.226 if old else 1.240; grin(lg,1.34,z0,.044 if old else .058,.040 if old else .054,"mouth",.003); grin(lg,1.34,z0,.030 if old else .040,.040 if old else .053,"tongue",.005,.62,.97,rows=2)
    if not old: ell(lg,(-.012,skin_y(-.012,1.234,1.34)-.004,1.234),(.011,.004,.009),"white",seg=12)   # one front tooth
    oh=joint("goh",(0,-.19,1.212),gh); ell(oh,(0,skin_y(0,1.212,1.34),1.212),(.022,.010,.026),"mouth"); bw=joint("gbrow",(0,-.2,1.44),gh)
    for x in(-1,1): tube(bw,[(x*q,skin_y(x*q,w,1.34)-(.012 if old else .006),w) for q,w in((.040,1.425),(.080,1.440),(.125,1.424))],[.012,.017,.010] if old else [.007,.010,.006],hair)
    if old:
        for x in(-1,1):
            ell(gh,(x*.185,.075,1.365),(.066,.125,.105),hair); ell(gh,(x*.050,-.226,1.262),(.062,.030,.026),hair,(0,x*14,0)); ell(gh,(x*.022,-.238,1.266),(.036,.026,.024),hair)
            tube(gh,[(x*.080+math.sin(t*math.pi/8)*.069,-.226-.010*math.cos(t*math.pi/16)**2,1.342+math.cos(t*math.pi/8)*.069) for t in range(18)],[.0055]*18,"frame",3); tube(gh,[(x*.148,-.218,1.350),(x*.215,-.10,1.350),(x*.228,.02,1.345)],[.005]*3,"frame",3)
        tube(gh,[(-.014,-.236,1.350),(0,-.240,1.356),(.014,-.236,1.350)],[.005]*3,"frame",3); ell(gh,(0,.12,1.36),(.17,.12,.12),hair)
        ell(gh,(0,.010,1.500),(.252,.255,.088),"tweed",(7,0,0),40); ell(gh,(0,-.185,1.478),(.165,.125,.020),"tweed",(9,0,0),32); ell(gh,(0,.01,1.585),(.018,.018,.012),"tweed",seg=14)
    else:
        ell(gh,(0,.040,1.385),(.236,.212,.180),hair,seg=40); import random; random.seed(7)
        for i in range(11): a=-1.15+2.3*i/10; x=math.sin(a); y=-math.cos(a); tube(gh,[(x*.17,y*.16,1.53),(x*.228,y*.217,1.485),(x*.226+.02*random.uniform(-1,1),y*.224,1.425+.02*random.random())],[.040,.036,.005],hair,3)
        lathe(gh,[(.236,0),(.243,.010),(.238,.055),(.212,.120),(.150,.172),(.060,.200),(.002,.204)],["cap_k"],(0,.012,1.475),.96,40); ell(gh,(0,-.250,1.500),(.150,.105,.014),"cap_k",(-10,0,0),32); ell(gh,(0,.012,1.683),(.022,.022,.012),"tpink",seg=16)
        ell(gh,(0,-.222,1.545),(.040,.014,.036),"white",seg=20); rbox(gh,(.105,-.186,1.236),(.158,-.150,1.254),"plaster",.006)
    for s,x in(("L",1),("R",-1)):
        a=joint("garm"+s,(x*.215,0,1.0),gt); ell(a,(x*.20,0,.995),(.085,.082,.085),a1); tube(a,[(x*.215,0,1.0),(x*.27,.0,.88),(x*.285,-.01,.76)],[.078,.07,.064],a1)
        f=joint("gfore"+s,(x*.285,-.01,.76),a); ell(f,(x*.285,-.01,.76),(.065,.065,.065),a1); tube(f,[(x*.285,-.01,.76),(x*.28,-.02,.66),(x*.275,-.03,.56)],[.063,.056,.052],a1); tube(f,[(x*.275,-.03,.565),(x*.275,-.03,.53)],[.056,.054],a2)
        ell(f,(x*.275,-.035,.485),(.045,.036,.055),"skin2"); [ell(f,(x*.275+(q-1.5)*.021,-.045,.43),(.0125,.014,.036),"skin2",seg=12) for q in range(4)]; ell(f,(x*.235,-.055,.485),(.015,.017,.034),"skin2",(0,x*28,0),12)
    return g
def carton(par,x,y,z,mat="carton",s=1.0,live=True):   # front faces the player
    w,d,h=.135*s,.105*s,.205*s; rbox(par,(x-w,y-d,z),(x+w,y+d,z+h),mat,.007,None,2); rbox(par,(x-.024*s,y-d-.0015,z+h*.70),(x+.024*s,y+d,z+h+.0015),"tape",.001,None,1)
    if live: eyes(par,y-d-.002,z+.150*s,.040,.021); code(par,y-d-.003,z+.070*s,.120,.062)
gp=person("grandpa"); kd=person("kid")
b=joint("basket",(0,0,0)); W,D,H=.15,.10,.13     # shopping basket: slatted walls, rim, folded handle
rbox(b,(-W+.02,-D+.015,0),(W-.02,D-.015,.012),"basket",.003,None,1)
for i in range(4):
    z=.012+i*.034; e=.02*(1-i/3)
    for y in(-1,1): rbox(b,(-W+e,y*(D-e*.7)-.004,z),(W-e,y*(D-e*.7)+.004,z+.022),"basket",.002,None,1)
    for x in(-1,1): rbox(b,(x*(W-e)-.004,-D+e*.7,z),(x*(W-e)+.004,D-e*.7,z+.022),"basket",.002,None,1)
for x in(-1,-.33,.33,1):
    for y in(-1,1): tube(b,[(x*(W-.018),y*(D-.014),.0),(x*W,y*D,H)],[.006,.006],"basket",2)
tube(b,[(-W,-D,H),(W,-D,H)],[.009]*2,"basket",3); tube(b,[(-W,D,H),(W,D,H)],[.009]*2,"basket",3); tube(b,[(-W,-D,H),(-W,D,H)],[.009]*2,"basket",3); tube(b,[(W,-D,H),(W,D,H)],[.009]*2,"basket",3)
tube(b,[(-W,.02,H),(-W*.9,.09,H+.09),(W*.9,.09,H+.09),(W,.02,H)],[.007]*4,"frame",3)
c=joint("carton",(0,0,0)); carton(c,0,.105,0)
Y=8.80; t=joint("truck",(0,0,0))   # its open back stands in the shop door; world coordinates, y = into the street
rbox(t,(-1.06,Y,.80),(1.06,Y+1.7,.93),"tin",.01); rbox(t,(-1.10,Y,.80),(-1.0,Y+1.7,2.42),"tbody",.02); rbox(t,(1.0,Y,.80),(1.10,Y+1.7,2.42),"tbody",.02); rbox(t,(-1.10,Y,2.28),(1.10,Y+1.7,2.44),"tbody",.02); rbox(t,(-1.0,Y+.44,.93),(1.0,Y+.50,2.28),"tin",.01)
rbox(t,(-1.105,Y-.012,2.30),(1.105,Y+.02,2.42),"tpink",.008); [rbox(t,(-.99,Y-.004+.010*i,2.04+.048*i),(.99,Y+.030+.010*i,2.082+.048*i),"tin",.006,None,1) for i in range(5)]
rbox(t,(-1.10,Y-.05,.42),(1.10,Y+.10,.80),"tdark",.02); [rbox(t,(-1.08+.27*i,Y-.062,.60),(-.945+.27*i,Y-.045,.74),"tyellow",.003,None,1) for i in range(8)]
for x in(-1,1): ell(t,(x*.93,Y-.06,.52),(.075,.022,.042),"lampred"); ell(t,(x*1.05,Y-.02,2.18),(.026,.02,.05),"lampred"); lathe(t,[(.02,-.10),(.30,-.10),(.33,-.05),(.33,.05),(.30,.10),(.02,.10)],["tdark"],(x*.80,Y+.6,.30),1,24)
rbox(t,(-.6,Y+.10,2.262),(.6,Y+.15,2.28),"lampwarm",.004); rbox(t,(-.16,Y-.066,.47),(.16,Y-.050,.57),"tbody",.004)
import random; random.seed(3)
for r in range(4):
    for i in range(6):
        x=-.82+.328*i+random.uniform(-.012,.012)
        if r<1 and 1<i<4: continue
        carton(t,x,Y+.29+random.uniform(-.02,.02),.93+r*.262,"carton" if (i+r)%3 else "carton2",1.27,False)
r=joint("ramp",(0,0,0)); y0,z0,y1,z1=4.75,.60,Y+.15,.95; n=40
for x in(-1,1): tube(r,[(x*.47,y0,z0),(x*.47,y1,z1)],[.034,.034],"rail",3); ell(r,(x*.47,y0,z0),(.045,.03,.045),"tyellow",seg=16)
for i in range(n): k=(i+.5)/n; tube(r,[(-.45,y0+(y1-y0)*k,z0+(z1-z0)*k),(.45,y0+(y1-y0)*k,z0+(z1-z0)*k)],[.019,.019],"alu",2)
gy,gz=6.76,.80   # the scan gate, half way down
for x in(-1,1): rbox(r,(x*.545-.03,gy-.03,.0),(x*.545+.03,gy+.03,gz+.52),"tdark",.01); rbox(r,(x*.512-.006,gy-.012,gz+.02),(x*.512+.006,gy+.012,gz+.50),"lampgreen",.002)
rbox(r,(-.575,gy-.03,gz+.50),(.575,gy+.03,gz+.56),"tdark",.01); rbox(r,(-.50,gy-.036,gz+.515),(.50,gy-.028,gz+.545),"lampgreen",.002); rbox(r,(-.45,gy-.010,gz+.006),(.45,gy+.010,gz+.012),"lampgreen",.002)
for k in(.06,.92):
    for x in(-1,1): tube(r,[(x*.45,y0+(y1-y0)*k,0),(x*.45,y0+(y1-y0)*k,z0+(z1-z0)*k)],[.022,.022],"rail",2)
for o in sc.objects:
    if o.type=='MESH' and not o.data.uv_layers: o.data.uv_layers.new(name='UVMap').data.foreach_set('uv',[0.0]*(2*len(o.data.loops)))
def join(j):
    ms=[c for c in j.children if c.type=="MESH"]
    if not ms: return
    for o in sc.objects: o.select_set(o in ms)
    bpy.context.view_layer.objects.active=ms[0]
    if len(ms)>1: bpy.ops.object.join()
    ms[0].name=j.name+"_mesh"
def save(rs,n):
    for q in rs: [join(j) for j in [q]+[x for x in q.children_recursive if x.type=="EMPTY"]]
    for o in sc.objects: o.select_set(any(o is q or o in q.children_recursive for q in rs))
    bpy.ops.export_scene.gltf(filepath=O+n+".glb",use_selection=True,export_format="GLB",export_image_format="NONE"); print("OUT",n,sum(sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in q.children_recursive if o.type=="MESH") for q in rs))
# joint names repeat in the two people: clear one before exporting the other
def names(q,back=False):
    for x in q.children_recursive:
        if x.type=="EMPTY": x.name=x["j"] if back else "tmp_"+x["j"]
for q in(gp,kd):
    for x in q.children_recursive:
        if x.type=="EMPTY": x["j"]=x.name.split(".")[0]
for q in(gp,kd): names(q)
for q in(gp,kd): names(q,True); save([q],q.name); names(q)
save([b,c,t,r],"delivery")
