"""Vrai tissu : une nappe de points relies, tiree par la gravite, le vent et le corps."""
import numpy as np
class Nappe:
    def __init__(s,p,nu,nv,ferme,fixes,souple=2e-6,pli=3e-4,frein=1.2,vent=1.0):
        s.p=p.copy(); s.repos=p.copy(); s.nu,s.nv=nu,nv; s.w=np.ones(len(p)); s.w[fixes]=0; s.fixes=fixes; s.v=np.zeros_like(p); s.frein,s.prise=frein,vent
        I=np.arange(nu*nv).reshape(nu,nv); s.L=[]
        def aj(a,b,c):
            a,b=a.ravel(),b.ravel(); s.L.append((a,b,np.linalg.norm(p[a]-p[b],axis=1),c))
        def axe(d,k,c):
            for o in range(2*k):
                if d==0:
                    i=[x for x in range(nu if ferme else nu-k) if (x//k)%2==o//k and x%k==o%k]
                    if ferme and nu%(2*k): raise ValueError
                    i=np.array(i,int); 
                    if len(i): aj(I[i],I[(i+k)%nu],c)
                else:
                    i=np.array([x for x in range(nv-k) if (x//k)%2==o//k and x%k==o%k],int)
                    if len(i): aj(I[:,i],I[:,i+k],c)
        axe(1,1,souple); axe(0,1,souple); axe(1,2,pli); axe(0,2,pli)
        n=nu if ferme else nu-1
        for o in range(2):
            for q in range(2):
                i=np.arange(o,n,2); j=np.arange(q,nv-1,2); a,b=np.meshgrid(i,j,indexing='ij'); aj(I[a,b],I[(a+1)%nu,b+1],souple*20); aj(I[(a+1)%nu,b],I[a,b+1],souple*20)
    def pas(s,dt,ancres,caps,vent,iters=10,sol=-9.):
        """caps : (a,b,ra,rb) ; ancres : positions des points fixes."""
        rel=np.asarray(vent)-s.v; s.v+=dt*(np.array([0,0,-9.8])+rel*s.prise*np.minimum(1.5,.4+np.linalg.norm(rel,axis=1))[:,None])*s.w[:,None]; s.v*=np.exp(-s.frein*dt)
        q=s.p+s.v*dt; q[s.fixes]=ancres
        for _ in range(iters):
            for a,b,L,c in s.L:
                d=q[a]-q[b]; l=np.sqrt((d*d).sum(1))+1e-9; wa,wb=s.w[a],s.w[b]; k=(l-L)/(l*(wa+wb+c/dt**2+1e-9)); d*=k[:,None]; q[a]-=d*wa[:,None]; q[b]+=d*wb[:,None]
            for a,b,ra,rb in caps:
                d=b-a; t=np.clip(((q-a)@d)/(d@d),0,1); e=q-a-t[:,None]*d; l=np.linalg.norm(e,axis=1); r=ra+(rb-ra)*t; m=(l<r)&(s.w>0); q[m]+=e[m]*((r-l)/np.maximum(l,1e-6))[m,None]
            q[:,2]=np.where((q[:,2]<sol)&(s.w>0),sol,q[:,2])
        bas=q[:,2]<=sol+1e-4; q[bas,:2]=s.p[bas,:2]*.7+q[bas,:2]*.3
        s.v=(q-s.p)/dt; m=np.linalg.norm(s.v,axis=1); s.v*=np.minimum(1,9/np.maximum(m,1e-6))[:,None]; s.p=q
