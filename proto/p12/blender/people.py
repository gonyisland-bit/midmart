# The seven guests. One builder, one spec per guest: same skeleton for all, so every pose and dance fits everybody.
# Run: Blender -b -P people.py [-- name name | sheet]
import os; HERE=os.path.dirname(os.path.abspath(__file__)).replace("\\","/")+"/"; os.makedirs(HERE+"out",exist_ok=True)
exec(open(HERE+"chars.py",encoding="utf8").read().split("# ------------------------------------------------ the thief")[0])
import bmesh, random
RU=3
P=open(HERE+"props.py",encoding="utf8").read(); exec(P[P.index("def mesh(par"):P.index("def pillow(")])
def paint(k,c,r=.6):
    if k in M: return k
    m=bpy.data.materials.new(k); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value=(*c,1); b.inputs["Roughness"].default_value=r; M[k]=m; return k
for k,c,r in(("frame",(.03,.025,.03),.3),("shirt",(.80,.79,.76),.75),("gold",(.75,.48,.12),.25),("lash",(.025,.014,.014),.6),("white2",(.86,.85,.82),.7),("plaster",(.80,.58,.38),.7),("screen",(.10,.30,.55),.1)): paint(k,c,r)
# name: top colours, trousers, shoes, hair, iris, extras
SPEC={
 "boy":    dict(top=(.050,.235,.205),top2=(.040,.18,.16),pants=(.055,.085,.17),shoe=(.80,.79,.75),hair=(.040,.021,.017),iris=(.045,.17,.12)),
 "grandpa":dict(top=(.25,.125,.052),top2=(.16,.075,.032),pants=(.13,.10,.075),shoe=(.12,.055,.03),hair=(.80,.79,.76),iris=(.10,.055,.03)),
 "kid":    dict(top=(.78,.27,.035),top2=(.60,.18,.02),pants=(.045,.17,.50),shoe=(.62,.06,.06),hair=(.080,.034,.016),iris=(.13,.060,.022)),
 "yuna":   dict(top=(.80,.33,.42),top2=(.86,.80,.72),pants=(.80,.76,.70),shoe=(.72,.30,.40),hair=(.24,.095,.040),iris=(.16,.055,.075)),
 "kim":    dict(top=(.030,.045,.095),top2=(.022,.032,.070),pants=(.030,.045,.095),shoe=(.022,.014,.012),hair=(.018,.014,.015),iris=(.075,.045,.030)),
 "sunja":  dict(top=(.36,.075,.40),top2=(.80,.42,.08),pants=(.62,.075,.24),shoe=(.82,.80,.76),hair=(.085,.030,.050),iris=(.085,.040,.030)),
 "mina":   dict(top=(.21,.52,.47),top2=(.86,.85,.82),pants=(.19,.48,.43),shoe=(.86,.85,.82),hair=(.034,.018,.016),iris=(.095,.055,.035))}
CZ=1.34
def on(x,z,lift=0): return skin_y(x,z,CZ)-lift
def eye(h,x,girl):
    e=joint("geye"+("L" if x>0 else "R"),(x*.083,-.165,CZ-.012),h); z=CZ-.012; y=on(x*.083,z)
    ell(e,(x*.083,y+.030,z),(.047,.036,.058),"white",seg=26); ell(e,(x*.079,y+.017,z-.001),(.038,.030,.050),"iris_",seg=26); ell(e,(x*.079,y+.0135,z-.016),(.027,.029,.028),"iris2_",seg=20); ell(e,(x*.078,y+.0125,z+.004),(.023,.0295,.031),"mask",seg=20)
    ell(e,(x*.078-.012,y-.0145,z+.020),(.0115,.005,.0130),"white",seg=14); ell(e,(x*.078+.012,y-.0135,z-.017),(.0055,.004,.0060),"white",seg=10)
    q=[(-.050,.020),(-.034,.049),(0,.0605),(.034,.050),(.052,.022)]   # upper lash line
    tube(e,[(x*.083+u,on(x*.083+u,z+v)-.004,z+v) for u,v in q],[.0022,.0048,.0056,.0048,.0022],"lash",3)
    if girl:
        for u,v,du,dv in((.050,.026,.017,.010),(.043,.041,.014,.014)): tube(e,[(x*(.083+u),on(x*(.083+u),z+v)-.003,z+v),(x*(.083+u+du),on(x*(.083+u),z+v)-.001,z+v+dv)],[.0045,.0012],"lash",2)
