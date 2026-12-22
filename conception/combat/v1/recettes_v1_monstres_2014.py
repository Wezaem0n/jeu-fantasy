"""Fil [02] : recettes des pouvoirs des 75 monstres V1 qui n'en ont pas encore (les 9 de J1 sont dans j1/recettes_j1.json).
Provisoire : chiffres D&D 2014 (SRD) de memoire, a verifier. Recettes generiques parametrees + un correctif par monstre
(capacites a lier et parametres). Lancer : python3 recettes_v1_monstres.py  ->  recettes_v1_monstres.json"""
import json, sys
sys.path.insert(0, "/mnt/project-files/combat/v1")
from recettes_v1_sorts import D, dur, deg, mod, etat, zone, decl, sv, numeroter

F = "/mnt/project-files/"
app = json.load(open(F + "export/fiches-app.json"))
SORTS = {x["id"]: x["tri"] for x in app["categories"]["sorts"]}
CAPS = {x["id"] for x in app["categories"]["capacites"]}
MONS = {x["id"]: x for x in app["categories"]["monstres"] if x["tri"] == "v1"}
PERM = dur("permanent")
P = lambda k: "param:" + k          # valeur lue dans les parametres du monstre

G = {}   # recettes generiques : slug -> data
def C(slug, effets, **k): G[slug] = dict(k, effets=effets)

C("multiattaque", [dict(brique="ressource", quand="toujours", ressource="attaque", quantite=P("nombre"), detail=P("attaques"))], type_action="action")
C("faux-semblant", [mod("Faux-semblant", "indiscernable_immobile", True, PERM, condition=["immobile"]), decl("debut_combat", [dict(brique="resultat_force", valeur="surprise_si_non_detecte")])])
C("resistance-a-la-magie", [mod("Résistance à la magie", "avantage_sauvegarde_contre", "sorts_et_effets_magiques", PERM)])
C("resistance-legendaire", [decl("sauvegarde_ratee", [dict(brique="resultat_force", valeur="reussite")], [], P("par_jour") + " par jour")])
C("actions-legendaires", [dict(brique="ressource", quand="toujours", ressource="action_legendaire", quantite=P("nombre"), recharge="debut_de_son_tour",
                               usage=P("options"), quand_utiliser="fin_du_tour_d_un_autre")])
C("presence-terrifiante", [zone("aura", 24, dur("instantane"), a_l_apparition=[etat("etats-effraye", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="sagesse", dd=P("dd")),
                                                                                    sauvegarde_chaque_tour=True, immunite_24h_si_reussite=True)])], type_action="dans_multiattaque")
C("souffle", [zone(P("forme"), P("taille"), dur("instantane"), a_l_apparition=[dict(brique="degats", des=P("des"), type=P("type"), sauvegarde=dict(stat=P("stat"), dd=P("dd")),
                                                                                       moitie_si_reussite=True)])],
  recharge="5-6", type_action="action", option_effet=P("variante"))
C("charge", [decl("attaque_touchee", [dict(brique="degats", des=P("bonus"), type="comme_arme"),
                                      etat("etats-a-terre", dur("instantane"), "si_echec", sauvegarde=dict(stat="force", dd=P("dd")))],
                  ["deplacement_en_ligne_droite_au_moins_4_cases_ce_tour"], "1_par_tour")], suite=P("suite"))
C("bond", [decl("attaque_touchee", [etat("etats-a-terre", dur("instantane"), "si_echec", sauvegarde=dict(stat="force", dd=P("dd"))),
                                    dict(brique="action_accordee", action=P("attaque_bonus"), type_action="action_bonus", condition=["cible_a_terre"])],
                ["deplacement_en_ligne_droite_au_moins_4_cases_ce_tour"], "1_par_tour")])
C("dechainement", [decl("je_fais_tomber_une_creature", [dict(brique="deplacement", mode="libre", cases="moitie_vitesse", type_action="action_bonus"),
                                                        dict(brique="action_accordee", action="morsure", type_action="action_bonus")], [], "1_par_tour")])
C("implacable", [decl("je_tomberais_a_0", [dict(brique="resultat_force", valeur="1_pv")], ["degats_au_plus_" + P("seuil")])], recharge="repos_court")
C("sensibilite-au-soleil", [mod("Sensibilité au soleil", "desavantage_attaques_et_perception_vue", True, PERM, condition=["en_plein_soleil"])])
C("intangible", [mod("Intangible", "traverse_creatures_et_objets", True, PERM, degats_si_finit_dedans=D(1, 10)),
                 mod("Intangible", "resistances", ["acide", "feu", "foudre", "tonnerre", "contondant_perforant_tranchant_non_magiques"], PERM)])
C("regeneration", [decl("debut_de_mon_tour", [dict(brique="soin", des=P("pv"), cible="soi")], ["pv_au_moins_1", "pas_subi_" + P("sauf") + "_depuis_mon_tour"])])
C("lancer-de-rocher", [dict(brique="attaque_arme", distance=True, portee=P("portee"), des=P("des"), type="contondant",
                            effets_si_touche=P("effet"))], type_action="dans_multiattaque")
