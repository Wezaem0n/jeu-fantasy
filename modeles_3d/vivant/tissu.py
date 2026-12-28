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

def par_dessus(v, t, u, F, ecart=.016):
    """Repousse la nappe t hors de l'etoffe u portee en dessous."""
    from outils import normales, cKDTree
    n = normales(u, F)
    c = u.mean(0)
    n = n * np.sign(((u - c) * n * [1, 1, 0]).sum())
    d, i = cKDTree(u).query(v, k=3)
    h = ((v[:, None] - u[i]) * n[i]).sum(-1).mean(1)
    p = np.where((h < ecart) & (d[:, 0] < .10), ecart - h, 0.).reshape(t.nu, t.nv)
    q = np.pad(p, 1, "edge")
    p = np.maximum(p, (q[2:, 1:-1] + q[:-2, 1:-1] + q[1:-1, 2:] + q[1:-1, :-2]) / 4)
    return v + n[i[:, 0]] * p.reshape(-1, 1)


def anime(a, C, pose, duree, dt=1/90, pre=1.0, tours=1, vent=(0, .25, 0), rendu=(), sol=-.86, tient=0.):
    """Fait vivre les tissus de l'atelier `a` pendant un geste ; tient = a quel point ils gardent leur tombe. Rend la liste des (temps, squelette, {nom: sommets})."""
    from mouvement import peau
    M = pose(0)
    N = []
    immobile = {n: (np.eye(3), t) for n, (t, _, _) in a.OS.items()}
    corps_de = lambda t, c, g: [(p, q, r0 + g, r1 + g) for p, q, r0, r1 in (c[x] for x in (t.os or c))]
    for t in a.tissus:
        r = dict(t.reglages)
        iters, gonfle, garde = r.pop("iters"), r.pop("gonfle", 0.), r.pop("tient", 0.) + tient
        n = Nappe(t.p, t.nu, t.nv, t.ferme, t.fixes, **r)
        forme = None
        if garde:                       # le tissu se pose d'abord sur le corps immobile, puis tend a garder ce tombe
            for _ in range(110):
                n.pas(dt, t.p[t.fixes], corps_de(t, a.capsules(immobile), gonfle), (0, 0, 0), iters)
            forme = n.p.copy(), a.poids(n.p)
            n.v[:] = 0
        n.p = peau(*(forme or (t.p, t.W)), a.NOMS, a.OS, M)
        N.append((t, n, iters, gonfle, forme, garde))
    sortie, avant, cible, k = [], int(pre / dt), sorted(rendu), 0
    for i in range(avant + int(round(duree * tours / dt)) + 1):
        h = (i - avant) * dt
        M = pose(max(h, 0))
        while k < len(cible) and cible[k] <= h + 1e-6:
            nappes = {x[0].nom: x[1].p.copy() for x in N}
            for t, *_ in N:
                if t.sur:
                    F = next(x[0].F for x in N if x[0].nom == t.sur)
                    nappes[t.nom] = par_dessus(nappes[t.nom], t, nappes[t.sur], F)
            sortie.append((cible[k], M, nappes))
            k += 1
        c = a.capsules(M)
        w = np.asarray(vent) * (1 + .35 * np.sin(i * dt * 4.1))
        for t, n, iters, g, forme, garde in N:
            n.pas(dt, peau(t.p[t.fixes], t.W[t.fixes], a.NOMS, a.OS, M), corps_de(t, c, g), w, iters, sol)
            if garde:
                n.p += garde * n.w[:, None] * (peau(*forme, a.NOMS, a.OS, M) - n.p)
    return sortie
