import os; HERE=os.path.dirname(os.path.abspath(__file__)).replace("\\","/")+"/"; os.makedirs(HERE+"out",exist_ok=True)
import re
src=open(HERE+"chars.py",encoding="utf8").read(); exec(src.split("# ------------------------------------------------ the thief")[0])
P12=O.replace("out/",""); import bmesh
for n in("pack","drink","barcode"):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value=.3 if n!="barcode" else .6
    if n!="barcode": t=m.node_tree.nodes.new("ShaderNodeTexImage"); t.image=bpy.data.images.load(P12+n+".webp"); m.node_tree.links.new(t.outputs[0],b.inputs["Base Color"])
    M[n]=m
for k,c,r in(("alu",(.75,.76,.78),.2),("rice",(.90,.89,.84),.7),("nori",(.012,.022,.016),.5),("lid",(.88,.84,.74),.4),("cap",(.85,.10,.08),.35),("tea",(.30,.36,.06),.08),("oj",(.90,.36,.03),.08),("plastic",(.80,.82,.86),.3),("plastic2",(.10,.12,.20),.35),("rubber",(.03,.03,.04),.6),("lens",(.45,.01,.02),.08),("blue",(.06,.22,.55),.4)):
    m=bpy.data.materials.new(k); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value=(*c,1); b.inputs["Roughness"].default_value=r; M[k]=m
def cell(i,j,m=.035): return lambda u,v:((i+m+(1-2*m)*u)/6,(j+m+(1-2*m)*v)/6)     # j counts from the bottom row
def mesh(par,v,f,uv,mat,smooth=True):
    me=bpy.data.meshes.new("m"); me.from_pydata([tuple(x) for x in v],[],f); l=me.uv_layers.new(name="UVMap"); l.data.foreach_set("uv",[c for q in uv for c in q]); me.materials.append(M[mat]); me.shade_smooth() if smooth else None
    return link(bpy.data.objects.new("m",me),par)
def wrap(par,prof,mat,uv,seg=36,a0=-math.pi,a1=math.pi,lift=0):   # lathe with a label: front half shows the whole picture, back repeats it
    v=[];f=[];u=[]; n=len(prof)
    for r,z,t in prof:
        for k in range(seg+1): a=a0+(a1-a0)*k/seg; v.append((math.sin(a)*(r+lift),-math.cos(a)*(r+lift),z))
    def U(k,t):
        a=(a0+(a1-a0)*k/seg)/math.pi; return uv((1-abs(a))*0+ (a+ .5 if abs(a)<=.5 else (1.5-a if a>0 else -.5-a)),t) if a1-a0>6 else uv(k/seg,t)
    for i in range(n-1):
        for k in range(seg): f.append((i*(seg+1)+k,i*(seg+1)+k+1,(i+1)*(seg+1)+k+1,(i+1)*(seg+1)+k)); u+=[U(k,prof[i][2]),U(k+1,prof[i][2]),U(k+1,prof[i+1][2]),U(k,prof[i+1][2])]
    return mesh(par,v,f,u,mat)
def rbox(par,lo,hi,mat,bev=.006,uv=None,seg=3,taper=None):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
    for q in bm.verts: q.co=Vector([(lo[i]+hi[i])/2+q.co[i]*(hi[i]-lo[i]) for i in range(3)]); 
    if taper: 
        for q in bm.verts: taper(q.co)
    bmesh.ops.bevel(bm,geom=bm.edges[:],offset=bev,segments=seg,affect="EDGES",profile=.5)
    l=bm.loops.layers.uv.new("UVMap")
    for fc in bm.faces:
        fc.smooth=True
        for lp in fc.loops:
            c=lp.vert.co
            if uv: 
                a=(c.x-lo[0])/(hi[0]-lo[0]) if abs(fc.normal.x)<.7 else .04; lp[l].uv=uv(a,(c.z-lo[2])/(hi[2]-lo[2]) if abs(fc.normal.z)<.7 else .97)
    me=bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free(); me.materials.append(M[mat]); return link(bpy.data.objects.new("b",me),par)
