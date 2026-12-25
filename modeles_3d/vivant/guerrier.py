"""Le Guerrier d'Alexandre (la peinture en pied), modele sur un vrai corps."""
from corps import *; from outils import *
from PIL import Image
HERO=dict(HOMME); HERO.update({'macrodetails/proportions/male-young-maxmuscle-averageweight-idealproportions':.5,'torso/torso-scale-horiz-incr':.25,'chin/chin-width-incr':.3,'chin/chin-bones-incr':.3})
v0,G,OS,PO,UV=corps(HERO)
NOMS=[k for k in OS if k!='Root']; ix={k:i for i,k in enumerate(NOMS)}
W0=np.stack([PO[k] for k in NOMS],1); t=W0.sum(1)
# les habits de MakeHuman n'ont pas toujours de poids : on prend ceux du corps le plus proche
b=np.unique(G['body']); ok=b[t[b]>.5]; sans=b[t[b]<=.5]; W0[sans]=0; W0[sans[v0[sans,2]>OS['neck_01'][0][2]],ix['head']]=1; b=b[W0[b].sum(1)>.5]
manque=np.nonzero(W0.sum(1)<.5)[0]; d,i=cKDTree(v0[b]).query(v0[manque],k=4); W0[manque]=W0[b][i].mean(1); W0/=W0.sum(1)[:,None]
# tete et mains un peu plus grandes : proportions de la peinture, lisibles en petit
def grossit(os_,k,noms):
    w=W0[:,[ix[n] for n in noms]].sum(1)[:,None]; c=OS[os_][0]; v0[:]+= w*(v0-c)*(k-1)
    for n in noms:
        a,z,p=OS[n]; OS[n]=(c+(a-c)*k,c+(z-c)*k,p)
grossit('head',1.17,['head'])
for c in 'lr': grossit('hand_'+c,1.12,['hand_'+c]+[f'{d}_0{k}_{c}' for d in ('index','middle','ring','pinky','thumb') for k in (1,2,3)])
J=lambda n:OS[n][0]
XT,FT=np.c_[v0,W0],G['helper-tights']; XT,FT,_=serre(XT,FT); XT,FT=subdivise(XT,FT,2); VT,WT=XT[:,:3],XT[:,3:]; WT=WT/WT.sum(1)[:,None]; NT=normales(VT,FT)
if ((VT-VT.mean(0))*NT).sum(1).mean()<0: FT=FT[:,::-1]; NT=-NT
def le_long(p,a,b): d=b-a; return ((p-a)@d)/(d@d)
Wb=lambda *n: WT[:,[ix[k] for k in n]].sum(1)
def coque(masque,h,liss=0):
    """Une coque posee sur le corps ; h = distance a la peau (nombre ou par sommet)."""
    f=FT[masque[FT].all(1)]; X=np.c_[VT+NT*np.reshape(h,(-1,1)),WT]; X,f,u=serre(X,f)
    if liss: X[:,:3]=lisse(X[:,:3],f,liss)
    return X,f,u
arbre=cKDTree(VT)
def poids(p,k=6): d,i=arbre.query(p,k=k); w=1/(d+.004); w/=w.sum(1)[:,None]; return (WT[i]*w[...,None]).sum(1)
def os_seul(n,N):
    W=np.zeros((N,len(NOMS)))
    for k,x in (n.items() if isinstance(n,dict) else {n:1}.items()): W[:,ix[k]]=x
    return W
