"""Sculpte les héros du look « Braise » (choisi par Alexandre le 24 décembre 2026).

Chaque pièce est une forme pleine (un champ de distance), posée dans une pose en T :
devant = +z, haut = +y, gauche du héros = +x. rendre_personnages_cli.gd les accroche ensuite
au squelette animé et les photographie.

    pip install numpy scipy scikit-image pillow
    python3 modeles_3d/braise/sculpter.py [guerrier magicien ...]
    cd jeu && godot --path . -s res://outils/rendre_personnages_cli.gd -- [guerrier ...]
    python3 modeles_3d/braise/finir.py [guerrier ...]
"""
import json
import os
import struct
import sys

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from skimage.measure import marching_cubes

SORTIES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sorties")
# Matières, lues par personnage_braise.gdshader.
TOILE, BRULE, METAL, LUMIERE = 0.0, 0.25, 0.5, 1.0

V=np.array
L=lambda a:np.sqrt((a*a).sum(-1))
def boule(c,r): 
    c=V(c);r=V(r,float)*np.ones(3)
    def f(p):
        q=(p-c)/r;k=L(q);g=L(q/r);return k*(k-1)/np.maximum(g,1e-6)
    return f
def cone(a,b,ra,rb,ap=(1,1,1)):
    a=V(a,float);b=V(b,float);s=V(ap,float)
    def f(p):
        t=np.clip(((p-a)@(b-a))/((b-a)@(b-a)),0,1)
        return (L((p-(a+t[...,None]*(b-a)))/s)-(ra+(rb-ra)*t))*s.min()
    return f
def boite(c,d,r=.02,rot=None):
    c=V(c,float);d=V(d,float)
    def f(p):
        q=p-c
        if rot is not None:q=q@rot
        q=np.abs(q)-d+r
        return L(np.maximum(q,0))+np.minimum(q.max(-1),0)-r
    return f
def disque(c,ax,r,e,ro=.01):
    c=V(c,float);ax=V(ax,float);ax/=np.linalg.norm(ax)
    def f(p):
        q=p-c;h=q@ax;ra=np.sqrt(np.maximum((q*q).sum(-1)-h*h,0))
        x=ra-r+ro;y=np.abs(h)-e+ro
        return np.minimum(np.maximum(x,y),0)+np.hypot(np.maximum(x,0),np.maximum(y,0))-ro
    return f
def tore(c,ax,R,r):
    c=V(c,float);ax=V(ax,float);ax/=np.linalg.norm(ax)
    def f(p):
        q=p-c;h=q@ax;ra=np.sqrt(np.maximum((q*q).sum(-1)-h*h,0));return np.hypot(ra-R,h)-r
    return f
def U(*F): return lambda p:np.min([f(p) for f in F],0)
def S(k,*F):
    def g(p):
        d=F[0](p)
        for f in F[1:]:
            e=f(p);h=np.clip(.5+.5*(d-e)/k,0,1);d=d*(1-h)+e*h-k*h*(1-h)
        return d
    return g
def moins(f,*G): return lambda p:np.maximum(f(p),-np.min([g(p) for g in G],0))
def et(*F): return lambda p:np.max([f(p) for f in F],0)
def plan(n,c):
    n=V(n,float);n/=np.linalg.norm(n);return lambda p:(p-V(c))@n
def mir(f): return lambda p:f(p*V([-1,1,1]))
def Ry(a): c,s=np.cos(a),np.sin(a);return V([[c,0,s],[0,1,0],[-s,0,c]])
def Rz(a): c,s=np.cos(a),np.sin(a);return V([[c,-s,0],[s,c,0],[0,0,1]])
def Rx(a): c,s=np.cos(a),np.sin(a);return V([[1,0,0],[0,c,-s],[0,s,c]])