def eyes(par,y,z,dx=.022,s=.0125,look=0):
    for x in(-1,1):
        ell(par,(x*dx,y,z),(s,s*.55,s*1.1),"white",seg=20); ell(par,(x*dx+look,y-s*.40,z-.001),(s*.62,s*.32,s*.70),"mask",seg=16); ell(par,(x*dx+look+.003,y-s*.66,z+.004),(s*.2,s*.12,s*.2),"white",seg=10)
def code(par,y,z,w=.056,h=.030,r=None):
    if r:
        a=w/2/r; wrap(par,[(r,z-h/2,0),(r,z+h/2,1)],"barcode",lambda u,v:(u,v),10,-a,a,.0012)
    else: mesh(par,[(-w/2,y,z-h/2),(w/2,y,z-h/2),(w/2,y,z+h/2),(-w/2,y,z+h/2)],[(0,1,2,3)],[(0,0),(1,0),(1,1),(0,1)],"barcode",False)
def pillow(par,w,h,t,uv,n=16):
    for side in(1,-1):
        v=[];f=[];u=[]
        for j in range(n+1):
            for i in range(n+1):
                a,b=i/n,j/n; k=(math.sin(math.pi*a)**.55)*(max(0,math.sin(math.pi*min(1,max(0,(b-.06)/.88))))**.5); wr=1+.05*math.sin(a*23+b*5)*(1-k)
                v.append(((a-.5)*w*(1-.05*math.sin(math.pi*b)),-side*(t*.5*k*wr+.0008),b*h))
        for j in range(n):
            for i in range(n): q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]; q=q if side>0 else q[::-1]; f.append(tuple(b*(n+1)+a for a,b in q)); u+=[uv(a/n,b/n) for a,b in q]
        mesh(par,v,f,u,"pack")
def item(n): return joint(n,(0,0,0))
def can(n,c):
    o=item(n); wrap(o,[(.040,.008,0),(.043,.014,0),(.043,.120,1),(.040,.128,1)],"drink",cell(*c)); lathe(o,[(.034,0),(.040,.008)],["alu"]); lathe(o,[(.040,.128),(.036,.135),(.037,.138),(.034,.138),(.033,.133),(.001,.133)],["alu"]); ell(o,(0,-.012,.1345),(.010,.016,.0015),"alu",seg=16); eyes(o,-.041,.088); code(o,0,.045,r=.043)
can("can_a",(0,5)); can("can_b",(5,4))
def bottle(n,c,liq,cap):
    o=item(n); lathe(o,[(.030,0),(.036,.004),(.0375,.02),(.036,.05),(.036,.12),(.034,.140),(.020,.168),(.0145,.176),(.0145,.186)],[liq]); wrap(o,[(.0372,.045,0),(.0372,.122,1)],"drink",cell(*c)); lathe(o,[(.017,.182),(.0175,.184),(.0175,.202),(.015,.205),(.001,.205)],[cap]); eyes(o,-.036,.102,.018,.011); code(o,0,.066,.05,.028,r=.0372)
