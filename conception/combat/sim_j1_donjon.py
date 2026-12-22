"""Fil [02] : donjon de la journee type de [01] (doc [01], section 1.1), heros seul. Provisoire.
Importe sim_combat.py (meme dossier). Chef gobelin : pas de fiche dans l'app, chiffres du Goblin Boss D&D 2024
(CA 17, 21 PV = 6d6, 2 attaques +4 1d6+2, arc court +4 portee 16 cases, Fuite agile, FP 1, 200 XP).
Lancer : python3 sim_j1_donjon.py
"""
import random, statistics, sim_combat as S

S.FICHES["chef_gobelin"] = dict(dv=(6, 6, 0), ca=17, att=4, dmg=(1, 6, 2), vit=6, ini=2, xp=200, fp=1,
                                kw=dict(nb_att=2, tir=(4, (1, 6, 2), 16), agile=True, sag=0, jdex=2, chef=True))
HEROS = {"G": S.guerrier, "M": S.magicien, "C": S.clerc, "R": S.roublard}

def scenario(h, niv, compo, pv_depart=1.0, n=1000, graine=3):
    rng = random.Random(graine); v = morts = 0; pvf = []
    for _ in range(n):
        heros = [HEROS[c](niv) for c in h]
        for x in heros: x.pv = max(1, round(x.pvmax * pv_depart))
        c = S.Combat(heros, [m for nom, k in compo for m in S.M(rng, nom, k)], rng)
        r = c.jouer(); v += r == "victoire"
        conscient = any(x.debout for x in heros)
        for x in heros:
            if x.pv <= 0 and not x.mort and not x.stable:
                if conscient: x.stable = True; continue
                while x.js < 3 and x.je < 3:
                    if rng.random() < 0.55: x.js += 1
                    else: x.je += 1
                x.mort = x.je >= 3
        morts += sum(x.mort for x in heros)
        if r == "victoire": pvf.append(sum(max(0, x.pv) for x in heros) / sum(x.pvmax for x in heros))
    return v / n, morts / (n * len(h)), statistics.mean(pvf) if pvf else 0

cas = [
    ("Salle 1", "G", 1, [("gobelin", 1)], 1.0), ("Salle 1", "G", 1, [("gobelin", 2)], 1.0), ("Salle 1", "G", 1, [("gobelin", 3)], 1.0),
    ("Salle 1", "M", 1, [("gobelin", 1)], 1.0), ("Salle 1", "M", 1, [("gobelin", 2)], 1.0),
    ("Salle 1", "C", 1, [("gobelin", 1)], 1.0), ("Salle 1", "C", 1, [("gobelin", 2)], 1.0),
    ("Salle 1", "R", 1, [("gobelin", 1)], 1.0), ("Salle 1", "R", 1, [("gobelin", 2)], 1.0),
    ("Salle 1 blesse 50%", "G", 1, [("gobelin", 1)], 0.5),
    ("Chef", "G", 1, [("chef_gobelin", 1)], 1.0), ("Chef", "G", 1, [("chef_gobelin", 1), ("gobelin", 1)], 1.0),
    ("Chef", "G", 1, [("chef_gobelin", 1), ("gobelin", 2)], 1.0), ("Chef", "M", 1, [("chef_gobelin", 1)], 1.0),
    ("Chef", "C", 1, [("chef_gobelin", 1)], 1.0), ("Chef", "R", 1, [("chef_gobelin", 1)], 1.0),
    ("Chef", "G", 2, [("chef_gobelin", 1)], 1.0), ("Chef", "G", 2, [("chef_gobelin", 1), ("gobelin", 1)], 1.0),
    ("Chef", "G", 2, [("chef_gobelin", 1), ("gobelin", 2)], 1.0), ("Chef", "M", 2, [("chef_gobelin", 1)], 1.0),
    ("Chef", "R", 2, [("chef_gobelin", 1)], 1.0),
    ("Chef blesse 50%", "G", 2, [("chef_gobelin", 1)], 0.5),
    ("Reference", "G", 1, [("loup", 1)], 1.0), ("Reference", "G", 2, [("gobelin", 2)], 1.0),
]
print(f"{'Cas':20} {'Heros':7} {'Rencontre':28} {'XP aj.':>6} {'victoire':>8} {'mort':>6} {'PV restants':>11}")
for nom, h, niv, compo, pv in cas:
    nb = sum(k for _, k in compo); xp = sum(S.FICHES[m]["xp"] * k for m, k in compo) * (1 if nb == 1 else 1.5 if nb == 2 else 2)
    v, mo, pvr = scenario(h, niv, compo, pv)
    txt = " + ".join(f"{m} {k}" for m, k in compo)
    print(f"{nom:20} {h + ' D&D' + str(niv):7} {txt:28} {xp:6.0f} {v:8.0%} {mo:6.1%} {pvr:11.0%}")