P=[]
C=lambda h:(np.array([int(h[i:i+2],16) for i in (0,2,4)])/255)**2.2
CUIR,CUIRF,ACIER,ROUGE,PANT,BOTTE,OR_=C('6b4836'),C('4c352a'),C('8f9395'),C('8a3230'),C('53453a'),C('56463e'),C('b59a5a')
def patine(v,col,f=14,a=.18,d=0): return np.clip(col*(1+a*bruit(v*f+d,3))[:,None],0,1)
bras={c:le_long(VT,J('upperarm_'+c),J('lowerarm_'+c)) for c in 'lr'}; av={c:le_long(VT,J('lowerarm_'+c),J('hand_'+c)) for c in 'lr'}
wb={c:Wb('upperarm_'+c,'lowerarm_'+c,'hand_'+c) for c in 'lr'}; estbras=np.maximum(wb['l'],wb['r'])
TAILLE=.215  # hauteur de la ceinture
z=VT[:,2]
# --- cotte de mailles : torse et manches jusqu'au coude
m=(z>TAILLE-.035)&(z<J('neck_01')[2]+.03)
for c in 'lr': m&=~((wb[c]>.5)&(bras[c]>1.02))|((wb[c]<=.5))
m&=~((estbras<.5)&(abs(VT[:,0])>.33))
h=.016+.012*np.maximum(doux(.6,1.,bras['l'])*(wb['l']>.4),doux(.6,1.,bras['r'])*(wb['r']>.4))
X,f,u=coque(m,h,6); X,f=epais(X,f,.012); v=X[:,:3]
ang=np.arctan2(v[:,0],-v[:,1])*.17
uvm=np.where((estbras[u]>.5)[np.r_[0:len(u),0:len(u)],None],np.c_[np.arctan2(v[:,1]+.02,v[:,2]-.45)*.07,abs(v[:,0])*1.4],np.c_[ang,v[:,2]])
P.append(Piece('mailles',v,f,X[:,3:],np.ones(3),'mailles',uvm*5.2))
# --- pantalon
m=(z<TAILLE+.02)&(z>J('calf_l')[2]-.12); X,f,u=coque(m,.012+.006*bruit(VT*22,2)-.034*doux(-.16,-.06,z),3); P.append(Piece('pantalon',X[:,:3],f,X[:,3:],patine(X[:,:3],PANT),'tissu'))
# --- bottes, avec revers
zg=J('calf_l')[2]; m=(z<zg-.055); h=.016+.01*doux(-.62,-.45,z)+.004*bruit(VT*[10,10,34],2)*doux(-.72,-.6,z)
X,f,u=coque(m,h,2); v=X[:,:3]; zs=v[:,2].min(); v[:,2]=np.where(v[:,2]<zs+.022,zs+.0,v[:,2])
c=patine(v,BOTTE); c[v[:,2]<zs+.02]*=.45; P.append(Piece('bottes',v,f,X[:,3:],c,'cuir'))
for c_ in 'lr':
    s=1 if c_=='l' else -1; a,bb=J('calf_'+c_),J('foot_'+c_); n=56; th=np.arange(n)/n*2*np.pi; rows=[]
    for k,(q,r) in enumerate(((.115,.066),(.12,.078),(.2,.092),(.30,.099),(.30,.092),(.2,.082))):
        e=.028*(np.abs(np.sin(th*1.5+.9))<.16)*(k in(3,4)); p0=a+(bb-a)*q+[0,.004,0]
        rows.append(p0+np.c_[np.cos(th)*r,np.sin(th)*r*1.05,np.zeros(n)+e*3+.006*np.sin(th*5)*(k in(3,4))])
    v=np.stack(rows,1).reshape(-1,3); P.append(Piece('revers_'+c_,v,grille(n,6,True),os_seul('calf_'+c_,len(v)),patine(v,C('6b5038'),20,.2),'cuir'))
    # sangle du pied
# --- genouilleres
    k0=J('calf_'+c_); nu,nv=22,26; U_,V_=np.meshgrid(np.linspace(-1,1,nu),np.linspace(-1,1,nv),indexing='ij')
    larg=np.where(V_>-.1,1-.28*doux(.35,1,V_),1-.62*doux(-.1,-1,V_)); a_=U_*larg*1.05; r=.079+.016*np.exp(-(U_**2*2.2+(V_-.05)**2*2.5))-.004*(V_**2)
    v=np.stack([k0[0]+np.sin(a_)*r,k0[1]+.012-np.cos(a_)*r,k0[2]+.012+V_*.088],-1).reshape(-1,3); X,f=epais(np.c_[v],grille(nu,nv)[:,::-1],.006); v=X
    P.append(Piece('genou_'+c_,v,f,os_seul({'calf_'+c_:.5,'thigh_'+c_:.5},len(v)),patine(v,ACIER,18,.16),'acier'))