bottle("tea",(1,5),"tea","cap"); bottle("juice",(5,1),"oj","white")
for n,c in(("chips_a",(3,5)),("chips_b",(1,3)),("chips_c",(4,1))): o=item(n); pillow(o,.125,.165,.055,cell(*c,.10)); eyes(o,-.0275,.115,.023,.014); code(o,-.0295,.054,.06,.032)
o=item("noodle"); wrap(o,[(.040,.006,0),(.055,.105,1)],"pack",cell(1,5)); lathe(o,[(.034,0),(.040,.006)],["lid"]); lathe(o,[(.055,.103),(.059,.105),(.059,.110),(.055,.112),(.001,.113)],["lid"]); eyes(o,-.050,.082,.022,.0135); code(o,-.0502,.040,.058,.030)
o=item("milk"); rbox(o,(-.036,-.036,0),(.036,.036,.115),"drink",.004,cell(2,1)); 
mesh(o,[(-.034,-.034,.113),(.034,-.034,.113),(.034,.034,.113),(-.034,.034,.113),(-.034,0,.150),(.034,0,.150)],[(0,1,5,4),(2,3,4,5),(1,2,5),(3,0,4)],[(.4,.2)]*14,"plastic",False); rbox(o,(-.034,-.003,.146),(.034,.003,.164),"plastic",.001); eyes(o,-.0365,.082,.018,.012); code(o,-.0372,.036,.052,.030)
o=item("onigiri")
def tri(par,r,t,mat,cz,z0=None):
    v=[];n=48;f=[];rg=[(r*.93,-t/2),(r,-t/2+.007),(r,t/2-.007),(r*.93,t/2)]
    pts=[]
    for k in range(n):
        a=2*math.pi*k/n; d=1/(max(math.cos(a-math.pi/2-q*2*math.pi/3) for q in range(3))+1.0)*1.32; d=min(d,.93)  ; pts.append((math.cos(a),math.sin(a),d))
    for rr,y in rg:
        for x,z,d in pts: v.append((-x*rr*d,y,cz-z*rr*d))
    for i in range(3):
        for k in range(n): f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k)[::-1])
    f.append(tuple(range(n))); f.append(tuple(3*n+k for k in range(n))[::-1])
    me=bpy.data.meshes.new("o"); me.from_pydata(v,[],f); me.materials.append(M[mat]); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); [setattr(q,"smooth",len(q.verts)<6) for q in bm.faces]; bm.to_mesh(me); bm.free(); return link(bpy.data.objects.new("o",me),par)
tri(o,.075,.046,"rice",.062); rbox(o,(-.034,-.0255,-.002),(.034,.0255,.060),"nori",.004); eyes(o,-.0245,.082,.017,.0115); code(o,-.0265,.032,.05,.028)
o=item("choco"); rbox(o,(-.045,-.013,0),(.045,.013,.13),"pack",.003,cell(3,2)); eyes(o,-.0135,.098,.02,.0125); code(o,-.0142,.040,.06,.032)
# scanner in a hand. it points along +Y (away from the player)
s=item("scanner")
def tap(c): 
    k=(c.y+.05)/.17; c.x*=1+.18*k; c.z=.0+(c.z)*(1-.10*k)
rbox(s,(-.040,-.05,-.026),(.040,.12,.030),"plastic",.018,None,5,tap); rbox(s,(-.0405,.108,-.018),(.0405,.128,.018),"rubber",.007,None,4); rbox(s,(-.034,.120,-.011),(.034,.1305,.011),"lens",.004,None,3)
rbox(s,(-.022,-.03,.026),(.022,.07,.0335),"plastic2",.006,None,3); ell(s,(0,.045,.034),(.007,.007,.004),"tea",seg=16)
tube(s,[(0,-.03,-.0),(0,-.055,-.05),(0,-.085,-.13)],[.027,.025,.028],"plastic"); 
# hand from behind: palm, wrapped fingers, thumb over the grip, sleeve
ell(s,(.004,-.088,-.060),(.040,.030,.050),"skin2",(-22,0,0)); 
for q in range(4): z=-.030-q*.024; y=-.030-q*.011; tube(s,[(.040,y-.030,z-.004),(.046,y+.004,z),(.024,y+.030,z),(-.014,y+.028,z)],[.0135,.0135,.0125,.010],"skin2")
tube(s,[(-.026,-.098,-.055),(-.043,-.070,-.020),(-.036,-.035,.004),(-.022,-.012,.020)],[.018,.0165,.014,.011],"skin2"); ell(s,(-.021,-.012,.029),(.008,.011,.004),"blush",(0,-25,0),14)
tube(s,[(.004,-.100,-.095),(.010,-.135,-.15),(.018,-.18,-.22)],[.032,.030,.033],"skin2"); tube(s,[(.013,-.150,-.175),(.022,-.20,-.25),(.03,-.25,-.33)],[.044,.047,.052],"blue"); tube(s,[(.0125,-.148,-.171),(.0145,-.157,-.184)],[.047,.047],"white")
def bagp():
    o=item("bag"); rbox(o,(-.13,-.075,0),(.13,.075,.27),"sack",.003,None,2); rbox(o,(-.132,-.077,.235),(.132,.077,.272),"white",.004,None,2)
    for y in(-1,1): tube(o,[(-.055,y*.070,.262),(-.050,y*.074,.335),(.050,y*.074,.335),(.055,y*.070,.262)],[.006]*4,"blue",3)
    ell(o,(0,-.076,.128),(.066,.004,.066),"blue",seg=32); ell(o,(-.004,-.0785,.128),(.047,.004,.047),"cap" if False else "lid",seg=32); ell(o,(.020,-.0815,.142),(.038,.004,.038),"blue",seg=32); [ell(o,(x,-.083,.112),(.0045,.003,.0065),"nori",seg=10) for x in(-.028,-.010)]
