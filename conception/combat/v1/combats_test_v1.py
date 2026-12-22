"""Fil [02] : 33 combats de test (15 + 8 entrees d'anneau + 10 pouvoirs de monstres) chiffres pour les tests de [06] (GUT). Provisoire.
Chaque combat : groupe, ennemis, regles, graine, et le resultat attendu sur 1000 tirages par sim_combat.py (moteur de reference [02]).
Le moteur de [06] n'utilise pas le meme flux de hasard : on compare des taux, avec une tolerance (3 ecarts-types, au moins 4 points).
Regle de mort : Mort rare (Provisoire, 7 dec.). Lancer : python3 combats_test_v1.py [n]  ->  combats_test_v1.json et .txt"""
import sys, json, math, random, statistics
sys.path.insert(0, "/mnt/project-files/combat")
import sim_combat as S

S.MORT = "rare"
S.FICHES["chef_leger"] = dict(dv=(4, 6, 2), ca=15, att=4, dmg=(1, 8, 2), vit=6, ini=2, xp=100, fp=0.5,  # fiche propre au jeu, gardee en 2024 (+1d4 avec Avantage)
                              kw=dict(nb_att=1, tir=(4, (1, 6, 2), 16), plus_si_av=(1, 4), agile=True, sag=0, jdex=2, chef=True))
HEROS = {"G": ("Guerrier", S.guerrier), "M": ("Magicien", S.magicien), "C": ("Clerc", S.clerc), "R": ("Roublard", S.roublard),
         "D": ("Rôdeur", S.rodeur), "O": ("Occultiste", S.occultiste)}
APP = {"loup": "monstres-loup", "gobelin": "monstres-gobelin", "zombie": "monstres-zombie", "squelette": "monstres-squelette",
       "chef_leger": "monstres-chef-de-bande-gobelin-leger", "araignee": "monstres-araignee-geante", "orc": "monstres-orc",
       "hobgobelin": "monstres-hobgobelin", "ogre": "monstres-ogre", "goule": "monstres-goule", "troll": "monstres-troll",
       "manticore": "monstres-manticore", "hibours": "monstres-hibours-owlbear", "worg": "monstres-worg",
       "jeune_dragon_vert": "monstres-dragon-vert (jeune, FP 8 : variante à créer)", "geant_pierre": "monstres-geant-de-pierre", "goule_achever": "monstres-goule", "ettin": "monstres-ettin", "geant_collines": "monstres-geant-des-collines", "sanglier": "monstres-sanglier", "lion": "monstres-lion", "gnoll_dechaine": "monstres-gnoll", "gobelours": "monstres-gobelours", "loup_garou": "monstres-loup-garou", "harpie": "monstres-harpie", "ombre": "monstres-ombre", "necrophage": "monstres-necrophage-wight", "ankheg": "monstres-ankheg", "cocatrix": "monstres-cocatrix", "ours": "monstres-ours-brun-noir-polaire", "veteran": "monstres-pnj-combattants-garde-bandit-chef-bandit-chevalier- (vétéran)", "gnoll": "monstres-gnoll"}

