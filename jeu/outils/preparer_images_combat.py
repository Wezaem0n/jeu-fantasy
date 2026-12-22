"""Prépare les images du plan de combat (jeu/images/combat/) à partir des planches d'Alexandre.

Sols rendus répétables, décors et portraits détourés du fond gris, fonds et anneaux des pions.
Planches lues dans <art> (dossier partagé art/) : planches/j1-terrains.png,
planches/j1-personnages.png, planches/j1-decors-2.png, style/planche-style.png.
Demande Python 3, numpy et Pillow. Depuis la racine du dépôt :
    python3 jeu/outils/preparer_images_combat.py /mnt/project-files/art jeu/images/combat
Puis importer dans Godot (les fichiers .import gardent « mipmaps » activé).
"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
ART, OUT = sys.argv[1], sys.argv[2]
for d in ('sols','decors','pions'): os.makedirs(f'{OUT}/{d}',exist_ok=True)
T=Image.open(f'{ART}/planches/j1-terrains.png').convert('RGB')
D=Image.open(f'{ART}/planches/j1-decors-2.png').convert('RGB')
C=Image.open(f'{ART}/planches/j1-personnages.png').convert('RGB')
S=Image.open(f'{ART}/style/planche-style.png').convert('RGB')
rng=np.random.default_rng(7)

def bruit(n,f,graine):
    r=np.random.default_rng(graine); a=np.zeros((n,n),np.float32); amp=1
    for o in range(4):
        k=f*2**o; g=r.random((k,k)).astype(np.float32); g=np.pad(g,((2,2),(2,2)),'wrap')
        im=Image.fromarray(g).resize(((k+4)*n//k,)*2,Image.BICUBIC); d=2*n//k
        a+=amp*np.asarray(im)[d:d+n,d:d+n]; amp*=.5
    return (a-a.min())/(a.max()-a.min())

def sol(nom,box,contraste=.85,N=1024,p=150,planche=None):
    src=np.asarray((planche or T).crop(box)).astype(np.float32); h=src.shape[0]
    im=Image.fromarray(src.astype(np.uint8)); bas=np.asarray(im.filter(ImageFilter.GaussianBlur(28))).astype(np.float32)
    moy=src.mean((0,1)); src=np.clip(moy+(src-bas*.8-moy*.2)*contraste,0,255)
    out=np.zeros((N,N,3),np.float32)
    yy,xx=np.mgrid[0:p,0:p]; d=np.hypot(yy-p/2,xx-p/2)/(p/2)
    pas=p*0.42; k=int(np.ceil(N/pas)); pts=[(i*N/k,j*N/k) for i in range(k) for j in range(k)]; rng.shuffle(pts)
    for r in (0,1):
        for y,x in pts:
            y0=int(y+rng.integers(-15,16)); x0=int(x+rng.integers(-15,16))
            sy,sx=rng.integers(0,h-p+1),rng.integers(0,src.shape[1]-p+1); m=src[sy:sy+p,sx:sx+p]
            if nom!='eau_profonde' and rng.random()<.5: m=m[:,::-1]
            if r==0: a=(d<1.45).astype(np.float32)
            else: a=np.clip((.86+(bruit(p,4,int(rng.integers(1e9)))-.5)*.5-d)*7,0,1)
            iy=(np.arange(p)+y0)%N; ix=(np.arange(p)+x0)%N; g=np.ix_(iy,ix)
            out[g]=out[g]*(1-a[...,None])+m*a[...,None]
    Image.fromarray(np.clip(out,0,255).astype(np.uint8)).save(f'{OUT}/sols/{nom}.webp',quality=88)
B=[(28,28,247,247),(278,28,497,247),(528,28,747,247),(778,28,997,247),(28,278,247,497),(278,278,497,497),None,(778,278,997,497)]
for n,b,c in (('prairie',B[0],.85),('foret',B[1],.7),('colline',B[2],.8),('roche',B[3],.75),('eau',B[4],.8),('eau_profonde',B[5],.8),('terre',B[7],.85)): sol(n,b,c)
# dalles : 4 x 4 dalles, déjà alignées sur les cases
dl=T.crop((526,277,748,498)).resize((512,512),Image.LANCZOS); dl.save(f'{OUT}/sols/dalles.webp',quality=88)
sol('hautes_herbes',(28,60,329,329),1.0,planche=D); sol('ronces',(362,28,662,329),.9,p=200,planche=D)
Image.fromarray((np.stack([bruit(256,8,1),bruit(256,3,2),bruit(256,16,3)],-1)*255).astype(np.uint8)).save(f'{OUT}/sols/bruit.png')

def detourer(im,trous=False,ombre=True):
    a=np.asarray(im).astype(np.int16); mx=a.max(2); mn=a.min(2); lum=a.mean(2)
    fond=np.median(np.concatenate([a[0],a[-1]]),0).mean()
    ok=((mx-mn)<(13 if ombre else 16))&(lum<fond+16)&(lum>(58 if ombre else fond-16))
    m=Image.fromarray((ok*255).astype(np.uint8)).convert('L'); L=m.size
    m=m.copy(); b=Image.new('L',(L[0]+2,L[1]+2),255); b.paste(m,(1,1)); ImageDraw.floodfill(b,(0,0),128)
    ext=np.asarray(b)[1:-1,1:-1]==128
    if trous: ext=ext|((mx-mn<12)&(np.abs(lum-fond)<(26 if ombre else 9)))
    al=Image.fromarray((~ext*255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.8))
    r=im.convert('RGBA'); r.putalpha(al); return r
def decor(nom,box,src=T,**k):
    r=detourer(src.crop(box),**k); r=r.crop(r.getchannel('A').point(lambda v:255*(v>40)).getbbox())
    n=max(r.size); q=Image.new('RGBA',(n,n)); q.paste(r,((n-r.width)//2,(n-r.height)//2)); q=q.resize((256,256),Image.LANCZOS)
    q.save(f'{OUT}/decors/{nom}.png')
decor('arbre',(30,530,255,760),trous=True)
decor('rocher',(780,540,1000,745))
decor('gravats',(530,790,745,990)); decor('fosse',(792,792,982,984))

n=256
def disque(r,flou=.8):
    s=4; d=Image.new('L',(n*s,n*s)); c=n*s/2; ImageDraw.Draw(d).ellipse((c-r*s,c-r*s,c+r*s,c+r*s),fill=255); return d.resize((n,n),Image.LANCZOS)
def cadre(r):
    """Recentre une image détourée dans un carré de 256 pixels."""
    r=r.crop(r.getchannel('A').point(lambda v:255*(v>40)).getbbox()); k=max(r.size)
    q=Image.new('RGBA',(k,k)); q.paste(r,((k-r.width)//2,(k-r.height)//2)); return q.resize((256,256),Image.LANCZOS)

def arbre_du_dessus(nom,box,clair,g=0):
    """L'arbre dessiné de face devient un houppier vu du dessus : des masses de feuilles
    prises dans son feuillage, posées du bord vers la cime, de plus en plus claires."""
    r=np.random.default_rng(g); a=np.array(D.crop(box)).astype(np.float32); h,w=a.shape[:2]; N=256; q=64
    feuille=(a[...,1]-a[...,2])>28; a[~feuille]=a[feuille].mean(0)*.55
    out=np.zeros((N,N,4),np.float32); yy,xx=np.mgrid[0:q,0:q]; d=np.hypot(yy-q/2,xx-q/2)/(q/2); th=np.arctan2(yy-q/2,xx-q/2)
    poses=[(R_,2*np.pi*(i+r.random()*.5)/n_,l) for R_,n_,l in ((84,13,.72),(60,10,.86),(33,6,1.0),(0,1,1.1)) for i in range(n_)]
    for R_,t,l in poses:
        for _ in range(40):
            y,x=int(r.integers(0,h-q+1)),int(r.integers(0,w-q+1)); m=a[y:y+q,x:x+q]
            vert=(m[...,1]>m[...,0]*clair).mean()
            if vert>.93: break
        bord=.84+.09*np.sin(th*7+r.random()*6)+.05*np.sin(th*13+r.random()*6)
        al=np.clip((bord-d)*14,0,1)[...,None]; trait=np.clip((d-bord+.16)*9,0,1)[...,None]
        lum=l*(1.08-.3*((yy+xx)/(2*q)))[...,None]; c=m*lum*(1-.62*trait)
        R2=R_+r.normal()*4; y0=int(N/2+R2*np.sin(t)-q/2); x0=int(N/2+R2*np.cos(t)-q/2); y0=min(max(y0,0),N-q); x0=min(max(x0,0),N-q)
        z=out[y0:y0+q,x0:x0+q]; z[...,:3]=z[...,:3]*(1-al)+c*al; z[...,3:]=np.maximum(z[...,3:],al*255)
    cadre(Image.fromarray(np.clip(out,0,255).astype(np.uint8),'RGBA')).save(f'{OUT}/decors/{nom}.png')
arbre_du_dessus('arbre_2',(735,45,955,205),1.08,3); arbre_du_dessus('arbre_3',(420,385,600,545),.95,5)

def sapin():
    """Le sapin de face s'enroule autour de sa cime : la hauteur devient le rayon."""
    a=np.asarray(D).astype(np.float32); N=512; yy,xx=np.mgrid[0:N,0:N]; dy,dx=yy-N/2,xx-N/2; r=np.hypot(dx,dy)/(N/2); t=np.arctan2(dy,dx)
    pointe=2*np.abs((t/(2*np.pi)*13)%1-.5); bord=.8+.17*pointe+.03*np.sin(t*5+1); u=np.clip(r/bord,0,1)
    y=382+u*216; larg=6+u*72; onde=2*np.abs(((t/(2*np.pi)*5)%1)*2-1)-1
    X=178+onde*larg*.86; yi=np.clip(y.astype(int),0,1023); xi=np.clip(X.astype(int),0,1023); c=a[yi,xi]
    gris=(c.max(-1)-c.min(-1))<14; c[gris]=np.array([24,62,48])
    lum=(1.25-.45*u)*(1.05-.22*(dx+dy)/N*1.4); c=c*np.array([1.3,.96,.72])*lum[...,None]*(1-.55*np.clip((r-bord+.05)*22,0,1))[...,None]
    al=np.clip((bord-r)*90,0,1)*255
    cadre(Image.fromarray(np.dstack([np.clip(c,0,255),al]).astype(np.uint8),'RGBA')).save(f'{OUT}/decors/sapin.png')
