"""Fil [03] (Provisoire, 10 decembre) : 10 cas de test chiffres pour les tests de [06].
Calcules avec les memes formules que le code (jeu/scripts/personnages/progression.gd, auberge.gd, partie.gd,
ordre_ressusciter.gd) et la table table_xp_a.json (identique a donnees/reglages/table_xp.json).
Lancer : python3 cas_de_test_progression.py -> cas_de_test_progression.json
"""
import json, math, os
ICI = os.path.dirname(os.path.abspath(__file__))
import mana_par_niveau as MP
CUM = [0] + [r[3] for r in json.load(open(os.path.join(ICI, "table_xp_a.json")))]   # CUM[L]

def niveau(xp):
    L = 1
    while L < 100 and xp >= CUM[L + 1]: L += 1
    return L
def niv_frac(xp):
    L = niveau(xp)
    return float(L) if L >= 100 else L + (xp - CUM[L]) / (CUM[L + 1] - CUM[L])
def xp_frac(n):
    e = max(1, min(100, math.floor(n)))
    return CUM[100] if e >= 100 else CUM[e] + math.floor((n - e) * (CUM[e + 1] - CUM[e]))
def normal(jour): return math.sqrt(jour / 0.18 + 1)
def arrivee(lmoy, jour, tirage):   # tirage du marche dans [0,1)
    marche = (0.5 + 0.5 * tirage) * normal(jour)
    return max(1, min(100, round(max(math.sqrt(max(0, lmoy * lmoy - 670)), marche))))
def pv_max(pv1, gains, L):          # gains[r] = de tire + Con (au moins 1) du rang r >= 2
    tot, R = pv1, math.ceil(L / 5)
    for r in range(2, R + 1):
        k = 5 if r < R else L - 5 * (r - 1)
        tot += gains[r] * k // 5
    return tot

cas = []
# 1. seuils de la table
cas.append({"id": "T01", "regle": "table d'XP (Validée 1er déc.)", "entree": {"xp": [500, 501, 7678610, 7678611]},
            "attendu": {"niveau": [niveau(x) for x in (500, 501, 7678610, 7678611)], "xp_pour_niveau_6": CUM[6], "xp_pour_niveau_100": CUM[100]}})
# 2. montee multiple + PV au 1/5
pv1, gains = 12, {2: 9, 3: 7}   # Guerrier Con +2 : niveau 1 = 10 + 2 ; d10 tires 7 et 5, + 2
xp = CUM[12] + 10
cas.append({"id": "T02", "regle": "montées enchaînées et PV versés en 5 parts", "entree": {"classe": "Guerrier", "con_mod": 2, "niveau": 5, "pv_max": pv1,
            "gains_de_rang (dé + Con)": {"rang_2": 9, "rang_3": 7}, "xp_recue_jusqua": xp},
            "attendu": {"niveaux_gagnes": list(range(6, niveau(xp) + 1)), "niveau": niveau(xp),
                        "pv_max_par_niveau": {L: pv_max(pv1, gains, L) for L in range(5, niveau(xp) + 1)},
                        "ecrans": "7 écrans à la suite (6 à 12), un niveau de rang (11) ; le contenu D&D des rangs 2 et 3 attend le repos long",
                        "pv_actuels": "PV actuels + (nouveau max − ancien max) si le héros n'est pas à 0 PV"}})
# 3. mana d'un lanceur complet et d'un demi-lanceur
cas.append({"id": "T03", "regle": "mana au 1/5 par niveau (mana_par_niveau.json)", "entree": {"niveaux": [1, 5, 6, 8, 10, 11, 25]},
            "attendu": {"Clerc_complet": {L: MP.row(L)["complet"]["mana"] for L in (1, 5, 6, 8, 10, 11, 25)},
                        "Rodeur_demi": {L: MP.row(L)["demi"]["mana"] for L in (1, 5, 6, 8, 10, 11, 25)},
                        "sort_max_Clerc_niveau_11": MP.row(11)["complet"]["sort_max"]}})