def sortir(nom, dossier, M, boite_, pas=.012):
    """M : [(forme, couleur, matière)]. Écrit la maille avec, en chaque point, sa couleur et son creux."""
    lo,hi=map(V,boite_);n=np.ceil((hi-lo)/pas).astype(int)+1
    g=np.stack(np.meshgrid(*[lo[i]+pas*np.arange(n[i]) for i in range(3)],indexing='ij'),-1)
    d=np.min([m[0](g) for m in M],0)
    # Une forme qui touche le bord de la boîte est refermée plutôt que trouée.
    for axe in range(3):
        for bout in (0,-1): d[(slice(None),)*axe+(bout,)]=np.maximum(d[(slice(None),)*axe+(bout,)],pas*.5)
    if d.min()>0: raise SystemExit(nom+' : pièce vide')
    v,t,_,_=marching_cubes(d,0,spacing=(pas,)*3)
    plein=(d<0).astype(np.float32); idx=(v/pas).T; w=v+lo
    pres,loin=[map_coordinates(gaussian_filter(plein,s),idx,order=1) for s in (2.4,6)]
    e=pas*.6; N=np.stack([np.min([m[0](w+e*np.eye(3)[i]) for m in M],0)-np.min([m[0](w-e*np.eye(3)[i]) for m in M],0) for i in range(3)],-1); N/=np.maximum(L(N),1e-9)[:,None]
    k=np.argmin([m[0](w) for m in M],0); C=V([list(m[1])+[m[2]] for m in M],np.float32)[k]
    if (np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])*N[t[:,0]]).sum()>0: t=t[:,::-1]
    os.makedirs(dossier,exist_ok=True)
    with open(f'{dossier}/{nom}.bin','wb') as f:
        f.write(struct.pack('<ii',len(w),len(t)*3))
        for x in (w,N,C,np.stack([pres,loin],-1)): f.write(x.astype('<f4').tobytes())
        f.write(t.astype('<i4').tobytes())

def deux(P, nom, M, b, D=None):
    """Une pièce de gauche et son reflet à droite (ou une autre, D)."""
    P[nom+'_g']=(M,b)
    P[nom+'_d']=([(mir(f),c,m) for f,c,m in (D or M)],((-b[1][0],b[0][1],b[0][2]),(-b[0][0],b[1][1],b[1][2])))

def ligne(points, r=.013):
    """Une fissure sur la poitrine : une ligne brisée, vue de face."""
    f=U(*[cone((*a,0),(*b,0),r,r*.8) for a,b in zip(points,points[1:])])
    return lambda p:f(p*V([1,1,0]))

FISSURES={
 'eclair':[[(0,1.5),(.04,1.4),(-.03,1.3),(.02,1.18)],[(.04,1.4),(.13,1.44),(.2,1.38)],[(-.03,1.3),(-.12,1.35)]],
 'rune':[[(0,1.52),(0,1.16)],[(-.09,1.45),(0,1.36),(.09,1.45)],[(-.07,1.22),(0,1.3),(.07,1.22)]],
 'soleil':[[(np.cos(a)*r,1.39+np.sin(a)*r) for r in (.055,.13)] for a in np.arange(8)*np.pi/4]+[[(np.cos(a)*.05,1.39+np.sin(a)*.05) for a in np.linspace(0,2*np.pi,13)]],
 'feuille':[[(0,1.54),(0,1.16)],[(0,1.26),(.1,1.36)],[(0,1.26),(-.1,1.36)],[(0,1.36),(.08,1.45)],[(0,1.36),(-.08,1.45)]],
 'oeil':[[(-.13,1.38),(0,1.46),(.13,1.38),(0,1.3),(-.13,1.38)],[(0,1.41),(0,1.35)],[(0,1.28),(0,1.16)]],
 'lames':[[(-.13,1.48),(.1,1.22)],[(.13,1.48),(-.1,1.22)]],
 'marteau':[[(-.1,1.44),(.1,1.44)],[(-.1,1.40),(.1,1.40)],[(0,1.4),(0,1.18)]],
}
ACIER=dict(A=(.15,.155,.2),C=(.24,.245,.3),N=(.05,.05,.07),D=(.62,.4,.2),T=(.33,.05,.05),O=(.72,.62,.48),G=(1.,.5,.1))

def tronc(P, c, fissure, large=1., jupe=True):
    A,C,N,D,T,G=[c[k] for k in 'ACNDTG']
    M=[(S(.05,boule((0,.94,0),(.17,.11,.13)),cone((0,.98,0),(0,1.08,0),.13,.13)),N,TOILE),(disque((0,1.03,0),(0,1,0),.165,.03,.01),D,METAL),(boule((0,1.03,.165),.04),G,LUMIERE)]
    if jupe: M+=[(boite((s*.1,.84,.13),(.075,.15,.018),.012,Rz(s*.12)@Rx(-.15)),A,METAL) for s in(1,-1)]+[(boite((0,.76,-.13),(.13,.24,.018),.012,Rx(.1)),T,TOILE)]+[(boite((s*.19,.88,0),(.02,.13,.12),.012,Rz(s*.25)),C,METAL) for s in(1,-1)]
    P['bassin']=(M,((-.32,.48,-.3),(.32,1.15,.3)))
    t=S(.06,boule((0,1.41,0),(.27*large,.2,.17)),cone((0,1.12,0),(0,1.28,.01),.115,.18*large))
    fis=U(*[ligne(l) for l in FISSURES[fissure]])
    P['torse']=([(moins(t,et(lambda p:fis(p)-.006,lambda p:-p[...,2])),A,METAL),(et(lambda p:t(p)+.012,lambda p:-p[...,2]),G,LUMIERE),
        (et(lambda p:t(p)-.02,lambda p:1.5-p[...,1]-.6*np.abs(p[...,0])),C,METAL),(cone((0,1.55,0),(0,1.7,0),.07,.07),N,TOILE),
        (S(.04,tore((0,1.58,-.02),(0,1,.25),.15,.06),boule((0,1.55,-.12),(.2,.1,.1))),T,TOILE)],((-.42,.95,-.35),(.42,1.75,.35)))

