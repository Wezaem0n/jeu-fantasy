"""Fil [02] : recettes d'effets des capacites des classes V1 utiles en combat (D&D 2024 sauf mention), Provisoire.
Second souffle, Fougue et Style de combat sont dans recettes_j1.json. Lancer : python3 recettes_v1_capacites.py"""
import json, sys
sys.path.insert(0, "/mnt/project-files/combat/v1")
from recettes_v1_sorts import D, dur, deg, mod, etat, decl, sv, numeroter
R = {}
def C(slug, effets, **k): R[slug] = dict(k, effets=effets)
PERM = dur("permanent")
C("incantation-emplacements-de-sorts", [dict(brique="ressource", quand="toujours", ressource="mana", quantite="table mana_par_niveau de [03]", recharge="repos_long")])
C("attaque-supplementaire", [dict(brique="ressource", quand="toujours", ressource="attaque", quantite=1, condition=["action_attaquer"],
                                  par_niveau={"guerrier": {"11": 2, "20": 3}}, compte="attaques en plus de la premiere (guerrier : 2 au niveau 5, 3 au 11, 4 au 20)")])
C("renvoi-des-morts-vivants", [dict(brique="zone", quand="toujours", forme="aura", taille=6, duree=dur("instantane"), filtre="morts-vivants",
                                    a_l_apparition=[etat("etats-effraye", dur("rounds", 10), "si_echec", sauvegarde=sv("sagesse"),
                                                         effets_etat=[etat("etats-neutralise", dur("rounds", 10)), "doit_s_eloigner"], fin_si=["degats_subis"])])],
  cout="1 conduit divin")
C("destruction-des-morts-vivants", [decl("renvoi_rate", [dict(brique="degats", des="mod_sagesse x d8 (minimum 1d8)", type="radiant", ne_met_pas_fin_au_renvoi=True)], ["cible_mort_vivant"])],
  niveau_dnd=5, note="Calcination de Mort-vivant (D&D 2024).")
C("conduit-divin", [dict(brique="ressource", quand="toujours", ressource="charge", quantite=2, par_niveau={"6": 3, "18": 4},
                         recharge={"repos_court": 1, "repos_long": "toutes"}),
                    dict(brique="choix", quand="toujours", options={
                        "renvoi": ["capacites-renvoi-des-morts-vivants"],
                        "etincelle_divine": [dict(brique="choix_cible", portee=6, effets=[
                            dict(brique="soin", des=D(1, 8), plus="mod_sagesse", cible="allie"),
                            deg(1, 8, "radiant_ou_necrotique", sauvegarde=sv("constitution"), moitie_si_reussite=True, bonus="mod_sagesse", cible="ennemi")],
                            montee={"7": D(2, 8), "13": D(3, 8), "18": D(4, 8)})]})], note="D&D 2024 : Etincelle divine ajoutee aux options.")
C("indomptable", [decl("sauvegarde_ratee", [dict(brique="relance", bonus="niveau_dnd_guerrier")])], utilisations={"9": 1, "13": 2, "17": 3}, recharge="repos_long")
C("restauration-arcanique", [dict(brique="ressource", quand="repos_court", ressource="mana", quantite="emplacements dont le total vaut la moitie du niveau D&D (arrondi au-dessus), aucun de niveau 6+",
                                  recharge="repos_long", utilisations=1)])
C("maitrise-des-sorts", [mod("Maitrise des sorts", "sorts_sans_mana", ["un sort de niveau 1", "un sort de niveau 2"], PERM)])
C("sorts-de-predilection", [mod("Sorts de predilection", "sorts_sans_mana_1_fois", ["deux sorts de niveau 3"], PERM)], recharge="repos_court")
C("evasion", [mod("Evasion", "sauvegarde_dexterite_moitie", {"reussite": 0, "echec": 0.5}, PERM, condition=["pas_neutralise"])])
C("faveur-de-pacte-lame-chaine-grimoire", [dict(brique="choix", quand="toujours", options={
    "lame": [dict(brique="action_accordee", action="invoquer_arme_de_pacte", type_action="action_bonus", effets=[mod("Arme de pacte", "carac_attaque", "charisme", dur("repos_court"))])],
    "chaine": [dict(brique="invocation", fiche="familier special (diablotin, quasit, sprite, pseudodragon)", duree=dur("dissipation"), peut_attaquer="reaction_de_l_occultiste")],
    "grimoire": [mod("Grimoire", "tours_de_magie_supplementaires", 3, PERM)]})], note="D&D 2014 ; en 2024 ce sont des manifestations occultes.")