sapin()
decor('rocher_2',(695,362,997,662),src=D)

def ellipse(cx,cy,rx,ry):
    """Le dessus rond d'un objet vu en biais, redressé en disque."""
    im=D.crop((cx-rx,cy-ry,cx+rx,cy+ry)).resize((256,256),Image.LANCZOS).convert('RGBA'); im.putalpha(disque(125)); return im
def redresser(coins):
    """La face du dessus d'une caisse vue en biais, redressée en carré."""
    n_=256; A=[];B=[]
    for (u,v),(x,y) in zip(((0,0),(n_,0),(n_,n_),(0,n_)),coins):
        A+=[[u,v,1,0,0,0,-x*u,-x*v],[0,0,0,u,v,1,-y*u,-y*v]]; B+=[x,y]
    return D.transform((n_,n_),Image.PERSPECTIVE,np.linalg.solve(np.array(A,float),np.array(B,float)),Image.BICUBIC)
caisse=redresser(((423,799),(511,741),(601,799),(513,859))).convert('RGBA'); ImageDraw.Draw(caisse).rectangle((0,0,255,255),outline=(44,28,18),width=7); caisse.save(f'{OUT}/decors/caisse.png')
ellipse(845,790,62,47).save(f'{OUT}/decors/tonneau.png')
socle=Image.open(f'{OUT}/sols/dalles.webp').convert('RGB').crop((6,262,122,378)).resize((256,256),Image.LANCZOS).convert('RGBA')
s_=ImageDraw.Draw(socle); s_.rectangle((0,0,255,255),outline=(38,34,30),width=7)
o_=Image.new('L',(256,256)); ImageDraw.Draw(o_).ellipse((34,38,240,244),fill=170); socle.paste((20,18,16),(0,0),o_.filter(ImageFilter.GaussianBlur(9)))
f_=ellipse(179,758,55,37).resize((204,204),Image.LANCZOS); socle.alpha_composite(f_,(26,26)); socle.save(f'{OUT}/decors/colonne.png')