# --- mains gantees : les vraies mains du corps, gonflees
fb=G['body']; mains=Wb and (W0[:,[ix[n] for n in NOMS if n[:4] in('hand','inde','midd','ring','pink','thum')]].sum(1)>.35)
X,f,_=serre(np.c_[v0,W0],fb[mains[fb].all(1)]); X,f=subdivise(X,f,1); X[:,:3]+=normales(X[:,:3],f)*.004
P.append(Piece('gants',X[:,:3],f,X[:,3:],patine(X[:,:3],CUIRF,25,.2),'cuir'))
# --- avant-bras : acier a droite, cuir a gauche
for c_,col,mat,d in (('r',ACIER,'acier',.012),('l',C('6a4631'),'cuir',.009)):
    m=(wb[c_]>.5)&(av[c_]>.05)&(av[c_]<1.12); X,f,u=coque(m,d+.010*doux(.35,.05,av[c_])+.007*doux(.9,1.1,av[c_]),4); X,f=epais(X,f,.006); W=X[:,3:].copy(); mv=Wb('hand_'+c_)[u]
    P.append(Piece('avantbras_'+c_,X[:,:3],f,X[:,3:],patine(X[:,:3],col,18,.18),mat))
    m=(wb[c_]>.5)&(av[c_]>-.14)&(av[c_]<.12); X,f,u=coque(m,.017,3); P.append(Piece('coude_'+c_,X[:,:3],f,X[:,3:],patine(X[:,:3],CUIRF if c_=='r' else C('7c2a28'),20,.2),'tissu'))
# --- epaulieres : trois lames qui se recouvrent
for c_ in 'lr':
    s=1 if c_=='l' else -1; a,bb=J('upperarm_'+c_),J('lowerarm_'+c_); ax=(bb-a)/np.linalg.norm(bb-a); ext=np.array([s*.75,0,.66]); ext-=ax*(ext@ax); ext/=np.linalg.norm(ext); lat=np.cross(ax,ext)
    nu=40
    for k,(q0,q1,r0,r1,ouv) in enumerate(((-.36,.30,.052,.108,1.62),(.18,.47,.091,.100,1.32),(.36,.64,.083,.092,1.2))):
        nv=20; U_,V_=np.meshgrid(np.linspace(-1,1,nu),np.linspace(0,1,nv),indexing='ij')
        q=q0+(q1-q0)*V_; r=(r0+(r1-r0)*np.sin(np.minimum(V_*1.25,1)*np.pi/2)) if k==0 else r0+(r1-r0)*V_
        r=r+.0055*doux(.86,.9,V_)-.0*V_; an=U_*ouv*(1-.18*(1-V_)*(k==0)); long=np.linalg.norm(bb-a); q=q+(.05*(1-np.abs(U_)**2.2)*V_ if k==0 else .04*(1-U_**2)*V_)
        v=a+ax*(q*long)[...,None]+ext*(np.cos(an)*r*1.0)[...,None]+lat*(np.sin(an)*r*1.12)[...,None]; v=v+np.array([0,.012,.012])
        X,f=epais(v.reshape(-1,3),grille(nu,nv),.006); n=normales(X,f)
        w=os_seul({'clavicle_'+c_:.45,'upperarm_'+c_:.4,'spine_03':.15} if k==0 else {'clavicle_'+c_:.12,'upperarm_'+c_:.88},len(X)); col=patine(X,ACIER,16,.15,k*3)
        P.append(Piece(f'epaule{k}_{c_}',X,f,w,col,'acier'))
# --- ceinturons, boucle, langue, bourse
BUSTE=(VT+NT*.030)[(estbras<.35)&(z>-.05)&(z<.66)]
def tour(n_,h,incl=(0,0),ep=.0,cote=None):
    """Anneau pose sur la cotte a la hauteur h ; incl = pente (x,y)."""
    M=BUSTE; th=np.arange(n_)/n_*2*np.pi; D=np.c_[np.sin(th),-np.cos(th)]; out=np.zeros((n_,3))
    tr=M[np.abs(M[:,2]-(h+M[:,0]*incl[0]+M[:,1]*incl[1]))<.02]; tr=tr[abs(tr[:,0])<.3]; an=np.arctan2(tr[:,0],-tr[:,1]); r=np.hypot(tr[:,0],tr[:,1])
    for i,t_ in enumerate(th):
        d=np.abs((an-t_+np.pi)%(2*np.pi)-np.pi); out[i,:2]=D[i]*(r[d<.14].max()+ep)
    out[:,:2]=(out[:,:2]*2+np.roll(out[:,:2],1,0)+np.roll(out[:,:2],-1,0))/4; out[:,2]=h+out[:,0]*incl[0]+out[:,1]*incl[1]; return out