bagp()
o=item("sign"); [mesh(o,[(-.13,sy*.13,0),(.13,sy*.13,0),(.085,sy*.012,.60),(-.085,sy*.012,.60)],[(0,1,2,3)[::-1 if sy>0 else 1]],[(0,0)]*4,"oj",False) for sy in(-1,1)]
for o in sc.objects:
    if o.type=='MESH' and not o.data.uv_layers: o.data.uv_layers.new(name='UVMap').data.foreach_set('uv',[0.0]*(2*len(o.data.loops)))
roots=[o for o in sc.objects if o.type=="EMPTY"]
for j in roots:
    ms=[c for c in j.children if c.type=="MESH"]
    for o in sc.objects: o.select_set(o in ms)
    bpy.context.view_layer.objects.active=ms[0]
    if len(ms)>1: bpy.ops.object.join()
    ms[0].name=j.name+"_m"; print("PROP",j.name,sum(len(p.vertices)-2 for p in ms[0].data.polygons))
for o in sc.objects: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=O+"props.glb",use_selection=True,export_format="GLB",export_image_format="NONE")
for i,j in enumerate(roots): j.location=((i%5)*.2,0,-(i//5)*.27); j.rotation_euler=(-.25,0,.25)
r=bpy.data.objects["scanner"]; r.location=(1.2,0,0.0); r.rotation_euler=(-.5,0,0); r.scale=(1.4,)*3
def lamp(loc,e,col,s):
    l=bpy.data.lights.new("l","AREA"); l.energy=e; l.color=col; l.size=s; o=bpy.data.objects.new("l",l); o.location=loc; o.rotation_euler=(Vector((.5,0,-.2))-Vector(loc)).to_track_quat("-Z","Y").to_euler(); sc.collection.objects.link(o)
lamp((-.8,-1.4,1.2),22,(1,.9,.8),.8); lamp((2,.6,1),20,(.6,.8,1),.6)
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; next(n for n in w.node_tree.nodes if n.type=="BACKGROUND").inputs[0].default_value=(.10,.11,.15,1)
cam=bpy.data.cameras.new("c"); co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); sc.camera=co; co.location=(.62,-2.6,.0-.12); co.rotation_euler=(math.radians(90),0,0); cam.lens=62
sc.render.engine="CYCLES"; sc.cycles.device="CPU"; sc.cycles.samples=24; sc.cycles.use_denoising=True; sc.view_settings.view_transform="AgX"; sc.render.resolution_x,sc.render.resolution_y=1000,700; sc.render.filepath=O+"props.png"; bpy.ops.render.render(write_still=True)