C("paralysie-au-contact", [decl("attaque_touchee", [etat("etats-paralyse", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="constitution", dd=P("dd")),
                                                         sauvegarde_chaque_tour=True)], [P("attaque"), "cible_pas_mort_vivant"] + [P("exclus")])])
C("absorption-de-vie", [decl("attaque_touchee", [mod("Absorption de vie", "pv_max", "-degats_necrotiques", dur("repos_long"), quand="si_echec",
                                                      sauvegarde=dict(stat="constitution", dd=P("dd")), mort_si_pv_max_0=True)], [P("attaque")])])
C("visage-horrifiant", [dict(brique="choix_cible", portee=12, cible="creature_qui_voit", effets=[
    etat("etats-effraye", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="sagesse", dd=P("dd")), sauvegarde_chaque_tour=True, immunite_24h_si_reussite=True)])],
  type_action="action")
C("sorts-innes", [dict(brique="ressource", quand="toujours", ressource="sorts", liste=P("sorts"), carac=P("carac"), dd=P("dd"))],
  note="Chaque sort suit sa recette de recettes_v1_sorts.json ; un sort tri patch reste dans la liste mais l'IA ne l'utilise pas en V1.")
C("brute", [mod("Brute", "des_d_arme_supplementaires", 1, PERM, filtre=["attaque_contact"])])
C("attaque-surprise", [decl("attaque_touchee", [dict(brique="degats", des=D(2, 6), type="comme_arme")], ["cible_surprise", "premier_round"], "1_par_tour")])
C("agrippe-a-la-touche", [decl("attaque_touchee", [etat("etats-agrippe", dur("dissipation"), dd_evasion=P("dd")),
                                                   etat("etats-entrave", dur("dissipation"), condition=[P("entrave")])], [P("attaque")])])
C("avaler", [decl("attaque_touchee", [etat("avale", dur("dissipation"), etat_sans_fiche=True,
                                           effets_etat=["etats-aveugle", "etats-entrave", "abri_total", "degats_debut_tour:" + P("degats")],
                                           sortie=P("sortie"))], ["morsure", "cible_taille_au_plus_moyenne"])])
C("parade", [decl("attaque_contact_contre_moi", [mod("Parade", "ca", P("bonus"), dur("instantane"))], ["arme_en_main", "attaquant_vu"], "1_par_round")], type_action="reaction")
C("commandement", [zone("aura", 6, dur("rounds", 10), a_l_apparition=[mod("Commandement", "bonus_attaque_et_sauvegardes", D(1, 4), dur("rounds", 10))],
                        filtre="allies_non_hostiles", concentration=True)], recharge="repos_court", type_action="action")
C("assassinat", [mod("Assassinat", "avantage_attaque", True, dur("round_1"), condition=["cible_n_a_pas_encore_agi"]),
                 decl("attaque_touchee", [dict(brique="resultat_force", valeur="critique")], ["cible_surprise"])])
C("teleportation-courte", [dict(brique="deplacement", quand="toujours", mode="teleportation", cases=P("cases"))], recharge=P("recharge"), type_action="action_bonus")
C("chant-envoutant", [zone("aura", 60, dur("rounds", 10), a_l_apparition=[etat("etats-charme", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="sagesse", dd=P("dd")),
                                                                                effets_etat=["neutralise", "se_deplace_vers_la_source"],
                                                                                sauvegarde_si=["degats_subis_d_une_autre_source_que_la_harpie", "fin_de_son_tour"])],
                           concentration=True)], type_action="action")
C("gemissement", [zone("aura", 6, dur("instantane"), a_l_apparition=[dict(brique="resultat_force", valeur="pv_0", quand="si_echec", sauvegarde=dict(stat="constitution", dd=P("dd"))),
                                                                     deg(3, 6, "psychique", quand="si_reussite")], filtre="vivants_qui_entendent")],
  utilisations=1, recharge="aube", note="Sous Mort rare, le héros à 0 PV tombe stable (pas de mort directe).")
C("possession", [dict(brique="choix_cible", portee=1, cible="humanoide", effets=[etat("etats-possession", dur("dissipation"), "si_echec",
                                                                                      sauvegarde=dict(stat="charisme", dd=P("dd")))])], recharge="6", type_action="action")
C("puanteur", [zone("aura", 1, PERM, au_debut_tour_cible=[etat("etats-empoisonne", dur("rounds", 1), "si_echec", sauvegarde=dict(stat="constitution", dd=P("dd")),
                                                               immunite_24h_si_reussite=True)])])
C("drain-de-force", [decl("attaque_touchee", [mod("Drain de Force", "force", "-1d4", dur("repos_court"), mort_si_0=True)], ["toucher"])])
C("lycanthropie", [decl("attaque_touchee", [etat("etats-lycanthropie", dur("permanent"), "si_echec", sauvegarde=dict(stat="constitution", dd=P("dd")))], ["morsure", "cible_humanoide"])])
C("morsure-petrifiante", [decl("attaque_touchee", [etat("etats-petrification-lente", dur("rounds", 1), "si_echec", sauvegarde=dict(stat="constitution", dd=P("dd")),
                                                        suite="pétrifié 24 h si nouvel échec à la fin du tour suivant")], ["morsure"])])
