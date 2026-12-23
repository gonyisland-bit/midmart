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
def carton(par,x,y,z,mat="carton",s=1.0,live=True):   # front faces the player
    w,d,h=.135*s,.105*s,.205*s; rbox(par,(x-w,y-d,z),(x+w,y+d,z+h),mat,.007,None,2); rbox(par,(x-.024*s,y-d-.0015,z+h*.70),(x+.024*s,y+d,z+h+.0015),"tape",.001,None,1)
    if live: eyes(par,y-d-.002,z+.150*s,.040,.021); code(par,y-d-.003,z+.070*s,.120,.062)
bsk=b=joint("basket",(0,0,0)); W,D,H=.15,.10,.13     # shopping basket: slatted walls, rim, folded handle
rbox(b,(-W+.02,-D+.015,0),(W-.02,D-.015,.012),"basket",.003,None,1)
for i in range(4):
    z=.012+i*.034; e=.02*(1-i/3)
    for y in(-1,1): rbox(b,(-W+e,y*(D-e*.7)-.004,z),(W-e,y*(D-e*.7)+.004,z+.022),"basket",.002,None,1)
    for x in(-1,1): rbox(b,(x*(W-e)-.004,-D+e*.7,z),(x*(W-e)+.004,D-e*.7,z+.022),"basket",.002,None,1)
for x in(-1,-.33,.33,1):
    for y in(-1,1): tube(b,[(x*(W-.018),y*(D-.014),.0),(x*W,y*D,H)],[.006,.006],"basket",2)
tube(b,[(-W,-D,H),(W,-D,H)],[.009]*2,"basket",3); tube(b,[(-W,D,H),(W,D,H)],[.009]*2,"basket",3); tube(b,[(-W,-D,H),(-W,D,H)],[.009]*2,"basket",3); tube(b,[(W,-D,H),(W,D,H)],[.009]*2,"basket",3)
tube(b,[(-W,.02,H),(-W*.9,.09,H+.09),(W*.9,.09,H+.09),(W,.02,H)],[.007]*4,"frame",3)
ctn=c=joint("carton",(0,0,0)); carton(c,0,.105,0)
Y=8.80; trk=t=joint("truck",(0,0,0))   # its open back stands in the shop door; world coordinates, y = into the street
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
rm=r=joint("ramp",(0,0,0)); y0,z0,y1,z1=4.75,.60,Y+.15,.95; n=40
for x in(-1,1): tube(r,[(x*.47,y0,z0),(x*.47,y1,z1)],[.034,.034],"rail",3); ell(r,(x*.47,y0,z0),(.045,.03,.045),"tyellow",seg=16)
for i in range(n): k=(i+.5)/n; tube(r,[(-.45,y0+(y1-y0)*k,z0+(z1-z0)*k),(.45,y0+(y1-y0)*k,z0+(z1-z0)*k)],[.019,.019],"alu",2)
gy,gz=6.76,.80   # the scan gate, half way down
for x in(-1,1): rbox(r,(x*.545-.03,gy-.03,.0),(x*.545+.03,gy+.03,gz+.52),"tdark",.01); rbox(r,(x*.512-.006,gy-.012,gz+.02),(x*.512+.006,gy+.012,gz+.50),"lampgreen",.002)
rbox(r,(-.575,gy-.03,gz+.50),(.575,gy+.03,gz+.56),"tdark",.01); rbox(r,(-.50,gy-.036,gz+.515),(.50,gy-.028,gz+.545),"lampgreen",.002); rbox(r,(-.45,gy-.010,gz+.006),(.45,gy+.010,gz+.012),"lampgreen",.002)
for k in(.06,.92):
    for x in(-1,1): tube(r,[(x*.45,y0+(y1-y0)*k,0),(x*.45,y0+(y1-y0)*k,z0+(z1-z0)*k)],[.022,.022],"rail",2)