def bras(P, c, epaule='pointe', main=None):
    A,C,N,D,T,G=[c[k] for k in 'ACNDTG']
    ep=lambda dy,r:et(boule((.31,1.50+dy,0),(r*.9,r*.8,r*.92)),lambda p:1.47+dy-p[...,1]+.35*(p[...,0]-.3))
    M=[(cone((.29,1.5,0),(.54,1.5,0),.068,.055),N,TOILE)]
    if epaule in('pointe','ronde','lames'): M+=[(ep(.05,.185),A,METAL),(ep(-.005,.2),C,METAL),(ep(.025,.187),G,LUMIERE)]
    if epaule=='pointe': M+=[(cone((.34,1.66,0),(.42,1.86,-.03),.04,.006),D,METAL)]
    if epaule=='lames': M+=[(cone((.3+.07*k,1.62,-.02),(.36+.12*k,1.86-.07*k,-.12),.035,.006),C,METAL) for k in range(3)]
    if epaule=='manche': M=[(S(.05,cone((.27,1.5,0),(.56,1.5,0),.105,.085),boule((.27,1.52,0),(.12,.12,.13))),T,TOILE),(tore((.36,1.5,0),(1,0,0),.1,.014),G,LUMIERE)]
    if epaule=='cuir': M+=[(ep(.02,.15),T,TOILE),(tore((.44,1.5,0),(1,0,0),.066,.014),D,METAL)]
    deux(P,'bras',M,((.05,1.3,-.28),(.68,1.9,.28)))
    M=[(cone((.57,1.5,0),(.77,1.5,0),.055,.075),A,METAL),(boite((.6,1.555,-.01),(.09,.02,.05),.01,Rz(.3)),C,METAL),(tore((.7,1.5,0),(1,0,0),.072,.012),G,LUMIERE)]
    if epaule=='manche': M=[(et(cone((.56,1.5,0),(.82,1.47,0),.08,.135),lambda p:p[...,0]-.8,lambda p:.012-np.abs(cone((.56,1.5,0),(.82,1.47,0),.08,.135)(p)+.012)*0-.02),T,TOILE),(tore((.79,1.475,0),(1,0,0),.128,.015),G,LUMIERE)]
    if epaule=='cuir': M=[(cone((.57,1.5,0),(.77,1.5,0),.055,.068),T,TOILE)]+[(tore((x,1.5,0),(1,0,0),.063,.012),D,METAL) for x in(.62,.68)]+[(tore((.74,1.5,0),(1,0,0),.068,.012),G,LUMIERE)]
    M+=[(S(.03,boule((.855,1.5,0),(.075,.062,.068)),boule((.85,1.49,.06),(.035,.03,.045))),main or N,TOILE)]
    deux(P,'avantbras',M,((.45,1.3,-.2),(1.0,1.68,.2)))

def jambes(P, c, botte='acier'):
    A,C,N,D,T,G=[c[k] for k in 'ACNDTG']
    M=[(cone((.135,.9,0),(.148,.53,.01),.1,.065),N,TOILE)]
    if botte=='acier': M+=[(et(cone((.137,.86,0),(.147,.6,.01),.113,.09),lambda p:-p[...,2]),A,METAL)]
    deux(P,'cuisse',M,((-.02,.4,-.2),(.32,1.05,.2)))
    if botte=='acier': M=[(cone((.15,.46,.0),(.15,.14,-.02),.076,.062),A,METAL),(cone((.15,.46,.06),(.15,.58,.1),.05,.012),C,METAL),(boite((.15,.31,.075),(.012,.12,.03),.006),G,LUMIERE)]
    else: M=[(cone((.15,.5,.0),(.15,.14,-.02),.066,.06),N,TOILE),(cone((.15,.38,.0),(.15,.14,-.02),.082,.068),T,TOILE),(tore((.15,.39,0),(0,1,0),.075,.018),D,METAL),(boite((.15,.27,.075),(.011,.07,.03),.006),G,LUMIERE)]
    deux(P,'jambe',M,((-.02,.04,-.2),(.32,.64,.22)))
    deux(P,'pied',[(et(S(.04,boule((.15,.09,-.02),(.075,.1,.09)),cone((.15,.05,.05),(.155,.03,.24),.07,.03)),lambda p:-p[...,1]),A if botte=='acier' else T,METAL if botte=='acier' else TOILE)],((-.0,-.02,-.2),(.32,.24,.36)))