C("jet-d-acide", [zone("ligne", P("taille"), dur("instantane"), a_l_apparition=[dict(brique="degats", des=P("des"), type="acide", sauvegarde=dict(stat="dexterite", dd=P("dd")),
                                                                                       moitie_si_reussite=True)])], recharge="6", type_action="action")
C("orbe-de-feu-infernal", [zone("sphere", 4, dur("instantane"), portee=24, a_l_apparition=[
    dict(brique="degats", des=D(10, 6), type="feu", sauvegarde=dict(stat="dexterite", dd=18), moitie_si_reussite=True),
    dict(brique="degats", des=D(10, 6), type="necrotique", sauvegarde=dict(stat="dexterite", dd=18), moitie_si_reussite=True)])], utilisations=1, recharge="aube")
C("hurlement", [zone("aura", 6, dur("instantane"), a_l_apparition=[dict(brique="resultat_force", valeur="pv_0", quand="si_echec",
                                                                       sauvegarde=dict(stat="constitution", dd=15)), etat("etats-effraye", dur("rounds", 1), quand="si_reussite")])],
  recharge="5-6", type_action="action", note="Sous Mort rare, le héros à 0 PV tombe stable.")
C("siphon-de-vie", [dict(brique="choix_cible", portee=6, nombre="jusqu_a_3", effets=[deg(10, 6, "necrotique", sauvegarde=dict(stat="constitution", dd=19), moitie_si_reussite=True),
                                                                                     dict(brique="soin", des="total_des_degats", cible="soi")])], type_action="action_legendaire_3")
C("consommer-la-vie", [dict(brique="choix_cible", portee=1, cible="creature_a_0_pv_non_heros", effets=[
    dict(brique="resultat_force", valeur="mort", quand="si_echec", sauvegarde=dict(stat="constitution", dd=10)), dict(brique="soin", des=D(3, 6), cible="soi")])],
  type_action="action_bonus", note="Option A de la question « qui achève » : ne vise jamais un héros. Contre PNJ et bêtes seulement.")
C("animer-les-arbres", [dict(brique="invocation", quand="toujours", fiche="monstres-arbre-eveille", nombre=2, duree=dur("aube"), portee=12)], utilisations=1, recharge="aube")
C("deux-tetes", [mod("Deux têtes", "avantage_sauvegarde_contre", ["etats-aveugle", "etats-charme", "etats-assourdi", "etats-effraye", "etats-etourdi", "etats-inconscient"], PERM),
                 mod("Vigilant", "jamais_surpris_endormi", True, PERM)])
C("immunite-armes-ordinaires", [mod("Immunité", "immunite", "contondant_perforant_tranchant_non_magiques_non_argentes", PERM)])
C("toile-ettercap", [dict(brique="choix_cible", portee=6, effets=[etat("etats-entrave", dur("dissipation"), "si_echec", sauvegarde=sv("dexterite"), dd=11, evasion_dd=11, ca_toile=10)])],
  recharge="5-6", type_action="action")
C("poison-a-la-touche", [decl("attaque_touchee", [dict(brique="degats", des=P("des"), type="poison", sauvegarde=dict(stat="constitution", dd=P("dd")), moitie_si_reussite=True,
                                                      instant_separe=True, note="second instant de dégâts (Mort rare, T09)"),
                                                 etat("etats-empoisonne", P("duree"), "si_echec", condition=[P("etat")])], [P("attaque")])])
C("fleche-du-sommeil", [decl("attaque_touchee", [etat("etats-empoisonne", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="constitution", dd=10)),
                                                 etat("etats-inconscient", dur("rounds", 10), "si_echec_de_5_ou_plus", fin_si=["degats_subis", "reveille_par_allie"])], ["arc_court"])])
C("flute-du-satyre", [dict(brique="choix", quand="toujours", options={
    "charme": [zone("aura", 12, dur("rounds", 10), a_l_apparition=[etat("etats-charme", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="sagesse", dd=13))])],
    "effroi": [zone("aura", 12, dur("rounds", 10), a_l_apparition=[etat("etats-effraye", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="sagesse", dd=13))])],
    "sommeil": [zone("aura", 12, dur("rounds", 10), a_l_apparition=[etat("etats-inconscient", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="sagesse", dd=13),
                                                                         fin_si=["degats_subis"])])]})], type_action="action", concentration=True)
C("souffle-euphorisant", [zone("cone", 1, dur("rounds", 1), a_l_apparition=[etat("euphorie", dur("rounds", 1), "si_echec", sauvegarde=dict(stat="sagesse", dd=11),
                                                                                 etat_sans_fiche=True, effets_etat=["action_aleatoire_d6"])])], recharge="5-6")