# ---- 4:44 ghost, boombox, mirror ball, capsule machine and capsule
for k,cc,r in(("ghost",(.82,.90,1.0),.5),("ghost2",(.45,.62,.95),.5),("boom",(.72,.10,.30),.35),("boom2",(.05,.05,.07),.5),("chrome",(.75,.77,.82),.15),("mirror",(.80,.82,.88),.08),("capred",(.80,.07,.10),.3),("capwhite",(.90,.89,.85),.35),("glassy",(.85,.93,1.0),.05),("balla",(.95,.45,.10),.3),("ballb",(.12,.45,.80),.3),("ballc",(.95,.75,.10),.3),("balld",(.25,.65,.30),.3),("balle",(.85,.25,.50),.3)): paint(k,cc,r)
gs=joint("ghost",(0,0,0)); n=40; pf=[(.052,.0),(.050,.03),(.047,.06),(.044,.085),(.036,.110),(.020,.126),(.003,.131)]; v=[];f=[]
for r0,z in pf:
    for a in range(n): t=2*math.pi*a/n; w=1+.13*math.cos(t*6)*max(0,1-z/.06); v.append((math.sin(t)*r0*w,-math.cos(t)*r0*w*.8,z+(.010*math.cos(t*6) if z<.01 else 0)))
for q in range(len(pf)-1):
    for a in range(n): f.append((q*n+a,q*n+(a+1)%n,(q+1)*n+(a+1)%n,(q+1)*n+a))
me=bpy.data.meshes.new("g"); me.from_pydata(v,[],f); me.materials.append(M["ghost"]); me.shade_smooth(); link(bpy.data.objects.new("g",me),gs)
for x in(-1,1): ell(gs,(x*.015,-.035,.083),(.0075,.006,.0115),"mask",seg=16); ell(gs,(x*.015-.002,-.0405,.087),(.0022,.0015,.003),"white",seg=8); ell(gs,(x*.027,-.032,.068),(.006,.004,.004),"tpink",seg=10); ell(gs,(x*.048,-.012,.062),(.013,.012,.018),"ghost",(0,x*35,0),14)
ell(gs,(0,-.0365,.066),(.0060,.0045,.0085),"mouth",seg=12); rbox(gs,(-.013,-.0415,.022),(.013,-.036,.044),"ghost2",.003,None,2)
bx=joint("boombox",(0,0,0)); rbox(bx,(-.150,-.038,.012),(.150,.038,.170),"boom",.018,None,4); rbox(bx,(-.143,-.0405,.018),(.143,-.036,.164),"boom2",.010,None,2)
for x in(-1,1):
    lathe(bx,[(.001,0),(.030,.004),(.044,.012),(.050,.012),(.053,.006),(.053,0)],["boom2","boom2","chrome","chrome","chrome"],(0,0,0),1,28); o=bx.children[-1]; o.data.transform(__import__("mathutils").Matrix.Translation((x*.090,-.040,.078))@__import__("mathutils").Matrix.Rotation(math.radians(90),4,"X")); ell(bx,(x*.090,-.045,.078),(.016,.008,.016),"chrome",seg=16); tube(bx,[(x*.125,0,.165),(x*.125,0,.205)],[.008,.008],"chrome",3); rbox(bx,(x*.13-.008,-.030,0),(x*.13+.008,.030,.014),"boom2",.003,None,1)
tube(bx,[(-.125,0,.205),(.125,0,.205)],[.009,.009],"chrome",3); rbox(bx,(-.034,-.0435,.045),(.034,-.040,.100),"chrome",.004,None,2); rbox(bx,(-.028,-.0450,.055),(.028,-.043,.090),"lampwarm",.003,None,1); [rbox(bx,(-.10+.028*q,-.044,.140),(-.082+.028*q,-.039,.154),"lampwarm" if q%3 else "tpink",.002,None,1) for q in range(8)]
mb=joint("mirrorball",(0,0,0)); v=[];f=[]; R=.24; rows=16
for q in range(rows):
    t0=math.pi*(q+.06)/rows; t1=math.pi*(q+.94)/rows; cnt=max(4,int(30*math.sin((t0+t1)/2)))
    for a in range(cnt):
        a0=2*math.pi*(a+.05)/cnt; a1=2*math.pi*(a+.95)/cnt; k=len(v); v+=[(R*math.sin(t)*math.sin(b),R*math.sin(t)*math.cos(b),R*math.cos(t)) for t,b in((t0,a0),(t0,a1),(t1,a1),(t1,a0))]; f.append((k,k+1,k+2,k+3)[::-1])