def cape(P, c, bas=.62, large=1.):
    """Trois morceaux qui se suivent ; l'ourlet qui brûle est peint par le shader."""
    for i,h in enumerate((1.4,1.1,.78)):
        def f(p,h=h):
            u=(1.58-p[...,1])/1.0; z=-.2-.07*u-.025*np.sin(p[...,0]*24)*(.3+u)
            return np.maximum.reduce([np.abs(p[...,2]-z)*.75-.014,np.abs(p[...,0])-(.2+.2*u)*large,np.abs(p[...,1]-h)-.175,(bas+.13*np.abs(np.sin(p[...,0]*19+1))-p[...,1])*.7])
        if bas<h+.12: P[f'cape{i}']=([(f,c['T'],BRULE)],((-.5,h-.2,-.42),(.5,h+.2,-.08)))

def robe(P, c, bas=.1):
    """Le bas d'une robe : trois anneaux de tissu qui suivent les hanches."""
    for i,h in enumerate((.88,.6,.3)):
        def f(p,h=h):
            u=np.clip((1.05-p[...,1])/.95,0,1.2);a=np.arctan2(p[...,0],p[...,2]);r=np.hypot(p[...,0]/1.05,p[...,2])
            R=.165+.2*u**.8+.016*np.sin(a*9)*u
            return np.maximum.reduce([np.abs(r-R)*.8-.016,np.abs(p[...,1]-h)-.17,(bas+.07*np.abs(np.sin(a*5.5+.6))-p[...,1])*.7])
        M=[(f,c['T'],BRULE)]
        if i==0: M+=[(boite((0,.9,.235),(.04,.17,.02),.01,Rx(-.22)),c['D'],METAL)]
        P[f'robe{i}']=(M,((-.45,h-.2,-.45),(.45,h+.2,.45)))

def yeux(c, y=1.825, z=.16, h=.03): return [boite((s*.068,y,z),(.058,h,.08),.006,Rz(s*.35)) for s in (1,-1)]

def heaume(c, cornes=()):
    A,C,D,G,O=[c[k] for k in 'ACDGO']
    f=S(.04,boule((0,1.83,-.01),(.15,.185,.18)),cone((0,1.7,.07),(0,1.8,.04),.075,.13))
    M=[(moins(f,*yeux(c)),A,METAL),(lambda p:f(p)+.022,G,LUMIERE),(et(lambda p:f(p)-.02,lambda p:np.abs(p[...,0])-.022,lambda p:1.84-p[...,1]),C,METAL)]
    for ch in cornes:
        for s in(1,-1):
            r=np.linspace(.045,.006,len(ch)); M+=[(U(*[cone((s*a[0],*a[1:]),(s*b[0],*b[1:]),r[i],r[i+1]) for i,(a,b) in enumerate(zip(ch,ch[1:]))]),O,METAL)]
    return M

def capuche(c, pointe=.0, masque=True):
    """Un vide noir sous le tissu, et deux yeux allumés."""
    T,N,G=c['T'],c['N'],c['G']
    f=S(.05,boule((0,1.83,-.02),(.175,.2,.19)),cone((0,1.95,-.08),(0,2.0+pointe,-.2-pointe*.4),.1,.02),cone((0,1.66,-.02),(0,1.72,-.02),.17,.15))
    creux=boule((0,1.815,.14),(.118,.145,.16))
    M=[(moins(f,creux),T,TOILE),(boule((0,1.81,.0),(.115,.15,.12)),N,TOILE)]+[(boite((s*.05,1.835,.115),(.036,.017,.02),.008,Rz(s*.3)),G,LUMIERE) for s in(1,-1)]
    if masque: M+=[(et(S(.02,boule((0,1.75,.04),(.115,.09,.125))),lambda p:p[...,1]-1.79),c['A'],METAL)]
    return M

TETE=((-.42,1.55,-.45),(.42,2.6,.36))
E=-.86; H=1.45                      # la main droite en pose T ; ce qu'elle tient pointe vers +z

