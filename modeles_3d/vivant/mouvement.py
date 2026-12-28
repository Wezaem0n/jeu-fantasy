"""Lit les mouvements d'un .glb et les pose sur un autre squelette (memes noms facon Unreal)."""
import json,struct,numpy as np
from scipy.spatial.transform import Rotation as _Ro
def quat(q):
    x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
_C=np.array([[1,0,0],[0,0,-1],[0,1,0]],float)
class Source:
    def __init__(s,f):
        b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.b=b[20+n+8:]
        j=s.j; s.noms=[x.get('name') for x in j['nodes']]; s.noms=[_unreal(x) if x else x for x in s.noms]; s.par={}
        for i,x in enumerate(j['nodes']):
            for c in x.get('children',[]): s.par[c]=i
        sk=j['skins'][0]; ib=s.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
        s.repos={}
        for k,m in zip(sk['joints'],ib):
            g=np.linalg.inv(m); R=g[:3,:3]; R=R/np.linalg.norm(R,axis=0); s.repos[s.noms[k]]=(_C@R,_C@g[:3,3])
        s.anims={a['name']:a for a in j['animations']}
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]
        t={5126:np.float32,5123:np.uint16,5125:np.uint32}[a['componentType']]; n={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); r=np.frombuffer(s.b,t,a['count']*n,o).astype(float); return r.reshape(-1,n) if n>1 else r
    def prepare(s,nom):
        a=s.anims[nom]; d={}
        for c in a['channels']:
            sm=a['samplers'][c['sampler']]; d[(c['target']['node'],c['target']['path'])]=(s.acc(sm['input']),s.acc(sm['output']))
        s.d=d; s.duree=max(x[0][-1] for x in d.values()); return s.duree
    def pose(s,nom,t):
        if getattr(s,'cur',None)!=nom: s.prepare(nom); s.cur=nom
        def ech(k,def_):
            if k not in s.d: return np.array(def_,float)
            T,V=s.d[k]; u=np.clip(t,T[0],T[-1]); i=min(max(np.searchsorted(T,u)-1,0),max(len(T)-2,0))
            if len(T)==1: return V[0]
            f=(u-T[i])/max(T[i+1]-T[i],1e-9); a,b=V[i],V[i+1]
            if k[1]=='rotation' and a@b<0: b=-b
            r=a+(b-a)*f; return r/np.linalg.norm(r) if k[1]=='rotation' else r
        G={}
        def glob(i):
            if i in G: return G[i]
            x=s.j['nodes'][i]; M=np.eye(4)
            M[:3,:3]=quat(ech((i,'rotation'),x.get('rotation',[0,0,0,1])))*ech((i,'scale'),x.get('scale',[1,1,1]))
            M[:3,3]=ech((i,'translation'),x.get('translation',[0,0,0]))
            G[i]=glob(s.par[i])@M if i in s.par else M; return G[i]
        out={}
        for i,n in enumerate(s.noms):
            if n in s.repos:
                g=glob(i); R=g[:3,:3]; out[n]=(_C@(R/np.linalg.norm(R,axis=0)),_C@g[:3,3])
        return out
def _U(v): return v/np.linalg.norm(v)
def aligne(a,b):
    a,b=_U(a),_U(b); v=np.cross(a,b); c=a@b
    if c>.99999: return np.eye(3)
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def repere(a,b):
    x=_U(a); z=_U(np.cross(x,b)); return np.c_[x,np.cross(z,x),z]
_R1={'DEF-hips':'pelvis','DEF-spine.001':'spine_01','DEF-spine.002':'spine_02','DEF-spine.003':'spine_03','DEF-neck':'neck_01','DEF-head':'Head'}
def _unreal(n):
    if n in _R1: return _R1[n]
    if not n.startswith('DEF-'): return n
    n=n[4:]; c=n[-1].lower(); b=n[:-2]
    for a,z in (('shoulder','clavicle'),('upper_arm','upperarm'),('forearm','lowerarm'),('hand','hand'),('thigh','thigh'),('shin','calf'),('foot','foot'),('toe','ball')):
        if b==a: return f'{z}_{c}'
    b=b.replace('f_','').replace('.','_'); return f'{b}_{c}'
