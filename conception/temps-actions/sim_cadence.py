"""Fil [01] - Verification de la cadence des rencontres (Provisoire).

Simule un groupe qui joue en "aventurier" sur une carte hexagonale ou chaque
rencontre est un groupe de monstres pose sur une case (jeton), comme le veut
le modele sans respawn. Regles testees (doc "Temps, actions et boucle de jeu") :
  - 4 actions par jour ; marcher = 2 points de mouvement par action ;
    case normale 1 point, terrain difficile 2 points (D&D).
  - Une rencontre consomme l'action en cours.
  - Vision 2 cases ; un jeton dans la vision est repere avec une chance
    P_REPERE (Perception passive contre Discretion), sinon il surprend le
    groupe quand celui-ci entre dans sa case.
  - 1/3 des jetons sont errants : a l'aube, ils bougent d'une case.
  - AGRESSIFS (part des jetons) : a la fin de chaque action, un jeton agressif
    a 1 case du groupe vient a lui avec une chance de 50 %.
  - Ressources : reserve 1,0 ; une rencontre moyenne coute 1/6 (journee D&D
    d'environ 6 rencontres) ; repos court +0,10 ; repos moyen +0,25 ;
    repos long = tout ; la nuit ne rend rien.
Usage : python3 sim_cadence.py
"""
import random

DIRS = [(1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)]
RAYON = 30
VISION = 2
P_DIFFICILE = 0.4
P_REPERE = 0.7
COUT_RENCONTRE = 1 / 6
REPOS_COURT, REPOS_MOYEN = 0.10, 0.25
AGRESSIFS = 0.0


def dist(a, b):
    dq, dr = a[0] - b[0], a[1] - b[1]
    return (abs(dq) + abs(dr) + abs(dq + dr)) // 2


def cases(rayon):
    return [(q, r) for q in range(-rayon, rayon + 1) for r in range(-rayon, rayon + 1)
            if dist((q, r), (0, 0)) <= rayon]


def cases_autour(p, r=None):
    r = VISION if r is None else r
    return [(p[0] + q, p[1] + s) for q in range(-r, r + 1) for s in range(-r, r + 1)
            if dist((q, s), (0, 0)) <= r]


def simuler(densite, politique, jours=120, graine=1, vision=2):
    global VISION
    VISION = vision
    rng = random.Random(graine)
    toutes = cases(RAYON)
    cout = {c: (2 if rng.random() < P_DIFFICILE else 1) for c in toutes}
    jetons = {}
    for c in toutes:
        if c != (0, 0) and rng.random() < densite:
            jetons[c] = rng.random() < 1 / 3  # True = errant
    pos, reserve, connus = (0, 0), 1.0, set()
    rencontres, actions_marche = 0, 0

    vus = set()

    def voir():
        for c in cases_autour(pos):
            vus.add(c)
        for c in list(jetons):
            if dist(c, pos) <= VISION and c not in connus and rng.random() < P_REPERE:
                connus.add(c)

    def remplacer(c):
        # le stock local baisse : on recree un jeton loin (nouveau territoire)
        del jetons[c]
        connus.discard(c)
        while True:
            n = rng.choice(toutes)
            if dist(n, pos) > 8 and n not in jetons:
                jetons[n] = rng.random() < 1 / 3
                return

    def pas_vers(cible):
        best = min(DIRS, key=lambda d: dist((pos[0] + d[0], pos[1] + d[1]), cible))
        return (pos[0] + best[0], pos[1] + best[1])

    cible_exploration = None
    for jour in range(jours):
        # aube : les errants bougent
        for c, errant in list(jetons.items()):
            if errant and rng.random() < 0.5:
                d = rng.choice(DIRS)
                n = (c[0] + d[0], c[1] + d[1])
                if n in cout and n not in jetons and n != pos:
                    del jetons[c]
                    jetons[n] = True
                    if c in connus:
                        connus.discard(c)
                        connus.add(n)
        if politique == "progression" and reserve < COUT_RENCONTRE * 0.99:
            reserve = 1.0  # repos long : la journee entiere
            continue
        actions, points = 4, 0.0
        while actions > 0:
            voir()
            if pos in jetons:  # rencontre sur place
                rencontres += 1
                reserve -= COUT_RENCONTRE
                remplacer(pos)
                actions -= 1
                if reserve < COUT_RENCONTRE * 0.99:
                    if politique == "progression":
                        break
                    if actions >= 2:
                        reserve = min(1.0, reserve + REPOS_MOYEN)
                        actions -= 2
                    elif actions == 1:
                        reserve = min(1.0, reserve + REPOS_COURT)
                        actions -= 1
                continue
            if politique == "progression" and reserve < COUT_RENCONTRE * 0.99:
                break
            # marcher : vers le jeton connu le plus proche, sinon explorer
            if connus:
                cible = min(connus, key=lambda c: dist(c, pos))
            else:
                if cible_exploration is None or cible_exploration in vus:
                    inconnues = [c for c in toutes if c not in vus]
                    cible_exploration = (min(inconnues, key=lambda c: dist(c, pos))
                                         if inconnues else rng.choice(toutes))
                cible = cible_exploration
            actions -= 1
            actions_marche += 1
            points += 2
            while True:
                n = pas_vers(cible)
                if n not in cout or cout[n] > points:
                    break
                points -= cout[n]
                pos = n
                if pos in jetons:  # surprise ou arrivee : l'action s'arrete la
                    break
                voir()
            points = 0.0 if pos in jetons else points
            if pos not in jetons and AGRESSIFS > 0:
                for c in list(jetons):
                    if dist(c, pos) == 1 and rng.random() < AGRESSIFS * 0.5:
                        errant = jetons.pop(c)
                        connus.discard(c)
                        jetons[pos] = errant
                        break
        # fin de journee : la nuit ne rend rien
    return rencontres / jours, actions_marche / max(rencontres, 1)