TESTS = [  # (id, titre, heros, niveau D&D, ennemis, ce que le test verifie)
    ("T01", "J1 : guerrier seul contre un loup", "G", 1, [("loup", 1)], "attaque de base, Second souffle, Morsure qui renverse (2024 : à terre sans sauvegarde)"),
    ("T02", "J1 : guerrier seul contre un gobelin", "G", 1, [("gobelin", 1)], "tireur qui recule, Fuite agile, tir au contact avec désavantage"),
    ("T03", "J1 : magicien seul contre un zombie", "M", 1, [("zombie", 1)], "Ténacité des morts-vivants, Projectile magique, Bouclier"),
    ("T04", "Donjon J1 : guerrier contre le chef de bande", "G", 1, [("chef_leger", 1)], "chef (moral au chef), tir puis contact"),
    ("T05", "Roublard seul contre deux loups", "R", 1, [("loup", 2)], "Attaque sournoise, Tactique de meute, à terre"),
    ("T06", "Rôdeur seul contre deux gobelins", "D", 1, [("gobelin", 2)], "Marque du chasseur (Ennemi juré), duel de tireurs"),
    ("T07", "Occultiste seul contre deux squelettes", "O", 2, [("squelette", 2)], "Maléfice sur emplacement de pacte, concentration, morts-vivants sans peur"),
    ("T08", "Groupe de 4 contre six gobelins", "GMCR", 1, [("gobelin", 6)], "Sommeil, Mains brûlantes, Mot de guérison, moral à la moitié ; gobelin 2024 : +1d4 avec Avantage"),
    ("T09", "Groupe mixte contre une araignée géante et deux loups", "GCDO", 1, [("araignee", 1), ("loup", 2)], "Toile (recharge 5-6, 2024 : JS Dex DD 13), Morsure +2d6 poison, entravé"),
    ("T10", "Entrée de l'anneau 2 : duo D&D 2 contre trois orcs", "GC", 2, [("orc", 3)], "groupe prévu pour 4 héros D&D 3 ; Agressif (charge), Fougue"),
    ("T11", "Duo contre trois goules", "GC", 2, [("goule", 3)], "2024 : Griffe paralysante (Con DD 10) puis deux Morsures +1d6 nécrotiques sur la cible paralysée ; goule sans « achever » (décision du 14 déc.)"),
    ("T12", "Groupe de 4 contre deux ogres et deux hobgobelins", "GMCR", 2, [("ogre", 2), ("hobgobelin", 2)], "hobgobelin 2024 : Tactique de meute, arc long +3d4 poison ; chef qui tombe, moral"),
    ("T13", "Guerrier et magicien contre un troll", "GM", 5, [("troll", 1)], "régénération bloquée par les dégâts du mage, Boule de feu"),
    ("T14", "Entrée de l'anneau 6 : duo D&D 10 contre deux géants de pierre", "GM", 10, [("geant_pierre", 2)], "groupe prévu pour 4 héros D&D 11 ; tir de rochers, Cône de froid"),
    ("T15", "Guerrier et clerc contre un jeune dragon vert", "GC", 10, [("jeune_dragon_vert", 1)], "souffle en recharge 5-6, Esprits gardiens, Second souffle"),
    # Entrees d'anneau (demande de [00], 10 dec.) : groupe prevu pour 4 heros D&D 2p-1, joueur entrant D&D 2p-2
    ("T16", "Entrée de l'anneau 2 : duo D&D 2 contre trois worgs", "GM", 2, [("worg", 3)], "anneau 2, groupe moyen ; meute, à terre"),
    ("T17", "Entrée de l'anneau 2 : trio D&D 2 contre six loups", "GCR", 2, [("loup", 6)], "anneau 2, groupe moyen ; meute nombreuse"),
    ("T18", "Entrée de l'anneau 3 : duo D&D 4 contre trois ogres", "GM", 4, [("ogre", 3)], "anneau 3 ; niveau D&D 4 sans Attaque supplémentaire ni sorts de niveau 3"),
    ("T19", "Entrée de l'anneau 3 : trio D&D 4 contre deux hibours", "GMC", 4, [("hibours", 2)], "anneau 3, groupe moyen ; multiattaque"),
    ("T20", "Entrée de l'anneau 4 : duo D&D 6 contre deux ettins", "GC", 6, [("ettin", 2)], "anneau 4, groupe moyen ; Esprits gardiens, Attaque supplémentaire"),
    ("T21", "Entrée de l'anneau 4 : trio D&D 6 contre un géant de pierre", "GMC", 6, [("geant_pierre", 1)], "anneau 4, groupe moyen ; rochers à distance"),
    ("T22", "Entrée de l'anneau 5 : duo D&D 8 contre deux géants des collines", "GM", 8, [("geant_collines", 2)], "anneau 5, groupe moyen ; Boule de feu"),
    ("T23", "Entrée de l'anneau 5 : trio D&D 8 contre un jeune dragon vert et un ogre", "GCR", 8, [("jeune_dragon_vert", 1), ("ogre", 1)], "anneau 5, groupe difficile ; souffle"),
    # Pouvoirs des monstres FP 5 et moins (14 dec.)
    ("T24", "Guerrier D&D 1 contre deux sangliers", "G", 1, [("sanglier", 2)], "2024 : après 4 cases, +1d6 et à terre sans sauvegarde ; Fureur du péril (Avantage En péril)"),
    ("T25", "Duo D&D 2 contre deux lions", "GC", 2, [("lion", 2)], "2024 : deux Saignées, Tactique de meute (Rugissement non simulé)"),
    ("T26", "Duo D&D 2 contre trois gnolls déchaînés", "GM", 2, [("gnoll_dechaine", 3)], "2024 : Déchaînement 1/jour, demi-déplacement et Saignée après des dégâts à un héros déjà En péril"),
    ("T27", "Duo D&D 2 contre deux gobelours", "GC", 2, [("gobelours", 2)], "2024 : Empoignade 2d6+2, Marteau léger 3d4+2 (lien d'empoignade non simulé)"),
    ("T28", "Groupe de 4 D&D 2 contre un loup-garou", "GMCR", 2, [("loup_garou", 1)], "2024 : plus d'immunité aux armes ordinaires ; deux Éraflures, Tactique de meute"),
    ("T29", "Trio D&D 2 contre deux harpies", "GCR", 2, [("harpie", 2)], "Chant envoûtant (Sag DD 11) : héros charmés qui marchent vers la harpie"),
    ("T30", "Duo D&D 2 contre trois ombres", "GM", 2, [("ombre", 3)], "Drain de Force (Mort rare : à terre et stable à Force 0), résistance au feu (2024 : plus de résistance aux armes ordinaires)"),
    ("T31", "Duo D&D 2 contre un nécrophage", "GC", 2, [("necrophage", 1)], "Absorption de vie (Con DD 13, PV max réduits), armes +1d8 nécrotiques (2024 : plus de résistance aux armes ordinaires)"),
    ("T32", "Trio D&D 2 contre un ankheg", "GMC", 2, [("ankheg", 1)], "Aspersion acide (ligne 6 cases, recharge 6, 2024 : Dex DD 12, 4d6), Morsure +1d6 acide"),
    ("T33", "Duo D&D 1 contre deux cocatrix", "GC", 1, [("cocatrix", 2)], "Morsure pétrifiante : entravé puis pétrifié (Con DD 11 deux fois)"),
]