def epee(c, l=1.24, large=1.):
    z=.1+l/2; lame=et(boite((E,H,z),(.085*large,.018,l/2),.006),plan((1,0,.4),(E,H,l+.06)),plan((-1,0,.75),(E-.02,H,l+.06)))
    return [(moins(lame,boite((E,H,z-.1),(.02,.1,l*.32),.01)),c['C'],METAL),(boite((E,H,z-.1),(.024,.012,l*.33),.006),c['G'],LUMIERE),
        (cone((E-.17,H,.17),(E,H,.08),.018,.036),c['D'],METAL),(cone((E+.17,H,.17),(E,H,.08),.018,.036),c['D'],METAL),(cone((E,H,-.16),(E,H,.1),.028,.028),c['N'],TOILE),(boule((E,H,-.19),.045),c['G'],LUMIERE)]
ARME=((-1.3,1.2,-1.05),(-.45,1.7,1.45))

def dague(c, s=1):
    e=E*s
    return [(et(boite((e,H,.3),(.05,.016,.24),.006),plan((1,0,.35),(e,H,.5)),plan((-1,0,.35),(e,H,.5))),c['C'],METAL),(boite((e,H,.27),(.013,.022,.16),.006),c['G'],LUMIERE),(cone((e-.08,H,.08),(e+.08,H,.08),.022,.022),c['D'],METAL),(cone((e,H,-.1),(e,H,.06),.026,.026),c['N'],TOILE)]

def baton(c):
    pts=[(E,H,-.95),(E+.02,H,-.3),(E,H,.4),(E+.03,H,.8)]
    M=[(U(*[cone(a,b,.027,.027) for a,b in zip(pts,pts[1:])]),c['O'],TOILE),(tore((E,H,.5),(0,0,1),.03,.014),c['D'],METAL)]
    M+=[(U(cone((E+.03,H,.78),(E+s*.13,H,.92),.028,.022),cone((E+s*.13,H,.92),(E+s*.05,H,1.12),.022,.008)),c['O'],TOILE) for s in(1,-1)]
    cristal=lambda p:(np.abs(p-V([E+.02,H,.98]))@V([1,1,.55])-.085)*.6
    return M+[(cristal,c['G'],LUMIERE)]

def masse(c):
    M=[(cone((E,H,-.25),(E,H,.55),.028,.028),c['O'],TOILE),(boule((E,H,.68),.095),c['G'],LUMIERE),(boule((E,H,.86),.035),c['D'],METAL)]
    return M+[(boite((E,H,.68),(.16,.022,.13),.012,Rz(k*np.pi/3)),c['C'],METAL) for k in range(3)]

def hache(c):
    M=[(cone((E,H,-.35),(E,H,.75),.03,.03),c['O'],TOILE),(boule((E,H,.79),.045),c['D'],METAL)]
    for s in(1,-1):
        fer=et(disque((E+s*.13,H,.58),(0,1,0),.23,.024,.012),lambda p,s=s:.05-s*(p[...,0]-E),lambda p,s=s:.13-np.hypot(p[...,0]-E-s*.05,(np.abs(p[...,2]-.58)-.27)))
        M+=[(fer,c['C'],METAL),(et(disque((E+s*.13,H,.58),(0,1,0),.2,.034,.012),lambda p,s=s:.27-s*(p[...,0]-E)),c['G'],LUMIERE)]
    return M

def arc(c, main=-1):
    x=.86*main; pts=[(x+main*(np.cos(a)*.42-.36),H,np.sin(a)*.78) for a in np.linspace(-1.3,1.3,11)]
    M=[(U(*[cone(a,b,.03,.03) for a,b in zip(pts,pts[1:])]),c['O'],METAL),(cone(pts[0],pts[-1],.009,.009),c['G'],LUMIERE)]
    return M+[(boule(q,.032),c['G'],LUMIERE) for q in(pts[0],pts[-1],pts[3],pts[7])]

def ecu(c):
    def e_(e): return et(boule((.84,1.2,0),(.75,.42+e,.75)),lambda p:1.52-p[...,1],lambda p:np.abs(p[...,0]-.84)-.27+np.maximum(0,-p[...,2])**1.6*.75-e,lambda p:np.abs(p[...,2]+.02)-.4-e)
    f=U(cone((.84,1.6,.3),(.80,1.6,.1),.02,.02),cone((.80,1.6,.1),(.9,1.6,-.02),.02,.018),cone((.9,1.6,-.02),(.82,1.6,-.25),.018,.012),cone((.8,1.6,.1),(.68,1.6,.02),.016,.01))
    cr=lambda p:f(p*V([1,0,1])+V([0,1.6,0]))
    return [(moins(e_(0),cr),c['A'],METAL),(e_(-.012),c['G'],LUMIERE),(moins(e_(.012),lambda p:e_(-.035)(p*V([1,0,1])+V([0,1.56,0]))),c['C'],METAL)]

