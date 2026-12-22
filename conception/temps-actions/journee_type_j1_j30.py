"""[01] Journée type des jours 1 à 30 du joueur normal, comparée au code (PR #1 à #13).

Modèle de ressources de sim_cadence.py (le même qui a servi à vérifier la cadence) :
réserve du groupe 1,0 ; rencontre moyenne 1/6, difficile 1/4 (40 % de difficiles), soit 0,2 en
moyenne ; repos court +0,10, moyen +0,25, long = tout (effets des Règles du jeu) ; la nuit ne rend rien.
Code actuel : OrdreSeReposer ne rend que la mana ; seul le gain de PV max d'un passage de niveau
revient (environ 1/L de la réserve par niveau gagné).
Joueur normal : niveau L au jour d = racine(0,67 d / 0,12 + 1) (Progression) ;
niveau par les rencontres = racine(rencontres / 1,3 / 0,12 + 1).
Usage : python3 journee_type_j1_j30.py
"""
import math

COUT = 0.6 * (1 / 6) + 0.4 * (1 / 4)       # 0,2 par rencontre
REPOS = {"court": 0.10, "moyen": 0.25}

# (jour, type, anneau, rencontres, ce que fait le joueur)
# types : Q quête, A aventure, V ville + repos long, T voyage, C repos long au camp
PLAN = [
    (1, "Q", 1, 1, "Ville : quête, compagnon, rations ×12 (gratuit). 4 marches vers l'est ; 1 loup à 3 cases ; camp caché."),
    (2, "Q", 1, 1, "Fouille de la forêt, donjon caché trouvé (action 3) ; 1 combat d'errant ; camp caché."),
    (3, "Q", 1, 2, "Donjon : salle 1 (2 gobelins), repos court, chef de bande, fouille et sortie."),
    (4, "Q", 1, 0, "Retour en 2 marches, quête rendue (XP 0,25 × niveau), 2 actions → repos moyen."),
    (5, "V", 1, 0, "Ville : repos long à l'auberge, ordres de la ville, marchand, vente du butin."),
    (6, "A", 1, 1, "Exploration de l'anneau 1 (nord) : 3 marches, 1 combat, repos court."),
    (7, "A", 1, 2, "2 marches, 2 combats (dont un repaire)."),
    (8, "A", 1, 1, "Retour vers la ville, 1 combat, repos court. Marchand : semaine 2."),
    (9, "V", 1, 0, "Ville : repos long, construction, recrutement éventuel."),
    (10, "A", 1, 1, "Anneau 1 (ouest)."), (11, "A", 1, 2, "Anneau 1, repaire."), (12, "A", 1, 1, "Retour."),
    (13, "V", 1, 0, "Ville : repos long."),
    (14, "A", 1, 1, "Anneau 1 (sud)."), (15, "A", 1, 2, "Anneau 1."), (16, "A", 1, 1, "Retour. Marchand : semaine 3."),
    (17, "V", 1, 0, "Ville : repos long, achats pour une sortie de 6 jours."),
    (18, "T", 2, 1, "Voyage vers l'anneau 2 (8 cases), 1 combat en route ; camp."),
    (19, "A", 2, 1, "Anneau 2."), (20, "A", 2, 2, "Anneau 2."),
    (21, "C", 2, 0, "Repos long au camp (4 actions), test de nuit."),
    (22, "A", 2, 1, "Anneau 2. Marchand : semaine 4."),
    (23, "T", 2, 1, "Voyage de retour, 1 combat en route."),
    (24, "V", 1, 0, "Ville : repos long, vente, ordres."),
    (25, "T", 2, 1, "Voyage vers l'anneau 2 (autre direction)."),
    (26, "A", 2, 1, "Anneau 2."), (27, "A", 2, 2, "Anneau 2."),
    (28, "C", 2, 0, "Repos long au camp."),
    (29, "A", 2, 1, "Anneau 2. Marchand : semaine 5."),
    (30, "T", 1, 0, "Retour en ville. Aube du jour 31 : fin du mois 1 (population, saison inchangée)."),
]


def niveau_normal(d):
    return math.sqrt(0.67 * d / 0.12 + 1)


def niveau_rencontres(n):
    return math.sqrt(n / 1.3 / 0.12 + 1)


def repos_du_jour(t, e):
    """Repos pris avec les actions libres : 2 marches + e rencontres, le reste en repos."""
    if t in ("V", "C"):
        return "long"
    if t == "T":
        return None
    libres = 4 - 2 - e
    return {1: "court", 2: "moyen"}.get(libres)


def simuler():
    regles, code = 1.0, 1.0
    n = 0
    niv_avant = 1.0
    lignes = []
    ko = None
    for d, t, anneau, e, quoi in PLAN:
        n += e
        regles -= e * COUT
        code -= e * COUT
        niv = niveau_rencontres(n)
        # passage de niveau : le gain de PV max revient (code et règles)
        gain = sum(1 / L for L in range(int(niv_avant) + 1, int(niv) + 1))
        code = min(1.0, code + gain)
        niv_avant = niv
        r = repos_du_jour(t, e)
        if r == "long":
            regles = 1.0
        elif r:
            regles = min(1.0, regles + REPOS[r])
        if code < 0.2 and ko is None:
            ko = d
        lignes.append((d, t, anneau, e, n, round(0.87 * d, 1), niv, niveau_normal(d), r or "-", regles, code, quoi))
    return lignes, ko


if __name__ == "__main__":
    lignes, ko = simuler()
    print("jour type anneau renc cumul cible(0,87/j) niv.renc niv.normal repos  réserve(règles) réserve(code)")
    for d, t, a, e, n, c, nr, nn, r, rr, rc, _ in lignes:
        print(f"{d:>4} {t:>4} {a:>6} {e:>4} {n:>5} {c:>12} {nr:>8.1f} {nn:>10.1f} {r:>6} {rr:>15.2f} {rc:>13.2f}")
    print(f"\nCode actuel : réserve sous 0,2 (groupe hors d'état de se battre) au jour {ko}.")
    print(f"Plus basse réserve avec les règles : {min(l[9] for l in lignes):.2f}")