C("bond-prodigieux", [zone("carre", 3, dur("instantane"), saut_cases=6, a_l_apparition=[
    dict(brique="degats", des=D(3, 6, 4), type="contondant", sauvegarde=dict(stat="force_ou_dexterite", dd=16), moitie_si_reussite=True),
    dict(brique="degats", des=D(3, 6, 4), type="tranchant", sauvegarde=dict(stat="force_ou_dexterite", dd=16), moitie_si_reussite=True),
    etat("etats-a-terre", dur("instantane"), "si_echec"), dict(brique="deplacement", mode="pousser_hors_zone", quand="si_reussite")])], type_action="action")
C("rugissement", [dict(brique="choix", quand="toujours", ordre="1er, 2e, 3e usage", options={
    "1": [zone("aura", 100, dur("rounds", 10), a_l_apparition=[etat("etats-effraye", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="sagesse", dd=18))])],
    "2": [zone("aura", 100, dur("rounds", 10), a_l_apparition=[etat("etats-assourdi", dur("rounds", 10), "si_echec", sauvegarde=dict(stat="sagesse", dd=18)),
                                                               etat("etats-effraye", dur("rounds", 10), "si_echec")])],
    "3": [zone("aura", 100, dur("instantane"), a_l_apparition=[deg(10, 10, "tonnerre", sauvegarde=dict(stat="constitution", dd=18), moitie_si_reussite=True),
                                                               etat("etats-a-terre", dur("instantane"), "si_echec")])]})], utilisations=3, recharge="aube", type_action="action")
C("charme-du-vampire", [dict(brique="choix_cible", portee=6, effets=[etat("etats-charme", dur("jours", 1), "si_echec", sauvegarde=dict(stat="sagesse", dd=P("dd")), fin_si=["degats_subis_du_lanceur"])])],
  type_action="action")
C("morsure-du-vampire", [decl("attaque_touchee", [deg(3, 6, "necrotique"), mod("Morsure", "pv_max", "-degats_necrotiques", dur("repos_long")), dict(brique="soin", des="degats_necrotiques", cible="soi")],
                              ["morsure", "cible_agrippee_ou_neutralisee_ou_consentante"])])
C("pourriture-de-momie", [decl("attaque_touchee", [etat("etats-pourriture-de-momie", dur("permanent"), "si_echec", sauvegarde=dict(stat="constitution", dd=P("dd")))], ["poing"])])
C("regard-terrifiant", [dict(brique="choix_cible", portee=12, effets=[etat("etats-effraye", dur("rounds", 1), "si_echec", sauvegarde=dict(stat="sagesse", dd=P("dd")),
                                                                          suite="paralysé si échec de 5 ou plus", immunite_24h_si_reussite=True)])], type_action="dans_multiattaque")
C("toucher-guerisseur", [dict(brique="choix_cible", portee=1, effets=[dict(brique="soin", des=D(2, 8, 2)), dict(brique="dissipation", cible="maladie_et_poison")])],
  utilisations=3, recharge="aube", type_action="action")

# Correctifs : monstre -> capacites (generiques ou deja dans l'app) et parametres. Les 9 de J1 sont exclus.
J1 = {"loup", "gobelin", "chef-de-bande-gobelin-leger", "hobgobelin", "orc", "squelette", "zombie", "araignee-geante", "ogre"}
def MA(n, att): return ("multiattaque", dict(nombre=n, attaques=att))
def SO(forme, taille, des, typ, stat, dd, variante=None): return ("souffle", dict(forme=forme, taille=taille, des=des, type=typ, stat=stat, dd=dd, variante=variante))
def DR(presence, souffle, ma="effroi + morsure + 2 griffes", leg=("détection", "queue", "battement d'ailes (2)")):
    return [MA(3, ma), ("presence-terrifiante", dict(dd=presence)), souffle, ("resistance-legendaire", dict(par_jour=3)), ("actions-legendaires", dict(nombre=3, options=list(leg)))]