def tuft(gh,pts,r,mat): tube(gh,pts,r,mat,2)
def cap_hair(gh,mat,lo=1.40,rx=.240,ry=.224,rz=.212,y=.030): ell(gh,(0,y,lo),(rx,ry,rz),mat,seg=36)
def fringe(gh,mat,n,a0,a1,low,rnd,seed,z=1.50,part=None,rad=.036):   # locks lying on the forehead from the crown down
    random.seed(seed)
    for i in range(n):
        a=a0+(a1-a0)*i/(n-1); x,y=math.sin(a),-math.cos(a); l=low(a)+rnd*random.random(); s=0 if part is None else (.05 if a>part else -.05)
        tuft(gh,[(x*.09,y*.07+.01,1.585),(x*.185,y*.175+.008,1.558),(x*.236,y*.226+.006,z-.005),(x*.236+s*.4,y*.230+.004,(z+l)/2),(x*.226+s*.7+.014*random.uniform(-1,1),y*.224+.004,l)],[.046,.050,.042,rad,.004],mat)
def person(kind):
    s=SPEC[kind]; old=kind in("grandpa","sunja"); girl=kind in("yuna","mina","sunja"); hb="hair_"; T,T2="hood_","hood2_"
    for k,c,r in((T,s["top"],.86),(T2,s["top2"],.88),("pants_",s["pants"],.85),("shoe_",s["shoe"],.45),(hb if kind!="grandpa" else "whitehair_",s["hair"],.50 if kind!="grandpa" else .8),("iris_",s["iris"],.08),("iris2_",tuple(min(1,q*3.2+.02) for q in s["iris"]),.1)):
        if k in M: bpy.data.materials.remove(M.pop(k))
        paint(k,c,r)
    hair="whitehair_" if kind=="grandpa" else hb; suit=kind=="kim"
    g=joint(kind,(0,0,0)); hp=joint("ghips",(0,0,.47),g)
    lathe(hp,[(.02,.40),(.12,.405),(.185,.44),(.212,.49),(.214,.54),(.20,.58),(.02,.585)],["pants_"],(0,0,0),.74,32)
    for S,x in(("L",1),("R",-1)):
        l=joint("gleg"+S,(x*.105,0,.47),hp); short=kind=="kid"; pm="pants_"
        if kind=="yuna": pm="pants_"
        tube(l,[(x*.105,0,.475),(x*.110,-.004,.37),(x*.112,0,.25)],[.098,.086,.074 if not short else .082],pm); k=joint("gshin"+S,(x*.112,0,.25),l); ell(k,(x*.112,0,.25),(.074,.074,.070) if not short else (.062,.062,.062),pm if not short else "skin2",seg=22)
        if short: tube(k,[(x*.112,0,.25),(x*.113,.004,.16),(x*.113,.006,.09)],[.058,.052,.046],"skin2"); tube(k,[(x*.113,.006,.135),(x*.113,.006,.085)],[.054,.052],"white2")
        else: tube(k,[(x*.112,0,.25),(x*.113,.004,.16),(x*.114,.008,.075)],[.072,.066,.068],pm)
        ell(k,(x*.118,-.040,.050),(.068,.118,.052),"shoe_",seg=26); ell(k,(x*.118,-.042,.018),(.073,.124,.020),"sole",seg=26); tube(k,[(x*.118-.034,-.085,.083),(x*.118+.034,-.085,.083)],[.006,.006],"white2" if kind!="sunja" else "pants_",2)
    gt=joint("gtorso",(0,0,.6),g)
    w=.245 if kind in("grandpa","sunja") else (.226 if kind in("yuna","mina") else .235)
    lathe(gt,[(.02,.50),(.210,.505),(.232,.525),(.226,.56),(.222,.70),(w-.012,.82),(.205,.95),(.165,1.045),(.095,1.110),(.02,1.13)],[T],(0,0,0),.80 if old else .76,36); lathe(gt,[(.072,1.02),(.066,1.19)],["skin2"],(0,0,0),1,24)
    ty=lambda x,z: -(.76 if old else .72)*math.sqrt(max(0,(.222+(w-.222)*max(0,1-abs(z-.84)/.14))**2-x*x))   # front of the torso
    if kind=="boy":
        lathe(gt,[(.10,1.045),(.150,1.055),(.170,1.09),(.150,1.13),(.10,1.135)],[T2],(0,.015,0),.95,32); ell(gt,(0,.13,1.07),(.15,.09,.12),T2,(-25,0,0))
        for x,l in((-.05,.90),(.055,.93)): tube(gt,[(x,-.155,1.08),(x*1.1,-.178,1.0),(x,-.178,l)],[.008]*3,"white2",3); ell(gt,(x,-.178,l-.008),(.010,.010,.013),"gold",seg=10)
        tube(gt,[(-.13,-.150,.60),(-.10,-.172,.72),(.10,-.172,.72),(.13,-.150,.60)],[.007]*4,T2,3)
    if kind=="grandpa" or suit:
        ell(gt,(0,-.080,1.030),(.090,.098,.105),"shirt",seg=24)
        for x in(-1,1): tube(gt,[(x*.115,-.060,1.105),(x*.092,-.158,1.035),(x*.030,-.192,.90),(x*.012,-.192,.62)],[.022,.021,.014,.010],T2)
        for z in((.87,.78,.69) if not suit else (.80,.70)): ell(gt,(0 if not suit else .014,-.200,z),(.011,.007,.011),"gold" if not suit else "frame",seg=12)
    if suit:
        paint("tie_",(.62,.05,.08),.6); ell(gt,(.008,-.186,1.030),(.019,.014,.017),"tie_",seg=14); tube(gt,[(.008,-.186,1.02),(.016,-.202,.965),(.013,-.206,.915)],[.012,.021,.017],"tie_",3)
        for x in(-1,1): tube(gt,[(x*.075,-.07,1.12),(x*.060,-.148,1.090),(x*.018,-.172,1.052)],[.016,.018,.008],"shirt",3)
        rbox(gt,(-.152,-.165,.835),(-.098,-.150,.885),"white2",.004,None,2); tube(gt,[(-.10,.02,1.10),(-.14,-.10,1.04),(-.125,-.163,.89)],[.005]*3,"screen",2)   # name tag
    if kind=="kid":
        lathe(gt,[(.10,1.045),(.148,1.055),(.165,1.09),(.148,1.13),(.10,1.135)],[T2],(0,.015,0),.95,32)
        for x in(-1,1): tube(gt,[(x*.12,.10,1.105),(x*.135,-.06,1.085),(x*.115,-.155,.99),(x*.095,-.180,.88)],[.019,.020,.020,.019],"pants_"); ell(gt,(x*.095,-.198,.875),(.014,.008,.014),"gold",seg=12)
        rbox(gt,(-.115,-.188,.60),(.115,-.150,.88),"pants_",.022,None,3); rbox(gt,(-.055,-.197,.70),(.055,-.17,.79),"pants_",.012,None,2); rbox(gt,(-.17,.12,.66),(.17,.28,1.04),"shoe_",.05,None,4)
    if kind=="yuna":
        lathe(gt,[(.095,1.055),(.140,1.065),(.155,1.09),(.135,1.12),(.09,1.125)],[T2],(0,.01,0),.95,32); lathe(gt,[(.205,.500),(.232,.505),(.236,.535),(.226,.56)],[T2],(0,0,0),.83,40)
        lathe(hp,[(.205,.53),(.235,.50),(.275,.40),(.290,.36),(.275,.358),(.20,.48)],["pants_"],(0,0,0),.80,40)   # skirt over leggings
        for i in range(5): a=2*math.pi*i/5+math.pi/2; ell(gt,(.105+math.cos(a)*.017,-.176,.90+math.sin(a)*.017),(.013,.007,.013),"white2",seg=12)
        ell(gt,(.105,-.182,.90),(.010,.006,.010),"gold",seg=12)
    if kind=="sunja":   # quilted vest over a flowered blouse
        for x in(-1,1): tube(gt,[(x*.12,-.04,1.09),(x*.095,-.158,1.02),(x*.050,-.195,.88),(x*.045,-.196,.56)],[.026,.024,.020,.018],T2)
        random.seed(5)
        for i in range(26):
            a=random.uniform(-2.9,2.9); z=random.uniform(.58,.98); r=.225+(w-.225)*max(0,1-abs(z-.84)/.14)-.05*max(0,(z-.95)/.1); ell(gt,(math.sin(a)*r,-math.cos(a)*r*.76,z),(.015,.013,.015),random.choice(["white2","gold","tongue"]),seg=8)
    if kind=="mina":
        for x in(-1,1): tube(gt,[(x*.105,-.060,1.115),(x*.075,-.150,1.055),(0,-.176,.955)],[.017,.017,.010],T2,3)
        rbox(gt,(.055,-.196,.83),(.135,-.160,.90),T,.008,None,2); tube(gt,[(.082,-.200,.885),(.084,-.200,.935)],[.005,.005],"tongue",2); tube(gt,[(.104,-.200,.885),(.104,-.200,.925)],[.005,.005],"screen",2)
        tube(gt,[(-.105,-.176,.95),(-.105,-.188,.91)],[.004,.004],"gold",2); ell(gt,(-.105,-.190,.892),(.020,.008,.020),"gold",seg=16); ell(gt,(-.105,-.197,.892),(.015,.004,.015),"white",seg=14)
    gh=joint("ghead",(0,0,1.14),gt); head(gh,CZ,"skin_v",old)
    for x in(-1,1): eye(gh,x,girl)
    dy=-.010 if kind=="grandpa" else 0
    w,z0=(.044,1.214+dy) if old else (.050,1.222); sm=joint("gsmile",(0,-.19,z0),gh); tube(sm,[(u*w,on(u*w,z0+.018*u*u,.001),z0+.018*u*u) for u in(-1,-.7,-.35,0,.35,.7,1)],[.0026,.0042,.0048,.0050,.0048,.0042,.0026],"lip",3)
    for u in(-1,1): ell(sm,(u*w,on(u*w,z0+.019,.000),z0+.019),(.0055,.004,.0050),"lip",seg=8)
    lg=joint("glaugh",(0,-.19,z0+.014),gh); W=.046 if old else .056; grin(lg,CZ,z0+.014,W,.052,"mouth",.003); grin(lg,CZ,z0+.014,W*.70,.050,"tongue",.0050,.60,.98,rows=2); grin(lg,CZ,z0+.014,W*.80,.050,"white2",.0055,.04,.20,rows=1)
    oh=joint("goh",(0,-.19,z0-.006),gh); ell(oh,(0,on(0,z0-.006),z0-.006),(.021,.010,.027),"mouth",seg=18); ell(oh,(0,on(0,z0-.018)-.002,z0-.019),(.013,.010,.011),"tongue",seg=12)
    bw=joint("gbrow",(0,-.2,1.425),gh); bh=.010 if old else .008
    for x in(-1,1): tube(bw,[(x*q,on(x*q,v,.004),v) for q,v in((.046,1.420),(.083,1.433),(.124,1.418))],[bh*.8,bh*1.25,bh*.6],hair if kind!="yuna" else "hair_",3)
    # ---- hair and hats
    if kind=="boy":
        cap_hair(gh,hair); fringe(gh,hair,15,-1.35,1.35,lambda a:1.435-.035*abs(math.sin(a*2.2)),.030,4); random.seed(4)
        for i in range(8): a=6.28*i/8; tuft(gh,[(0,.03,1.595),(math.sin(a)*.09,.03+math.cos(a)*.09,1.635),(math.sin(a+.5)*.165,.03+math.cos(a+.5)*.155,1.592)],[.05,.045,.004],hair)
        for i in range(9): a=1.75+2.8*i/8; x,y=math.sin(a),-math.cos(a); tuft(gh,[(x*.20,y*.19+.02,1.50),(x*.235,y*.225+.02,1.36),(x*.20,y*.20+.01,1.255)],[.05,.045,.006],hair)
        tube(gh,[(-.250,.02,1.33),(-.268,.03,1.50),(-.12,.035,1.660),(.12,.035,1.660),(.268,.03,1.50),(.250,.02,1.33)],[.013]*6,"white2")
        for x in(-1,1): ell(gh,(x*.256,.015,1.32),(.042,.072,.082),"red"); ell(gh,(x*.234,.015,1.32),(.03,.079,.089),"black"); ell(gh,(x*.290,.015,1.32),(.012,.036,.041),"white2",seg=18)
    if kind=="kim":
        cap_hair(gh,hair,1.405,.238,.222,.205); random.seed(8)
        for i in range(13): a=-1.30+2.55*i/12; x,y=math.sin(a),-math.cos(a); p=max(0,a+.55); tuft(gh,[(-.085,-.06,1.592),(x*.13-.02,y*.13,1.590),(x*.215,y*.205,1.545),(x*.236,y*.226,1.500-.012*p),(x*.234+.022,y*.228,1.462-.020*abs(a))],[.030,.046,.044,.032,.005],hair)
        for i in range(9): a=1.6+3.1*i/8; x,y=math.sin(a),-math.cos(a); tuft(gh,[(x*.20,y*.19+.02,1.50),(x*.234,y*.222+.018,1.37),(x*.205,y*.20+.01,1.285)],[.05,.040,.006],hair)
        for k in(-1,1): tuft(gh,[(k*.03,.06,1.60),(k*.05,.05,1.655),(k*.085,.04,1.665)],[.014,.010,.002],hair)   # rebellious cowlick after overtime
    if kind=="kid":
        ell(gh,(0,.040,1.385),(.236,.212,.180),hair,seg=36); random.seed(7)
        for i in range(12): a=-1.3+2.6*i/11; x,y=math.sin(a),-math.cos(a); tuft(gh,[(x*.18,y*.17,1.52),(x*.232,y*.222,1.478),(x*.230+.02*random.uniform(-1,1),y*.226,1.422+.022*random.random())],[.040,.034,.005],hair)
        paint("cap_",(.90,.53,.035),.7); lathe(gh,[(.236,0),(.244,.010),(.239,.055),(.214,.118),(.152,.170),(.062,.198),(.002,.203)],["cap_"],(0,.012,1.478),.96,40)
        ell(gh,(0,-.245,1.497),(.150,.105,.013),"cap_",(-12,0,0),32); lathe(gh,[(.240,0),(.247,.006),(.246,.020),(.238,.026)],["hood2_"],(0,.012,1.480),.96,40); ell(gh,(0,.012,1.683),(.022,.022,.012),"red",seg=14)
        for i in range(5): a=2*math.pi*i/5+math.pi/2; ell(gh,(math.cos(a)*.021,-.219+.10*max(0,math.sin(a))*.2,1.562+math.sin(a)*.021),(.016,.010,.016),"white2",seg=12)
        ell(gh,(0,-.228,1.562),(.013,.008,.013),"red",seg=12); rbox(gh,(.108,-.186,1.238),(.158,-.148,1.255),"plaster",.006)
    if kind=="grandpa":
        ell(gh,(0,.115,1.355),(.180,.125,.13),hair)
        for x in(-1,1):
            ell(gh,(x*.190,.060,1.375),(.062,.125,.095),hair); tube(gh,[(0,-.232,1.246),(x*.040,-.240,1.243),(x*.078,-.222,1.232),(x*.108,-.198,1.246)],[.016,.027,.020,.003],hair,4)
            tube(gh,[(x*.083+math.sin(t*math.pi/10)*.067,-.232-.006*math.cos(t*math.pi/20)**2,1.330+math.cos(t*math.pi/10)*.067) for t in range(22)],[.0050]*22,"gold",3); tube(gh,[(x*.150,-.220,1.340),(x*.215,-.10,1.342),(x*.232,.02,1.338)],[.0045]*3,"gold",3)
        tube(gh,[(-.017,-.240,1.338),(0,-.246,1.344),(.017,-.240,1.338)],[.0045]*3,"gold",3)
        paint("tweed_",(.23,.205,.17),.95); ell(gh,(0,.012,1.505),(.254,.256,.090),"tweed_",(6,0,0),40); ell(gh,(0,-.188,1.480),(.165,.122,.020),"tweed_",(9,0,0),32); ell(gh,(0,.01,1.592),(.018,.018,.012),"tweed_",seg=12)
    if kind=="yuna":
        cap_hair(gh,hair,1.402,.242,.226,.214); fringe(gh,hair,13,-.95,.95,lambda a:1.425-.018*abs(a)*2,.012,11,rad=.034); random.seed(12)
        for i in range(19):   # long waves over the shoulders and down the back
            a=1.02+(2*math.pi-2.04)*i/18; x,y=math.sin(a),-math.cos(a); b=1.0 if abs(math.sin(a))<.55 else 1.06; L=.88+.05*random.random(); fr=y<-.2
            tuft(gh,[(x*.12,y*.11+.02,1.590),(x*.222,y*.208+.018,1.515),(x*.250*b,y*.235+.02,1.36),(x*.243*b+.012,y*.235+.03,1.20),(x*.262*b-.012,y*.24+(.045 if not fr else .005),1.05),(x*.235*b,y*.225+(.05 if not fr else .01),L)],[.045,.052,.050,.048,.046,.006],hair)
        for i in range(5): a=2*math.pi*i/5+math.pi/2; ell(gh,(.178+math.cos(a)*.018,-.196+.004*i%2,1.500+math.sin(a)*.018),(.0145,.010,.0145),"gold",seg=12)
        ell(gh,(.178,-.202,1.500),(.014,.010,.014),"gold",seg=12)
    if kind=="mina":
        cap_hair(gh,hair,1.402,.239,.224,.208); random.seed(3)
        for i in range(13): a=-1.45+2.9*i/12; x,y=math.sin(a),-math.cos(a); d=abs(a-.25); tuft(gh,[(.045,-.05,1.594),(x*.15+.02,y*.14,1.580),(x*.220,y*.210,1.530),(x*.240,y*.226,1.470-.02*d),(x*.240,y*.222,1.462-.060*d)],[.030,.044,.042,.032,.005],hair)
        for x in(-1,1): tuft(gh,[(x*.205,-.10,1.47),(x*.232,-.085,1.36),(x*.226,-.090,1.25),(x*.205,-.10,1.185)],[.028,.022,.017,.003],hair)
        for i in range(9): a=1.7+2.9*i/8; x,y=math.sin(a),-math.cos(a); tuft(gh,[(x*.19,y*.19+.02,1.31),(x*.225,y*.225+.02,1.42),(0,.14,1.60)],[.040,.046,.04],hair)
        ell(gh,(0,.115,1.665),(.098,.092,.082),hair,seg=26); [tuft(gh,[(math.sin(a)*.095,.115-math.cos(a)*.090,1.63),(math.sin(a+.9)*.088,.115-math.cos(a+.9)*.084,1.70),(math.sin(a+1.7)*.03,.115-math.cos(a+1.7)*.03,1.745)],[.022,.028,.008],hair) for a in(0,1.05,2.1,3.14,4.2,5.2)]
        lathe(gh,[(.080,0),(.094,.010),(.080,.022)],["hood_"],(0,.105,1.598),1,24)
    if kind=="sunja":   # tight perm under a sun visor
        random.seed(21); cap_hair(gh,hair,1.41,.232,.216,.200)
        for i in range(120):
            u=(i+.5)/120; ph=i*2.39996; z=1-2*u*.80; r=math.sqrt(max(0,1-z*z)); x,y=math.cos(ph)*r,math.sin(ph)*r
            if z<.32 and y<-.42+.25*(z<0): continue
            q=.050+.010*random.random(); ell(gh,(x*.240,y*.222+.030,1.425+z*.205),(q,q,q*.92),hair,(random.uniform(0,90),0,0),12)
        paint("visor_",(.42,.10,.62),.15); lathe(gh,[(.250,0),(.262,.006),(.262,.034),(.250,.040)],["pants_"],(0,.010,1.468),.96,40); ell(gh,(0,-.250,1.482),(.185,.135,.010),"visor_",(-15,0,0),36)
        for x in(-1,1): ell(gh,(x*.240,-.012,1.248),(.012,.012,.012),"gold",seg=12); ell(gh,(x*.240,-.012,1.222),(.016,.012,.018),"gold",seg=14)
    for S,x in(("L",1),("R",-1)):
        a=joint("garm"+S,(x*.195,0,1.0),gt); ell(a,(x*.180,0,.985),(.078,.078,.082),T); sl=kind in("mina","sunja"); fm=T if not sl else (T2 if kind=="mina" else T); tube(a,[(x*.192,0,1.0),(x*.246,.0,.88),(x*.268,-.01,.76)],[.074,.067,.058],T)
        f=joint("gfore"+S,(x*.268,-.01,.76),a); ell(f,(x*.268,-.01,.76),(.061,.061,.061),fm,seg=22); tube(f,[(x*.268,-.01,.76),(x*.268,-.02,.66),(x*.266,-.03,.565)],[.058,.053,.048],fm); tube(f,[(x*.266,-.03,.568),(x*.266,-.031,.535)],[.054,.052],T2 if not suit else "shirt")
        hx=x*.266; ell(f,(hx,-.034,.490),(.044,.035,.052),"skin2",seg=20); tube(f,[(hx,-.032,.54),(hx,-.033,.50)],[.034,.034],"skin2",3)
        for q in range(4): l=[.036,.043,.041,.032][q if x<0 else 3-q]; tube(f,[(hx+(q-1.5)*.0205,-.036,.462),(hx+(q-1.5)*.0225,-.045,.440),(hx+(q-1.5)*.022,-.055,.462-l-.010)],[.0125,.0130,.0105],"skin2",3)
        tube(f,[(hx-x*.030,-.045,.505),(hx-x*.050,-.060,.478),(hx-x*.048,-.070,.452)],[.0150,.0145,.0115],"skin2",3)
        if suit and x>0: lathe(f,[(.046,0),(.052,.004),(.052,.016),(.046,.020)],["frame"],(hx,-.031,.520),1,20); ell(f,(hx,-.083,.530),(.019,.006,.019),"white",seg=14)
        if kind=="yuna" and x<0: ph=joint("gphone",(hx,-.075,.452),f); rbox(ph,(hx-.036,-.090,.395),(hx+.036,-.078,.545),"hood_",.006,None,2); rbox(ph,(hx-.031,-.0915,.402),(hx+.031,-.089,.538),"screen",.002,None,1)
    return g