C("manifestations-occultes-invocations", [dict(brique="choix_multiple", quand="toujours", options={
    "decharge_amelioree": [mod("Decharge amelioree", "degats_sort", "+mod_charisme", PERM, filtre=["decharge_occulte"])],
    "decharge_repoussante": [decl("attaque_touchee", [dict(brique="deplacement", mode="pousser", cases=2)], ["sort:decharge_occulte"])],
    "armure_d_ombres": [mod("Armure d'ombres", "sort_a_volonte", "sorts-armure-de-mage", PERM)],
    "regard_du_diable": [mod("Regard du diable", "vision_dans_le_noir_magique", 24, PERM)]})], note="Liste reduite aux manifestations utiles au combat de la V1.")
C("magie-de-pacte", [dict(brique="ressource", quand="toujours", ressource="mana", quantite="emplacements de pacte, tous au plus haut niveau", recharge="repos_court")])
C("arcanum-mystique", [mod("Arcanum", "sort_sans_mana_1_fois", "un sort de niveau 6 (7 au 13, 8 au 15, 9 au 17)", PERM)], recharge="repos_long")
C("maitre-de-l-occulte", [dict(brique="ressource", quand="toujours", ressource="mana", quantite="tous les emplacements de pacte")], recharge="repos_long", type_action="action")
C("attaque-sournoise", [decl("attaque_touchee", [dict(brique="degats", des="ceil(niveau_dnd/2) d6", type="comme_arme")],
                             ["arme_finesse_ou_distance", "avantage_ou_allie_au_contact_cible", "pas_de_desavantage"], "1_par_tour")])
C("insaisissable", [mod("Insaisissable", "pas_d_avantage_contre", True, PERM, condition=["pas_neutralise"])])
C("ruse", [dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["foncer", "se_desengager", "se_cacher"])])
C("coup-de-chance", [decl("jet_d20_rate", [dict(brique="resultat_force", valeur=20)], ["test_d20_quelconque"])], recharge="repos_court_ou_long")
C("esquive-instinctive", [decl("je_suis_touche", [mod("Esquive instinctive", "degats_recus_mult", 0.5, dur("instantane"))], ["attaquant_vu"], "1_par_round")], type_action="reaction")
C("ennemi-jure", [mod("Ennemi jure", "sort_sans_mana", "sorts-marque-du-chasseur", PERM)], utilisations={"1": 2, "5": 3, "9": 4, "13": 5, "17": 6}, recharge="repos_long")
C("disparition", [dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["se_cacher"]), mod("Disparition", "impossible_a_pister", True, PERM)])
C("tueur-d-ennemis", [mod("Tueur d'ennemis", "de_marque_du_chasseur", 10, PERM)])
# --- D&D 2024 (choix d'Alexandre, 10 dec.) : sous-classes au niveau D&D 3 et capacites de base 2024 utiles en combat.
# Pas encore de fiche dans l'app : fiche_a_creer=True. Chiffres de memoire (Manuel des joueurs 2024), a relire : champ doute.
SC = dict(fiche_a_creer=True, source="D&D 2024")
# Clerc (base 2024)
C("ordre-divin", [dict(brique="choix", quand="toujours", options={
    "protecteur": [mod("Protecteur", "maitrise_armure", "lourde", PERM), mod("Protecteur", "maitrise_armes", "guerre", PERM)],
    "thaumaturge": [mod("Thaumaturge", "tours_de_magie_supplementaires", 1, PERM), mod("Thaumaturge", "bonus_tests_arcanes_religion", "mod_sagesse (min 1)", PERM)]})],
  niveau_dnd=1, **SC)