def SI(sorts, carac, dd): return ("sorts-innes", dict(sorts=["sorts-" + s for s in sorts], carac=carac, dd=dd))
M = {
 "ours-brun-noir-polaire": [MA(2, "morsure + griffes")],
 "sanglier": [("charge", dict(bonus=D(1, 6), dd=11, suite=None)), ("implacable", dict(seuil=7))],
 "lion": ["capacites-tactique-de-meute", ("bond", dict(dd=13, attaque_bonus="morsure"))],
 "hyene": [("dechainement", {})],
 "cheval-de-selle-de-trait-de-guerre": [("charge", dict(bonus=D(0, 6), dd=14, suite="sabots en action bonus si à terre"))],
 "aigle-geant": [MA(2, "bec + serres")],
 "licorne": [("charge", dict(bonus=D(2, 8), dd=15, suite=None)), MA(2, "sabots + corne"), ("toucher-guerisseur", {}), ("resistance-a-la-magie", {}),
             ("teleportation-courte", dict(cases=200, recharge="aube")), ("actions-legendaires", dict(nombre=3, options=["sabots", "bouclier scintillant (2)", "se soigner (3)"])),
             SI(["detection-du-mal-et-du-bien", "lumieres-dansantes", "apaisement-des-emotions", "dissipation-du-mal-et-du-bien", "intermede"], "sagesse", 14)],
 "qilin-ki-rin": [MA(3, "2 sabots + corne"), ("resistance-a-la-magie", {}), SI(["lumieres-dansantes", "soins", "vol", "invisibilite-superieure", "bouclier", "eclair"], "sagesse", 20)],
 "armure-animee": [MA(2, "2 coups"), ("faux-semblant", {})],
 "dragon-rouge": DR(19, SO("cone", 12, D(18, 6), "feu", "dexterite", 21)),
 "dragon-vert": DR(16, SO("cone", 12, D(16, 6), "poison", "constitution", 18)),
 "dragon-d-or": DR(21, SO("cone", 12, D(12, 10), "feu", "dexterite", 21, "affaiblissement : désavantage en Force 1 min (For DD 21)")),
 "dragon-d-argent": DR(18, SO("cone", 12, D(13, 8), "froid", "constitution", 20, "paralysant : paralysé 1 min (Con DD 20)")),
 "dragon-de-cuivre": DR(17, SO("ligne", 12, D(12, 8), "acide", "dexterite", 18, "ralentissant : vitesse /2, pas de réaction (Con DD 18)")),
 "dragon-d-airain": DR(17, SO("ligne", 18, D(13, 6), "feu", "dexterite", 18, "soporifique : inconscient 10 min (Con DD 18)")),
 "dragon-feerique": [("souffle-euphorisant", {}), ("resistance-a-la-magie", {}), SI(["lumieres-dansantes", "illusion-mineure", "image-silencieuse"], "charisme", 13),
                     mod("Invisibilité supérieure", "invisible_a_volonte", True, PERM)],
 "dracoliche": DR(19, SO("cone", 18, D(16, 10), "foudre", "dexterite", 20)) + [("resistance-a-la-magie", {})],
 "vouivre": [MA(2, "morsure + dard"), ("poison-a-la-touche", dict(des=D(7, 6), dd=15, attaque="dard", duree=dur("instantane"), etat="aucun"))],
 "gargouille": [MA(2, "morsure + griffes"), ("faux-semblant", {})],
 "dryade": [("resistance-a-la-magie", {}), SI(["gourdin-magique", "enchevetrement", "baies-nourricieres", "passage-sans-trace", "peau-d-ecorce"], "charisme", 14),
            ("charme-du-vampire", dict(dd=14)), mod("Pas d'arbre", "teleportation_d_arbre_en_arbre", 12, PERM)],
 "esprit-follet-sprite": [("fleche-du-sommeil", {}), mod("Invisibilité", "invisible_a_volonte", True, PERM, fin_si=["attaque_ou_sort"])],
 "lutin-pixie": [("resistance-a-la-magie", {}), mod("Invisibilité superficielle", "invisible_a_volonte", True, PERM),
                 SI(["confusion", "sommeil", "levitation", "lumieres-dansantes", "enchevetrement", "metamorphose", "image-silencieuse"], "charisme", 12)],
 "satyre": [("resistance-a-la-magie", {}), ("flute-du-satyre", {})],
 "chien-esquiveur": [("teleportation-courte", dict(cases=8, recharge="4-6"))],
 "guenaude-verte": [SI(["lumieres-dansantes", "illusion-mineure", "moquerie-cruelle"], "charisme", 12), mod("Passage invisible", "invisible_a_volonte", True, PERM, fin_si=["attaque_ou_sort"]),
                    mod("Amphibie", "respire_sous_l_eau", True, PERM)],
 "rakshasa": [MA(2, "2 griffes (malédiction)"), mod("Immunité aux sorts", "immunite_sorts_niveau_max", 6, PERM),
              SI(["detection-des-pensees", "deguisement", "image-majeure", "charme-personne", "suggestion", "domination-de-personne", "vol", "terreur"], "charisme", 18)],
 "geant-des-collines": [MA(2, "2 massues"), ("lancer-de-rocher", dict(portee=12, des=D(3, 10, 5), effet=None))],
 "geant-de-pierre": [MA(2, "2 massues"), ("lancer-de-rocher", dict(portee=12, des=D(4, 10, 6), effet="à terre (For DD 17)")),
                     ("faux-semblant", {}), decl("rocher_lance_sur_moi", [dict(brique="resultat_force", valeur="rattrape_si_dex_dd_10")], [], "1_par_round")],
 "geant-des-nuages": [MA(2, "2 morgensterns"), ("lancer-de-rocher", dict(portee=12, des=D(4, 10, 8), effet=None)),
                      SI(["detection-de-la-magie", "lumiere", "nappe-de-brouillard", "vol", "forme-gazeuse", "levitation"], "charisme", 15)],
 "geant-des-tempetes": [MA(2, "2 épées à deux mains"), ("lancer-de-rocher", dict(portee=20, des=D(4, 12, 9), effet=None)),
                        SO("ligne", 20, D(12, 8), "foudre", "dexterite", 17, "éclair à 100 m, une cible ou ligne"), mod("Amphibie", "respire_sous_l_eau", True, PERM)],
 "ettin": [MA(2, "hache + morgenstern"), ("deux-tetes", {})],
 "troll": [MA(3, "morsure + 2 griffes"), ("regeneration", dict(pv=10, sauf="acide_ou_feu"))],
 "titan": [MA(2, "2 poings"), ("lancer-de-rocher", dict(portee=20, des=D(6, 10, 10), effet=None)), ("resistance-legendaire", dict(par_jour=1))],
 "jotun": [MA(2, "2 haches"), ("lancer-de-rocher", dict(portee=12, des=D(4, 10, 7), effet=None))],
 "pnj-combattants-garde-bandit-chef-bandit-chevalier-": [MA(2, "2 épées (chevalier, chef bandit : 3)"), ("parade", dict(bonus=2)), ("commandement", {}),
                                                          dict(note="Garde et bandit : une attaque, aucun pouvoir.")],
 "pnj-discrets-eclaireur-espion-assassin": [("assassinat", {}), "capacites-attaque-sournoise", "capacites-evasion", "capacites-ruse", MA(2, "2 épées courtes"),
                                            dict(note="Attaque sournoise : 1d6 éclaireur, 2d6 espion, 4d6 assassin. Assassinat et Évasion : assassin seulement.")],
 "pnj-civils-noble-roturier": [("parade", dict(bonus=2)), dict(note="Parade : noble seulement.")],
 "pnj-religieux-cultiste-fanatique-acolyte-pretre-dru": [mod("Dévotion obscure", "avantage_sauvegarde_contre", ["etats-charme", "etats-effraye"], PERM),
                                                          SI(["flamme-sacree", "mot-de-guerison", "soins", "benediction", "fleau", "arme-spirituelle", "esprits-gardiens",
                                                              "immobilisation-de-personne", "enchevetrement", "gourdin-magique"], "sagesse", 13),
                                                          dict(note="Cultiste et fanatique : Dévotion obscure ; acolyte, prêtre, druide : sorts selon le rang.")],
 "pnj-mages-mage-archimage": [SI(["projectile-magique", "bouclier", "boule-de-feu", "contresort", "cone-de-froid", "invisibilite-superieure", "lenteur", "vol", "mur-de-force"], "intelligence", 14),
                              ("resistance-a-la-magie", {}), dict(note="Résistance à la magie et mur de force : archimage seulement (DD 17).")],
 "gobelours": [("brute", {}), ("attaque-surprise", {})],
 "kobold": ["capacites-tactique-de-meute", ("sensibilite-au-soleil", {})],
 "gnoll": [("dechainement", {})],
 "loup-garou": [MA(2, "morsure + griffes"), ("immunite-armes-ordinaires", {}), ("lycanthropie", dict(dd=12))],
 "ankheg": [("agrippe-a-la-touche", dict(dd=13, attaque="morsure", entrave=False)), ("jet-d-acide", dict(taille=6, des=D(3, 6), dd=13))],
 "bulette": [("bond-prodigieux", {})],
 "centaure": [("charge", dict(bonus=D(3, 6), dd=None, suite="pique seulement, pas de à terre")), MA(2, "pique + sabots ou 2 flèches")],
 "chimere": [MA(3, "morsure + cornes + griffes"), SO("cone", 3, D(7, 8), "feu", "dexterite", 15)],
 "cocatrix": [("morsure-petrifiante", dict(dd=11))],
 "ettercap": [MA(2, "morsure + griffes"), ("toile-ettercap", {}), ("poison-a-la-touche", dict(des=D(1, 8), dd=11, attaque="morsure", duree=dur("rounds", 10), etat="si_echec")),
              "capacites-pattes-d-araignee"],
 "griffon": [MA(2, "bec + griffes")],
 "harpie": [MA(2, "griffes + gourdin"), ("chant-envoutant", dict(dd=11))],
 "hippogriffe": [MA(2, "bec + griffes")],
 "hibours-owlbear": [MA(2, "bec + griffes")],
 "manticore": [MA(3, "morsure + 2 griffes ou 3 pointes"), mod("Pointes de queue", "munitions", 24, dur("repos_long"))],
 "mimique": [("faux-semblant", {}), ("agrippe-a-la-touche", dict(dd=13, attaque="pseudopode", entrave=False)), mod("Adhésif", "colle_aux_objets", True, PERM)],
 "roc": [MA(2, "bec + serres"), ("agrippe-a-la-touche", dict(dd=19, attaque="serres", entrave=True))],
 "androsphinx": [MA(2, "2 griffes"), ("rugissement", {}), ("resistance-a-la-magie", {}), ("actions-legendaires", dict(nombre=3, options=["griffe", "téléportation (2)", "sort (3)"])),
                 SI(["flamme-sacree", "detection-du-mal-et-du-bien", "dissipation-de-la-magie", "bannissement", "fleau", "soins"], "sagesse", 18)],
 "ver-pourpre": [MA(2, "morsure + dard"), ("avaler", dict(degats=D(6, 6), sortie="30 dégâts en un tour depuis l'intérieur, Con DD 21")),
                 ("poison-a-la-touche", dict(des=D(12, 6), dd=19, attaque="dard", duree=dur("instantane"), etat="aucun"))],
 "worg": ["capacites-morsure-qui-renverse", dict(note="DD 13 pour le worg (la recette J1 dit 11, celle du loup) : paramètre à ajouter.")],
 "sylvanien-treant": [MA(2, "2 coups"), ("lancer-de-rocher", dict(portee=12, des=D(4, 10, 5), effet=None)), ("faux-semblant", {}), ("animer-les-arbres", {}),
                      mod("Monstre de siège", "degats_aux_structures", 2, PERM)],
 "arbre-eveille": [("faux-semblant", {})],
 "brindilles-malfaisantes-blights": [("faux-semblant", {})],
 "goule": [("paralysie-au-contact", dict(dd=10, attaque="griffes", exclus="cible_pas_elfe"))],
 "bleme-ghast": [("paralysie-au-contact", dict(dd=10, attaque="griffes", exclus="aucun")), ("puanteur", dict(dd=10)),
                 mod("Défi au renvoi", "avantage_contre_renvoi", True, PERM, aura=6)],
 "ombre": [("drain-de-force", {}), ("intangible", {}), ("sensibilite-au-soleil", {}),
           dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["se_cacher"], condition=["lumiere_faible_ou_tenebres"])],
 "spectre": [("absorption-de-vie", dict(dd=10, attaque="absorption_de_vie")), ("intangible", {}), ("sensibilite-au-soleil", {})],
 "necrophage-wight": [MA(2, "2 épées ou 2 arcs (une peut être Absorption de vie)"), ("absorption-de-vie", dict(dd=13, attaque="absorption_de_vie")),
                      ("sensibilite-au-soleil", {})],
 "fantome": [("visage-horrifiant", dict(dd=13)), ("possession", dict(dd=13)), ("intangible", {})],
 "banshee": [("gemissement", dict(dd=13)), ("visage-horrifiant", dict(dd=13)), ("intangible", {})],
 "seigneur-momie": [MA(2, "regard + poing"), ("regard-terrifiant", dict(dd=16)), ("pourriture-de-momie", dict(dd=16)), ("resistance-a-la-magie", {}),
                    ("actions-legendaires", dict(nombre=3, options=["attaque", "aveuglement de poussière", "mot blasphématoire (2)", "tourbillon de sable (2)"])),
                    SI(["flamme-sacree", "immobilisation-de-personne", "dissipation-de-la-magie", "fleau"], "sagesse", 17)],
 "liche": [("resistance-legendaire", dict(par_jour=3)), ("paralysie-au-contact", dict(dd=18, attaque="toucher_paralysant", exclus="aucun")),
           ("actions-legendaires", dict(nombre=3, options=["tour de magie", "toucher paralysant (2)", "regard effrayant (2)", "perturber la vie 6d6 (3)"])),
           SI(["projectile-magique", "bouclier", "boule-de-feu", "contresort", "cone-de-froid", "invisibilite-superieure", "dissipation-de-la-magie", "mur-de-force", "doigt-de-mort"],
              "intelligence", 20)],
 "demi-liche": [("hurlement", {}), ("siphon-de-vie", {}), ("resistance-legendaire", dict(par_jour=3)), ("immunite-armes-ordinaires", {}),
                ("actions-legendaires", dict(nombre=3, options=["vol", "nuage de poussière", "siphon d'énergie (2)", "malédiction viciée (3)"]))],
 "vampire": [("regeneration", dict(pv=20, sauf="radiant_ou_eau_courante")), ("charme-du-vampire", dict(dd=17)), ("morsure-du-vampire", {}), MA(2, "coup + morsure"),
             "capacites-pattes-d-araignee", ("resistance-legendaire", dict(par_jour=3)), ("actions-legendaires", dict(nombre=3, options=["déplacement", "coup", "morsure (2)"]))],
 "feu-follet": [("consommer-la-vie", {}), ("intangible", {}), mod("Invisibilité", "invisible_a_volonte", True, PERM)],
 "chevalier-de-la-mort": [MA(3, "3 épées longues"), ("parade", dict(bonus=6)), ("orbe-de-feu-infernal", {}), ("resistance-a-la-magie", {}),
                          mod("Commandant mort-vivant", "avantage_contre_renvoi_allies", True, PERM, aura=12),
                          SI(["commandement", "immobilisation-de-personne", "fleau", "dissipation-de-la-magie", "bannissement"], "charisme", 18)],
}