me=bpy.data.meshes.new("mb"); me.from_pydata(v,[],f); me.materials.append(M["mirror"]); bm=bmesh.new(); bm.from_mesh(me); [fc.normal_flip() for fc in bm.faces if fc.normal.dot(fc.calc_center_median())<0]; bm.to_mesh(me); bm.free(); link(bpy.data.objects.new("mb",me),mb); ell(mb,(0,0,0),(.234,)*3,"boom2",seg=24); tube(mb,[(0,0,.23),(0,0,.62)],[.008,.008],"chrome",2)
cm=joint("machine",(0,0,0)); rbox(cm,(-.15,-.12,0),(.15,.12,.25),"capred",.022,None,4); rbox(cm,(-.158,-.128,.235),(.158,.128,.262),"capwhite",.010,None,3); rbox(cm,(-.158,-.128,0),(.158,.128,.022),"capwhite",.008,None,2); rbox(cm,(-.075,-.128,.028),(.075,-.105,.102),"boom2",.010,None,2)
lathe(cm,[(.125,.262),(.138,.30),(.142,.36),(.128,.43),(.085,.485),(.02,.505)],["glassy"],(0,0,0),1,36); lathe(cm,[(.05,.488),(.062,.492),(.058,.512),(.02,.522),(.002,.522)],["capred"],(0,0,0),1,28); random.seed(9)
pk=[]
for q in range(400):
    a=random.uniform(0,6.28); r0=.100*math.sqrt(random.random()); z=random.uniform(.288,.395); p=(math.cos(a)*r0,math.sin(a)*r0,z)
    if all(sum((p[w]-o[w])**2 for w in range(3))>.052**2 for o in pk): pk.append(p); col=["balla","ballb","ballc","balld","balle"][len(pk)%5]; ell(cm,p,(.027,)*3,col,seg=14)
kn=joint("knob",(0,-.125,.170),cm); lathe(kn,[(.001,.016),(.040,.016),(.046,.010),(.046,0),(.001,0)],["capwhite"],(0,0,0),1,28); kn.children[-1].data.transform(__import__("mathutils").Matrix.Translation((0,-.125,.170))@__import__("mathutils").Matrix.Rotation(math.radians(90),4,"X")); rbox(kn,(-.040,-.158,.160),(.040,-.138,.180),"chrome",.006,None,2)
cu=joint("capsule",(0,0,0)); ct=joint("captop",(0,0,.060),cu); lathe(cu,[(.001,0),(.030,.006),(.050,.028),(.058,.058),(.060,.060)],["balle"],(0,0,0),1,32); lathe(ct,[(.060,.060),(.058,.064),(.050,.094),(.030,.114),(.001,.120)],["glassy"],(0,0,0),1,32); lathe(cu,[(.0605,.056),(.0625,.058),(.0625,.063),(.0605,.065)],["capwhite"],(0,0,0),1,32)
st=joint("stand",(0,0,0)); lathe(st,[(.001,0),(.062,0),(.066,.004),(.066,.012),(.060,.016),(.001,.016)],["capwhite"],(0,0,0),1,36); lathe(st,[(.066,.003),(.0675,.005),(.0675,.010),(.066,.012)],["gold"] if "gold" in M else ["tyellow"],(0,0,0),1,36)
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
save([bsk,ctn,trk,rm],"delivery"); save([gs,bx,mb,cm,cu,st],"party")
