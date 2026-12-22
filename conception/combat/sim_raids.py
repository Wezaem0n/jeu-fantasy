"""Fil [02] : defense d'une ville sans heros, jouee par le moteur (combat calcule, D2 Valide le 1er dec.). Provisoire.
But : recaler la formule de [05] (victoire = r^3 / (1 + r^3), r = garnison x murs / raid, en points = XP).
Les deux camps sont joues par l'IA de monstre (meme moteur que sim_combat.py), moral DD 10 des deux cotes.
Murs : abri des defenseurs contre toutes les attaques (palissade demi-abri +2, muraille trois quarts +5, doc 2.11).
Unites : Garde (SRD : CA 16, 11 PV, lance +3 1d6+1, 25 XP), Veteran (SRD : CA 17, 58 PV, 2 attaques +5 1d8+3, arbalete, 700 XP).
Lancer : python3 sim_raids.py [n]
"""
import sys, random, math, statistics
sys.path.insert(0, "/mnt/project-files/combat")
import sim_combat as S

S.FICHES.update({
    "garde": dict(dv=(2, 8, 2), ca=16, att=3, dmg=(1, 6, 1), vit=6, ini=1, xp=25, fp=0.125, kw=dict(tir=(3, (1, 6, 1), 4), sag=0, jdex=1)),
    "veteran": dict(dv=(9, 8, 18), ca=17, att=5, dmg=(1, 8, 3), vit=6, ini=1, xp=700, fp=3, kw=dict(nb_att=2, tir=(3, (1, 10, 1), 20), sag=0, jdex=1)),
})

class Raid(S.Combat):
    abri = 0; moral_def = "normal"    # normal | avantage (defenseurs derriere des murs)
    def __init__(s, defenseurs, raid, rng):
        for d in defenseurs: d.camp = "H"
        S.Combat.__init__(s, defenseurs, raid, rng, depart=10)
        for v in s.u: v.heros = False        # personne ne fait de jets contre la mort
    def attaquer(s, a, c, att, dmg, portee, av=0):
        if c.camp == "H" and s.abri: c.ca += s.abri; S.Combat.attaquer(s, a, c, att, dmg, portee, av); c.ca -= s.abri
        else: S.Combat.attaquer(s, a, c, att, dmg, portee, av)
    def moral(s, camp, chef=False):
        groupe = [v for v in s.u if v.camp == camp]
        if all(v.sans_peur for v in groupe): return
        hors = sum(1 for v in groupe if not v.actif)
        cle = (camp, "premier" if hors == 1 else "moitie" if hors * 2 >= len(groupe) else None)
        if chef: cle = (camp, "chef")
        if not cle[1] or cle in s.moral_teste: return
        s.moral_teste.add(cle)
        vivants = [v for v in groupe if v.actif and not v.sans_peur]
        av = 1 if (camp == "H" and s.moral_def == "avantage") else 0
        if vivants and s.rng.random() >= S.chance(max(v.sag for v in vivants), 10, av):
            for v in vivants: v.etat.add("fuite")
    def tour(s, u):
        u.reaction = True; u.charges["am_tour"] = 0; u.charges["desengage"] = 0
        if not u.debout: return
        if "entrave" in u.etat:
            if s.rng.random() < S.chance(u.kw.get("forc", 0), 12): u.etat.discard("entrave")
            return
        if "fuite" in u.etat:
            if u.camp == "H": u.etat.add("fui"); return      # un defenseur qui flanche se replie derriere les murs : hors combat
            s.fuir(u); return
        s.tour_monstre(u)
    def fin(s):
        d = [v for v in s.u if v.camp == "H"]; m = [v for v in s.u if v.camp == "M"]
        if not any(v.actif for v in m): return "victoire"
        if not any(v.actif for v in d): return "defaite"
        return None

def p_formule(r): return r ** 3 / (1 + r ** 3)

def essai(def_nom, def_n, raid_compo, abri, n, graine=5, moral_def="normal"):
    rng = random.Random(graine); v = 0; pertes = []
    for _ in range(n):
        d = S.M(rng, def_nom, def_n)
        m = [x for nom, k in raid_compo for x in S.M(rng, nom, k)]
        c = Raid(d, m, rng); c.abri = abri; c.moral_def = moral_def
        r = c.jouer(); v += r == "victoire"
        pertes.append(sum(1 for x in d if x.mort) / def_n)
    return v / n, statistics.mean(pertes)

def mult(nb): return 1 if nb == 1 else 1.5 if nb == 2 else 2 if nb <= 6 else 2.5 if nb <= 10 else 3 if nb <= 14 else 4

if __name__ == "__main__":
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    print(f"Defense sans heros jouee par le moteur, {n} combats par ligne. r = XP garnison / XP raid (sans murs).")
    print(f"{'Garnison':14} {'Raid':22} {'r XP':>5} {'r ajust.':>8} {'formule':>8} | {'sans mur':>8} {'palis.+2':>8} {'mur. +5':>8} | {'formule x1,25':>13} {'x1,5':>6}")
    cas = [("garde", 4, [("gobelin", 2)]), ("garde", 4, [("gobelin", 4)]), ("garde", 8, [("gobelin", 4)]), ("garde", 6, [("orc", 1)]),
           ("garde", 4, [("orc", 1)]), ("garde", 8, [("orc", 2)]), ("garde", 12, [("orc", 2)]), ("garde", 16, [("orc", 2), ("gobelin", 4)]),
           ("garde", 20, [("ogre", 1)]), ("garde", 18, [("ogre", 1)]), ("garde", 12, [("hobgobelin", 4)]),
           ("veteran", 1, [("orc", 7)]), ("veteran", 1, [("orc", 4)]), ("veteran", 2, [("ogre", 3)]), ("veteran", 2, [("ogre", 2)]),
           ("veteran", 3, [("ogre", 4), ("orc", 3)]), ("veteran", 4, [("ogre", 6)]), ("veteran", 4, [("ogre", 4), ("hobgobelin", 6)]),
           ("veteran", 6, [("ogre", 9)]), ("veteran", 5, [("ogre", 6), ("orc", 8)])]
    for dn, dk, compo in cas:
        xd = S.FICHES[dn]["xp"] * dk; xr = sum(S.FICHES[m]["xp"] * k for m, k in compo); nr = sum(k for _, k in compo)
        r = xd / xr; ra = (xd * mult(dk)) / (xr * mult(nr))
        res = [essai(dn, dk, compo, a, n)[0] for a in (0, 2, 5)]
        txt = " + ".join(f"{m} {k}" for m, k in compo)
        print(f"{dn + ' ' + str(dk):14} {txt:22} {r:5.2f} {ra:8.2f} {p_formule(r):8.0%} | " + " ".join(f"{x:8.0%}" for x in res)
              + f" | {p_formule(1.25 * r):13.0%} {p_formule(1.5 * r):6.0%}")