def bande(p,l,e,ferme=True): return balaye(p,np.array([[-e,-l],[e*.7,-l],[e,-l*.6],[e,l*.6],[e*.7,l],[-e,l]]),ferme)
for i,(h,inc,ep,l) in enumerate(((TAILLE+.012,(0,.0),.008,.021),(TAILLE-.03,(-.22,.1),.014,.016))):
    p=tour(90,max(h,TAILLE-.02),inc,ep); p[:,2]+=h-max(h,TAILLE-.02); v,f=bande(p,l,.006); w=poids(v*[.9,.9,1]); P.append(Piece(f'ceinture{i}',v,f,w,patine(v,CUIR,22,.2),'cuir'))
    if i==0:
        q=p[2]; e=.026; car=np.array([[-e,0,-e*.9],[e,0,-e*.9],[e,0,e*.9],[-e,0,e*.9]])+q+[0,-.009,0]; car=np.concatenate([np.linspace(car[k],car[(k+1)%4],6,endpoint=False) for k in range(4)])
        v,f=balaye(car,np.array([[-.004,-.004],[.004,-.004],[.004,.004],[-.004,.004]])*1.2,True,[0,-1,0]); P.append(Piece('boucle',v,f,poids(v),C('b9b3a2'),'acier'))
        q=p[-9]; v,f=balaye(np.c_[np.full(12,q[0]),np.full(12,q[1]-.012)-np.linspace(0,.018,12),np.linspace(q[2],q[2]-.17,12)],np.array([[-.004,-.016],[.004,-.016],[.004,.016],[-.004,.016]])[:,::1],False,[1,0,0]); P.append(Piece('langue',v,f,os_seul({'pelvis':.55,'thigh_r':.45},len(v)),patine(v,CUIR*.9,22,.2),'cuir'))
q=tour(90,TAILLE-.02,(0,0),.03)[22]; th=np.linspace(0,2*np.pi,24,endpoint=False); ph=np.linspace(0,np.pi,12); T_,F_=np.meshgrid(th,ph,indexing='ij'); se=lambda x,e:np.sign(x)*np.abs(x)**e
v=np.stack([q[0]+.03*se(np.sin(F_),.5)*se(np.cos(T_),.5),q[1]+.052*se(np.sin(F_),.5)*se(np.sin(T_),.5),q[2]-.055+.058*se(np.cos(F_),.5)],-1).reshape(-1,3); P.append(Piece('bourse',v,grille(24,12,True),os_seul({'pelvis':.75,'thigh_l':.25},len(v)),patine(v,CUIR,25,.22),'cuir'))
# --- baudrier : du haut de l'epaule droite a la hanche gauche
Mt=BUSTE
def plan(a,n_,ep,k=100):
    n_=n_/np.linalg.norm(n_); e1=np.cross(n_,[0,1.,0]); e1/=np.linalg.norm(e1); e2=np.cross(n_,e1); q=Mt-a; s=np.abs(q@n_)<.014; x,y=q[s]@e1,q[s]@e2; an=np.arctan2(y,x); r=np.hypot(x,y); th=np.arange(k)/k*2*np.pi-np.pi
    R=np.array([np.r_[r[np.abs((an-t_+np.pi)%(2*np.pi)-np.pi)<.16],0].max() for t_ in th]); bon=R>0; R=np.interp(th,th[bon],R[bon],period=2*np.pi)+ep; R=(R+np.roll(R,1)+np.roll(R,-1))/3; return a+(np.cos(th)*R)[:,None]*e1+(np.sin(th)*R)[:,None]*e2,n_
p,n_=plan(np.array([.03,.0,.38]),np.array([.62,0,.78]),.006)
def ruban(p,n_,l,e):
    T=np.roll(p,-1,0)-np.roll(p,1,0); T/=np.linalg.norm(T,axis=1)[:,None]; A=np.cross(T,n_); c_=p.mean(0); A*=np.sign(((p-c_)*A).sum(1))[:,None]; pr=[(-e,-l),(e,-l),(e,l),(-e,l)]; v=np.stack([p+A*a+n_*b for a,b in pr],1); nu=len(p)
    i,j=np.meshgrid(np.arange(nu),np.arange(4),indexing='ij'); k=(i+1)%nu; m_=(j+1)%4; return v.reshape(-1,3),np.stack([i*4+j,k*4+j,k*4+m_,i*4+m_],-1).reshape(-1,4)