VERIFIE = {  # FP 5 et moins : relus de memoire le 14 dec. ; "ok" = sur de moi, sinon le doute a relire avec la source
    "sanglier": "ok", "lion": "corrigé : pas de multiattaque en 2014 (morsure OU griffe)", "hyene": "ok", "cheval-de-selle-de-trait-de-guerre": "ok",
    "ours-brun-noir-polaire": "ok", "aigle-geant": "ok", "licorne": "corrigé : Charge +2d8 (et non 2d6)", "armure-animee": "ok", "gargouille": "ok",
    "vouivre": "ok", "dryade": "corrigé : charme DD 14", "esprit-follet-sprite": "ok", "lutin-pixie": "doute : pas dans le SRD, liste de sorts de mémoire",
    "satyre": "ok", "chien-esquiveur": "ok", "guenaude-verte": "doute : liste de sorts innés", "geant-des-collines": "ok", "ettin": "ok", "troll": "ok",
    "gobelours": "ok", "kobold": "ok", "gnoll": "ok", "loup-garou": "ok", "ankheg": "ok", "bulette": "ok", "centaure": "ok", "chimere": "ok",
    "cocatrix": "ok", "ettercap": "doute : poison 1d8 sans maintien de DD fixe", "griffon": "ok", "harpie": "ok", "hippogriffe": "ok", "hibours-owlbear": "ok",
    "manticore": "ok", "mimique": "ok", "worg": "corrigé : renversement DD 13", "arbre-eveille": "ok", "brindilles-malfaisantes-blights": "ok", "goule": "ok",
    "bleme-ghast": "ok", "ombre": "ok", "spectre": "ok", "necrophage-wight": "ok", "fantome": "ok", "banshee": "ok", "feu-follet": "ok",
    "pnj-combattants-garde-bandit-chef-bandit-chevalier-": "doute : regroupe 4 fiches D&D", "pnj-discrets-eclaireur-espion-assassin": "doute : regroupe 3 fiches",
    "pnj-religieux-cultiste-fanatique-acolyte-pretre-dru": "doute : regroupe 5 fiches", "pnj-civils-noble-roturier": "ok"}

