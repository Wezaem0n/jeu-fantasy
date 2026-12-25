"""La jupe et la cape suivent chaque geste, comme du vrai tissu."""
from guerrier import *; from mouvement import *; from scene import *; from tissu import *; from matieres import monte
import time
S1,S2=Source(D/'mouvements_1.glb'),Source(D/'mouvements_2.glb'); C1,C2=Cible(OS,S1),Cible(OS,S2)
uvj=np.stack(np.meshgrid(np.arange(JU)/JU*1.25,np.linspace(0,.395,JV),indexing='ij'),-1).reshape(-1,2)*5.2
FJ,FC=grille(JU,JV,True),grille(CU,CV)
SOL_=-.86
def tissus():
    pi=np.arange(JU)*JV; pj_=np.concatenate([pi,pi+1]); return Nappe(jupe,JU,JV,True,pj_,pli=2e-3,frein=3.,vent=.4),Nappe(cape0,CU,CV,False,np.arange(CU)*CV,pli=6e-3,frein=1.0,vent=1.3)
def anime(pose,duree,dt=1/60,pre=1.2,tours=1,vent=(0,.25,0),rendu=()):
    """Rend la liste des (temps, M, jupe, cape) voulus."""
    ju,ca=tissus(); Wj,Wc=poids(jupe),poids(cape0); M=pose(0); 
    ju.p=peau(jupe,Wj,NOMS,OS,M); ca.p=peau(cape0,os_seul('spine_03',len(cape0)),NOMS,OS,M); out=[]; n=int(pre/dt); tot=n+int(round(duree*tours/dt)); cible=sorted(rendu); k=0
    Wa=os_seul('spine_03',CU)
    for i in range(tot+1):
        t=(i-n)*dt; M=pose(max(t,0)); 
        while k<len(cible) and cible[k]<=t+1e-6: out.append((cible[k],M,ju.p.copy(),ca.p.copy())); k+=1
        c=capsules(M); w=np.asarray(vent)*(1+.35*np.sin(i*dt*4.1)); ju.pas(dt,peau(jupe[ju.fixes],Wj[ju.fixes],NOMS,OS,M),[c[0],c[4],c[5],c[8],c[9]],w,8,SOL_); ca.pas(dt,peau(cape0[ca.fixes],Wa,NOMS,OS,M),c,w,10,SOL_)
    return out
def pieces_tissu():
    j=np.tile(np.linspace(0,1,JV),JU); th=np.repeat(np.arange(JU)/JU*2*np.pi,JV); fente=np.abs((th+np.pi)%(2*np.pi)-np.pi)<.30*(j-.12)
    cj=np.where((j>.80)[:,None],ROUGE*.8,np.ones(3)); cj=np.where(((j>.80)|fente)[:,None],patine(jupe,ROUGE*.75,14,.2),1.0)
    bord=(~fente)&(j<=.80); c=np.tile(np.linspace(0,1,CV),CU)
    return j,fente,cj,patine(cape0,ROUGE*.92,7,.22)*(1.05-.30*doux(.5,0,c))[:,None]
