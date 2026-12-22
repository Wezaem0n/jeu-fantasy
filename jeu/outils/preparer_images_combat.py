"""Prépare les images du plan de combat (jeu/images/combat/) à partir des planches d'Alexandre.

Sols rendus répétables, décors et portraits détourés du fond gris, fonds et anneaux des pions.
Planches lues dans <art> (dossier partagé art/) : planches/j1-terrains.png,
planches/j1-personnages.png, style/planche-style.png.
Demande Python 3, numpy et Pillow. Depuis la racine du dépôt :
    python3 jeu/outils/preparer_images_combat.py /mnt/project-files/art jeu/images/combat
Puis importer dans Godot (les fichiers .import gardent « mipmaps » activé).
"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
ART, OUT = sys.argv[1], sys.argv[2]
for d in ('sols','decors','pions'): os.makedirs(f'{OUT}/{d}',exist_ok=True)
T=Image.open(f'{ART}/planches/j1-terrains.png').convert('RGB')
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

def sol(nom,box,contraste=.85,N=1024,p=150):
    src=np.asarray(T.crop(box)).astype(np.float32); h=src.shape[0]
    im=Image.fromarray(src.astype(np.uint8)); bas=np.asarray(im.filter(ImageFilter.GaussianBlur(28))).astype(np.float32)
    moy=src.mean((0,1)); src=np.clip(moy+(src-bas*.8-moy*.2)*contraste,0,255)
    out=np.zeros((N,N,3),np.float32)
    yy,xx=np.mgrid[0:p,0:p]; d=np.hypot(yy-p/2,xx-p/2)/(p/2)
    pas=p*0.42; k=int(np.ceil(N/pas)); pts=[(i*N/k,j*N/k) for i in range(k) for j in range(k)]; rng.shuffle(pts)
    for r in (0,1):
        for y,x in pts:
            y0=int(y+rng.integers(-15,16)); x0=int(x+rng.integers(-15,16))
            sy,sx=rng.integers(0,h-p+1,2); m=src[sy:sy+p,sx:sx+p]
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
# Hautes herbes provisoires, en attendant leur texture : l'herbe de colline, plus sombre et plus verte.
v,g,b=Image.open(f'{OUT}/sols/colline.webp').convert('RGB').split()
hh=Image.merge('RGB',(v.point(lambda x:int(x*.74)),g.point(lambda x:int(x*.86)),b.point(lambda x:int(x*.62))))
ImageEnhance.Contrast(hh).enhance(1.35).save(f'{OUT}/sols/hautes_herbes.webp',quality=88)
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
def decor(nom,box,**k):
    r=detourer(T.crop(box),**k); r=r.crop(r.getchannel('A').point(lambda v:255*(v>40)).getbbox())
    n=max(r.size); q=Image.new('RGBA',(n,n)); q.paste(r,((n-r.width)//2,(n-r.height)//2)); q=q.resize((256,256),Image.LANCZOS)
    q.save(f'{OUT}/decors/{nom}.png')
decor('arbre',(30,530,255,760),trous=True); decor('broussailles',(280,530,500,745),trous=True)
decor('rocher',(780,540,1000,745))
decor('gravats',(530,790,745,990)); decor('fosse',(792,792,982,984))

n=256
def disque(r,flou=.8):
    s=4; d=Image.new('L',(n*s,n*s)); c=n*s/2; ImageDraw.Draw(d).ellipse((c-r*s,c-r*s,c+r*s,c+r*s),fill=255); return d.resize((n,n),Image.LANCZOS)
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