def rondache(c, rayons=0):
    o=(.84,1.62,0); dome=et(boule((.84,1.28,0),(.62,.42,.62)),disque(o,(0,1,0),.36,.12))
    motif=U(*[cone((.84+np.cos(a)*.13,1.68,np.sin(a)*.13),(.84+np.cos(a)*.28,1.66,np.sin(a)*.28),.02,.012) for a in np.arange(rayons)*2*np.pi/rayons])
    f=lambda p:motif(p*V([1,0,1])+V([0,1.67,0]))
    return [(moins(dome,f),c['A'],METAL),(lambda p:dome(p)+.012,c['G'],LUMIERE),(tore((.84,1.6,0),(0,1,0),.35,.035),c['C'],METAL),(boule((.84,1.69,0),(.09,.06,.09)),c['D'],METAL)]
BOUCLIER=((.42,1.44,-.5),(1.26,1.8,.5))

def couleurs(**k): return {**ACIER,**k}
def guerrier():
    c=couleurs();P={};tronc(P,c,'eclair');bras(P,c);jambes(P,c);cape(P,c)
    P['tete']=(heaume(c,[[(.13,1.9,0),(.25,2.0,-.05),(.26,2.2,-.12)]]),TETE);P['arme']=(epee(c),ARME);P['bouclier']=(ecu(c),BOUCLIER)
    return P,dict(feu=[(.95,.2,.03),(1,.72,.25)],clips=dict(attaque="1H_Melee_Attack_Slice_Diagonal",tir="Throw"),ourlet=.62)
def guerrier_nain():
    c=couleurs(T=(.2,.23,.27),D=(.7,.46,.2),A=(.16,.17,.19),C=(.29,.27,.27),O=(.5,.33,.2),G=(1,.3,.2));P={};tronc(P,c,'marteau',1.12);bras(P,c,'ronde');jambes(P,c);cape(P,c,.86)
    B=(.42,.13,.06)
    casq=et(boule((0,1.86,-.01),(.19,.19,.2)),lambda p:1.83-p[...,1])
    M=[(casq,c['A'],METAL),(tore((0,1.84,-.01),(0,1,0),.185,.026),c['D'],METAL),(et(lambda p:casq(p)-.02,lambda p:np.abs(p[...,0])-.025),c['D'],METAL),(boule((0,1.8,.02),(.14,.12,.13)),c['N'],TOILE),
        (cone((0,1.79,.16),(0,1.74,.18),.028,.034),(.55,.36,.27),TOILE)]+[(boite((s*.06,1.8,.14),(.036,.018,.025),.008,Rz(s*.25)),c['G'],LUMIERE) for s in(1,-1)]
    M+=[(S(.05,boule((0,1.68,.12),(.17,.13,.12)),cone((0,1.62,.17),(0,1.36,.24),.12,.05)),B,TOILE)]+[(S(.02,cone((s*.09,1.62,.18),(s*.12,1.34,.24),.045,.03)),B,TOILE) for s in(1,-1)]
    M+=[(tore((s*.115,1.4,.23),(0,1,-.2),.036,.014),c['G'],LUMIERE) for s in(1,-1)]+[(tore((0,1.42,.225),(0,1,-.25),.06,.016),c['D'],METAL)]
    M+=[(U(cone((s*.17,1.9,0),(s*.3,1.95,.02),.045,.036),cone((s*.3,1.95,.02),(s*.36,2.1,.05),.036,.006)),(.72,.62,.48),METAL) for s in(1,-1)]
    P['tete']=(M,((-.42,1.25,-.45),(.42,2.3,.42)));P['arme']=(hache(c),ARME);P['bouclier']=(rondache(c,6),BOUCLIER)
    return P,dict(feu=[(.85,.07,.03),(1,.55,.3)],clips=dict(attaque="1H_Melee_Attack_Chop",tir="Throw"),ourlet=.86,
        forme=dict(cuisse=(1.25,.6,1.25),jambe=(1.25,.62,1.25),pied=(1.2,1,1.05),bassin=(1.2,.8,1.25),torse=(1.18,.86,1.25),bras=(.8,1.12,1.12),avantbras=(.82,1.2,1.2),tete=(1.12,1.08,1.12),cape=(1.2,.8,1.),arme=(1,1,.95)))
