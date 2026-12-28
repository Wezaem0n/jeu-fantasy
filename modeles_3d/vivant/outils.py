"""Petits outils de forme : subdivision, coques, bandes, bruit."""
import numpy as np
from scipy.spatial import cKDTree
def subdivise(X,F,n=1):
    """Catmull-Clark sur des quads ; X porte positions, poids... en colonnes."""
    for _ in range(n):
        F=np.asarray(F); N=len(X); fp=X[F].mean(1)
        e=np.stack([F,np.roll(F,-1,1)],2).reshape(-1,2); es=np.sort(e,1); u,inv,cnt=np.unique(es,axis=0,return_inverse=True,return_counts=True); inv=inv.reshape(F.shape)
        em=X[u].mean(1); fs=np.zeros((len(u),X.shape[1])); np.add.at(fs,inv.ravel(),np.repeat(fp,4,0)); b=cnt==1
        ep=np.where(b[:,None],em,(em*2+fs)/4 if False else (em+fs/np.maximum(cnt,1)[:,None])/2)
        val=np.zeros(N); np.add.at(val,F.ravel(),1); Q=np.zeros_like(X); np.add.at(Q,F.ravel(),np.repeat(fp,4,0)); Q/=np.maximum(val,1)[:,None]
        R=np.zeros_like(X); ev=np.zeros(N); np.add.at(R,u[:,0],em); np.add.at(R,u[:,1],em); np.add.at(ev,u.ravel(),1); R/=np.maximum(ev,1)[:,None]
        m=np.maximum(val,1)[:,None]; V=(Q+2*R+(m-3)*X)/m
        bv=np.zeros(N,bool); bv[u[b].ravel()]=True; B=np.zeros_like(X); np.add.at(B,u[b][:,0],em[b]); np.add.at(B,u[b][:,1],em[b]); nb=np.zeros(N); np.add.at(nb,u[b].ravel(),1); V[bv]=(B[bv]/nb[bv][:,None]+X[bv])/2
        V[val==0]=X[val==0]
        a=N+np.arange(len(F)); E=N+len(F)+inv
        F=np.concatenate([np.stack([F[:,i],E[:,i],a,E[:,i-1]],1) for i in range(4)]); X=np.concatenate([V,fp,ep])
    return X,F
def serre(X,F):
    u,i=np.unique(F,return_inverse=True); return X[u],i.reshape(np.shape(F)),u
def normales(v,F):
    F=np.asarray(F); n=np.cross(v[F[:,2]]-v[F[:,0]],v[F[:,-1]]-v[F[:,1]]); N=np.zeros_like(v)
    for k in range(F.shape[1]): np.add.at(N,F[:,k],n)
    return N/np.maximum(np.linalg.norm(N,axis=1),1e-12)[:,None]
def lisse(v,F,n=5,l=.5):
    F=np.asarray(F); e=np.unique(np.sort(np.stack([F,np.roll(F,-1,1)],2).reshape(-1,2),1),axis=0)
    d=np.zeros(len(v)); np.add.at(d,e.ravel(),1)
    for _ in range(n):
        s=np.zeros_like(v); np.add.at(s,e[:,0],v[e[:,1]]); np.add.at(s,e[:,1],v[e[:,0]]); v=v+l*(s/np.maximum(d,1)[:,None]-v)
    return v
def relief(v,F,n=10):
    """Creux (negatif) et bosses (positif) d'une surface, comme un peintre les verrait : entre -1 et 1."""
    d=v-lisse(v,F,n); h=(d*normales(lisse(v,F,2),F)).sum(1); h=lisse(h[:,None],F,2)[:,0]; return np.clip(h/(2.2*np.abs(h).mean()+1e-9),-1,1)
def bords(F):
    F=np.asarray(F); e=np.sort(np.stack([F,np.roll(F,-1,1)],2).reshape(-1,2),1); u,c=np.unique(e,axis=0,return_counts=True); return u[c==1]
def epais(X,F,h):
    """Donne une epaisseur vers l'interieur (3 premieres colonnes = position)."""
    F=np.asarray(F); n=normales(X[:,:3],F); Y=X.copy(); Y[:,:3]-=n*h; N=len(X)
    f=np.stack([F,np.roll(F,-1,1)],2).reshape(-1,2); k=np.sort(f,1); u,inv,c=np.unique(k,axis=0,return_inverse=True,return_counts=True); b=f[c[inv.ravel()]==1]
    return np.concatenate([X,Y]),np.concatenate([F,F[:,::-1]+N,np.c_[b[:,1],b[:,0],b[:,0]+N,b[:,1]+N]])
_r=np.random.RandomState(7); _G=_r.rand(32,32,32)
def bruit(p,oct=3):
    """Bruit doux dans [-1,1], p en unites de grille."""
    p=np.asarray(p,float); o=0; a=1; t=0
    for _ in range(oct):
        i=np.floor(p).astype(int); f=p-i; f=f*f*(3-2*f); s=0
        for x in (0,1):
            for y in (0,1):
                for z in (0,1):
                    s=s+_G[(i[:,0]+x)%32,(i[:,1]+y)%32,(i[:,2]+z)%32]*np.where(x,f[:,0],1-f[:,0])*np.where(y,f[:,1],1-f[:,1])*np.where(z,f[:,2],1-f[:,2])
        o=o+a*(s*2-1); t+=a; a*=.5; p=p*2.03+5.1
    return o/t
def grille(nu,nv,ferme=False):
    i,j=np.meshgrid(np.arange(nu if ferme else nu-1),np.arange(nv-1),indexing='ij'); k=(i+1)%nu
    return np.stack([i*nv+j,k*nv+j,k*nv+j+1,i*nv+j+1],-1).reshape(-1,4)
def doux(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
class Piece:
    def __init__(s,nom,v,F,W,col,mat,uv=None): s.nom,s.v,s.F,s.W,s.col,s.mat,s.uv=nom,v,np.asarray(F),W,np.broadcast_to(col,v.shape).copy(),mat,uv
def balaye(pts,prof,ferme=False,haut=None):
    """Tube : profil (n,2) le long de pts ; haut = direction de l'axe 2."""
    pts=np.asarray(pts,float); T=np.gradient(pts,axis=0) if not ferme else np.roll(pts,-1,0)-np.roll(pts,1,0); T/=np.linalg.norm(T,axis=1)[:,None]
    H=np.broadcast_to(haut if haut is not None else [0,0,1.],pts.shape); A=np.cross(H,T); A/=np.linalg.norm(A,axis=1)[:,None]; B=np.cross(T,A)
    prof=np.asarray(prof); prof=prof if prof.ndim==3 else np.broadcast_to(prof,(len(pts),)+prof.shape)
    v=pts[:,None]+A[:,None]*prof[...,:1]+B[:,None]*prof[...,1:]; nu,nv=v.shape[:2]
    i,j=np.meshgrid(np.arange(nu if ferme else nu-1),np.arange(nv),indexing='ij'); k=(i+1)%nu; l=(j+1)%nv
    F=np.stack([i*nv+j,k*nv+j,k*nv+l,i*nv+l],-1).reshape(-1,4); return v.reshape(-1,3),F