C("frappes-benies", [dict(brique="choix", quand="toujours", options={
    "frappe_divine": [decl("attaque_arme_touchee", [dict(brique="degats", des=D(1, 8), type="radiant_ou_necrotique")], [], "1_par_tour")],
    "incantation_puissante": [mod("Incantation puissante", "degats_tour_de_magie", "+mod_sagesse", PERM)]})],
  montee={"14": {"frappe_divine": D(2, 8), "incantation_puissante": "et PV temporaires = 2 x mod_sagesse a un allie a 12 cases"}}, niveau_dnd=7, **SC)
C("intervention-divine", [dict(brique="action_accordee", quand="toujours", action="lancer_un_sort_de_clerc_niveau_5_au_plus_sans_mana", type_action="action")],
  utilisations=1, recharge="repos_long", niveau_dnd=10, note="2024 : plus de jet ; un sort de clerc de niveau 5 au plus, sans mana ni composante.", **SC)
C("intervention-divine-amelioree", [dict(brique="choix", quand="toujours", options={"souhait": ["sort de niveau 9 : hors V1 (pas de sort de niveau 6 à 9 en V1)"]})],
  niveau_dnd=20, hors_v1=True, **SC)
# Clerc, Domaine de la Vie (2024, niveau D&D 3)
C("vie-disciple-de-la-vie", [decl("sort_de_soin_lance", [dict(brique="soin", des="2 + niveau_du_sort", cible="chaque_cible_du_sort")], ["sort_niveau_1_plus"])],
  sous_classe="Clerc Vie", niveau_dnd=3, **SC)
C("vie-preservation-de-la-vie", [dict(brique="soin", quand="toujours", des="5 x niveau_dnd_clerc", repartition="libre", portee=6, cible="allies_en_sang",
                                      plafond="moitie_pv_max_par_cible")],
  cout="1 conduit divin", type_action="action", sous_classe="Clerc Vie", niveau_dnd=3, note="En sang : PV au plus à la moitié du maximum.", **SC)
C("vie-guerisseur-beni", [decl("sort_de_soin_lance", [dict(brique="soin", des="2 + niveau_du_sort", cible="soi")], ["sort_niveau_1_plus", "cible_autre_que_soi"])],
  sous_classe="Clerc Vie", niveau_dnd=6, **SC)
C("vie-guerison-supreme", [mod("Guérison suprême", "des_de_soin_au_maximum", True, PERM)], sous_classe="Clerc Vie", niveau_dnd=17, **SC)
# Rodeur (base 2024)
C("infatigable", [dict(brique="soin", quand="toujours", des=D(1, 8), plus="mod_sagesse", type="pv_temporaires", cible="soi")],
  type_action="action", utilisations="mod_sagesse (min 1)", recharge="repos_long", niveau_dnd=10, note="Un repos court retire aussi 1 niveau d'épuisement.", **SC)
C("chasseur-implacable", [mod("Chasseur implacable", "concentration_marque_du_chasseur_ininterruptible_par_degats", True, PERM)], niveau_dnd=13, **SC)
C("voile-de-la-nature", [etat("etats-invisible", dur("rounds", 1), type_action="action_bonus", jusqu_a="fin_de_mon_prochain_tour")],
  utilisations="mod_sagesse (min 1)", recharge="repos_long", niveau_dnd=14, **SC)
C("chasseur-precis", [mod("Chasseur précis", "avantage_attaque", True, PERM, condition=["cible_marquee_par_marque_du_chasseur"])], niveau_dnd=17, **SC)
C("sens-sauvages", [mod("Sens sauvages", "vision_aveugle", 6, PERM)], niveau_dnd=18, **SC)
# Rodeur, Chasseur (2024, niveau D&D 3)
C("chasseur-savoir-du-chasseur", [mod("Savoir du chasseur", "connait_immunites_resistances_vulnerabilites", True, PERM, condition=["cible_marquee"])],
  sous_classe="Rôdeur Chasseur", niveau_dnd=3, **SC)