class Cible:
    """os_ : nom -> (tete, bout, parent) du corps, au repos."""
    def __init__(s,os_,src):
        s.os=os_; s.src=src; r={k.lower():v for k,v in src.repos.items()}; s.nom={k.lower():k for k in src.repos}
        s.ordre=[]; 
        def aj(n):
            if n in s.ordre: return
            if os_[n][2]: aj(os_[n][2])
            s.ordre.append(n)
        for n in os_: aj(n)
        s.A={}
        t=lambda n: os_[n][0]
        for c in 'lr':
            for a,b in (('upperarm_','lowerarm_'),('lowerarm_','hand_'),('thigh_','calf_'),('calf_','foot_')):
                s.A[a+c]=aligne(t(b+c)-t(a+c), r[b+c][1]-r[a+c][1])
            H=lambda T:repere(T('middle_01_'+c)-T('hand_'+c),T('index_01_'+c)-T('pinky_01_'+c))
            s.A['hand_'+c]=H(lambda n:r[n][1])@H(t).T
            for d in ('index','middle','ring','pinky','thumb'):
                for k in (1,2,3):
                    n=f'{d}_0{k}_{c}'; A=s.A['hand_'+c]
                    v=(r[f'{d}_0{k+1}_{c}'][1]-r[n][1]) if k<3 else (r[n][1]-r[f'{d}_0{k-1}_{c}'][1])
                    s.A[n]=aligne(A@(os_[n][1]-os_[n][0]),v)@A
            f=lambda v:np.array([v[0],v[1],0])
            s.A['foot_'+c]=aligne(f(t('ball_'+c)-t('foot_'+c)),f(r['ball_'+c][1]-r['foot_'+c][1])); s.A['ball_'+c]=s.A['foot_'+c]
        h=lambda q:(q['thigh_l'][1][2]-q['foot_l'][1][2])
        s.ech=(t('thigh_l')[2]-t('foot_l')[2])/h(r); s.r=r
    def pose(s,nom,t,retouche=None):
        """nom d'os -> (rotation, tete posee) : x_pose = R @ (x_repos - tete_repos) + tete_posee"""
        p={k.lower():v for k,v in s.src.pose(nom,t).items()}; M={}
        for n in s.ordre:
            tete,bout,par=s.os[n]
            if n=='Root': M[n]=(np.eye(3),tete); continue
            D=p[n][0]@s.r[n][0].T; R=D@s.A.get(n,np.eye(3))
            if retouche and n in retouche: R=retouche[n]@R
            if n=='pelvis': P=tete+s.ech*(p[n][1]-s.r[n][1])
            else: Rp,Pp=M[par]; P=Rp@(tete-s.os[par][0])+Pp
            M[n]=(R,P)
        return M
VRILLES=('upperarm_l','upperarm_r','lowerarm_l','lowerarm_r','thigh_l','thigh_r')
def _vrille(v,n,os_,M):
    """La torsion d'un bras se repartit sur sa longueur, sinon le coude s'etrangle comme un papier de bonbon."""
    tete,bout,par=os_[n]; b=_U(bout-tete); q=_Ro.from_matrix(M[par][0].T@M[n][0]).as_quat(); a=2*np.arctan2(q[:3]@b,q[3]); a=(a+np.pi)%(2*np.pi)-np.pi
    p=v-tete; f=np.clip(p@b/np.linalg.norm(bout-tete),0,1); a=-a*(1-f); c,s=np.cos(a)[:,None],np.sin(a)[:,None]
    return p*c+np.cross(b,p)*s+b*(p@b)[:,None]*(1-c)
def peau(v,W,noms,os_,M):
    """W : (sommets, os) normalise."""
    o=np.zeros_like(v)
    for k,n in enumerate(noms):
        w=W[:,k]; i=np.nonzero(w>1e-4)[0]
        if len(i): R,P=M[n]; o[i]+=w[i,None]*((_vrille(v[i],n,os_,M) if n in VRILLES else v[i]-os_[n][0])@R.T+P)
    return o

def melange(cible,A,B,part):
    """Os par os, de la pose A (part=0) vers la pose B (part=1), en rotation locale. part : dict os->poids, ou nombre."""
    M={}
    for n in cible.ordre:
        tete,_,par=cible.os[n]; k=part.get(n,0) if isinstance(part,dict) else part
        if par is None: M[n]=A[n]; continue
        a=A[par][0].T@A[n][0]; b=B[par][0].T@B[n][0]
        if k<=0: L=a
        elif k>=1: L=b
        else: r=_Ro.from_matrix(a.T@b).as_rotvec(); L=a@_Ro.from_rotvec(r*k).as_matrix()
        Rp,Pp=M[par]; R=Rp@L
        P=A[n][1]*(1-k)+B[n][1]*k if n=='pelvis' else Rp@(tete-cible.os[par][0])+Pp
        M[n]=(R,P)
    return M

def tourne(cible,M,angles):
    """Retouche une pose : angles = os -> (degres autour de x, y, z du monde), les enfants suivent."""
    A={k:_Ro.from_euler('xyz',v,degrees=True).as_matrix() for k,v in angles.items()}; N={}; D={}
    for n in cible.ordre:
        tete,_,par=cible.os[n]; d=A.get(n,np.eye(3))@D.get(par,np.eye(3)); D[n]=d; R=d@M[n][0]
        P=M[n][1] if par in (None,'Root') else N[par][0]@(tete-cible.os[par][0])+N[par][1]
        N[n]=(R,P)
    return N
