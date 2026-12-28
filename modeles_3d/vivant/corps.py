"""Corps humain MakeHuman (CC0) : forme, squelette et poids, en metres, z vers le haut, le visage vers -y."""
import json, numpy as np
from pathlib import Path
ICI=Path(__file__).resolve().parent; D=ICI/'donnees'; TEMP=ICI/'sorties'; TEMP.mkdir(exist_ok=True)
def corps(cibles):
    b=np.load(D/'corps.npz'); lis=lambda k:json.loads(b[k].tobytes()); C=lis('cibles'); ou,index,vecteur=b['ou'],b['index'],b['vecteur']
    v=b['coord'].astype(float).copy()
    for n,p in cibles.items():
        k=C.index(n); q=slice(ou[k],ou[k+1]); v[index[q]]+=p*vecteur[q]*1e-3
    s=b['fgstr'].tobytes().decode(); ix=list(b['fgidx'])+[len(s)]
    noms=[s[ix[i]:ix[i+1]] for i in range(len(ix)-1)]
    groupes={n:b['fvert'][b['group']==i].astype(int) for i,n in enumerate(noms)}
    r=lis('squelette'); w=lis('poids')
    def P(a): return np.c_[a[...,0],-a[...,2],a[...,1]].reshape(a.shape)/10
    v=P(v)
    J={k:v[i].mean(0) for k,i in r['joints'].items()}
    os_={}; poids={}
    for n,o in r['bones'].items():
        os_[n]=(J[o['head']],J[o['tail']],o['parent'])
        x=np.zeros(len(v))
        for q in (o.get('weights_reference') or o['reference'] or []):
            for i,p in w.get(q,[]): x[int(i)]+=p
        poids[n]=x
    uv=(b['texco'],b['fuvs'])
    return v,groupes,os_,poids,uv
def cible(n):
    """Une deformation de MakeHuman : les sommets touches et leurs deplacements, en metres."""
    b=np.load(D/'corps.npz'); C=json.loads(b['cibles'].tobytes()); k=C.index(n); q=slice(b['ou'][k],b['ou'][k+1]); a=b['vecteur'][q]*1e-4
    return b['index'][q],np.c_[a[:,0],-a[:,2],a[:,1]]
HOMME={'macrodetails/caucasian-male-young':1,
 'macrodetails/universal-male-young-maxmuscle-averageweight':.75,'macrodetails/universal-male-young-averagemuscle-averageweight':.25}