C("chasseur-proie-du-chasseur", [dict(brique="choix", quand="toujours", changer="repos_court_ou_long", options={
    "tueur_de_colosses": [decl("attaque_arme_touchee", [dict(brique="degats", des=D(1, 8), type="comme_arme")], ["cible_pv_sous_max"], "1_par_tour")],
    "briseur_de_hordes": [decl("attaque_arme_effectuee", [dict(brique="action_accordee", action="attaque_arme_meme_arme", cible="autre_ennemi_a_1_case_de_la_cible")], [], "1_par_tour")]})],
  sous_classe="Rôdeur Chasseur", niveau_dnd=3, **SC)
C("chasseur-tactiques-defensives", [dict(brique="choix", quand="toujours", changer="repos_court_ou_long", options={
    "cauchemar_de_la_horde": [mod("Cauchemar de la horde", "desavantage_attaques_d_opportunite_contre", True, PERM)],
    "defense_contre_attaques_multiples": [decl("je_suis_touche", [mod("Défense multiattaque", "desavantage_attaques_suivantes_de_l_attaquant", True, dur("tour_attaquant"))], [], "1_par_tour")]})],
  sous_classe="Rôdeur Chasseur", niveau_dnd=7, **SC)
C("chasseur-proie-superieure", [decl("degats_marque_du_chasseur_infliges", [dict(brique="choix_cible", portee=6, cible="autre_creature_a_6_cases_de_la_premiere",
                                                                                   effets=[dict(brique="degats_copie", source="degats_de_la_marque")])], [], "1_par_tour")],
  sous_classe="Rôdeur Chasseur", niveau_dnd=11, **SC)
C("chasseur-defense-superieure", [decl("je_subis_des_degats", [mod("Défense supérieure du chasseur", "resistance", "type_des_degats_subis", dur("fin_du_tour"))], [], "1_par_round")],
  type_action="reaction", sous_classe="Rôdeur Chasseur", niveau_dnd=15, **SC)
# Roublard (base 2024)
C("visee-assuree", [mod("Visée appliquée", "avantage_prochaine_attaque", True, dur("tour"), condition=["ne_bouge_pas_ce_tour"]), mod("Visée appliquée", "vitesse", 0, dur("tour"))], type_action="action_bonus", niveau_dnd=3, **SC)
C("frappe-astucieuse", [decl("attaque_sournoise_infligee", [dict(brique="choix", options={
    "poison": [etat("etats-empoisonne", dur("rounds", 10), "si_echec", sauvegarde=sv("constitution"), sauvegarde_chaque_tour=True, cout_des="1d6", condition=["materiel_d_empoisonneur"])],
    "croc_en_jambe": [etat("etats-a-terre", dur("instantane"), "si_echec", sauvegarde=sv("dexterite"), cout_des="1d6", condition=["cible_taille_au_plus_grande"])],
    "repli": [dict(brique="deplacement", mode="libre", cases="moitie_vitesse", sans_attaque_d_opportunite=True, cout_des="1d6")]})], [], "1_par_tour")],
  niveau_dnd=5, note="Les dés dépensés sont retirés de l'Attaque sournoise. DD = 8 + Dex + maîtrise.", montee={"11": "deux effets par attaque (Frappe astucieuse améliorée)"}, **SC)
C("frappes-sournoises", [dict(brique="choix", quand="toujours", ajoute_a="capacites-frappe-astucieuse", options={
    "hebeter": [etat("hebete", dur("rounds", 1), "si_echec", sauvegarde=sv("constitution"), etat_sans_fiche=True, cout_des="2d6",
                     effets_etat=["une_seule_action_ou_action_bonus_ou_deplacement"])],
    "assommer": [etat("etats-inconscient", dur("rounds", 10), "si_echec", sauvegarde=sv("constitution"), cout_des="6d6", fin_si=["degats_subis"], sauvegarde_chaque_tour=True)],
    "aveugler": [etat("etats-aveugle", dur("jusqu_a_la_fin_de_son_prochain_tour"), "si_echec", sauvegarde=sv("dexterite"), cout_des="3d6")]})], niveau_dnd=14, **SC)