# Paquetage et capacites de la reference (reponse a [06], 14 dec.) : le moteur doit equiper les heros ainsi pour ces tests.
PAQUETAGE = {"G": "épée longue + bouclier (Défense), Second souffle ; Fougue dès D&D 2",
             "M": "bâton, Armure du mage lancée avant ; Trait de feu, Projectile magique, Sommeil, Mains brûlantes, Bouclier ; Boule de feu dès D&D 5, Cône de froid D&D 10",
             "C": "masse, armure lourde, bouclier ; Mot de guérison ; Esprits gardiens dès D&D 5",
             "R": "arc court, reste à distance (archer) ; Ruse dès D&D 2 (pas au niveau 1) ; Esquive instinctive dès D&D 5",
             "D": "arc long, archer ; Marque du chasseur (2 lancers gratuits d'Ennemi juré) ; style Archerie dès D&D 2",
             "O": "Décharge occulte (24 cases) ; Maléfice sur emplacement de pacte (connu dès le niveau 1) ; Décharge améliorée dès D&D 2"}
# Cas qui dependent de sorts ou capacites pas encore codes dans le moteur de [06] : a marquer "en attente" plutot qu'elargir la tolerance.
ATTEND = {"T13": "Boule de feu (Magicien D&D 5)", "T14": "Cône de froid, Boule de feu (D&D 10)", "T15": "Esprits gardiens (Clerc D&D 10)",
          "T18": "héros D&D 4 complets", "T19": "héros D&D 4 complets", "T20": "Esprits gardiens, Attaque supplémentaire (D&D 6)",
          "T21": "Boule de feu, Esprits gardiens (D&D 6)", "T22": "Boule de feu (D&D 8)", "T23": "Esprits gardiens, sournoise 4d6 (D&D 8)"}