def magicien():
    c=couleurs(T=(.05,.075,.17),D=(.62,.5,.28),A=(.13,.16,.25),C=(.24,.28,.4),O=(.3,.2,.14),G=(.3,.65,1));P={};tronc(P,c,'rune',.86,False);bras(P,c,'manche');jambes(P,c,'cuir');robe(P,c);cape(P,c,.5,.85)
    B=(.62,.64,.7)
    bord=lambda p:np.abs(p[...,1]-1.93-.1*np.hypot(p[...,0],p[...,2])*np.sin(np.arctan2(p[...,0],p[...,2])*2+.6))-.014
    chapeau=S(.03,cone((0,1.95,-.01),(0,2.15,-.03),.165,.105),cone((0,2.15,-.03),(.03,2.34,-.1),.105,.06),cone((.03,2.34,-.1),(.09,2.44,-.23),.06,.012))
    M=[(et(lambda p:np.hypot(p[...,0],p[...,2])-.33,lambda p:bord(p)*.8),c['T'],TOILE),(chapeau,c['T'],TOILE),(tore((0,1.98,-.01),(0,1,.02),.168,.022),c['G'],LUMIERE),(boule((0,1.82,-.01),(.13,.15,.135)),c['N'],TOILE),
        (S(.05,boule((0,1.71,.1),(.11,.09,.07)),cone((0,1.68,.13),(0,1.4,.21),.09,.015)),B,TOILE),(boule((0,1.76,.115),(.09,.028,.05)),B,TOILE)]+[(boite((s*.052,1.84,.115),(.036,.02,.025),.008,Rz(s*.25)),c['G'],LUMIERE) for s in(1,-1)]
    P['tete']=(M,((-.42,1.32,-.45),(.42,2.6,.42)));P['arme']=(baton(c),ARME)
    return P,dict(feu=[(.06,.25,.95),(.45,.85,1)],clips=dict(attaque="2H_Melee_Attack_Slice",tir="Spellcast_Raise"),ourlet=.5,ourlet_robe=.12,droit=True)
def roublard():
    c=couleurs(T=(.05,.12,.12),D=(.45,.42,.38),A=(.12,.13,.15),C=(.27,.3,.32),O=(.2,.16,.15),G=(.1,1,.8));P={};tronc(P,c,'lames',.88);bras(P,c,'cuir');jambes(P,c,'cuir');cape(P,c,.98,.8)
    P['tete']=(capuche(c,.12),TETE);P['arme']=(dague(c),ARME);P['arme_gauche']=(dague(c,-1),((.6,1.3,-.2),(1.1,1.6,.7)));P['arc']=(arc(c),((-1.05,1.38,-.85),(-.7,1.52,.85)))
    return P,dict(feu=[(0,.5,.45),(.4,1,.85)],clips=dict(attaque="Dualwield_Melee_Attack_Stab",tir="1H_Ranged_Shoot"),ourlet=.98,seulement=dict(arc=["tir"]),sauf=dict(arme=["tir"],arme_gauche=["tir"]))
def clerc():
    c=couleurs(T=(.4,.34,.23),D=(.7,.5,.2),A=(.23,.22,.23),C=(.5,.46,.4),N=(.09,.08,.08),O=(.36,.25,.16),G=(1,.85,.35));P={};tronc(P,c,'soleil');bras(P,c,'ronde');jambes(P,c);cape(P,c,.6)
    M=heaume(c)
    M+=[(U(*[cone((s*.15,1.87+.03*k,-.02),(s*(.27+.02*k),1.97+.09*k,-.14),.03,.01) for k in range(3)]),c['D'],METAL) for s in(1,-1)]
    halo=tore((0,1.95,-.2),(0,-.15,1),.27,.016); M+=[(halo,c['G'],LUMIERE)]+[(cone((np.cos(a)*.3,1.95+np.sin(a)*.3,-.2),(np.cos(a)*.38,1.95+np.sin(a)*.38,-.2),.016,.005),c['G'],LUMIERE) for a in np.arange(-1,8)*np.pi/7*1.0]
    P['tete']=(M,((-.45,1.55,-.45),(.45,2.6,.36)));P['arme']=(masse(c),ARME);P['bouclier']=(rondache(c,8),BOUCLIER)
    return P,dict(feu=[(1,.55,.08),(1,.95,.6)],clips=dict(attaque="1H_Melee_Attack_Chop",tir="Spellcast_Raise"),ourlet=.6)