C("esprit-fuyant", [mod("Esprit fuyant", "maitrise_sauvegarde", ["sagesse", "charisme"], PERM)], niveau_dnd=15, **SC)
# Roublard, Voleur (2024, niveau D&D 3)
C("voleur-mains-lestes", [dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["utiliser_un_objet", "escamotage", "crocheter", "action_utiliser"])],
  sous_classe="Roublard Voleur", niveau_dnd=3, **SC)
C("voleur-monte-en-l-air", [mod("Monte-en-l'air", "vitesse_escalade", "vitesse", PERM), mod("Monte-en-l'air", "saut_utilise_dexterite", True, PERM)],
  sous_classe="Roublard Voleur", niveau_dnd=3, **SC)
C("voleur-discretion-supreme", [mod("Attaque furtive", "attaque_ne_rompt_pas_invisible_de_se_cacher", True, PERM, condition=["finit_le_tour_derriere_abri_3_4"], cout_des="1d6")],
  sous_classe="Roublard Voleur", niveau_dnd=9, note="Option de Frappe malicieuse « Attaque furtive » (coût 1d6), relue dans le SRD 5.2.1.", **SC)
C("voleur-utilisation-d-objets-magiques", [mod("Objets magiques", "harmonisations_max", 4, PERM), mod("Objets magiques", "parchemins_de_tout_sort", True, PERM)],
  sous_classe="Roublard Voleur", niveau_dnd=13, **SC)
C("voleur-reflexes-de-voleur", [mod("Réflexes de voleur", "tours_au_premier_round", 2, dur("round_1"), initiative_second_tour="initiative - 10", condition=["pas_surpris"])],
  sous_classe="Roublard Voleur", niveau_dnd=17, **SC)
# Occultiste (base 2024)
C("astuce-magique", [dict(brique="ressource", quand="toujours", ressource="mana", quantite="moitié des emplacements de pacte (arrondi au-dessus)", duree_rite="1 minute")],
  utilisations=1, recharge="repos_long", niveau_dnd=2, note="Maître de l'occulte (niveau 20) : rend tous les emplacements.", **SC)
# Occultiste, Patron Fielon (2024, niveau D&D 3)
C("fielon-benediction-du-tenebreux", [decl("un_ennemi_tombe_a_0", [dict(brique="soin", des="mod_charisme + niveau_dnd_occultiste", minimum=1, type="pv_temporaires", cible="soi")],
                                           ["c_est_moi_ou_a_2_cases_de_moi"])],
  sous_classe="Occultiste Fiélon", niveau_dnd=3, **SC)
C("fielon-chance-du-tenebreux", [decl("test_d20_effectue", [dict(brique="modificateur", nom="Chance du ténébreux", chiffre="jet", valeur=D(1, 10), duree=dur("instantane"))],
                                      ["test_de_caracteristique_ou_sauvegarde"], "1_par_jet")],
  utilisations="mod_charisme (min 1)", recharge="repos_long", sous_classe="Occultiste Fiélon", niveau_dnd=6, **SC)
C("fielon-resistance-fielonne", [dict(brique="choix", quand="repos_court", options={"type_de_degats": [mod("Résistance fiélonne", "resistance", "un type au choix sauf force", dur("repos_court"))]})],
  sous_classe="Occultiste Fiélon", niveau_dnd=10, **SC)
C("fielon-traversee-de-l-enfer", [decl("attaque_touchee", [dict(brique="etat", quand="si_echec", etat="hors_du_plan", duree=dur("rounds", 1), etat_sans_fiche=True,
                                                                sauvegarde=dict(stat="charisme", dd="dd_sorts"), effets_etat=["retire_de_la_carte", "revient_sur_sa_case"]),
                                                           deg(8, 10, "psychique", condition=["cible_pas_fielon"], quand="si_echec"),
                                                           etat("etats-neutralise", dur("jusqu_a_la_fin_de_mon_prochain_tour"), quand="si_echec")], [], "1_par_tour")],
  utilisations=1, recharge="repos_long", autre_recharge="1 emplacement de pacte", sous_classe="Occultiste Fiélon", niveau_dnd=14, **SC)