# 4. XP R5 + partage
base = 200 * 3   # 3 monstres FP 1
parts = {d: m for d, m in {"triviale": 0.1, "facile": 0.5, "moyenne": 1.0, "difficile": 1.0, "mortelle": 1.25}.items()}
cas.append({"id": "T04", "regle": "R5 : XP selon la difficulté, partagée, puis cohésion", "entree": {"monstres": "3 × FP 1 (200 XP chacun)", "groupe": 3, "cohesion": "+10 % (groupe soudé)"},
            "attendu": {d: {"xp_rencontre": round(base * m), "par_personnage_avant_cohesion": round(base * m) // 3, "par_personnage": math.floor(round(base * m) // 3 * 1.10)} for d, m in parts.items()},
            "note": "arrondi vers le bas à chaque division ; à aligner si [06] arrondit autrement"})
# 5. rattrapage x3
def ratt(xp0, gain, lmoy):
    ecart = CUM[lmoy] - xp0
    if ecart <= 0: return gain
    if 3 * gain <= ecart: return 3 * gain
    return ecart + math.floor(gain - ecart / 3)
r5 = []
for comp, gain in ((30, 2000), (39, 10000)):
    xp0 = CUM[comp]; c = ratt(xp0, gain, 40)
    r5.append({"compagnon_niveau": comp, "xp": xp0, "niveau_moyen_groupe": 40, "xp_gagnee": gain, "xp_creditee": c, "xp_apres": xp0 + c, "niveau_apres": niveau(xp0 + c)})
cas.append({"id": "T05", "regle": "R2 : XP ×3 sous le niveau moyen, ×1 au-delà de l'XP du niveau moyen", "cas": r5,
            "formule": "écart = XP(niveau moyen) − XP ; si 3 × gain ≤ écart : 3 × gain ; sinon écart + ⌊gain − écart / 3⌋"})
# 6. arrivee d'un compagnon
cas.append({"id": "T06", "regle": "R2 : niveau d'arrivée = max(√(L̄² − 670), marché), arrondi au plus proche", "entree": [
    {"niveau_moyen": 40, "jour": 300, "tirage_marche": 0.0}, {"niveau_moyen": 40, "jour": 300, "tirage_marche": 1.0},
    {"niveau_moyen": 20, "jour": 60, "tirage_marche": 0.5}, {"niveau_moyen": 80, "jour": 900, "tirage_marche": 0.2}],
    "attendu": [{"formule": round(math.sqrt(max(0, l * l - 670)), 2), "marche": round((0.5 + 0.5 * t) * normal(j), 2), "niveau": arrivee(l, j, t)}
                for l, j, t in ((40, 300, 0.0), (40, 300, 1.0), (20, 60, 0.5), (80, 900, 0.2))],
    "note": "joueur normal du jour = √(jour / 0,18 + 1), comme auberge.gd"})
# 7. R13 sans compagnon
r13 = []
for Lm, jour in ((40, 192), (60, 432), (100, 1200)):
    xph = math.floor(0.2 * CUM[Lm]); lvln = max(1, math.floor(0.5 * normal(jour + 10)))
    xpn = max(CUM[lvln], xph)
    r13.append({"niveau_mort": Lm, "jour_mort": jour, "xp_mort": CUM[Lm], "heritage_20pct": xph, "niveau_0_5_normal": lvln, "xp_heros": xpn, "niveau_heros": niveau(xpn)})
cas.append({"id": "T07", "regle": "R13 sans compagnon vivant : max(20 % de l'XP du mort, 0,5 × joueur normal au jour d'arrivée)", "cas": r13,
            "repere_regles": "mort au 40 → 25, au 60 → 38, au 100 → 66"})
# 8. R13 avec compagnons : le mort ne compte pas
xph = math.floor(0.2 * CUM[30]); lvl = arrivee(36, 410, 0.0)
cas.append({"id": "T08", "regle": "R13 avec compagnons : le mort n'entre jamais dans L̄", "entree": {"mort": 30, "compagnons_vivants": [34, 38], "jour_mort": 400, "tirage_marche": 0.0},
            "attendu": {"niveau_moyen": 36, "formule": round(math.sqrt(36 * 36 - 670), 2), "marche": round(0.5 * normal(410), 2), "niveau_regle_arrivee (jour 410)": lvl,
                        "heritage_xp": xph, "niveau_heritage": niveau(xph), "niveau_heros": niveau(max(CUM[lvl], xph)),
                        "erreur_a_eviter": "avec le mort dans L̄ = (30 + 34 + 38) / 3 = 34, on trouverait " + str(niveau(max(CUM[arrivee(34, 410, 0.0)], xph)))}})
# 9. resurrection
res = []
for N, xp in ((10, CUM[10]), (50, CUM[50] + (CUM[51] - CUM[50]) // 2), (100, CUM[100])):
    nf = niv_frac(xp); nx = xp_frac(nf * 0.975)
    res.append({"niveau": N, "xp": xp, "prix_po": 500 + 5 * N * N, "niveau_fractionnaire": round(nf, 4), "xp_apres": nx, "niveau_apres": niveau(nx), "pv_au_retour": 1})
cas.append({"id": "T09", "regle": "résurrection 500 + 5 N² po, niveau × 0,975 en gardant la fraction (point 8b, option A)", "cas": res})
# 10. prime, salaire, statut
cas.append({"id": "T10", "regle": "prime max(50 N, 5 N²), à la part max(25 N, ⌊2,5 N²⌋), salaire 3 × 1,06^N po (en pc arrondis)", "attendu": [
    {"niveau": N, "prime_solde": max(50 * N, 5 * N * N), "prime_part": max(25 * N, math.floor(2.5 * N * N)), "salaire_pc_jour": round(300 * 1.06 ** N),
     "passage_part_vers_solde_po": max(50 * N, 5 * N * N) - max(25 * N, math.floor(2.5 * N * N))} for N in (1, 2, 10, 11, 30, 100)]})

cas = [c for c in cas if c["id"] not in ("T07", "T08")]   # R13 caduque (15 dec.)
json.dump({"_statut": "Provisoire (fil [03], 10 décembre). Valeurs attendues des règles Proposées ou Provisoires ; si une règle change, relancer le script.", "cas": cas},
          open(os.path.join(ICI, "cas_de_test_progression.json"), "w"), ensure_ascii=False, indent=1)
for c in cas: print(json.dumps(c, ensure_ascii=False)[:600]); print()
