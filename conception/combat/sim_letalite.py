"""Fil [02] : letalite des rencontres selon la regle de mort (Provisoire). Importe sim_combat.py et sim_j1_donjon.py.
Regles comparees :
  R0  actuelle : jets contre la mort (55 %) en combat et apres une defaite, mort sur degats massifs (reste >= PV max)
  R1  R0 + stabilise des 2 succes
  R2  R1 + laisse pour mort : apres une defaite, les vainqueurs partent et les heros a terre sont stabilises (pas de jets apres le combat)
  R3  R2 + pas de mort sur degats massifs
  R5  R4 avec degats massifs seulement si le reste atteint 2 x PV max
  R4  R2 + pas de jets contre la mort pendant le combat : un heros a 0 PV reste inconscient et stable ;
      seul un coup recu a terre donne des echecs (1, 2 si critique ; 3 = mort). Degats massifs gardes.
L'IA n'attaque un heros a terre que si plus aucun heros n'est debout et que le combat continue (profil "achever" : toujours).
Lancer : python3 sim_letalite.py [n]
"""
import sys, random, collections
sys.path.insert(0, "/mnt/project-files/combat")
import sim_combat as S
import sim_j1_donjon as D   # ajoute chef_gobelin
S.FICHES["chef_leger"] = dict(dv=(4, 6, 2), ca=15, att=4, dmg=(1, 8, 2), vit=6, ini=2, xp=100, fp=0.5,
                              kw=dict(nb_att=1, tir=(4, (1, 6, 2), 16), plus_si_av=(1, 4), agile=True, sag=0, jdex=2, chef=True))
HEROS = {"G": S.guerrier, "M": S.magicien, "C": S.clerc, "R": S.roublard}
REGLES = {"R0": dict(stab=3, apres="jets", massif=True), "R1": dict(stab=2, apres="jets", massif=True),
          "R2": dict(stab=2, apres="stable", massif=True), "R3": dict(stab=2, apres="stable", massif=False),
          "R4": dict(stab=2, apres="stable", massif=True, pas_de_jets=True),
          "R5": dict(stab=2, apres="stable", massif=True, massif_x=2, pas_de_jets=True)}

class C(S.Combat):
    regle = REGLES["R0"]; causes = None
    def blesser(s, c, d, crit=False):
        if c.heros and c.pv > 0 and c.pv - d <= 0 and -(c.pv - d) >= c.pvmax:
            if not s.regle["massif"] or -(c.pv - d) < s.regle.get("massif_x", 1) * c.pvmax:
                c.pv = 0; c.js = c.je = 0; c.stable = False; return
        avant = c.mort
        S.Combat.blesser(s, c, d, crit)
        if c.heros and c.mort and not avant: s.causes["massif" if c.je < 3 else "coup_a_terre"] += 1
    def tour(s, u):
        if u.heros and u.pv <= 0 and not u.mort and s.regle.get("pas_de_jets"):
            u.reaction = True; return
        if u.heros and u.pv <= 0 and not u.mort and not u.stable:
            u.reaction = True
            if s.rng.random() < 0.55: u.js += 1
            else: u.je += 1
            if u.js >= s.regle["stab"]: u.stable = True
            if u.je >= 3: u.mort = True; s.causes["jets_en_combat"] += 1
            return
        S.Combat.tour(s, u)

def lancer(h, niv, compo, regle, n, graine=11):
    rng = random.Random(graine); C.regle = REGLES[regle]; C.causes = collections.Counter()
    v = morts = rencontres_mort = 0
    for _ in range(n):
        heros = [HEROS[x](niv) for x in h]
        c = C(heros, [m for nom, k in compo for m in S.M(rng, nom, k)], rng)
        r = c.jouer(); v += r == "victoire"
        conscient = any(x.debout for x in heros)
        for x in heros:
            if x.pv <= 0 and not x.mort and not x.stable:
                if conscient or C.regle["apres"] == "stable": x.stable = True; continue
                while x.js < C.regle["stab"] and x.je < 3:
                    if rng.random() < 0.55: x.js += 1
                    else: x.je += 1
                if x.je >= 3: x.mort = True; C.causes["jets_apres"] += 1
        m = sum(x.mort for x in heros); morts += m; rencontres_mort += m > 0
    return v / n, rencontres_mort / n, dict(C.causes)

CAS = [  # rencontres conformes aux regles Proposees (heros seul pres de la ville, donjon J1, groupe de 4)
    ("Seul J1", "G", 1, [("loup", 1)]), ("Seul J1", "G", 1, [("gobelin", 1)]), ("Seul J1", "G", 1, [("zombie", 1)]),
    ("Donjon J1", "G", 1, [("chef_leger", 1)]), ("Seul D&D2", "G", 2, [("loup", 2)]), ("Seul D&D2", "G", 2, [("gobelin", 3)]),
    ("Donjon D&D2", "G", 2, [("chef_leger", 1), ("gobelin", 1)]), ("Seul J1", "M", 1, [("gobelin", 1)]),
    ("Duo J1", "GM", 1, [("loup", 2)]), ("Duo J1", "GM", 1, [("gobelin", 3)]),
    ("Groupe moyen", "GMCR", 1, [("loup", 2)]), ("Groupe moyen", "GMCR", 1, [("orc", 1), ("gobelin", 1)]),
    ("Groupe difficile", "GMCR", 1, [("gobelin", 3)]), ("Groupe difficile", "GMCR", 1, [("orc", 2)]),
    ("Groupe difficile", "GMCR", 2, [("orc", 2), ("gobelin", 2)]),
    ("Trop dur (repere)", "G", 1, [("gobelin", 3)]), ("Trop dur (repere)", "GMCR", 1, [("gobelin", 6)]),
    ("Trop dur (repere)", "GMCR", 1, [("ogre", 1)]),
]
if __name__ == "__main__":
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
    if len(sys.argv) > 2: REGLES = {k: REGLES[k] for k in sys.argv[2].split(",")}
    print(f"Rencontres avec au moins un mort, en pour mille ({n} combats par case). Cible : 1 pour mille.")
    print(f"{'Cas':18} {'Heros':7} {'Rencontre':24} {'vict.':>6} " + " ".join(f"{r:>7}" for r in REGLES) + "  causes R3")
    tot = collections.defaultdict(list)
    for nom, h, niv, compo in CAS:
        ligne, cz = [], None
        for r in REGLES:
            v, pm, causes = lancer(h, niv, compo, r, n)
            ligne.append(pm); cz = causes
            if not nom.startswith("Trop"): tot[r].append(pm)
        txt = " + ".join(f"{m} {k}" for m, k in compo)
        print(f"{nom:18} {h + ' D&D' + str(niv):7} {txt:24} {v:6.0%} " + " ".join(f"{1000 * p:7.1f}" for p in ligne) + f"  {cz}")
    print("Moyenne des rencontres conformes : " + "  ".join(f"{r} {1000 * sum(l) / len(l):.1f}" for r, l in tot.items()))
