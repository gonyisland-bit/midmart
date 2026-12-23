# Builds the convenience store, bakes its light with Cycles, writes out/store.glb + lightmap + panorama.
import bpy, math, random, sys, numpy as np, os
from mathutils import Vector
O="C:/Users/gony/AppData/Local/Temp/claude/s/840777986427/scratchpad/p12/"; OUT=O+"out/"
MODE=sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "look"
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
PAL={"white":(.86,.87,.88),"steel":(.62,.64,.68),"dark":(.10,.10,.13),"grey":(.36,.37,.41),"tag":(.98,.93,.62),"wood":(.62,.42,.26),"pink":(.93,.16,.42),"cyan":(.10,.66,.78),
     "cream":(.92,.87,.78),"black":(.03,.03,.04),"navy":(.09,.10,.24),"green":(.10,.42,.26),"counter":(.80,.77,.74),"rubber":(.16,.16,.18),"red":(.80,.10,.10),"yellow":(.96,.74,.12)}
names=list(PAL)
def srgb(c): return tuple(12.92*x if x<.0031308 else 1.055*x**(1/2.4)-.055 for x in c)
from array import array
W=128
img=bpy.data.images.new("palette",W,W,alpha=False)
px=np.ones((W,W,4),np.float32)
for i,n in enumerate(names): px[(i//4)*32:(i//4+1)*32,(i%4)*32:(i%4+1)*32,:3]=PAL[n]
img.colorspace_settings.name="Non-Color"
px2=px.copy(); px2[...,:3]=np.where(px[...,:3]<.0031308,12.92*px[...,:3],1.055*np.power(px[...,:3],1/2.4)-.055)
img.pixels.foreach_set(px2.ravel()); img.filepath_raw=OUT+"palette.png"; img.file_format="PNG"; img.save()
pal=bpy.data.images.load(OUT+"palette.png")
def sw(n):
    i=names.index(n); return ((i%4+.5)/4,(i//4+.5)/4)

class G:   # collects quads of one material
    def __init__(s,name): s.name=name; s.v=[]; s.f=[]; s.uv=[]; s.smooth=[]
    def quad(s,a,b,c,d,uv,smooth=False):
        i=len(s.v); s.v+= [a,b,c,d]; s.f.append((i,i+1,i+2,i+3)); s.uv+=uv; s.smooth.append(smooth)
    def patch(s,o,u,v,col,step=.3,uvf=None):   # subdivided rectangle o + a*u + b*v
        o,u,v=Vector(o),Vector(u),Vector(v); nu=max(1,math.ceil(u.length/step)); nv=max(1,math.ceil(v.length/step))
        for i in range(nu):
            for j in range(nv):
                q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
                p=[o+u*(a/nu)+v*(b/nv) for a,b in q]
                s.quad(*p,[uvf(a/nu,b/nv) for a,b in q] if uvf else [sw(col)]*4)
    def box(s,lo,hi,col,step=.3,skip=""):
        x,y,z=lo; X,Y,Z=hi; dx,dy,dz=X-x,Y-y,Z-z
        if "d" not in skip: s.patch((x,Y,z),(dx,0,0),(0,-dy,0),col,step)
        if "u" not in skip: s.patch((x,y,Z),(dx,0,0),(0,dy,0),col,step)
        if "f" not in skip: s.patch((x,y,z),(dx,0,0),(0,0,dz),col,step)
        if "b" not in skip: s.patch((X,Y,z),(-dx,0,0),(0,0,dz),col,step)
        if "l" not in skip: s.patch((x,Y,z),(0,-dy,0),(0,0,dz),col,step)
        if "r" not in skip: s.patch((X,y,z),(0,dy,0),(0,0,dz),col,step)
    def obj(s,mat):
        me=bpy.data.meshes.new(s.name); me.from_pydata([tuple(v) for v in s.v],[],s.f)
        l=me.uv_layers.new(name="UVMap"); l.data.foreach_set("uv",np.array(s.uv,np.float32).ravel())
        me.polygons.foreach_set("use_smooth",s.smooth); me.materials.append(mat)
        import bmesh
        bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5) if s.name in("pack","drink") else None; bm.to_mesh(me); bm.free()
        o=bpy.data.objects.new(s.name,me); sc.collection.objects.link(o); return o
def mat(name,image=None,color=None,emit=0,rough=.5):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; b=next(x for x in n if x.type=="BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value=rough
    if image:
        t=n.new("ShaderNodeTexImage"); t.image=image; m.node_tree.links.new(t.outputs[0],b.inputs["Base Color"])
        if emit: m.node_tree.links.new(t.outputs[0],b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value=emit
    if color: b.inputs["Base Color"].default_value=(*color,1)
    if color and emit: b.inputs["Emission Color"].default_value=(*color,1); b.inputs["Emission Strength"].default_value=emit
    return m
pack=bpy.data.images.load(O+"pack.png"); drink=bpy.data.images.load(O+"drink.png"); street=bpy.data.images.load(O+"street.png")

fix=G("fixtures"); pk=G("pack"); dr=G("drink"); gl=G("glow"); warm=G("warm"); glass=G("glass")
def cell(i,j,m=.03): return lambda u,v:((i+m+(1-2*m)*u)/6,(j+m+(1-2*m)*v)/6)
def bag(g,c,right,up,w,h,t,n=5):   # a pillow pack; c = bottom centre of its front plane
    c,right,up=Vector(c),Vector(right),Vector(up); out=right.cross(up); uv=cell(random.randrange(6),random.randrange(6))
    P=[]
    for side in(1,-1):
        P.append([[c+right*((i/n-.5)*w*(1-.06*math.sin(math.pi*j/n)))+up*(h*j/n)+out*(side*t*.5*(math.sin(math.pi*i/n)*math.sin(math.pi*j/n))**.45) for i in range(n+1)] for j in range(n+1)])
    for k,side in enumerate((1,-1)):
        if side<0: continue
        for j in range(n):
            for i in range(n):
                q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
                g.quad(*[P[k][b][a] for a,b in q],[uv(a/n,b/n) for a,b in q],True)
def carton(g,c,right,up,w,h,d):
    c,right,up=Vector(c),Vector(right),Vector(up); out=right.cross(up); uv=cell(random.randrange(6),random.randrange(6)); side=uv(.02,.02)
    a=c-right*w/2+out*d/2; b=c+right*w/2+out*d/2
    g.quad(a,b,b+up*h,a+up*h,[uv(0,0),uv(1,0),uv(1,1),uv(0,1)])
    g.quad(b,b-out*d,b-out*d+up*h,b+up*h,[side]*4); g.quad(a-out*d,a,a+up*h,a-out*d+up*h,[side]*4); g.quad(a+up*h,b+up*h,b+up*h-out*d,a+up*h-out*d,[side]*4)
def can(g,c,right,h,r,bottle,seg=10,cel=None):
    c,right=Vector(c),Vector(right); up=Vector((0,0,1)); out=right.cross(up); i,j=cel or (random.randrange(6),random.randrange(6)); uv=cell(i,j)
    prof=[(r*.9,0,0),(r,.03,0),(r,.62,1),(r*.93,.70,1),(r*.42,.86,1),(r*.42,1,1)] if bottle else [(r*.85,0,0),(r,.05,0),(r,.90,1),(r*.8,.98,1),(r*.78,1,1)]
    def pt(k,p): a=2*math.pi*k/seg; return c+right*(math.sin(a)*p[0])+out*(math.cos(a)*p[0])+up*(p[1]*h)
    for a,b in zip(prof,prof[1:]):
        for k in range(seg):
            m=[pt(k,a),pt(k+1,a),pt(k+1,b),pt(k,b)]
            def U(kk,q):
                t=((kk/seg+.5)%1.0 if kk<seg else .5); t=abs(((kk/seg*2+1)%2)-1) if False else (kk/seg+.5 if kk/seg<=.5 else kk/seg-.5)
                return t
            us=[U(k,a),U(k,a)+1/seg]; us[1]=min(us[1],1)
            lab=(a[2]==0 and b[2]==1)
            if lab: g.quad(*m,[uv(us[0],.0),uv(us[1],.0),uv(us[1],1),uv(us[0],1)],True)
            else: g.quad(*m,[uv(.03,.03 if a[2]==0 else .97)]*4,True)
    if not bottle: g.quad(*[pt(k,prof[-1]) for k in (0,seg//4,seg//2,seg*3//4)],[uv(.5,.97)]*4)

# ---- the room: aisle x -1.2..1.2, y 0..9
L,R,F,H=-1.2,3.6,9.0,2.75
shell=G("shell")
rects=[ # origin, u, v, name
 ((-2,-1.6,0),(5.6,0,0),(0,F+1.6,0),"floor"),((-2,F,H),(5.6,0,0),(0,-(F+1.6),0),"ceil"),((R,F,0),(0,-(F+1.6),0),(0,0,H),"wallR"),((-2,-1.6,H),(0,F+1.6,0),(0,0,-H),"wallL"),
 ((3.6,-1.6,0),(-5.6,0,0),(0,0,H),"wallN")]
shapes=[]
# back wall has a door and a window: pieces round them
for x0,x1,z0,z1 in((-2,-.95,0,H),(-.95,3.4,2.25,H),(3.4,3.6,0,H),(.95,3.4,0,.45)): rects.append(((x0,F,z0),(x1-x0,0,0),(0,0,z1-z0),"wallF"))
for o,u,v,n in rects: shell.patch(o,u,v,"white",1.0,lambda a,b,o=Vector(o),u=Vector(u),v=Vector(v):((a*u.length)/2.4,(b*v.length)/2.4)); 
# coolers along the left
cy0,cy1=2.35,8.6; nd=7; dw=(cy1-cy0)/nd
fix.box((-2,cy0-.06,0),(L,cy0,2.3),"navy"); fix.box((-2,cy1,0),(L,cy1+.06,2.3),"navy"); fix.box((-2,cy0-.06,2.12),(L+.02,cy1+.06,2.42),"navy",.3); fix.box((-2,cy0,0),(L,cy1,.16),"dark")
fix.patch((-1.95,cy0,.1),(0,cy1-cy0,0),(0,0,2.05),"white",.3)
gl.box((L+.022,cy0,2.2),(L+.03,cy1,2.225),"cyan",2); gl.box((L+.022,cy0,2.3),(L+.03,cy1,2.325),"pink",2)
for d in range(nd+1):
    y=cy0+d*dw; fix.box((L-.05,y-.03,.16),(L,y+.03,2.12),"steel",.3)
    if d<nd: gl.box((L-.10,y+.035,.2),(L-.085,y+.05,2.1),"white",.6); gl.box((L-.10,y+dw-.05,.2),(L-.085,y+dw-.035,2.1),"white",.6); fix.box((L+.0,y+dw-.09,.85),(L+.03,y+dw-.07,1.35),"steel")
    if d<nd: glass.quad(Vector((L-.01,y+.03,.18)),Vector((L-.01,y+dw-.03,.18)),Vector((L-.01,y+dw-.03,2.1)),Vector((L-.01,y+.03,2.1)),[(0,0),(1,0),(1,1),(0,1)])
rows=[.24,.62,.99,1.33,1.67]
for r,z in enumerate(rows):
    fix.box((-1.9,cy0,z-.02),(L-.13,cy1,z),"white",.3); fix.patch((L-.128,cy0,z-.035),(0,cy1-cy0,0),(0,0,.035),"tag",.6)
    y=cy0+.09
    while y<cy1-.08:
        kind=(random.randrange(6),random.randrange(6)); n=random.randint(3,5); bot=r<3; rad=.036 if bot else .034; h=.25 if bot else(.17 if r==3 else .15)
        if r==0: h=.29; rad=.045
        for q in range(n):
            if y>cy1-.08: break
            if random.random()>.04: 
                for depth in range(2): can(dr,(L-.20-depth*.1,y,z),(0,1,0),h,rad,bot,10 if depth==0 else 6,kind)
            y+=rad*2+.012
        y+=.006
# gondola on the right of the aisle
gx0,gx1,gy0,gy1=1.2,2.0,3.0,7.6; mid=(gx0+gx1)/2
fix.box((mid-.03,gy0,0),(mid+.03,gy1,1.62),"cream",.3); fix.box((gx0,gy0,0),(gx1,gy1,.13),"grey",.3)
def face(x,sgn,y0,y1,levels):
    for lv,z in enumerate(levels):
        dep=.36 if lv==0 else .30; xa=x if lv==0 else x+sgn*.05
        lo,hi=sorted((xa,mid)); fix.box((lo,y0,z-.025),(hi,y1,z),"white",.25)
        fix.patch((xa-sgn*.002,y0 if sgn<0 else y1,z-.04),(0,(y1-y0)*(1 if sgn<0 else -1),0),(0,0,.042),"tag",.6)
        y=y0+.1; right=(0,-1,0) if sgn>0 else (0,1,0)
        while y<y1-.08:
            st=random.getstate(); wide=random.choice([.15,.17,.19]) if lv<3 else .13; n=random.randint(2,4); isbag=random.random()<.62; seed=random.random()
            for q in range(n):
                if y+wide/2>y1: break
                random.seed(seed); 
                hh=min(.27,(levels[lv+1]-z-.06) if lv+1<len(levels) else .27)*random.uniform(.82,1)
                c=(xa+sgn*.07,y+wide/2-.05,z+.002)
                if isbag: bag(pk,c,right,Vector((sgn*.12,0,1)).normalized(),wide,hh,.075); bag(pk,(c[0]+sgn*.10,c[1],c[2]),right,(0,0,1),wide,hh,.05,3)
                else: carton(pk,c,right,(0,0,1),wide*.86,hh*.86,.07); carton(pk,(c[0]+sgn*.09,c[1],c[2]),right,(0,0,1),wide*.86,hh*.86,.07)
                y+=wide+.008
            random.setstate(st); random.random(); random.random(); [random.random() for _ in range(3)]
levels=[.16,.50,.82,1.12,1.40]
face(gx0,1,gy0+.0,gy1,levels); face(gx1,-1,gy0,gy1,levels)
# end cap looking at the counter
fix.box((gx0,gy0-.34,0),(gx1,gy0,.13),"grey",.3); fix.box((gx0,gy0-.03,0),(gx1,gy0,1.62),"cream",.3)
for lv,z in enumerate(levels[:-1]+[1.38]):
    fix.box((gx0,gy0-.32,z-.025),(gx1,gy0-.03,z),"white",.25); fix.patch((gx0,gy0-.322,z-.04),(gx1-gx0,0,0),(0,0,.042),"tag",.6)
    seed=random.random(); isbag=lv%2==0; x=gx0+.1
    while x<gx1-.05:
        st=random.getstate(); random.seed(seed); (bag(pk,(x,gy0-.24,z),(1,0,0),(0,0,1),.17,.25,.08) if isbag else carton(pk,(x,gy0-.22,z),(1,0,0),(0,0,1),.14,.22,.09)); random.setstate(st); x+=.178
fix.box((gx0-.01,gy0-.34,1.62),(gx1+.01,gy1,1.80),"navy",.3); gl.box((gx0-.012,gy0-.345,1.70),(gx1,gy0-.341,1.72),"yellow",2); gl.box((gx0-.016,gy0-.34,1.70),(gx0-.011,gy1,1.72),"yellow",2)
# right wall shelf and magazine window side
for lv,z in enumerate((.2,.6,1.0,1.4,1.8)):
    fix.box((3.2,1.5,z-.03),(3.6,7.4,z),"white",.3)
    y=1.6
    while y<7.3:
        random.random(); carton(pk,(3.36,y,z),(0,-1,0),(0,0,1),.17,.28,.1); y+=.19
# stack of crates and wet-floor area by the door, bin
fix.box((-1.1,8.3,0),(-.75,8.62,.75),"grey",.2); fix.box((-1.08,8.32,.75),(-.77,8.6,.8),"cyan",.2)
# door frame + window frames + awning light
for x in(-.95,-.03,.89): fix.box((x,F-.04,0),(x+.06,F+.03,2.25),"steel",.3)
fix.box((-.95,F-.05,2.2),(.95,F+.03,2.32),"steel",.3); 
for x in(.95,2.15,3.34): fix.box((x,F-.03,.45),(x+.06,F+.03,2.25),"steel",.3)
fix.box((.95,F-.05,.42),(3.4,F+.03,.48),"steel",.3)
gl.box((-.95,F-.06,2.36),(3.4,F-.05,2.40),"pink",2); gl.box((-.95,F-.06,2.46),(3.4,F-.05,2.50),"cyan",2)
for x0,x1,z0 in((-.89,-.03,.02),(.03,.89,.02),(1.01,2.15,.48),(2.21,3.34,.48)): glass.quad(Vector((x0,F,z0)),Vector((x1,F,z0)),Vector((x1,F,2.2)),Vector((x0,F,2.2)),[(x0/2.2,z0/2.2),(x1/2.2,z0/2.2),(x1/2.2,1),(x0/2.2,1)])
# floor mat
fix.box((-.8,F-1.0,0),(.8,F-.15,.012),"rubber",.3)
# ceiling panels: dim ones leave pools of dark
for y in(1.6,3.4,5.2,7.0,8.3):
    for x in(0,2.6): gl.box((x-.28,y-.5,H-.012),(x+.28,y+.5,H-.002),"white",.6); fix.box((x-.32,y-.54,H-.02),(x+.32,y+.54,H-.005),"steel",.6,"ud")
# counter
fix.box((-1.9,.30,.0),(1.9,1.20,.94),"navy",.25,"u"); ctr=G("counter"); ctr.patch((-1.9,.26,1.0),(3.8,0,0),(0,.98,0),"counter",.5,lambda a,b:(a*3.8,b*.98))
fix.box((-1.9,.26,.94),(1.9,1.24,1.0),"counter",.2,"u"); gl.box((-1.9,1.242,.955),(1.9,1.248,.985),"pink",2)

M=dict(fixtures=mat("fixtures",pal,rough=.45),pack=mat("pack",pack,rough=.35),drink=mat("drink",drink,rough=.25),glow=mat("glow",pal,emit=6),counter=mat("counter",color=PAL["counter"],rough=.25),shell=mat("shell",color=(.42,.42,.45),rough=.3))
# floor lighter than the walls for bounce
obs={g.name:g.obj(M[g.name]) for g in(fix,pk,dr,gl,ctr,shell)}
gm=bpy.data.materials.new("glass"); gm.use_nodes=True; obs["glass"]=glass.obj(gm); obs["glass"].hide_render=True
# the street
me=G("street"); me.patch((-5,12.5,-1.75),(11,0,0),(0,0,6.16),"white",20,lambda a,b:(a,b)); st=me.obj(mat("street",street,emit=2.2))
def lamp(kind,loc,e,col,size=.3,rot=(0,0,0),**k):
    l=bpy.data.lights.new("l",kind); l.energy=e; l.color=col; 
    if kind=="AREA": l.size=size; l.shape="RECTANGLE"; l.size_y=k.get("sy",size)
    o=bpy.data.objects.new("l",l); o.location=loc; o.rotation_euler=rot; sc.collection.objects.link(o); return o
for y,e in((3.4,15),(5.2,5),(7.0,13),(8.3,4)): lamp("AREA",(0,y,H-.03),e,(.93,.97,1),.5,sy=.95)
for y in(3.4,7.0): lamp("AREA",(2.6,y,H-.03),10,(.93,.97,1),.5,sy=.95)
lamp("AREA",(0,.75,H-.1),20,(1,.80,.58),.7,sy=.5)      # warm key over the counter
lamp("AREA",(L-.16,(cy0+cy1)/2,1.1),46,(.72,.90,1),1.9,(0,-math.pi/2,0),sy=cy1-cy0)
lamp("AREA",(.6,9.4,1.4),16,(1,.45,.8),2.5,(-math.pi/2,0,0),sy=2)
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True
sc.render.engine="CYCLES"; pr=bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type="OPTIX"; pr.get_devices()
for d in pr.devices: d.use=d.type=="OPTIX"
cy=sc.cycles; cy.device="GPU"; cy.samples=96; cy.use_denoising=True; sc.view_settings.view_transform="AgX"
cam=bpy.data.cameras.new("c"); co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); sc.camera=co
def shot(n,loc,pitch,fov,yaw=0,res=(390,844)):
    co.location=loc; co.rotation_euler=(math.radians(90+pitch),0,math.radians(yaw)); cam.sensor_fit="VERTICAL"; cam.angle=math.radians(fov); sc.render.resolution_x,sc.render.resolution_y=res; sc.render.filepath=OUT+n; bpy.ops.render.render(write_still=True)
print("TRIS",{k:sum(len(p.vertices)-2 for p in o.data.polygons) for k,o in obs.items()})
if MODE=="look":
    shot("look_counter.png",(0,-.15,1.72),-24,64); shot("look_aisle.png",(0,1.6,1.6),-8,64)
else:
    sc.view_settings.view_transform="Standard"
    # panorama for reflections and ambient of everything that moves
    cam.type="PANO"; cam.panorama_type="EQUIRECTANGULAR"; co.location=(0,.75,1.35); co.rotation_euler=(math.pi/2,0,0); sc.render.resolution_x,sc.render.resolution_y=1024,512
    sc.render.image_settings.file_format="HDR"; sc.render.filepath=OUT+"pano.hdr"; cy.samples=128; bpy.ops.render.render(write_still=True)
    def sel(o):
        for x in sc.objects: x.select_set(x is o)
        bpy.context.view_layer.objects.active=o
    b=sc.render.bake; b.use_pass_direct=True; b.use_pass_indirect=True; b.use_pass_color=False; b.margin=8
    cy.samples=256; b.target="VERTEX_COLORS"
    for n in("fixtures","pack","drink"):
        o=obs[n]; ca=o.data.color_attributes.new("light","FLOAT_COLOR","CORNER"); o.data.color_attributes.active_color=ca; sel(o); bpy.ops.object.bake(type="DIFFUSE")
        a=np.empty(len(ca.data)*4,np.float32); ca.data.foreach_get("color",a); a=a.reshape(-1,4); print("LIGHT",n,a[:,:3].mean(),np.percentile(a[:,:3],[5,50,95,99]))
        a[:,:3]=np.sqrt(np.clip(a[:,:3]/4,0,1)); a[:,3]=1; ca.data.foreach_set("color",a.ravel())
    b.target="IMAGE_TEXTURES"
    for n,res in(("shell",2048),("counter",512)):
        o=obs[n]; l2=o.data.uv_layers.new(name="LM"); o.data.uv_layers.active=l2; sel(o); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        # keep each rectangle in one piece: merge first, then pack
        bpy.ops.mesh.remove_doubles(threshold=1e-4); bpy.ops.uv.smart_project(angle_limit=math.radians(40),island_margin=.004); bpy.ops.object.mode_set(mode="OBJECT")
        im=bpy.data.images.new("lm_"+n,res,res,float_buffer=True,alpha=False); m=o.data.materials[0]; t=m.node_tree.nodes.new("ShaderNodeTexImage"); t.image=im; m.node_tree.nodes.active=t
        cy.samples=512; bpy.ops.object.bake(type="DIFFUSE")
        a=np.empty(res*res*4,np.float32); im.pixels.foreach_get(a); a=a.reshape(res,res,4); np.save(OUT+"lm_%s.npy"%n,a[...,:3]); print("LM",n,np.percentile(a[...,:3][a[...,:3].sum(-1)>0],[5,50,95,99]))
    for x in list(sc.objects):
        if x.type!="MESH" or x.name=="street": bpy.data.objects.remove(x)
    for o in obs.values(): o.hide_render=False
    bpy.ops.export_scene.gltf(filepath=OUT+"store.glb",export_format="GLB",export_materials="PLACEHOLDER",export_vertex_color="ACTIVE",export_all_vertex_colors=True,export_active_vertex_color_when_no_material=True)