# Guerrier (base 2024)
C("maitrise-des-armes", [dict(brique="choix_multiple", quand="toujours", nombre={"1": 3, "4": 4, "10": 5, "16": 6}, filtre="armes_maitrisees", options={
    "renversement": [decl("attaque_touchee", [etat("etats-a-terre", dur("instantane"), "si_echec", sauvegarde=sv("constitution"))])],
    "vexation": [decl("attaque_touchee", [mod("Vexation", "avantage_prochaine_attaque_contre_cible", True, dur("fin_de_mon_prochain_tour"))])],
    "sape": [decl("attaque_touchee", [mod("Sape", "desavantage_prochaine_attaque_de_la_cible", True, dur("debut_de_mon_prochain_tour"))])],
    "ralentissement": [decl("attaque_touchee", [mod("Ralentissement", "vitesse", -2, dur("debut_de_mon_prochain_tour"))])],
    "enchainement": [decl("attaque_touchee", [dict(brique="action_accordee", action="attaque_arme_sans_mod_degats", cible="autre_ennemi_a_1_case")], [], "1_par_tour")],
    "eraflure": [decl("attaque_ratee", [dict(brique="degats", des="mod_carac", type="comme_arme")])],
    "entaille": [dict(brique="ressource", quand="toujours", ressource="attaque", quantite=1, condition=["arme_legere_action_bonus_incluse_dans_l_action_attaquer"])],
    "poussee": [decl("attaque_touchee", [dict(brique="deplacement", mode="pousser", cases=2, condition=["cible_taille_au_plus_grande"])])]})],
  niveau_dnd=1, classes=["guerrier", "rodeur", "roublard"], note="Guerrier 3 armes (plus aux niveaux 4, 10, 16) ; rôdeur et roublard 2. DD = 8 + carac + maîtrise.", **SC)
C("esprit-tactique", [decl("test_de_caracteristique_rate", [dict(brique="modificateur", nom="Esprit tactique", chiffre="jet", valeur=D(1, 10), duree=dur("instantane"))])],
  cout="1 usage de Second souffle (rendu si le test reste raté)", niveau_dnd=2, **SC)
C("changement-tactique", [decl("second_souffle_utilise", [dict(brique="deplacement", mode="libre", cases="moitie_vitesse", sans_attaque_d_opportunite=True)])], niveau_dnd=5, **SC)
C("attaques-etudiees", [decl("attaque_ratee", [mod("Attaques étudiées", "avantage_prochaine_attaque_contre_cible", True, dur("fin_de_mon_prochain_tour"))])], niveau_dnd=13, **SC)
# Guerrier, Champion (2024, niveau D&D 3)
C("champion-critique-ameliore", [mod("Critique amélioré", "seuil_critique", 19, PERM)], montee={"15": 18}, sous_classe="Guerrier Champion", niveau_dnd=3,
  note="Critique supérieur au niveau D&D 15 : 18-20.", **SC)
C("champion-athlete-remarquable", [mod("Athlète remarquable", "avantage_initiative", True, PERM), mod("Athlète remarquable", "avantage_athletisme", True, PERM),
                                    decl("je_fais_un_critique", [dict(brique="deplacement", mode="libre", cases="moitie_vitesse", sans_attaque_d_opportunite=True)])],
  sous_classe="Guerrier Champion", niveau_dnd=3, **SC)
C("champion-style-supplementaire", [dict(brique="choix", quand="toujours", options={"style": ["capacites-style-de-combat"]})], sous_classe="Guerrier Champion", niveau_dnd=7, **SC)
C("champion-guerrier-heroique", [decl("debut_de_mon_tour", [mod("Inspiration héroïque", "inspiration_heroique", 1, dur("jusqu_a_usage"))], ["pas_d_inspiration"])],
  sous_classe="Guerrier Champion", niveau_dnd=10, note="Inspiration héroïque : relancer un dé d20 (D&D 2024).", **SC)
