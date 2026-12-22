# -*- coding: utf-8 -*-
"""[04] 4.6 : variete des histoires selon la seed, mesuree sur 1 000 seeds.
python3 variete_1000_seeds.py > resultats_variete.txt
Compare la regle actuelle des fenetres (stricte) et la regle elargie proposee par [04],
avec les 18 histoires triees V1, puis avec les 23."""
import collections, itertools, statistics as S
import narration as N
import histoires_jeu as HJ

app = N.charger_app(); B = N.charger_bestiaire()
TF = {h["id"]: h["tf"] for h in HJ.H}
NB = 1000

def mesurer(regle, v1_seul, finale_egale=True):
    parties = [N.tirer_partie(s, app, regle, v1_seul, B, finale_egale) for s in range(1, NB + 1)]
    freq = collections.Counter(); fin = collections.Counter(); seq = collections.Counter()
    nb, ajout, vises, forts_proches, trop_faibles, impossibles = [], [], [], 0, collections.Counter(), collections.Counter()
    par_fen = [collections.Counter() for _ in range(5)]; chefs = collections.defaultdict(collections.Counter)
    ensembles = []
    for p in parties:
        hs = p["histoires"]; nb.append(len(hs)); ajout.append(len(p["ajoutees"])); fin[p["finale"]] += 1
        ensembles.append(frozenset(h["histoire"] for h in hs))
        f = {h["fenetre"]: h["histoire"] for h in hs if h["fenetre"]}
        seq[tuple(f.get(k) for k in (1, 2, 3, 4, 5, "finale"))] += 1
        for k in range(5): par_fen[k][f.get(k + 1)] += 1
        jf = sorted(h["jours"][TF[h["histoire"]]] for h in hs if h["joueur"])
        forts_proches += any(b - a < 30 for a, b in zip(jf, jf[1:]))
        vises.append(sum(h["joueur"] for h in hs))
        for h in hs:
            freq[h["histoire"]] += 1
            for role, v in h["roles_monstres"].items():
                if v is None: impossibles[(h["histoire"], role)] += 1
                else:
                    chefs[(h["histoire"], role)][v["chef"]] += 1
                    if v["points"] < 0.85 * h["force"]: trop_faibles[(h["histoire"], role)] += 1
    # similarite entre deux parties (Jaccard des histoires), sur 20 000 paires tirees
    r = N.flux(0, "variete", regle)
    jac = []
    for _ in range(20000):
        a, b = r.sample(range(NB), 2)
        A, Bs = ensembles[a], ensembles[b]
        jac.append(len(A & Bs) / len(A | Bs))
    apres = [len(p["apres_finale"]) / 9 for p in parties]
    return dict(apres=apres, nb=nb, ajout=ajout, fin=fin, seq=seq, par_fen=par_fen, freq=freq, vises=vises,
                forts_proches=forts_proches, trop_faibles=trop_faibles, impossibles=impossibles,
                chefs=chefs, jac=jac)

def afficher(titre, m):
    print(f"\n=== {titre} ===")
    print(f"Histoires par partie : moyenne {S.mean(m['nb']):.1f}, min {min(m['nb'])}, max {max(m['nb'])} ; "
          f"ajoutees par la seed : {S.mean(m['ajout']):.2f} par partie")
    print(f"Avant la finale : {S.mean(m['nb'])/40*12:.1f} histoires par an ; apres la finale (courbe gelee, 9 ans simules) : {S.mean(m['apres']):.1f} par an")
    print(f"Histoires qui visent le joueur : {S.mean(m['vises']):.1f} par partie ; parties avec deux temps forts "
          f"contre le joueur a moins de 30 jours : {m['forts_proches']}")
    print("Finale : " + ", ".join(f"{k} {v/NB:.0%}" for k, v in m["fin"].most_common()))
    for k, c in enumerate(m["par_fen"]):
        print(f"Fenetre {k+1} : " + ", ".join(f"{h or 'vide'} {v/NB:.0%}" for h, v in c.most_common()))
    seqs = m["seq"]; uniques = sum(1 for v in seqs.values() if v == 1)
    print(f"Suites de fenetres (1 a 5 + finale) : {len(seqs)} differentes sur {NB} parties ; {uniques} parties "
          f"ont une suite que personne d'autre n'a ; la plus frequente revient {seqs.most_common(1)[0][1]} fois")
    print(f"Similarite de deux parties (Jaccard des histoires) : moyenne {S.mean(m['jac']):.2f}, "
          f"parties identiques {sum(1 for j in m['jac'] if j == 1)/len(m['jac']):.1%}")
    print("Presence de chaque histoire : " + ", ".join(f"{h} {v/NB:.0%}" for h, v in m["freq"].most_common()))
    if m["impossibles"]:
        print("Roles monstres impossibles avec le bestiaire V1 : " +
              ", ".join(f"{h}/{r} ({v})" for (h, r), v in m["impossibles"].items()))
    if m["trop_faibles"]:
        print("Roles remplis a moins de 85 % de la force voulue : " +
              ", ".join(f"{h}/{r} {v}" for (h, r), v in m["trop_faibles"].most_common()))
    print("Qui remplit les roles monstres :")
    for (h, r), c in sorted(m["chefs"].items()):
        print(f"  {h}/{r} : " + ", ".join(f"{k} {v}" for k, v in c.most_common(6)))

afficher("Regle actuelle : fenetres strictes, finale au hasard parmi les invasions tirees, 18 histoires V1",
         mesurer("stricte", True, False))
for regle in ("stricte", "elargie"):
    for v1 in (True, False):
        afficher(f"Regle {regle}, finale a chances egales, {'18 histoires V1' if v1 else '23 histoires'}",
                 mesurer(regle, v1))

# Exemple de partie complete (seed 7, regle elargie, V1)
p = N.tirer_partie(7, app, "elargie", True, B)
print("\n=== Exemple : seed 7, regle elargie, V1 ===")
for h in p["histoires"]:
    print(f"  {h['histoire']:<28} fenetre {str(h['fenetre']):<6} etapes aux jours {h['jours']} "
          f"force {h['force']} vise le joueur {h['joueur']} {h['roles_monstres'] or ''}")

# Volume de quetes : combien les histoires en ouvrent, et ce que le tableau doit completer
print("\n=== Volume de quetes (regle elargie, V1) ===")
eq = {"petite": 0.4, "moyenne": 1.0, "majeure": 2.0}   # en « quetes moyennes » (part d'XP)
hj = {h["id"]: h for h in HJ.H}
vol = []
for s in range(1, 201):
    p = N.tirer_partie(s, app, "elargie", True, B)
    v = 0
    for h in p["histoires"]:
        if not h["joueur"]: continue
        for et in hj[h["histoire"]]["etapes"]:
            if et[3] and min(h["jours"]) <= 1200: v += eq[et[3][1]]
    vol.append(v)
besoin = N.niveau_joueur_normal(1200) - 1
print(f"Quetes d'histoires qui visent le joueur, en equivalent quetes moyennes jusqu'au jour 1 200 : "
      f"{S.mean(vol):.1f} ; il en faut environ {besoin:.0f} (une moyenne par niveau pour 25 % de l'XP).")
print(f"Le tableau des quetes doit fournir le reste : environ {(besoin - S.mean(vol))/40:.1f} quete moyenne "
      f"acceptee par mois de jeu.")