def lier(slug, items):
    caps, params, extra, notes = [], {}, [], []
    for it in items:
        if isinstance(it, str):
            caps.append(it)
        elif isinstance(it, tuple):
            g, p = it; cid = "capacites-" + g
            if cid in caps: cid = f"{cid}~{sum(c.startswith(cid) for c in caps) + 1}"
            caps.append(cid)
            if p: params[cid] = p
        elif "brique" in it:
            extra.append(it)
        else:
            notes.append(it["note"])
    return caps, params, extra, notes

def _main():
    fiches = []
    for slug, data in G.items():
        numeroter(data["effets"], "capacites-" + slug)
        fiches.append({"type": "capacite", "from": "capacites-" + slug, "t": 1796990000000,
                       "data": dict(data, classe="monstre", generique=True, statut="Provisoire", fiche_a_creer="capacites-" + slug not in CAPS)})
    correctifs, manquants, sorts_patch = [], [], set()
    for slug, items in M.items():
        mid = "monstres-" + slug
        if mid not in MONS: manquants.append(mid); continue
        caps, params, extra, notes = lier(slug, items)
        numeroter(extra, mid + "@propres")
        for p in params.values():
            for s in p.get("sorts", []) if isinstance(p, dict) else []:
                if SORTS.get(s) != "v1": sorts_patch.add(s)
        d = {"capacites": caps}
        if params: d["parametres"] = params
        if extra: d["effets_propres"] = extra
        if notes: d["notes"] = notes
        if slug in VERIFIE: d["verification_14_dec"] = VERIFIE[slug]
        else: d["verification_14_dec"] = "non relu (FP > 5)"
        correctifs.append({"type": "monstre", "from": mid, "t": 1796990000000, "data": d})
    absents = sorted({c.split("~")[0] for x in correctifs for c in x["data"]["capacites"]} - CAPS - {"capacites-" + g for g in G})
    sans = sorted(set(m[len("monstres-"):] for m in MONS) - set(M) - J1)
    doc = {"fil": "[02] Combat", "statut": "Provisoire (D&D 2014 SRD de mémoire ; FP 5 et moins relus le 14 déc., champ verification_14_dec)",
           "mode_emploi": "Chaque pouvoir générique est une capacité ; « param:x » se lit dans correctifs[monstre].parametres[capacité].x. "
                          "Un même générique lié deux fois prend le suffixe ~2. effets_propres = briques propres au monstre (id <monstre>@propres#n).",
           "pouvoirs_generiques": fiches, "correctifs_monstres": correctifs,
           "controle": {"monstres_v1": len(MONS), "couverts_ici": len(correctifs), "couverts_j1": sorted(J1), "sans_recette": sans,
                        "capacites_citees_absentes": absents, "sorts_cites_hors_v1": sorted(sorts_patch), "ids_inconnus": manquants}}
    json.dump(doc, open(F + "combat/v1/recettes_v1_monstres_2014.json", "w"), ensure_ascii=False, indent=1)
    print(len(fiches), "pouvoirs génériques ;", len(correctifs), "monstres ;", json.dumps(doc["controle"], ensure_ascii=False))

if __name__ == "__main__":
    _main()