C("champion-survivant", [decl("debut_de_mon_tour", [dict(brique="soin", des="5 + mod_constitution", cible="soi")], ["en_sang", "pv_au_moins_1"]),
                         mod("Défier la mort", "avantage_jets_contre_la_mort", True, PERM)],
  sous_classe="Guerrier Champion", niveau_dnd=18, note="Sous Mort rare il n'y a pas de jets contre la mort : seul Ralliement héroïque compte.", **SC)
# Magicien, Evocation (2024, niveau D&D 3)
C("evocation-tour-de-magie-puissant", [mod("Tour de magie puissant", "tour_de_magie_rate_ou_sauvegarde_reussie_moitie", True, PERM)],
  sous_classe="Magicien Évocation", niveau_dnd=3, **SC)
C("evocation-sculpter-les-sorts", [decl("sort_d_evocation_lance", [dict(brique="choix_cible", nombre="1 + niveau_du_sort", parmi="allies_dans_la_zone",
                                    effets=[dict(brique="resultat_force", valeur="sauvegarde_reussie"), mod("Sculpter", "degats_si_reussite", 0, dur("instantane"))])])],
  sous_classe="Magicien Évocation", niveau_dnd=6, **SC)
C("evocation-evocation-renforcee", [mod("Évocation renforcée", "degats_sort", "+mod_intelligence", PERM, filtre=["ecole_evocation"], limite="un_jet_par_sort")],
  sous_classe="Magicien Évocation", niveau_dnd=10, **SC)
C("evocation-surcharge", [mod("Surcharge", "degats_sort_au_maximum", True, dur("instantane"), filtre=["sort_niveau_1_a_5"]),
                          decl("surcharge_reutilisee_avant_repos_long", [dict(brique="degats", des="2d12 par niveau du sort (+1d12 par usage en plus)", type="necrotique", cible="soi", ignore_resistance=True)])],
  utilisations=1, recharge="repos_long", sous_classe="Magicien Évocation", niveau_dnd=14, **SC)
# Retirees du jeu avec le passage en 2024 (n'existent plus ou deviennent autre chose)
RETIREES = {"vie-maitrise-armures-lourdes": "remplacée par ordre-divin (base clerc, Protecteur)",
            "vie-frappe-divine": "remplacée par frappes-benies (base clerc, niveau 7)",
            "chasseur-vigilance-primitive": "n'existe plus en 2024",
            "chasseur-attaque-multiple": "remplacée par chasseur-proie-superieure (niveau 11)",
            "perception-aveugle": "n'existe plus en 2024 (niveau 14 : frappes-sournoises)",
            "variante_dnd2014": "retirée : tout est en 2024 (choix d'Alexandre, 10 déc.)"}
for slug in ("disparition",):
    R[slug]["retiree_2024"] = "remplacée par voile-de-la-nature (niveau 14)"
R["arcanum-mystique"]["hors_v1"] = "sorts de niveau 6 à 9 hors V1 (choix d'Alexandre, 10 déc.)"
R["faveur-de-pacte-lame-chaine-grimoire"]["note"] = "D&D 2024 : Pacte de la lame, de la chaîne et du grimoire sont des manifestations occultes à choisir."
R["maitre-de-l-occulte"].update(effets=[dict(brique="ressource", quand="toujours", ressource="mana", quantite="tous les emplacements de pacte", via="astuce-magique")],
                                note="2024 : Astuce magique rend tous les emplacements.")