v,f=ruban(p,n_,.021,.006); P.append(Piece('baudrier',v,f,poids(v),patine(v,CUIR,22,.2),'cuir'))
# --- echarpe : gros plis qui tournent autour du cou
base=J('neck_01'); n=110; th=np.arange(n)/n*2*np.pi
for i,(rx,ry,hz,e,dev) in enumerate(((.150,.125,.006,.036,.0),(.118,.108,.040,.032,1.7),(.168,.13,-.026,.028,3.1),(.09,.092,.066,.024,4.))):
    p=np.c_[np.sin(th)*rx,-np.cos(th)*ry-.012+.012*np.sin(th),hz+.0*th-.055*np.cos(th)*(1-.25*i%2)+.012*np.sin(3*th+dev)]+[base[0],base[1]+.012,base[2]-.012]
    q=np.linspace(0,2*np.pi,14,endpoint=False); e_=e*(1+.22*np.sin(2*th+dev)+.12*np.sin(5*th+dev))[:,None]; pr=np.stack([np.cos(q)*e_*.8+.0*e_,np.sin(q)*e_*1.05],-1); v,f=balaye(p,pr,True); v+= .004*bruit(v*40+i*9,2)[:,None]
    W=os_seul({'spine_03':.8,'neck_01':.2},len(v)); P.append(Piece(f'echarpe{i}',v,f,W,patine(v,ROUGE*(1.05-.08*i),12,.2,i),'tissu'))
q=np.array([.092,-.135,base[2]-.062]); th=np.linspace(0,2*np.pi,20,endpoint=False); v=np.concatenate([[q+[0,-.02,0]]]+[q+np.c_[np.cos(th)*r,np.zeros(20)-h,np.sin(th)*r] for r,h in ((.014,.018),(.022,.012),(.026,.0),(.027,-.02))]); f=[[0,1+k,1+(k+1)%20,0] for k in range(20)]+[[1+a*20+k,1+(a+1)*20+k,1+(a+1)*20+(k+1)%20,1+a*20+(k+1)%20] for a in range(3) for k in range(20)]
P.append(Piece('fibule',v,f,os_seul('spine_03',len(v)),C('c3c1b6'),'acier'))
# --- tete : le visage de la peinture, projete sur le vrai visage
PEINT=np.asarray(Image.open(D/'visage_guerrier.png').convert('RGB')).astype(float)/255
fb=G['body']; mt=(W0[:,ix['head']]+W0[:,ix['neck_01']])>.35; X,f,_=serre(np.c_[v0,W0],fb[mt[fb].all(1)]); X,f=subdivise(X,f,1); X1,f1=X,f; X,f=subdivise(X,f,1); v=X[:,:3]; nt=normales(v,f)
oeil=np.array([v0[np.unique(G[f'helper-{c}-eye'])].mean(0) for c in 'rl']); ze=oeil[0,2]
dent=v0[np.unique(G['helper-upper-teeth'])]; zb=dent[:,2].min(); mil=abs(v[:,0])<.006; fr=v[:,1]<oeil[0,1]
nez=v[mil&(v[:,2]<ze)&(v[:,2]>zb)]; nez=nez[nez[:,1].argmin()]; bouche=v[mil&(abs(v[:,2]-zb)<.006)&fr]; bouche=bouche[bouche[:,1].argmin()]
cou=v[mil&(v[:,1]<oeil[0,1]+.01)&(v[:,2]<zb)]; menton=cou[(cou[:,2]+cou[:,1]*1.2).argmin()]; ore=v[(v[:,0]<0)&(abs(v[:,2]-ze)<.05)]; ore=ore[ore[:,0].argmin()]; som=v[v[:,2].argmax()]
M3=np.array([oeil[0]+[0,-.012,0],oeil[1]+[0,-.012,0],nez,bouche,menton,ore]); M2=np.array([[478,173],[541,173],[517,213],[506,241],[499,287],[403,187]],float)
A_=np.c_[M3,np.ones(6)]; pj=np.linalg.lstsq(np.r_[A_,[[0,.0,.0,0]]],np.r_[M2,[[0,0]]],rcond=None)[0]
def visage(q):
    xy=(np.c_[q,np.ones(len(q))]@pj); x,y=np.clip(xy[:,0],0,978),np.clip(xy[:,1],0,1578); i,j=x.astype(int),y.astype(int); a,b=(x-i)[:,None],(y-j)[:,None]
    return ((PEINT[j,i]*(1-a)+PEINT[j,i+1]*a)*(1-b)+(PEINT[j+1,i]*(1-a)+PEINT[j+1,i+1]*a)*b)**2.2