def simuler_mixte(densite_totale, part_structures=2 / 3, groupes_par_structure=3.5,
                  jours=120, graine=1, vision=2, p_entree_vue=0.6, approche=True):
    """Modele [05] (5.6) : 2/3 des groupes en repaires dans des structures
    (3 a 6 salles, en moyenne 3,5 groupes), 1/3 errants en plein air.
    Une rencontre dans une structure ne demande aucune marche."""
    rng = random.Random(graine)
    toutes = cases(RAYON)
    cout = {c: (2 if rng.random() < P_DIFFICILE else 1) for c in toutes}
    d_struct = densite_totale * part_structures / groupes_par_structure
    d_err = densite_totale * (1 - part_structures)
    structs, errants = {}, set()

    def nb_groupes():
        return max(1, round(rng.gauss(groupes_par_structure, 1)))

    for c in toutes:
        if c == (0, 0):
            continue
        if rng.random() < d_struct:
            structs[c] = nb_groupes()
        elif rng.random() < d_err:
            errants.add(c)
    pos, reserve, connus, vus = (0, 0), 1.0, set(), set()
    rencontres, marches = 0, 0
    cible_expl = None

    def voir():
        for c in cases_autour(pos, vision):
            vus.add(c)
        for c in list(structs) + list(errants):
            if dist(c, pos) <= vision and c not in connus:
                p = p_entree_vue if c in structs else P_REPERE
                if rng.random() < p:
                    connus.add(c)

    def loin():
        while True:
            n = rng.choice(toutes)
            if dist(n, pos) > 8 and n not in structs and n not in errants:
                return n

    for jour in range(jours):
        for c in list(errants):
            if rng.random() < 0.5:
                d = rng.choice(DIRS)
                n = (c[0] + d[0], c[1] + d[1])
                if n in cout and n not in errants and n not in structs and n != pos:
                    errants.discard(c)
                    errants.add(n)
                    if c in connus:
                        connus.discard(c)
                        connus.add(n)
        if reserve < COUT_RENCONTRE * 0.99:
            reserve = 1.0
            continue
        actions, points = 4, 0.0
        while actions > 0:
            vide = reserve < COUT_RENCONTRE * 0.99
            if vide and not approche:
                break
            voir()
            if (pos in structs or pos in errants) and not vide:
                rencontres += 1
                reserve -= COUT_RENCONTRE
                actions -= 1
                if pos in structs:
                    structs[pos] -= 1
                    if structs[pos] == 0:
                        del structs[pos]
                        connus.discard(pos)
                        structs[loin()] = nb_groupes()
                else:
                    errants.discard(pos)
                    connus.discard(pos)
                    errants.add(loin())
                continue
            if connus:
                cible = min(connus, key=lambda c: dist(c, pos))
            else:
                if cible_expl is None or cible_expl in vus:
                    inc = [c for c in toutes if c not in vus]
                    cible_expl = min(inc, key=lambda c: dist(c, pos)) if inc else rng.choice(toutes)
                cible = cible_expl
            actions -= 1
            marches += 1
            points += 2
            while True:
                best = min(DIRS, key=lambda d: dist((pos[0] + d[0], pos[1] + d[1]), cible))
                n = (pos[0] + best[0], pos[1] + best[1])
                if n not in cout or cout[n] > points:
                    break
                if vide and (n in structs or n in errants or dist(pos, cible) <= 1):
                    actions = 0  # reserve vide : on s'arrete pres de la cible
                    break
                points -= cout[n]
                pos = n
                if pos in structs or pos in errants:
                    break
                voir()
    return rencontres / jours, marches / max(rencontres, 1)