def jouer_test(h, niv, compo, graine, n):
    rng = random.Random(graine)
    v = d = nul = renc_mort = 0; pv, rounds = [], []
    for _ in range(n):
        heros = [HEROS[c][1](niv) for c in h]
        c = S.Combat(heros, [m for nom, k in compo for m in S.M(rng, nom, k)], rng)
        r = c.jouer()
        v += r == "victoire"; d += r == "defaite"; nul += r == "nul"
        for x in heros:                          # Mort rare : les tombes sont stabilises apres le combat
            if x.pv <= 0 and not x.mort: x.stable = True
        renc_mort += any(x.mort for x in heros)
        if r == "victoire": pv.append(sum(max(0, x.pv) for x in heros) / sum(x.pvmax for x in heros))
        rounds.append(c.rounds)
    return dict(victoire=v / n, defaite=d / n, nul=nul / n, rencontres_avec_mort_pour_1000=1000 * renc_mort / n,
                pv_restants_si_victoire=statistics.mean(pv) if pv else 0, rounds_moyens=statistics.mean(rounds))

def tol(p, n):
    return max(0.04, 3 * math.sqrt(max(p * (1 - p), 0.0025) / n))

def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    out, lignes = [], [f"{len(TESTS)} combats de test ({n} tirages chacun, Mort rare). Tolérance victoire = 3 écarts-types, au moins 4 points.",
                       f"{'id':4} {'titre':55} {'jauge':>5} {'vict.':>6} {'tol.':>5} {'déf.':>5} {'morts/1000':>10} {'PV rest.':>8} {'rounds':>6}"]
    for i, (tid, titre, h, niv, compo, verifie) in enumerate(TESTS):
        graine = 1000 + i
        r = jouer_test(h, niv, compo, graine, n)
        nivj = niv
        jg = S.jauge(nivj, len(h), compo)
        t = tol(r["victoire"], n)
        out.append({
            "id": tid, "titre": titre, "verifie": verifie,
            "groupe": [{"classe": HEROS[c][0], "niveau_dnd": niv, "niveau_de_jeu": 1 if niv == 1 else 5 * niv, "paquetage": PAQUETAGE[c]} for c in h],
            "ennemis": [{"fiche": APP[nom], "nombre": k, "stats_sim": {kk: vv for kk, vv in S.FICHES[nom].items() if kk != "kw"}} for nom, k in compo],
            "regles": {"mort": "rare", "plan": "30 x 30 cases vides, départ à 12 cases", "initiative": "monstres identiques groupés"},
            "en_attente_de": ATTEND.get(tid),
            "graine_sim": graine, "tirages": n, "jauge": round(jg, 2), "bande_jauge": S.bande(jg),
            "attendu": {k: round(v, 3) for k, v in r.items()},
            "tolerance": {"victoire": round(t, 3), "rounds_moyens": "±15 %", "pv_restants_si_victoire": "±0,05",
                          "rencontres_avec_mort_pour_1000": "au plus 5 si attendu < 1, sinon ±50 %"}})
        lignes.append(f"{tid:4} {titre:55} {jg:5.2f} {r['victoire']:6.1%} {t:5.1%} {r['defaite']:5.1%} "
                      f"{r['rencontres_avec_mort_pour_1000']:10.1f} {r['pv_restants_si_victoire']:8.0%} {r['rounds_moyens']:6.2f}")
    doc = {"fil": "[02] Combat", "statut": "Provisoire (fiches D&D 2024 du SRD 5.2.1, Validé 14 déc. ; jauge 2024 Proposée ; Mort rare Provisoire)",
           "moteur_reference": "combat/sim_combat.py (graines fixes, reproductible)",
           "niveau_de_jeu": "Fin de rang (5 × niveau D&D ; 1 pour J1) : tous les PV du rang versés, comme les héros de la référence (réponse à [06], 14 déc.).",
           "note": "Héros : chiffres de sim_combat.py (guerrier, magicien, clerc, roublard, rodeur, occultiste, heros_haut). "
                   "Le moteur de [06] compte les abris et le terrain ; ces tests se jouent sur un plan vide pour rester comparables. "
                   "Un écart hors tolérance signale soit un bug, soit une règle codée autrement : me le signaler avec le test.",
           "combats": out}
    json.dump(doc, open("/mnt/project-files/combat/v1/combats_test_v1.json", "w"), ensure_ascii=False, indent=1)
    open("/mnt/project-files/combat/v1/combats_test_v1.txt", "w").write("\n".join(lignes) + "\n")
    print("\n".join(lignes))

if __name__ == "__main__":
    main()