qm=v.copy(); qm[:,0]=-np.abs(qm[:,0]); nm=nt.copy(); nm[:,0]=np.where(v[:,0]>0,-nm[:,0],nm[:,0]); PEAU=C('d39a78')
face=doux(.05,.5,-nm[:,1]*.75-nm[:,0]*.45)*doux(menton[2]-.012,menton[2]+.004,v[:,2])*doux(som[2]-.055,som[2]-.075,v[:,2])
col=PEAU*np.where(v[:,2]<menton[2],.72,.92)[:,None]*(1-face[:,None])+visage(qm)*1.15*face[:,None]
P.append(Piece('tete',v,f,X[:,3:],col,'peau'))
print('reperes',{k:np.round(a,3).tolist() for k,a in dict(oeil=oeil[0],nez=nez,bouche=bouche,menton=menton,ore=ore,som=som).items()},'erreur px',np.abs(A_@pj-M2).max().round(1))
for c_,o_ in zip('rl',oeil):
    i=G[f'helper-{c_}-eye']; X,f,_=serre(np.c_[v0,W0],i); X,f=subdivise(X,f,1); d_=np.linalg.norm((X[:,:3]-o_)[:,[0,2]],axis=1); fr=X[:,1]<o_[1]
    P.append(Piece('oeil_'+c_,X[:,:3],f,X[:,3:],np.where((fr&(d_<.0065))[:,None],C('4a3524'),C('d9cfc4')),'peau'))
# --- cheveux : la calotte du crane, tiree en meches
q=X1[:,:3]; nq=normales(q,f1); c_=np.array([0,som[1]+.012,ze]); H=som[2]-ze; th=np.abs(np.arctan2(q[:,0],-(q[:,1]-c_[1]))); lim=np.interp(th,[0,.5,.95,1.25,1.5,1.75,2.0,2.5,3.2],[.66,.62,.46,-.05,-.12,.30,.05,-.75,-.95])*H+ze
oreille=(np.abs(q[:,0])>np.abs(q[:,0][(q[:,2]>ze+.06)]).max()*1.02)&(q[:,2]<ze+.03)
mh=(q[:,2]>lim+.012*bruit(q*60,2))&~oreille; fm=f1[mh[f1].all(1)]; val=np.bincount(fm.ravel(),minlength=len(X1)); X,f,_=serre(X1,fm); X,f=subdivise(X,f,2); q=X[:,:3]; nq=normales(lisse(q,f,8),f); th=np.arctan2(q[:,0],-(q[:,1]-c_[1])); hz=(q[:,2]-ze)/H
bd=np.zeros(len(q)); d,_i=cKDTree(q[np.unique(bords(f))]).query(q); lo=doux(0,.03,d)
cote=np.abs(np.sin(th)); dessus=doux(.45,1.,hz); avant=doux(-.02,-.10,q[:,1]-som[1])
fl=q[:,0]*60*dessus+th*11*(1-dessus)+q[:,1]*22*dessus; tu=np.abs(((fl+1.3*bruit(q*[30,14,14],2))/1.0)%1-.5)*2
ep=(.006+.020*dessus+.016*avant*dessus+.004*(1-dessus))*(.35+.65*lo)+.011*(tu-.5)*lo
o=q+nq*ep[:,None]+np.array([-.010,-.012,.006])*(avant*dessus*lo)[:,None]
CH=C('6b452b'); P.append(Piece('cheveux',o,f,X[:,3:],CH*(.55+.75*tu+.18*bruit(q*40,2))[:,None],'cheveux'))
# --- epee et ecu, tenus par les mains
def main(c_):
    h,m_,i_,p_=J('hand_'+c_),J('middle_01_'+c_),J('index_01_'+c_),J('pinky_01_'+c_); d=(m_-h)/np.linalg.norm(m_-h); a=i_-p_; a-=d*(a@d); a/=np.linalg.norm(a); n=np.cross(d,a); pouce=J('thumb_03_'+c_)-h
    n*=np.sign(n@(J('middle_03_'+c_)-m_)); return h,m_,d,a,n
