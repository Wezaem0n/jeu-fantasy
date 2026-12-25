"""Les matieres : mailles peintes, tissu, cuir, acier, peau, bois."""
from guerrier import *; from mouvement import *; from scene import *
import math
def mailles(f=str(TEMP/'mailles.png'),n=512,k=26):
    """Rangs d'anneaux peints : petits croissants clairs sur fond sombre."""
    y,x=np.mgrid[0:n,0:n]/n*k; r=np.floor(y); x=x*1.35+.5*(r%2); u,w=x-np.floor(x)-.5,y-r-.5
    d=np.hypot(u*1.15,w*.9-.18); a=np.exp(-((d-.40)/.13)**2)*(w<.25); g=np.random.RandomState(1).rand(64,64)
    t=.045+.80*a*(.65+.6*g[(r.astype(int))%64,np.floor(x).astype(int)%64]); c=np.stack([t*1.0,t*1.0,t*1.0],-1); Image.fromarray((np.clip(c,0,1)*255).astype('uint8')).save(f)
mailles()
def monte(S,P):
    M={'mailles':S.matiere('mailles',str(TEMP/'mailles.png'),.5,.35),'tissu':S.matiere('tissu',rug=.95),'cuir':S.matiere('cuir',rug=.6),'acier':S.matiere('acier',rug=.27,metal=.80),'peau':S.matiere('peau',rug=.7),'cheveux':S.matiere('cheveux',rug=.6),'bois':S.matiere('bois',rug=.8)}
    for p in P: S.objet(p.nom,p.v,p.F,p.col,M[p.mat],p.uv)