P={'guerrier':(C,133,98,74),'magicien':(C,390,98,74),'roublard':(C,645,108,76),'clerc':(C,903,105,74),'rodeur':(C,137,355,74),'occultiste':(C,393,355,74),
'marchand':(C,648,355,80),'pretre':(C,905,362,76),'chef_gobelin':(C,135,612,84),'civil':(C,390,612,76),'bandit':(C,645,608,74),'cultiste':(C,905,618,78),
'eclaireur':(C,133,868,78),'lion':(C,392,872,92),'ours':(C,652,872,92),'lutin':(C,908,885,88),
'guerrier_nain':(S,352,195,150),'gobelin':(S,352,592,146),'loup':(S,812,595,150)}
for k,(src,x,y,r) in P.items():
    im=detourer(src.crop((x-r,y-r,x+r,y+r)),ombre=False)
    im=im.resize((n,n),Image.LANCZOS); m=disque(118)
    im.putalpha(Image.fromarray(np.minimum(np.asarray(im.getchannel('A')),np.asarray(m)))); im.save(f'{OUT}/pions/{k}.png')
yy,xx=np.mgrid[0:n,0:n]; d=np.hypot(yy-127.5,xx-127.5); lum=((-(yy-127.5)-(xx-127.5))/np.maximum(d,1)/1.42)
for camp,c in (('heros',(66,112,176)),('monstres',(168,58,46))):
    c=np.array(c,np.float32)
    f=c*.62*(1.15-.75*(yy/n))[...,None]; f=np.clip(f,0,255).astype(np.uint8)
    im=Image.fromarray(f).convert('RGBA'); im.putalpha(disque(119)); im.save(f'{OUT}/pions/fond_{camp}.png')
    ring=np.clip((c*(1+.45*lum[...,None])),0,255); al=np.clip(np.minimum(d-110,125-d)+.5,0,1)
    noir=np.clip(np.maximum(113-d,d-122),0,1)[...,None]; ring=ring*(1-noir)+np.array([24,18,16])*noir
    omb=np.clip((d-88)/22,0,1)**2*.55*(d<111)
    A=np.maximum(al,omb); rgb=np.where((al>0)[...,None],ring,np.array([15,12,14]))
    Image.fromarray(np.dstack([rgb,A*255]).astype(np.uint8),'RGBA').save(f'{OUT}/pions/anneau_{camp}.png')
o=Image.new('L',(n,n)); ImageDraw.Draw(o).ellipse((36,36,220,220),fill=255); o=o.filter(ImageFilter.GaussianBlur(14)); w=Image.new('RGBA',(n,n)); w.putalpha(o); w.save(f'{OUT}/pions/ombre.png')
