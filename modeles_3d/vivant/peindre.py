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
def dessine(col,nor,prof,ids,f=3,trait=1.0,taille=None):
    """f = suréchantillonnage. Rend une image RGBA uint8 en taille/f."""
    a=col[...,3:]; rgb=np.where(a>1e-3,col[...,:3]/np.maximum(a,1e-3),0); plein=a[...,0]>.5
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
