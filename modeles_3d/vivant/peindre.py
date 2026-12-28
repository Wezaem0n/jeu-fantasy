"""Transforme une photo du modele en dessin : traits d'encre, touches de pinceau, couleurs du monde."""
import numpy as np
from scipy import ndimage as nd
from PIL import Image
def kuwahara(c,r):
    """Aplats de pinceau : chaque point prend la moyenne du quart de voisinage le plus uni."""
    k=r+1; m=nd.uniform_filter(c,(k,k,0),mode='nearest'); m2=nd.uniform_filter((c*c).sum(-1),(k,k),mode='nearest'); var=m2-(m*m).sum(-1); d=r//2+0; best=None
    for dy in (-d-1,d+1):
        for dx in (-d-1,d+1):
            v=np.roll(var,(dy,dx),(0,1)); q=np.roll(m,(dy,dx),(0,1))
            if best is None: best,bv=q.copy(),v.copy()
            else: t=v<bv; best[t]=q[t]; bv[t]=v[t]
    return best
ENCRE=np.array([.020,.013,.011])
# eclairage moyen que chaque matiere garde dans toutes les poses, et a quel point on l'y ramene
ECLAIRAGE,TENUE={'acier':.80,'mailles':.90},.8
def eclairage_stable(rgb,propre,ids,plein,matieres):
    """Une matiere ne change pas de couleur quand le corps tourne ou se penche : son eclairage moyen reste le meme d'une image a l'autre."""
    L=lambda x:x@np.array([.30,.55,.15],np.float32)
    lum,base=L(rgb),np.maximum(L(propre),.01); ombre=lum/base; sortie=rgb.copy()
    groupe=np.zeros(ids.shape,int); noms=sorted({m for m in matieres.values() if m!='lueur'}); table=np.zeros(max(matieres)+1,int)
    for i,m in matieres.items(): table[i]=noms.index(m)+1 if m in noms else 0
    groupe=np.where(plein,table[np.clip(np.round(ids).astype(int),0,len(table)-1)],0)
    for k in range(1,len(noms)+1):
        q=groupe==k; n=q.sum()
        if n<40: continue
        o=ombre[q]; moyen=np.clip(o,0,2.5).mean(); g=(ECLAIRAGE.get(noms[k-1],.95)/moyen)**(TENUE*min(1,n/900))
        # les pleines lumieres sont retenues, les creux gardent leur ombre
        r=np.clip(o*g,0,None); r2=np.where(r>1.15,1.15+(r-1.15)*(.9 if noms[k-1]=='acier' else .45),r); sortie[q]=rgb[q]*(r2/np.maximum(o,1e-3))[:,None]
    return sortie
def dessine(col,nor,prof,ids,propre=None,matieres=None,f=2,trait=1.0):
    """f = surechantillonnage. Rend une image RGBA (0 a 1) en taille/f."""
    a=col[...,3:]; rgb=np.where(a>1e-3,col[...,:3]/np.maximum(a,1e-3),0); plein=a[...,0]>.5
    if propre is not None: rgb=eclairage_stable(rgb,np.where(a>1e-3,propre/np.maximum(a,1e-3),0),ids,plein,matieres)
    # la couleur deborde un peu hors du contour, pour des bords propres
    d,(iy,ix)=nd.distance_transform_edt(~plein,return_indices=True); rgb=rgb[iy,ix]
    lum=rgb**(1/2.2); lum=.60*lum+.40*kuwahara(lum,2*f-1 if f>2 else 4)
    lum=lum+.16*(lum-.42)*(1-np.abs(2*lum-1)); lum=lum*(.90+.13*np.clip(lum*1.6,0,1)); g=nd.gaussian_filter(lum,(1.1*f,1.1*f,0)); lum=np.clip(lum+.8*(lum-g),0,1)
    ids=np.where(plein,np.round(ids),0); p=np.where(plein,prof,1e3)
    def saut(k):
        e=np.zeros(ids.shape,bool); n=np.zeros(ids.shape,np.float32); pr=np.zeros(ids.shape,bool)
        for ax in (0,1):
            x=np.roll(ids,-k,ax); e|=(x!=ids); q=np.roll(p,-k,ax); pr|=np.abs(q-p)>.05; n=np.maximum(n,1-(nor*np.roll(nor,-k,ax)).sum(-1))
        return e,n,pr
    e,n,pr=saut(1); contour=nd.distance_transform_edt(plein); dehors=nd.distance_transform_edt(~plein)
    fort=nd.distance_transform_edt(~(pr&plein)); fin=nd.distance_transform_edt(~(e&plein)); pli=nd.gaussian_filter((n>.35)&plein&~pr,.35*f,output=np.float32)
    ramp=lambda dist,w:np.clip((w-dist)/(.8*f)+.5,0,1)
    t=np.maximum.reduce([ramp(np.where(plein,contour,dehors),.62*f*trait)*.96,ramp(fort,.50*f*trait)*.88,ramp(fin,.32*f*trait)*.66,np.clip(pli*1.3,0,1)*.40])
    A=np.clip((.62*f*trait-dehors)/(.8*f)+.5,0,1); A=np.where(plein,1,A)
    rgb=(lum**2.2)*(1-t[...,None])+ENCRE*t[...,None]; H,W=A.shape; h,w=H//f,W//f
    B=lambda x:x[:h*f,:w*f].reshape(h,f,w,f,-1).mean((1,3)); al=B(A[...,None]); c=B(rgb*A[...,None])/np.maximum(al,1e-4)
    return np.dstack([np.clip(c,0,1)**(1/2.2),al])