NOMS_SRD52 = {  # nom officiel du SRD 5.2.1 FR (relu le 15 dec.) quand il differe du slug
    "destruction-des-morts-vivants": "Calcination de Mort-vivant", "indomptable": "Inflexible", "restauration-arcanique": "Restauration magique",
    "evasion": "Esquive totale", "faveur-de-pacte-lame-chaine-grimoire": "Pacte de la lame / de la chaîne / du grimoire (manifestations)",
    "manifestations-occultes-invocations": "Manifestations occultes (Décharge déchirante, Décharge répulsive, Armure d'ombres, Vision du diable)",
    "maitrise-des-sorts": "Maîtrise des sorts", "frappes-benies": "Impacts bénis (Impact divin ou Incantation puissante)", "vie-preservation-de-la-vie": "Survivance",
    "vie-disciple-de-la-vie": "Disciple de la Vie", "chasseur-proie-du-chasseur": "Proie du chasseur (Goût du sang ou Briseur de hordes)",
    "chasseur-tactiques-defensives": "Tactiques défensives (Cauchemar de la horde ou Défense contre les attaques multiples)",
    "chasseur-proie-superieure": "Proie du chasseur supérieure", "chasseur-defense-superieure": "Défense de chasseur supérieure", "chasseur-savoir-du-chasseur": "Savoir du Chasseur",
    "visee-assuree": "Visée appliquée", "frappe-astucieuse": "Frappe malicieuse", "frappes-sournoises": "Coups vicieux", "voleur-discretion-supreme": "Furtivité suprême",
    "voleur-monte-en-l-air": "Monte-en-l'air", "astuce-magique": "Rouerie magique", "maitrise-des-armes": "Bottes d'arme", "esprit-tactique": "Sens tactique",
    "changement-tactique": "Décalage tactique", "attaques-etudiees": "Attaques avisées", "champion-athlete-remarquable": "Athlète accompli",
    "champion-guerrier-heroique": "Héros du champ d'honneur", "champion-style-supplementaire": "Style de combat supplémentaire", "champion-survivant": "Survivant (Trompe-la-mort, Ralliement héroïque)",
    "evocation-tour-de-magie-puissant": "Sort mineur appuyé", "evocation-sculpter-les-sorts": "Façonneur de sorts", "evocation-evocation-renforcee": "Évocation améliorée",
    "evocation-surcharge": "Surcharge magique", "fielon-benediction-du-tenebreux": "Bénédiction du ténébreux", "fielon-traversee-de-l-enfer": "Traversée des enfers",
    "intervention-divine-amelioree": "Intervention divine suprême"}
C("botte-tactique", [decl("attaque_arme_effectuee", [dict(brique="choix", quand="toujours", options={"poussee": ["voir maitrise-des-armes"], "ralentissement": ["voir maitrise-des-armes"],
                                                                                                  "sape": ["voir maitrise-des-armes"]})], ["arme_dont_la_botte_est_maitrisee"])],
  niveau_dnd=9, classes=["guerrier"], note="Remplace la botte de l'arme par Poussée, Ralentissement ou Sape pour cette attaque.", **SC)
NOMS_SRD52["botte-tactique"] = "Botte tactique"
for slug, nom in NOMS_SRD52.items():
    R[slug]["nom_srd52"] = nom
for slug in R:
    R[slug]["verification_15_dec"] = "relu contre le SRD 5.2.1 FR"
    R[slug].pop("doute", None)
fiches = []
for slug, data in R.items():
    numeroter(data["effets"], "capacites-" + slug)
    fiches.append({"type": "capacite", "from": "capacites-" + slug, "t": 1796900000000, "data": data})
json.dump({"fil": "[02] Combat", "statut": "Provisoire (recettes), tout en D&D 2024 (choix d'Alexandre, 10 déc.) ; chiffres et noms relus contre le SRD 5.2.1 FR le 15 déc.", "regle_ids": "id de brique = <from>#<rang> ; jamais renumerote.",
           "hors_combat": ["expertise", "grimoire", "argot-des-voleurs", "talent-fiable", "explorateur-ne", "camouflage-naturel (2014, retiré)", "pas-dans-la-nature (2014, retiré)", "amelioration-de-caracteristique", "evocation-evocateur-savant", "explorateur-habile", "itinerance", "erudit", "contacter-le-patron"],
           "reporte": [], "hors_v1": ["arcanum-mystique", "intervention-divine-amelioree"], "retirees_2024": RETIREES, "fiches": fiches}, open("/mnt/project-files/combat/v1/recettes_v1_capacites.json", "w"), ensure_ascii=False, indent=1)
print(len(fiches), "capacites")