def rodeur():
    c=couleurs(T=(.1,.14,.06),D=(.5,.36,.18),A=(.2,.15,.11),C=(.33,.25,.17),O=(.6,.5,.36),G=(.55,1,.25));P={};tronc(P,c,'feuille',.95);bras(P,c,'cuir');jambes(P,c,'cuir');cape(P,c,.55)
    M,b=P['torse'];M+=[(cone((.12,1.2,-.24),(-.12,1.62,-.27),.075,.085),c['A'],TOILE)]+[(cone((-.13+.04*k,1.6,-.27),(-.2+.05*k,1.82,-.29),.012,.012),c['O'],TOILE) for k in range(3)]+[(boule((-.2+.05*k,1.82,-.29),.026),c['G'],LUMIERE) for k in range(3)]
    P['torse']=(M,((-.42,.95,-.42),(.42,1.92,.35)))
    bois=lambda s:U(cone((s*.09,1.97,-.03),(s*.22,2.12,-.08),.034,.028),cone((s*.22,2.12,-.08),(s*.3,2.32,-.06),.028,.02),cone((s*.3,2.32,-.06),(s*.25,2.48,-.04),.02,.006),cone((s*.22,2.12,-.08),(s*.36,2.16,.0),.024,.006),cone((s*.29,2.28,-.06),(s*.4,2.36,-.02),.02,.006))
    P['tete']=(capuche(c,.0,False)+[(bois(1),c['O'],METAL),(bois(-1),c['O'],METAL),(S(.04,boule((0,1.71,.08),(.1,.08,.07)),cone((0,1.68,.1),(0,1.54,.14),.075,.03)),(.45,.17,.06),TOILE)],((-.45,1.45,-.45),(.45,2.6,.36)))
    P['arme']=(dague(c),ARME);P['arc']=(arc(c),((-1.05,1.38,-.85),(-.7,1.52,.85)))
    return P,dict(feu=[(.18,.5,.03),(.75,1,.35)],clips=dict(attaque="1H_Melee_Attack_Slice_Diagonal",tir="1H_Ranged_Shoot"),ourlet=.55,seulement=dict(arme=["attaque"]),sauf=dict(arc=["attaque"]))
def occultiste():
    c=couleurs(T=(.095,.045,.15),D=(.42,.38,.46),A=(.12,.1,.16),C=(.25,.2,.32),O=(.16,.12,.18),G=(.8,.35,1));P={};tronc(P,c,'oeil',.88,False);bras(P,c,'lames');jambes(P,c);robe(P,c,.3);cape(P,c,.45,.9)
    M=capuche(c,.05,False)
    M+=[((lambda p,a=a:(np.abs((p-V([np.sin(a)*.24,2.14+.05*np.cos(a*2),-.03+np.cos(a)*.2]))@V([[1,0,0],[0,1,0],[0,0,1]]))@V([1,.45,1])-.045)*.65),c['G'],LUMIERE) for a in np.arange(5)*2*np.pi/5]
    M+=[(U(cone((s*.13,1.92,.02),(s*.27,1.96,-.04),.04,.032),cone((s*.27,1.96,-.04),(s*.33,1.82,.06),.032,.02),cone((s*.33,1.82,.06),(s*.27,1.74,.13),.02,.005)),c['C'],METAL) for s in(1,-1)]
    P['tete']=(M,TETE)
    P['arme']=([(cone((E,H,-.12),(E,H,.38),.022,.014),c['O'],TOILE),(boule((E,H,.42),.05),c['G'],LUMIERE),(tore((E,H,.3),(0,0,1),.03,.012),c['D'],METAL)],ARME)
    livre=[(boite((.86+s*.13,1.62,.02),(.13,.02,.17),.01,Rz(s*.25)),c['C'],TOILE) for s in(1,-1)]+[(boite((.86+s*.12,1.655,.02),(.11,.016,.145),.008,Rz(s*.25)),(.8,.74,.66),TOILE) for s in(1,-1)]+[(boite((.86+s*.12,1.672,.02),(.06,.012,.015+.0*s),.004,Rz(s*.25)),c['G'],LUMIERE) for s in(1,-1)]
    P['bouclier']=(livre,((.5,1.5,-.25),(1.2,1.8,.28)))
    return P,dict(feu=[(.4,.05,.75),(.9,.5,1)],clips=dict(attaque="1H_Melee_Attack_Stab",tir="Spellcast_Shoot"),ourlet=.45,ourlet_robe=.32,seulement=dict(bouclier=["tir"]))

HEROS=dict(guerrier=guerrier,guerrier_nain=guerrier_nain,magicien=magicien,roublard=roublard,clerc=clerc,rodeur=rodeur,occultiste=occultiste)

if __name__=='__main__':
    for nom in sys.argv[1:] or HEROS:
        P,recette=HEROS[nom]()
        dossier=f'{SORTIES}/{nom}'
        os.makedirs(dossier,exist_ok=True)
        for vieux in os.listdir(dossier):
            if vieux.endswith('.bin'): os.remove(f'{dossier}/{vieux}')
        for piece,(M,b) in P.items(): sortir(piece,dossier,M,b)
        json.dump(recette,open(f'{dossier}/recette.json','w'))
        print(nom,len(P),'pièces')