h,m_,d,a,n=main('r'); o=h+(m_-h)*.93+n*.030; a=a*.97+d*.24; a/=np.linalg.norm(a); lar=d-a*(d@a); lar/=np.linalg.norm(lar); pl=np.cross(a,lar); TENUE_EPEE=(o,a,lar,pl)
L=.84; s_=np.linspace(0,1,30); wl=.036*(1-.28*s_)*np.where(s_>.86,np.sqrt(np.clip((1-s_)/.14,0,1))*.96+.02,1); prof=np.array([[0,1],[.34,.72],[.22,.45],[0,.3],[-.22,.45],[-.34,.72]])  # gouttiere
sec=lambda w,e:np.array([[-w,0],[-w*.45,e],[-w*.16,e*.55],[w*.16,e*.55],[w*.45,e],[w,0],[w*.45,-e],[w*.16,-e*.55],[-w*.16,-e*.55],[-w*.45,-e]])
def axe(ts,pr): return np.concatenate([o+a*t_+lar*pr_[:,:1]+pl*pr_[:,1:] for t_,pr_ in zip(ts,pr)])
def tige(ts,pr): k=len(pr[0]); nu=len(ts); i,j=np.meshgrid(np.arange(nu-1),np.arange(k),indexing='ij'); l_=(j+1)%k; return axe(ts,pr),np.stack([i*k+j,(i+1)*k+j,(i+1)*k+l_,i*k+l_],-1).reshape(-1,4)
v,f=tige(.075+s_*L,[sec(w_,.0045) for w_ in wl]); P.append(Piece('lame',v,f,os_seul('hand_r',len(v)),C('bfc4c8'),'acier'))
rd=lambda r,k=12:np.c_[np.cos(np.arange(k)/k*2*np.pi),np.sin(np.arange(k)/k*2*np.pi)]*r
v,f=tige(np.linspace(-.075,.065,16),[rd(.0145+.002*(k%2)) for k in range(16)]); P.append(Piece('poignee',v,f,os_seul('hand_r',len(v)),C('4a2f22'),'cuir'))
gx=np.linspace(-.115,.115,17); v,f=balaye(o+a*.070+lar*gx[:,None]+a*(.10*gx**2*14*.1)[:,None],np.array([rd(.0105+.005*abs(x)/.115+.006*(abs(x)<.02),8) for x in gx]),False,a); P.append(Piece('garde',v,f,os_seul('hand_r',len(v)),C('a8abad'),'acier'))
v,f=tige(-.075-np.linspace(0,.045,8),[rd(.004+.021*np.sin(x*np.pi)**.6) for x in np.linspace(.12,.98,8)]); P.append(Piece('pommeau',v,f,os_seul('hand_r',len(v)),C('b0b3b5'),'acier'))
# --- javelot : dresse le long de z, la main au milieu ; il ne sert qu'au tir (voir accessoires dans gestes.py)
def fuseau(zr,k=10):
    z_,r_=np.array(zr).T; t_=np.arange(k)/k*2*np.pi; n_=len(zr); v_=np.stack([r_[:,None]*np.cos(t_),r_[:,None]*np.sin(t_),np.repeat(z_[:,None],k,1)],-1).reshape(-1,3); i_,j_=np.meshgrid(np.arange(n_-1),np.arange(k),indexing='ij'); l_=(j_+1)%k; return v_,np.stack([i_*k+j_,i_*k+l_,(i_+1)*k+l_,(i_+1)*k+j_],-1).reshape(-1,4)