def join(j):
    ms=[c for c in j.children if c.type=="MESH"]
    if not ms: return
    for o in sc.objects: o.select_set(o in ms)
    bpy.context.view_layer.objects.active=ms[0]
    if len(ms)>1: bpy.ops.object.join()
    ms[0].name=j.name+"_mesh"
args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []; want=[k for k in SPEC if k in args] or list(SPEC); sheet=[]
for k in want:
    q=person(k); finish(q); [join(j) for j in [q]+[x for x in q.children_recursive if x.type=="EMPTY"]]
    for o in sc.objects: o.select_set(o is q or o in q.children_recursive)
    bpy.ops.export_scene.gltf(filepath=O+k+".glb",use_selection=True,export_format="GLB",export_image_format="NONE",export_vertex_color="ACTIVE", export_texcoords=False); print("OUT",k,tris(q))
    for x in [q]+list(q.children_recursive):
        x.name="done_"+x.name
        if x.type=="MESH":   # keep this guest's colours when the next one repaints the shared names
            pass
    q.location=(len(sheet)*.78,0,0); sheet.append(q)
if "sheet" in args:
    for m in bpy.data.materials:   # show the baked shade
        if not m.use_nodes: continue
        nt=m.node_tree; b=next((n for n in nt.nodes if n.type=="BSDF_PRINCIPLED"),None)
        if b: a=nt.nodes.new("ShaderNodeVertexColor"); a.layer_name="Col"; mx=nt.nodes.new("ShaderNodeGamma"); mx.inputs[1].default_value=2.2; nt.links.new(a.outputs[0],mx.inputs[0]); nt.links.new(mx.outputs[0],b.inputs["Base Color"])
    for x in bpy.data.objects:
        if x.type=="EMPTY" and x.name.split(".")[0].endswith(("glaugh","goh")): [setattr(c,"hide_render",True) for c in x.children]
    n=len(sheet); cx=(n-1)*.39
    def lamp(loc,e,col,s):
        l=bpy.data.lights.new("l","AREA"); l.energy=e; l.color=col; l.size=s; o=bpy.data.objects.new("l",l); o.location=loc; o.rotation_euler=(Vector((cx,0,.9))-Vector(loc)).to_track_quat("-Z","Y").to_euler(); sc.collection.objects.link(o)
    lamp((cx-2,-4,3.4),260,(1,.90,.80),2.5); lamp((cx+3.4,1.8,2.6),200,(.6,.8,1),2); lamp((cx-3,2,2),120,(1,.5,.75),2)
    wd=bpy.data.worlds.new("w"); sc.world=wd; wd.use_nodes=True; next(z for z in wd.node_tree.nodes if z.type=="BACKGROUND").inputs[0].default_value=(.16,.17,.22,1)
    cam=bpy.data.cameras.new("c"); co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); sc.camera=co; cam.type="ORTHO"; cam.ortho_scale=max(1.9,n*.80); co.location=(cx,-5,1.05); co.rotation_euler=(math.radians(88),0,0)
    sc.render.engine="CYCLES"; sc.cycles.device="CPU"; sc.cycles.samples=20; sc.cycles.use_denoising=True; sc.view_settings.view_transform="AgX"; sc.view_settings.look="AgX - Medium High Contrast"; sc.render.resolution_x,sc.render.resolution_y=int(260*n)+200,560; sc.render.filepath=O+"people.png"; bpy.ops.render.render(write_still=True)
