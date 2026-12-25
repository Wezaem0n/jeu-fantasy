"""Les gestes du Guerrier : quels mouvements humains, a quel moment, et le tissu qui suit."""
from habits import *; from mouvement import _Ro
doigts=[n for n in NOMS if n[:4] in('inde','midd','ring','pink','thum')]; DR={n:1 for n in doigts if n[-1]=='r'}; DL={n:1 for n in doigts if n[-1]=='l'}
def repos(t):
    t=t%2.5; A=C1.pose('Idle_Loop',t); B=C1.pose('Sword_Idle',t*1.6667/2.5); D=C2.pose('Idle_Shield_Loop',t)
    M=melange(C1,A,B,{**{n:.30 for n in('spine_01','spine_02','spine_03','thigh_l','thigh_r','calf_l','calf_r','foot_l','foot_r','pelvis')},'clavicle_r':1,'upperarm_r':.8,'lowerarm_r':.75,'hand_r':1,**DR})
    M=melange(C1,M,D,{'clavicle_l':.7,'upperarm_l':.6,'lowerarm_l':.65,'hand_l':1,**DL})
    return tourne(C1,M,{'spine_02':(-6,0,0),'neck_01':(-6,0,0),'head':(-9,0,0)})
R0=repos(0); JAMBES=('pelvis','thigh_l','thigh_r','calf_l','calf_r','foot_l','foot_r','ball_l','ball_r')
def marche(ph):
    ph=ph%1; A=C1.pose('Walk_Loop',ph*1.3333); B=C1.pose('Jog_Fwd_Loop',ph*.9333)
    M=melange(C1,A,B,.13); M=melange(C1,M,R0,{'clavicle_r':.4,'upperarm_r':.35,'lowerarm_r':.3,'hand_r':.6,'clavicle_l':.5,'upperarm_l':.55,'lowerarm_l':.6,'hand_l':1,**DR,**DL})
    return tourne(C1,M,{'neck_01':(-3,0,0),'head':(-5,0,0)})
def fondu(f,t,d,entree=.1,sortie=.18):
    M=f(t); k=max(1-t/entree if entree else 0,(t-(d-sortie))/sortie if sortie else 0); return melange(C1,M,R0,float(np.clip(k,0,1))) if k>0 else M
def poing(M): return melange(C1,M,R0,{**DR,**DL})
def attaque(t): u=np.interp(t,[0,.08,.19,.25,.33,.42,.60,.85],[.05,.17,.31,.38,.47,.58,.95,1.45]); return poing(C1.pose('Sword_Attack',u))
def touche(t): return poing(C1.pose('Hit_Chest',np.interp(t,[0,.12,.4],[.03,.13,.33])))
def chute(t):
    M=poing(C1.pose('Death01',np.interp(t,[0,.2,.55,1.],[.15,.65,1.25,2.4]))); k=doux(.15,.8,t)*np.array([1,1,0])*M['pelvis'][1]; return {n:(R,P-k) for n,(R,P) in M.items()}
def tir(t): return poing(C2.pose('OverhandThrow',np.interp(t,[0,.16,.22,.34,.8],[.1,.30,.385,.55,1.2])))
# nom -> (images, duree a l'ecran, pose(temps), tours, vent)
GESTES={'repos':(12,2.5,repos,2,(0,.3,0)),'marche':(16,.70,lambda t:marche(t/.70),6,(0,2.2,.15)),'attaque':(14,.85,lambda t:fondu(attaque,t,.85),1,(0,.2,0)),
 'touche':(5,.40,lambda t:fondu(touche,t,.4,.06,.14),1,(0,.2,0)),'chute':(12,1.,lambda t:fondu(chute,t,1.,.12,0),1,(0,.2,0)),'tir':(12,.80,lambda t:fondu(tir,t,.8,.1,.42),1,(0,.2,0))}
LACHE=.2   # l'instant ou le javelot quitte la main
def epee_au_sol(t,M):
    """L'epee echappe a la main du heros qui tombe et se couche a plat a cote d'elle."""
    o,a,lar,pl=TENUE_EPEE; R,Q=M['hand_r']; k=float(doux(.45,.75,t)); p=R@(o-OS['hand_r'][0])+Q; h=(R@a)*[1,1,0]; h/=np.linalg.norm(h)
    couche=np.c_[h,np.cross([0,0,1.],h),[0,0,1.]]@np.c_[a,lar,pl].T; d=_Ro.from_matrix(R.T@couche).as_rotvec()
    return R@_Ro.from_rotvec(d*k).as_matrix(),np.array([p[0],p[1],p[2]*(1-k)+(SOL+.03)*k])+h*.05*k,o
def accessoires(g,t,M):
    """Ce qu'il a dans la main droite : l'epee, sauf pour tirer. Rend nom -> None (cache) ou (rotation, position, origine)."""
    if g=='chute' and t>.45: return {**{n:None for n in JAVELOT},**{n:epee_au_sol(t,M) for n in EPEE}}
    if g!='tir': return {n:None for n in JAVELOT}
    if t>LACHE: return {n:None for n in JAVELOT+EPEE}
    R,Q=M['hand_r']; paume=R@(TENUE_EPEE[0]-OS['hand_r'][0])+Q; z=np.array([.10,-1,np.interp(t,[0,.1,LACHE],[.25,.30,.02])]); z/=np.linalg.norm(z); x=np.cross([0,0,1.],z); x/=np.linalg.norm(x)
    return {**{n:None for n in EPEE},**{n:(np.c_[x,np.cross(z,x),z],paume,np.zeros(3)) for n in JAVELOT}}
def images(g):
    n,d,f,tours,vent=GESTES[g]
    if g in('repos','marche'): ts=[d*(tours-1)+i*d/n for i in range(n)]
    elif g=='chute': ts=[d*(i+1)/n for i in range(n)]
    else: ts=[d*(i+.5)/n for i in range(n)]
    return anime(f,d,dt=1/90,pre=1.0,tours=tours,vent=vent,rendu=ts)
SOL=min(p.min() for p in [peau(q.v,q.W,NOMS,OS,R0)[:,2] for q in P if q.nom=='bottes'])
if __name__=='__main__':
    import pickle; from multiprocessing import Pool
    with Pool(4) as po: r=dict(zip(GESTES,po.map(images,GESTES)))
    pickle.dump(r,open(TEMP/'guerrier.pkl','wb')); print(SOL,{k:len(v) for k,v in r.items()})
    b=np.array([[marche(x)['ball_'+c][1] for c in 'lr'] for x in np.arange(60)/60]); h=b[...,2]; v=np.gradient(b[...,1],1/60,axis=0); m=h<h.min()+.03; print('foulee',np.median(v[m]))