if __name__ == "__main__":
    global_aggr = (0.0, 0.4)
    print("Politique Progression : on enchaine jusqu'a vider la reserve, puis un jour de repos long.")
    print("agressifs  vision  densite (jetons/case)  rencontres/tour  marches/rencontre")
    for ag in global_aggr:
        AGRESSIFS = ag
        for vision in (2, 3):
            for densite in (1 / 8.5, 1 / 5, 1 / 3):
                res = [simuler(densite, "progression", graine=g, vision=vision) for g in range(12)]
                rt = sum(r[0] for r in res) / len(res)
                mr = sum(r[1] for r in res) / len(res)
                print(f"{ag:>6.0%}    {vision:>4}    {densite:>8.3f}              {rt:>6.2f}           {mr:>5.2f}")
    # Donjon : aucune marche entre deux rencontres
    # jour 1 : 4 rencontres ; jour 2 : 2 rencontres puis reserve vide ; jour 3 : repos long
    print("Donjon (0 marche par rencontre) : 6 rencontres en 3 jours = 2,00 par tour (plafond)")
    # Formule de cycle : 6 rencontres par reserve, m marches par rencontre,
    # puis 1 jour de repos long. cadence = 6 / ((6 + 6 m) / 4 + 1)
    print()
    print("Melange structures / plein air (m plein air = 1,9 ; acces a un donjon = 0,6 marche par rencontre)")
    print("part en structures   marches/rencontre   cadence (formule)")
    for f in (0.0, 1 / 3, 0.5, 0.6, 2 / 3, 0.75):
        m = f * 0.6 + (1 - f) * 1.9
        print(f"{f:>10.0%}           {m:>6.2f}             {6 / ((6 + 6 * m) / 4 + 1):>5.2f}")

    print()
    print("Modele de population [05] (5.6) : 2/3 en structures de 3 a 6 salles, 1/3 errants")
    print("Le groupe qui a vide sa reserve finit sa journee en marchant vers la cible suivante (approche).")
    print("densite totale  vision  approche  rencontres/tour  marches/rencontre")
    for dens in (0.12, 0.17, 0.20):
        for vision in (2, 3):
            for appr in (False, True):
                res = [simuler_mixte(dens, graine=g, vision=vision, approche=appr) for g in range(12)]
                rt = sum(r[0] for r in res) / len(res)
                mr = sum(r[1] for r in res) / len(res)
                print(f"{dens:>10.2f}       {vision:>4}    {str(appr):<8}  {rt:>6.2f}           {mr:>5.2f}")

    # Anneaux 9 et 10 avec les monstres D4 (FP 12 a 20, souvent solitaires) :
    # repaires de 1,5 groupe, 60 % de terrain difficile (montagnes), grands toujours vus.
    print()
    print("Anneaux 9-10 (D4) : solitaires, montagnes, grands toujours vus, vision 3")
    P_DIFFICILE, P_REPERE = 0.6, 1.0
    for dens in (0.10, 0.15, 0.20):
        res = [simuler_mixte(dens, groupes_par_structure=1.5, graine=g, vision=3, p_entree_vue=1.0)
               for g in range(12)]
        print(f"densite {dens:.2f} : {sum(r[0] for r in res) / len(res):.2f} rencontre par tour")