v,f=fuseau([(-.80,.002),(-.79,.011),(-.10,.013),(-.09,.017),(.09,.017),(.10,.013),(.62,.012),(.63,.002)]); P.append(Piece('hampe',v,f,os_seul('hand_r',len(v)),np.where((abs(v[:,2])<.095)[:,None],C('8a3230'),C('7a5636')),'bois'))
v,f=fuseau([(.60,.013),(.68,.015),(.70,.030),(.74,.032),(.90,.001)]); v[:,1]*=.45; P.append(Piece('fer',v,f,os_seul('hand_r',len(v)),C('bfc4c8'),'acier'))
EPEE,JAVELOT=('lame','poignee','garde','pommeau'),('hampe','fer')
h,m_,d,a,n=main('l'); cb=J('lowerarm_l'); oe=h+(cb-h)*.18-n*.075; up=a*.96+d*.10; up/=np.linalg.norm(up); nr=-n; nr-=up*(nr@up); nr/=np.linalg.norm(nr); dx=np.cross(up,nr); dx*=np.sign(dx@d)
nu,nv=33,41; U_,V_=np.meshgrid(np.linspace(-1,1,nu),np.linspace(0,1,nv),indexing='ij'); yy=.30-.66*V_; lg=.232*np.where(V_<.45,1+.03*V_/.45,1.03*np.sqrt(np.clip(1-np.clip((V_-.45)/.55,0,1)**2.1,0,1))+.0)
yy=yy+np.where(V_<.06,-.028*(np.abs(U_)*(1-np.abs(U_)))*4+.018*np.abs(U_)**3,0)*(1-V_/.06)
xx=U_*lg; bmb=-.055*(xx/.23)**2+.012; R_=np.minimum((1-np.abs(U_))*lg,np.minimum(V_*.66,(1-V_)*.66)); jante=R_<.030
pts=(oe+dx*xx[...,None]+up*yy[...,None]+nr*(bmb+.007*jante)[...,None]).reshape(-1,3); X,f=epais(pts,grille(nu,nv)[:,::-1],.016)
pl_=np.floor((xx+.3)/.062); bois=C('6d4b34')*(1+.16*np.sin(pl_*37.7)+.10*np.sin(yy*46+pl_*9+3*np.sin(yy*9))-.55*(np.abs((xx+.3)/.062-pl_-.5)>.44))[...,None]
cl=np.where(jante[...,None],ACIER*(1+.12*bruit(pts*20,3).reshape(nu,nv))[...,None],bois).reshape(-1,3); cl=np.r_[cl,cl*.85]
P.append(Piece('ecu',X,f,os_seul({'lowerarm_l':.5,'hand_l':.5},len(X)),cl,'bois'))
th=np.linspace(0,2*np.pi,24,endpoint=False); v=np.concatenate([[oe+nr*.052+up*.0]]+[oe+nr*z_+(np.cos(th)*r)[:,None]*dx+(np.sin(th)*r)[:,None]*up for r,z_ in ((.028,.046),(.046,.030),(.058,.014),(.060,.0))]); f=[[0,1+k,1+(k+1)%24,0] for k in range(24)]+[[1+a_*24+k,1+(a_+1)*24+k,1+(a_+1)*24+(k+1)%24,1+a_*24+(k+1)%24] for a_ in range(3) for k in range(24)]
P.append(Piece('umbo',v,f,os_seul({'lowerarm_l':.5,'hand_l':.5},len(v)),ACIER,'acier'))
# --- jupe de mailles et cape : du vrai tissu, voir tissu.py
JU,JV=64,13; r0=tour(JU,TAILLE-.01,(0,0),-.004); hv=np.linspace(0,1,JV); larg=1+.0*hv
jupe=np.stack([np.c_[r0[:,0]*(1+.36*t_),r0[:,1]*(1+.42*t_)+.004*t_,np.full(JU,TAILLE-.01-.395*t_)] for t_ in hv],1).reshape(-1,3)
CU,CV=30,30; uu=np.linspace(-1,1,CU); cape0=np.zeros((CU,CV,3)); dos=lambda x: BUSTE[(abs(BUSTE[:,0]-x)<.03)&(BUSTE[:,2]>.44)&(BUSTE[:,2]<.56)][:,1].max()
for i,x in enumerate(uu):
    t0=np.array([x*.185,dos(x*.17)+.012,base[2]-.045-.035*abs(x)**2]); 
    for j,t_ in enumerate(np.linspace(0,1,CV)): cape0[i,j]=[x*(.185+.34*t_**.8),t0[1]+.10*t_+.020*np.cos(x*13)*min(1,t_*3),t0[2]-1.10*t_*(1+.035*np.sin(x*7)+.03*np.sin(x*17+1))]
cape0=cape0.reshape(-1,3)
def capsules(M):
    p=lambda n,q=None:(M[n][0]@((q if q is not None else OS[n][0])-OS[n][0])+M[n][1]); e=lambda n:p(n,OS[n][1]); g=.012; r=[]
    r.append((p('thigh_l'),p('thigh_r'),.135,.135)); r.append((p('pelvis'),p('spine_03'),.182,.178)); r.append((p('spine_03',OS['spine_03'][1]+[-.09,-.02,.0]),p('spine_03',OS['spine_03'][1]+[.09,-.02,.0]),.172,.172))
    r.append((p('pelvis',OS['pelvis'][0]+[-.05,.02,.10]),p('pelvis',OS['pelvis'][0]+[.05,.02,.10]),.20,.20))
    for c in 'lr': r+=[(p('thigh_'+c),p('calf_'+c),.145,.100),(p('calf_'+c),p('foot_'+c),.112,.09),(p('upperarm_'+c),p('lowerarm_'+c),.095,.07),(p('lowerarm_'+c),p('hand_'+c),.065,.055)]
    return r
