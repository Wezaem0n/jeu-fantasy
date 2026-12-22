"""Fil [02] : recettes des pouvoirs des 75 monstres V1 qui n'en ont pas encore (les 9 de J1 sont dans j1/recettes_j1.json).
D&D 2024 (SRD 5.2.1 FR, texte dans srd52/monstres_srd52_v1.json), Validé par Alexandre le 14 dec. ; relu le 15 dec. contre le SRD.
L'ancienne version 2014 de memoire est gardee dans recettes_v1_monstres_2014.py. Recettes generiques parametrees + un correctif par monstre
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
                                      etat("etats-a-terre", dur("instantane"), P("a_terre"), sauvegarde=dict(stat="force", dd=P("dd")))],
                  ["deplacement_en_ligne_droite_au_moins_4_cases_ce_tour", "cible_taille_au_plus_" + P("taille_max")], "1_par_tour")], suite=P("suite"),
  note="2024 : a_terre = 'toujours' (sans jet de sauvegarde, dd null) ; 2014 : 'si_echec'.")
C("bond", [decl("attaque_touchee", [etat("etats-a-terre", dur("instantane"), "si_echec", sauvegarde=dict(stat="force", dd=P("dd"))),
                                    dict(brique="action_accordee", action=P("attaque_bonus"), type_action="action_bonus", condition=["cible_a_terre"])],
                ["deplacement_en_ligne_droite_au_moins_4_cases_ce_tour"], "1_par_tour")])
C("dechainement", [decl("degats_a_une_creature_deja_en_peril", [dict(brique="deplacement", mode="libre", cases="moitie_vitesse", type_action="action_bonus"),
                                                                dict(brique="action_accordee", action="saignee", type_action="action_bonus")], [], "1_par_jour")])
C("implacable", [decl("je_tomberais_a_0", [dict(brique="resultat_force", valeur="1_pv")], ["degats_au_plus_" + P("seuil")])], recharge="repos_court")
C("sensibilite-au-soleil", [mod("Sensibilité au soleil", "desavantage_attaques_et_perception_vue", True, PERM, condition=["en_plein_soleil"])])
C("intangible", [mod("Intangible", "traverse_creatures_et_objets", True, PERM, degats_si_finit_dedans=D(1, 10)),
                 mod("Intangible", "resistances", ["acide", "feu", "foudre", "tonnerre", "contondant_perforant_tranchant_non_magiques"], PERM)])
C("regeneration", [decl("debut_de_mon_tour", [dict(brique="soin", des=P("pv"), cible="soi")], ["pv_au_moins_1", "pas_subi_" + P("sauf") + "_depuis_mon_tour"])])
C("lancer-de-rocher", [dict(brique="attaque_arme", distance=True, portee=P("portee"), des=P("des"), type="contondant",
                            effets_si_touche=P("effet"))], type_action="dans_multiattaque")
C("paralysie-au-contact", [decl("attaque_touchee", [etat("etats-paralyse", P("duree"), "si_echec", sauvegarde=dict(stat="constitution", dd=P("dd")),
                                                         sauvegarde_chaque_tour=P("sauvegarde_chaque_tour"))], [P("attaque"), "cible_pas_mort_vivant"] + [P("exclus")])],
  note="2024 (goule, blême) : paralysé jusqu'à la fin de son tour suivant, pas de nouveau jet. Liche : sans jet, jusqu'au début du tour suivant de la liche (dd null).")
C("absorption-de-vie", [decl("attaque_touchee", [mod("Absorption de vie", "pv_max", "-degats_necrotiques", dur("repos_long"), quand="si_echec",
                                                      sauvegarde=dict(stat="constitution", dd=P("dd")), mort_si_pv_max_0=True)], [P("attaque")])],
  note="2024 : spectre sans jet (dd null, réduit à chaque coup) ; nécronte : action à JS Con DD 13 qui remplace une attaque. "
       "Mort rare (Provisoire) : PV max 0 = à terre et stable, pas mort.")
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
C("poison-a-la-touche", [decl("attaque_touchee", [dict(brique="degats", des=P("des"), type=P("type"), sauvegarde=dict(stat="constitution", dd=P("dd")), moitie_si_reussite=True,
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

# ---- Generiques ajoutes pour D&D 2024 (15 dec.)
C("fureur-du-peril", [mod("Fureur du péril", "avantage_attaques", True, PERM, condition=["en_peril"])])
C("renverse-a-la-touche", [decl("attaque_touchee", [etat("etats-a-terre", dur("instantane"))], [P("attaque"), "cible_taille_au_plus_" + P("taille_max")])],
  note="2024 : à terre sans jet de sauvegarde.")
C("expose-a-la-touche", [decl("attaque_touchee", [mod("Exposé", "avantage_prochaine_attaque_contre_moi", True, dur("jusqu_au_debut_du_tour_du_lanceur"))], [P("attaque")])])
C("repli-aerien", [mod("Repli aérien", "pas_d_attaque_d_opportunite_en_volant", True, PERM)])
C("degats-si-avantage", [decl("attaque_touchee", [dict(brique="degats", des=P("des"), type="comme_arme")], ["attaque_avec_avantage"])])
C("malediction-au-contact", [decl("attaque_touchee", [etat("maudit", dur("dissipation"), etat_sans_fiche=True, effets_etat=P("effets"))], [P("attaque")])],
  note="Rakshasa : pas de bénéfice des repos ; momie auguste : pas de soins ni de repos long, PV max -3d6 par 24 h.")
C("injonction-lugubre", [zone("aura", 6, dur("instantane"), a_l_apparition=[deg(8, 6, "psychique", sauvegarde=dict(stat="sagesse", dd=18), moitie_si_reussite=False),
                                                                           etat("etats-effraye", dur("rounds", 1), "si_echec"), etat("etats-neutralise", dur("rounds", 1), "si_echec")])],
  recharge="5-6", type_action="action")
C("aspersion-de-zone", [zone(P("forme"), P("taille"), dur("instantane"), a_l_apparition=[dict(brique="degats", des=P("des"), type=P("type"),
                                                                                                sauvegarde=dict(stat=P("stat"), dd=P("dd")), moitie_si_reussite=True),
                                                                                           etat(P("etat"), dur("rounds", 1), "si_echec")])],
  recharge=P("recharge"), type_action="action", note="Zones à dégâts 2024 hors souffle : saut de la bulette, tempête du géant des tempêtes, charge du centaure.")
C("regard-effroyable", [dict(brique="choix_cible", portee=12, effets=[dict(brique="degats", des=D(6, 6, 4), type="psychique", sauvegarde=dict(stat="sagesse", dd=17)),
                                                                    etat("etats-paralyse", dur("rounds", 1), "si_echec")])], type_action="dans_multiattaque")
C("festin-d-essence-vitale", [dict(brique="choix_cible", portee=1, cible="creature_a_0_pv", effets=[dict(brique="resultat_force", valeur="mort_si_echec",
                                                                                                         sauvegarde=dict(stat="constitution", dd=10)),
                                                                                                    dict(brique="soin", des=D(3, 6), cible="soi", quand="si_echec")])],
  type_action="action_bonus", note="À décider en Mort rare : le feu follet n'est pas parmi les 6 qui achèvent (décision du 14 déc.) ; proposé : inactif contre les héros.")

# Correctifs : monstre -> capacites (generiques ou deja dans l'app) et parametres. Les 9 de J1 sont exclus.
J1 = {"loup", "gobelin", "chef-de-bande-gobelin-leger", "hobgobelin", "orc", "squelette", "zombie", "araignee-geante", "ogre"}
def MA(n, att): return ("multiattaque", dict(nombre=n, attaques=att))
def SO(forme, taille, des, typ, stat, dd, variante=None): return ("souffle", dict(forme=forme, taille=taille, des=des, type=typ, stat=stat, dd=dd, variante=variante))
def DR(presence, souffle, ma="effroi + morsure + 2 griffes", leg=("détection", "queue", "battement d'ailes (2)")):
    return [MA(3, ma), ("presence-terrifiante", dict(dd=presence)), souffle, ("resistance-legendaire", dict(par_jour=3)), ("actions-legendaires", dict(nombre=3, options=list(leg)))]
def SI(sorts, carac, dd): return ("sorts-innes", dict(sorts=["sorts-" + s for s in sorts], carac=carac, dd=dd))
def DR(souffle, leg, rl=3, autre=None, ma="3 Saignées (une peut être remplacée par un sort ou le souffle secondaire)"):
    out = [MA(3, ma), souffle, ("resistance-legendaire", dict(par_jour=rl, antre=rl + 1)), ("actions-legendaires", dict(nombre=3, antre=4, options=list(leg)))]
    if autre: out.append(("souffle", autre))
    return out
def AT(att, taille="grande"): return ("renverse-a-la-touche", dict(attaque=att, taille_max=taille))
def CH(des, taille="moyenne", suite=None): return ("charge", dict(bonus=des, dd=None, a_terre="toujours", taille_max=taille, suite=suite))
PO = lambda des, att, etat="aucun", typ="poison": ("poison-a-la-touche", dict(des=des, dd=None, type=typ, attaque=att, duree=dur("rounds", 1), etat=etat))
M = {
 "ours-brun-noir-polaire": [MA(2, "griffe + morsure (brun) ; 2 Saignées (noir, polaire)"), AT("griffe"), dict(note="Ours noir et polaire : 2 Saignées, pas de mise à terre.")],
 "sanglier": [CH(D(1, 6)), ("fureur-du-peril", {})],
 "lion": ["capacites-tactique-de-meute", MA(2, "2 Saignées (une peut être Rugissement)"),
          ("rugissement", dict(dd=11, note="2024 lion : Effrayé jusqu'au début de son tour suivant, rayon 3 cases ; pas la version du sphinx")),
          dict(note="Saut avec élan : 5 cases de saut en longueur après 2 cases d'élan (déplacement seulement).")],
 "hyene": ["capacites-tactique-de-meute"],
 "cheval-de-selle-de-trait-de-guerre": [CH(D(2, 4), "grande"), dict(note="Destrier seulement (cheval de guerre) ; chevaux de selle et de trait : aucun pouvoir.")],
 "aigle-geant": [MA(2, "2 Saignées +1d6 radiants"), PO(D(1, 6), "saignee", typ="radiant")],
 "licorne": [("resistance-a-la-magie", {}), ("resistance-legendaire", dict(par_jour=3)), MA(2, "Corne radiante + Sabots"),
             ("toucher-guerisseur", dict(note="2024 : Faveur de la licorne, action bonus 3/jour : restauration partielle ou soins")),
             ("actions-legendaires", dict(nombre=3, options=["Corne la première (demi-vitesse sans opportunité + Corne radiante)", "Pavois chatoyant (3d6 PV temporaires et +2 CA)"])),
             SI(["detection-du-mal-et-du-bien", "druidisme", "apaisement-des-emotions", "dissipation-du-mal-et-du-bien", "enchevetrement", "mot-de-retour", "passage-sans-trace"], "charisme", 14)],
 "qilin-ki-rin": [MA(3, "2 sabots + corne"), ("resistance-a-la-magie", {}), SI(["lumieres-dansantes", "soins", "vol", "invisibilite-superieure", "bouclier", "eclair"], "sagesse", 20),
                  dict(note="Absent du SRD 5.2 : fiche 2014 gardée (À décider).")],
 "armure-animee": [MA(2, "2 Coups"), dict(note="2024 : plus de Faux-semblant ; Vision aveugle 12 cases.")],
 "dragon-rouge": DR(SO("cone", 12, D(17, 6), "feu", "dexterite", 21), ["Assaut incisif (demi-vitesse + Saignée)", "Autorité naturelle (injonction)", "Rayons ignés (rayon ardent)"])
                 + [SI(["detection-de-la-magie", "injonction", "rayon-ardent", "boule-de-feu"], "charisme", 20)],
 "dragon-vert": DR(SO("cone", 12, D(16, 6), "poison", "constitution", 18), ["Assaut incisif", "Invasion mentale (épine mentale)", "Miasmes nocifs (sphère 4 cases, 2d6 poison, -2 CA, Con DD 17)"])
                + [SI(["detection-de-la-magie", "epine-mentale", "quete"], "charisme", 17), mod("Amphibie", "respire_sous_l_eau", True, PERM)],
 "dragon-d-or": DR(SO("cone", 12, D(12, 10), "feu", "dexterite", 21), ["Assaut incisif", "Bannissement (3d6 force, Neutralisé, Cha DD 21)", "Lumière traçante (rayon traçant)"],
                   autre=dict(forme="cone", taille=12, des=None, type=None, stat="force", dd=21, variante="Souffle affaiblissant : Désavantage en Force et -1d6 aux dégâts, sans recharge, remplace une Saignée"))
                + [SI(["changement-de-forme", "detection-de-la-magie", "rayon-tracant", "colonne-de-flamme", "zone-de-verite"], "charisme", 21), mod("Amphibie", "respire_sous_l_eau", True, PERM)],
 "dragon-d-argent": DR(SO("cone", 12, D(12, 8), "froid", "constitution", 20), ["Assaut incisif", "On ne bouge plus (immobilisation de monstre)", "Rafale gelée (ligne 12 cases, 4d6 froid, recul 6 cases, Dex DD 19)"],
                       autre=dict(forme="cone", taille=12, des=None, type=None, stat="constitution", dd=20, variante="Souffle paralysant : Neutralisé puis Paralysé au 2e échec, sans recharge, remplace une Saignée"))
                    + [SI(["changement-de-forme", "couteau-de-glace", "detection-de-la-magie", "immobilisation-de-monstre", "tempete-de-grele", "zone-de-verite"], "charisme", 19)],
 "dragon-de-cuivre": DR(SO("ligne", 12, D(12, 8), "acide", "dexterite", 18), ["Assaut incisif", "Décharge mentale (épine mentale)", "Gloussement magique (7d6 psychiques, -1d6 aux tests, Cha DD 17)"],
                        autre=dict(forme="cone", taille=12, des=None, type=None, stat="constitution", dd=18, variante="Souffle ralentissant : demi-vitesse, pas de réaction, action ou action bonus, sans recharge"))
                     + [SI(["changement-de-forme", "detection-de-la-magie", "epine-mentale", "illusion-mineure", "image-majeure", "restauration-supreme"], "charisme", 17)],
 "dragon-d-airain": DR(SO("ligne", 12, D(10, 8), "feu", "dexterite", 18), ["Assaut incisif", "Lumière aveuglante (rayon ardent)", "Sables brûlants (6d8 feu, demi-vitesse, Dex DD 16)"],
                       autre=dict(forme="cone", taille=12, des=None, type=None, stat="constitution", dd=18, variante="Souffle soporifique : Neutralisé puis Inconscient 10 min au 2e échec, sans recharge"))
                    + [SI(["changement-de-forme", "communication-avec-les-animaux", "detection-de-la-magie", "illusion-mineure", "rayon-ardent", "controle-du-climat", "detection-des-pensees"], "charisme", 16)],
 "dragon-feerique": [("souffle-euphorisant", {}), ("resistance-a-la-magie", {}), SI(["lumieres-dansantes", "illusion-mineure", "image-silencieuse"], "charisme", 13),
                     mod("Invisibilité supérieure", "invisible_a_volonte", True, PERM), dict(note="Absent du SRD 5.2 : fiche 2014 gardée (À décider ; le plus proche : Pseudodragon).")],
 "dracoliche": [MA(3, "effroi + morsure + 2 griffes"), ("presence-terrifiante", dict(dd=19)), SO("cone", 18, D(16, 10), "foudre", "dexterite", 20),
                ("resistance-legendaire", dict(par_jour=3)), ("actions-legendaires", dict(nombre=3, options=["détection", "queue", "battement d'ailes (2)"])), ("resistance-a-la-magie", {}),
                dict(note="Absent du SRD 5.2 : fiche 2014 gardée (À décider).")],
 "vouivre": [MA(2, "Dard + Morsure"), PO(D(7, 6), "dard", etat="si_touche")],
 "gargouille": [MA(2, "2 Griffes"), ("repli-aerien", {}), dict(note="2024 : plus de Faux-semblant.")],
 "dryade": [("resistance-a-la-magie", {}), MA(1, "Vrille cinglante ou Décharge d'épines, + charme-monstre"),
            SI(["amitie-avec-les-animaux", "charme-monstre", "druidisme", "enchevetrement", "passage-sans-trace"], "charisme", 14),
            mod("Passage par les arbres", "teleportation_d_arbre_en_arbre", 12, PERM, type_action="action_bonus")],
 "esprit-follet-sprite": [("fleche-du-sommeil", dict(note="2024 : Arc enchanté, 1 dégât et Charmé jusqu'au début du tour suivant de l'esprit follet, sans jet")),
                          mod("Invisibilité", "invisible_a_volonte", True, PERM, fin_si=["attaque_ou_sort"])],
 "lutin-pixie": [("resistance-a-la-magie", {}), mod("Invisibilité superficielle", "invisible_a_volonte", True, PERM),
                 SI(["confusion", "sommeil", "levitation", "lumieres-dansantes", "enchevetrement", "metamorphose", "image-silencieuse"], "charisme", 12),
                 dict(note="Absent du SRD 5.2 : fiche 2014 gardée (À décider).")],
 "satyre": [("resistance-a-la-magie", {}), dict(note="2024 : plus de flûte ; Sabots repoussent de 2 cases (taille M au plus) ; Moquerie 1d6+2 psychiques, Sag DD 12, 18 cases.")],
 "chien-esquiveur": [("teleportation-courte", dict(cases=8, recharge="4-6"))],
 "guenaude-verte": [MA(2, "2 Griffes +1d6 poison"), PO(D(1, 6), "griffe"), SI(["deguisement", "illusion-mineure", "invisibilite", "lumieres-dansantes", "rayon-empoisonne"], "sagesse", 12),
                    mod("Amphibie", "respire_sous_l_eau", True, PERM), dict(note="Magie d'assemblée (hors combat) non recettée.")],
 "rakshasa": [MA(3, "3 Contacts maudits +3d12 nécrotiques"), PO(D(3, 12), "contact_maudit", typ="necrotique"),
              ("malediction-au-contact", dict(attaque="contact_maudit", effets=["pas_de_benefice_des_repos"])),
              mod("Résistance à la magie suprême", "reussite_auto_sauvegardes_contre_sorts", True, PERM), ("injonction-lugubre", {}),
              SI(["deguisement", "detection-de-la-magie", "detection-des-pensees", "illusion-mineure", "main-du-mage", "changement-de-plan", "image-majeure", "invisibilite", "vol"], "charisme", 18)],
 "geant-des-collines": [MA(2, "Arbre-massue ou Lancer de détritus"), AT("arbre_massue"),
                        ("lancer-de-rocher", dict(portee=12, des=D(2, 10, 5), effet="Empoisonné jusqu'à la fin de son tour suivant, sans jet"))],
 "geant-de-pierre": [MA(2, "Gourdin de pierre ou Rocher"), ("lancer-de-rocher", dict(portee=12, des=D(2, 8, 6), effet="à terre sans jet (taille G au plus)")),
                     decl("touche_a_distance_contondant_perforant_tranchant", [dict(brique="resultat_force", valeur="degats_reduits_de_1d10_plus_6")], [], "recharge_5_6")],
 "geant-des-nuages": [MA(2, "Masse d'armes tonitruante ou Nuage de tonnerre (Neutralisé)"),
                      SI(["detection-de-la-magie", "lumiere", "nappe-de-brouillard", "controle-du-climat", "forme-gazeuse", "telekinesie", "foulee-brumeuse"], "charisme", 15)],
 "geant-des-tempetes": [MA(2, "Épée des orages ou Foudroiement (Assourdi et Aveuglé)"), mod("Amphibie", "respire_sous_l_eau", True, PERM),
                        ("aspersion-de-zone", dict(forme="cylindre", taille=2, des=D(10, 10), type="foudre", stat="dexterite", dd=18, etat=None, recharge="5-6"))],
 "ettin": [MA(2, "Hache d'armes + Morgenstern"), AT("hache_d_armes"), mod("Morgenstern", "desavantage_prochaine_attaque_de_la_cible", True, dur("rounds", 1)),
           dict(note="2024 : immunités d'état (Assourdi, Aveuglé, Charmé, Effrayé, Étourdi, Inconscient) à la place de Deux têtes.")],
 "troll": [MA(3, "3 Saignées"), ("regeneration", dict(pv=15, sauf="acide_ou_feu")),
           dict(note="Membres abominables (4/jour) et Charge (action bonus, demi-vitesse) non recettés ; le troll ne meurt que s'il commence son tour à 0 PV sans régénérer.")],
 "titan": [MA(2, "2 poings"), ("lancer-de-rocher", dict(portee=20, des=D(6, 10, 10), effet=None)), ("resistance-legendaire", dict(par_jour=1)), dict(note="Absent du SRD 5.2 (À décider).")],
 "jotun": [MA(2, "2 haches"), ("lancer-de-rocher", dict(portee=12, des=D(4, 10, 7), effet=None)), dict(note="Absent du SRD 5.2 (À décider).")],
 "pnj-combattants-garde-bandit-chef-bandit-chevalier-": [MA(2, "2 attaques (chef de bande, chevalier, vétéran)"), ("parade", dict(bonus=2)),
                                                          dict(note="Garde et bandit : une attaque, aucun pouvoir. Chevalier : +1d8 radiants. Commandement disparaît en 2024.")],
 "pnj-discrets-eclaireur-espion-assassin": ["capacites-ruse", MA(2, "2 attaques (éclaireur), 3 (assassin)"), PO(D(2, 6), "toutes"),
                                            dict(note="2024 : plus d'Attaque sournoise ni d'Assassinat. Espion +2d6 poison ; assassin +5d6 (contact, Empoisonné) ou +6d6 (distance), Esquive totale. "
                                                      "Éclaireur : aucun pouvoir.")],
 "pnj-civils-noble-roturier": [("parade", dict(bonus=2)), dict(note="Parade : noble seulement. Roturier : Formation (une compétence avec Avantage).")],
 "pnj-religieux-cultiste-fanatique-acolyte-pretre-dru": [SI(["lumiere", "thaumaturgie", "injonction", "immobilisation-de-personne", "arme-spirituelle", "benediction", "mot-de-guerison",
                                                              "sanctuaire", "esprits-gardiens", "dissipation-de-la-magie", "restauration-partielle", "druidisme", "enchevetrement",
                                                              "vague-tonnante", "rayon-de-lune"], "sagesse", 13),
                                                          dict(note="2024 : plus de Dévotion obscure. Fanatique DD 12 ; prêtre et druide DD 13 ; armes avec dégâts « en plus » (nécrotique, radiant, poison).")],
 "pnj-mages-mage-archimage": [MA(3, "3 Jaillissements arcaniques (4 pour l'archimage)"),
                              SI(["armure-du-mage", "detection-de-la-magie", "boule-de-feu", "invisibilite", "cone-de-froid", "vol", "foulee-brumeuse", "bouclier", "contresort", "eclair"], "intelligence", 14),
                              ("resistance-a-la-magie", {}), dict(note="Résistance à la magie : archimage seulement (DD 17). Magie protectrice 3/jour : bouclier ou contresort.")],
 "gobelours": [("agrippe-a-la-touche", dict(dd=12, attaque="empoignade", entrave=False)), dict(note="2024 : plus de Brute ni d'Attaque surprise ; Marteau léger avec Avantage contre la cible agrippée.")],
 "kobold": ["capacites-tactique-de-meute", ("sensibilite-au-soleil", {})],
 "gnoll": [("dechainement", {})],
 "loup-garou": ["capacites-tactique-de-meute", MA(2, "Éraflure ou Arc long (une peut être Morsure)"), ("lycanthropie", dict(dd=12)),
                dict(note="2024 : plus d'immunité aux armes ordinaires.")],
 "ankheg": [("agrippe-a-la-touche", dict(dd=13, attaque="morsure", entrave=False)), PO(D(1, 6), "morsure", typ="acide"), ("jet-d-acide", dict(taille=6, des=D(4, 6), dd=12)),
            dict(note="Aspersion acide : recharge 6 seulement.")],
 "bulette": [MA(2, "2 Morsures"), ("aspersion-de-zone", dict(forme="saut", taille=3, des=D(3, 12), type="contondant", stat="dexterite", dd=15, etat="etats-a-terre", recharge=None))],
 "centaure": [MA(2, "Pique ou Arc long"), ("aspersion-de-zone", dict(forme="charge_traversante", taille=None, des=D(1, 6, 4), type="contondant", stat="force", dd=14, etat="etats-a-terre", recharge="5-6"))],
 "chimere": [MA(3, "Coup de bélier + Griffe + Morsure (Griffe remplaçable par le souffle)"), AT("coup_de_belier", "moyenne"), SO("cone", 3, D(7, 8), "feu", "dexterite", 15),
             ("degats-si-avantage", dict(des=D(2, 6)))],
 "cocatrix": [("morsure-petrifiante", dict(dd=11))],
 "ettercap": [MA(2, "Griffe + Morsure"), ("toile-ettercap", dict(note="2024 : Filandre, JS Dex DD 12 ; Traction en action bonus (5 cases)")), PO(D(1, 4), "morsure", etat="si_touche"),
              "capacites-pattes-d-araignee"],
 "griffon": [MA(2, "2 Saignées"), ("agrippe-a-la-touche", dict(dd=14, attaque="saignee", entrave=False))],
 "harpie": [("chant-envoutant", dict(dd=11))],
 "hippogriffe": [MA(2, "2 Saignées"), ("repli-aerien", {})],
 "hibours-owlbear": [MA(2, "2 Saignées")],
 "manticore": [MA(3, "Saignée ou Piquant caudal, au choix"), dict(note="2024 : plus de limite de piquants.")],
 "mimique": [("agrippe-a-la-touche", dict(dd=13, attaque="pseudopode", entrave=False)), PO(D(1, 8), "toutes", typ="acide"), mod("Engluage", "colle_aux_objets", True, PERM),
             dict(note="Morsure 2d8+3 contre une cible agrippée. 2024 : plus de Faux-semblant ; Changement d'aspect en action bonus.")],
 "roc": [MA(2, "2 Becs (un peut être Serres)"), ("agrippe-a-la-touche", dict(dd=19, attaque="serres", entrave=True))],
 "androsphinx": [MA(2, "2 Griffes + Rugissement"), ("rugissement", dict(dd=20)), ("resistance-legendaire", dict(par_jour=3)),
                 ("actions-legendaires", dict(nombre=3, options=["Poids des années (Épuisement, Con DD 16)", "Traque arcanique (téléport 6 cases + Griffe)"])),
                 SI(["detection-du-mal-et-du-bien", "thaumaturgie", "detection-de-la-magie", "dissipation-de-la-magie", "festin-des-heros", "restauration-supreme", "zone-de-verite"], "sagesse", 20),
                 dict(note="Rugissement 2024 : 1er Effrayé, 2e Paralysé, 3e 8d10 tonnerre et à terre, DD 20 ; la recette générique (DD 18, 2e Assourdi) est celle de 2014 et doit suivre ces paramètres.")],
 "ver-pourpre": [MA(2, "Dard caudal + Morsure"), PO(D(10, 6), "dard"), ("agrippe-a-la-touche", dict(dd=19, attaque="morsure", entrave=True)),
                 ("avaler", dict(degats=D(5, 6), sortie="30 dégâts en un tour depuis l'intérieur, Con DD 21 ; 2024 : action bonus, JS For DD 19, cible agrippée"))],
 "worg": [("expose-a-la-touche", dict(attaque="morsure"))],
 "sylvanien-treant": [MA(2, "2 Coups"), ("lancer-de-rocher", dict(portee=36, des=D(4, 10, 6), effet=None)), ("animer-les-arbres", {}),
                      mod("Monstre de siège", "degats_aux_structures", 2, PERM), dict(note="2024 : Pluie d'écorce (perforant) ; plus de Faux-semblant.")],
 "arbre-eveille": [dict(note="2024 : aucun pouvoir (allonge 2 cases).")],
 "brindilles-malfaisantes-blights": [("faux-semblant", {}), dict(note="Absent du SRD 5.2 : fiche 2014 gardée (À décider ; le plus proche : Arbuste éveillé).")],
 "goule": [MA(2, "2 Morsures +1d6 nécrotiques (ou Griffe paralysante)"), PO(D(1, 6), "morsure", typ="necrotique"),
           ("paralysie-au-contact", dict(dd=10, attaque="griffe", exclus="cible_pas_elfe", duree=dur("rounds", 1), sauvegarde_chaque_tour=False))],
 "bleme-ghast": [("paralysie-au-contact", dict(dd=10, attaque="griffe", exclus="aucun", duree=dur("rounds", 1), sauvegarde_chaque_tour=False)), ("puanteur", dict(dd=10)),
                 PO(D(2, 8), "morsure", typ="necrotique"), dict(note="2024 : plus de Défi au renvoi ; Griffe OU Morsure (pas de multiattaque).")],
 "ombre": [("drain-de-force", {}), ("sensibilite-au-soleil", {}),
           dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["se_cacher"], condition=["lumiere_faible_ou_tenebres"]),
           dict(note="2024 : plus d'Intangible ; résistances acide, feu, foudre, froid, tonnerre ; Informe.")],
 "spectre": [("absorption-de-vie", dict(dd=None, attaque="absorption_de_vie")), ("intangible", {}), ("sensibilite-au-soleil", {})],
 "necrophage-wight": [MA(2, "Épée ou Arc nécrotiques (une peut être Absorption de vie)"), PO(D(1, 8), "toutes", typ="necrotique"),
                      ("absorption-de-vie", dict(dd=13, attaque="absorption_de_vie")), ("sensibilite-au-soleil", {})],
 "fantome": [MA(2, "2 Contacts flétrissants"), ("possession", dict(dd=13, note="2024 : recharge 6")), ("intangible", {}),
             dict(note="2024 : plus de Visage horrifiant ; Forme éthérée.")],
 "banshee": [("gemissement", dict(dd=13)), ("visage-horrifiant", dict(dd=13)), ("intangible", {}), dict(note="Absent du SRD 5.2 : fiche 2014 gardée (À décider).")],
 "seigneur-momie": [MA(1, "Poing putréfié ou Conduit d'énergie négative, + Regard effroyable"), ("regard-effroyable", {}), PO(D(3, 6), "poing", typ="necrotique"),
                    ("malediction-au-contact", dict(attaque="poing", effets=["pas_de_soins", "pas_de_repos_long", "pv_max_-3d6_par_24h"])),
                    ("resistance-a-la-magie", {}), ("resistance-legendaire", dict(par_jour=3)),
                    ("actions-legendaires", dict(nombre=3, options=["attaque", "Injonction effroyable", "Regard de biais"])),
                    SI(["dissipation-de-la-magie", "thaumaturgie", "animation-des-morts", "contamination", "fleau-d-insectes"], "sagesse", 17),
                    dict(note="À décider en Mort rare : « tombe à 0 PV = réduit en poussière » ; la momie n'est pas parmi les 6 qui achèvent. Proposé : sans effet sur les héros.")],
 "liche": [("resistance-legendaire", dict(par_jour=4)), MA(3, "Contact paralysant ou Explosion occulte"),
           ("paralysie-au-contact", dict(dd=None, attaque="contact_paralysant", exclus="aucun", duree=dur("rounds", 1), sauvegarde_chaque_tour=False)),
           ("actions-legendaires", dict(nombre=3, options=["Regard horrifique (terreur)", "Téléportation funeste (2d10 nécrotiques)", "Trouble vital (9d6, Con DD 20)"])),
           SI(["boule-de-feu", "detection-de-la-magie", "detection-des-pensees", "dissipation-de-la-magie", "eclair", "invisibilite", "main-du-mage", "animation-des-morts",
               "changement-de-plan", "porte-dimensionnelle", "chaine-d-eclairs", "doigt-de-mort", "mot-de-pouvoir-mortel", "bouclier", "contresort"], "intelligence", 20)],
 "demi-liche": [("hurlement", {}), ("siphon-de-vie", {}), ("resistance-legendaire", dict(par_jour=3)), ("immunite-armes-ordinaires", {}),
                ("actions-legendaires", dict(nombre=3, options=["vol", "nuage de poussière", "siphon d'énergie (2)", "malédiction viciée (3)"])), dict(note="Absent du SRD 5.2 (À décider).")],
 "vampire": [MA(2, "2 Frappes funéraires +2d6 nécrotiques + Morsure"), PO(D(2, 6), "frappe", typ="necrotique"), ("agrippe-a-la-touche", dict(dd=14, attaque="frappe", entrave=False)),
             ("morsure-du-vampire", dict(note="2024 : JS Con DD 17, 1d4+4 perforants + 3d8 nécrotiques")), ("charme-du-vampire", dict(dd=17, note="2024 : recharge 5-6, charme-personne 24 h")),
             "capacites-pattes-d-araignee", ("resistance-legendaire", dict(par_jour=3)), ("actions-legendaires", dict(nombre=3, options=["déplacement + Frappe funéraire", "Subjugation (injonction)"])),
             dict(note="2024 : plus de Régénération ; Échappatoire brumeuse à 0 PV.")],
 "feu-follet": [("festin-d-essence-vitale", {}), ("intangible", {}), mod("Disparition", "invisible_a_volonte", True, PERM, fin_si=["attaque_ou_festin"])],
 "chevalier-de-la-mort": [MA(3, "3 épées longues"), ("parade", dict(bonus=6)), ("orbe-de-feu-infernal", {}), ("resistance-a-la-magie", {}),
                          mod("Commandant mort-vivant", "avantage_contre_renvoi_allies", True, PERM, aura=12),
                          SI(["commandement", "immobilisation-de-personne", "fleau", "dissipation-de-la-magie", "bannissement"], "charisme", 18),
                          dict(note="Absent du SRD 5.2 : fiche 2014 gardée (À décider).")],
}

# Les 9 monstres de J1 (recettes dans j1/recettes_j1.json) : correctifs 2024 qui remplacent ceux de J1.
J1_2024 = {
 "loup": ["capacites-tactique-de-meute", AT("morsure", "moyenne"), dict(note="Remplace capacites-morsure-qui-renverse (2014, For DD 11) : à terre sans jet.")],
 "gobelin": ["capacites-fuite-agile", ("degats-si-avantage", dict(des=D(1, 4)))],
 "chef-de-bande-gobelin-leger": ["capacites-fuite-agile", ("degats-si-avantage", dict(des=D(1, 4))),
                                 dict(note="Fiche propre au jeu (chef allégé du donjon J1), gardée : le Chef gobelin 2024 (FP 1) est trop fort pour un héros seul de J1 (47 % contre 83 %).")],
 "hobgobelin": ["capacites-tactique-de-meute", PO(D(3, 4), "arc_long"), dict(note="Remplace capacites-avantage-martial (disparu en 2024).")],
 "orc": ["capacites-agressif", dict(note="Absent du SRD 5.2 : fiche 2014 gardée (À décider).")],
 "squelette": [dict(note="Aucun pouvoir ; immunités Empoisonné et Épuisement, vulnérable au contondant.")],
 "zombie": ["capacites-tenacite-des-morts-vivants", dict(note="Inchangé en 2024 (JS Con DD 5 + dégâts, sauf radiant ou critique).")],
 "araignee-geante": [PO(D(2, 6), "morsure"), "capacites-toile", "capacites-pattes-d-araignee",
                     dict(note="Remplace capacites-morsure-venimeuse (2014, 2d8 avec jet) : +2d6 poison sans jet. Toile 2024 : JS Dex DD 13, 12 cases, recharge 5-6 "
                               "(la recette J1 utilise un jet d'attaque : paramètre à changer).")],
 "ogre": [dict(note="Aucun pouvoir.")],
}

ABSENTS_SRD52 = {"qilin-ki-rin", "dragon-feerique", "lutin-pixie", "dracoliche", "titan", "jotun", "brindilles-malfaisantes-blights", "banshee", "demi-liche", "chevalier-de-la-mort"}
VERIFIE = {k: ("fiche 2014 gardée : absent du SRD 5.2 (À décider)" if k in ABSENTS_SRD52 else "relu contre le SRD 5.2.1 FR") for k in M}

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
        d["verification_15_dec"] = VERIFIE[slug]
        correctifs.append({"type": "monstre", "from": mid, "t": 1796990000000, "data": d})
    j1 = []
    for slug, items in J1_2024.items():
        caps, params, extra, notes = lier(slug, items)
        numeroter(extra, "monstres-" + slug + "@propres2024")
        d = {"capacites": caps, "remplace": "j1/recettes_j1.json correctifs_monstres", "verification_15_dec": "relu contre le SRD 5.2.1 FR" if slug != "orc" else "absent du SRD 5.2"}
        if params: d["parametres"] = params
        if extra: d["effets_propres"] = extra
        if notes: d["notes"] = notes
        j1.append({"type": "monstre", "from": "monstres-" + slug, "t": 1796990000000, "data": d})
    correctifs_j1 = j1
    absents = sorted({c.split("~")[0] for x in correctifs for c in x["data"]["capacites"]} - CAPS - {"capacites-" + g for g in G})
    sans = sorted(set(m[len("monstres-"):] for m in MONS) - set(M) - J1)
    doc = {"fil": "[02] Combat", "statut": "Validé pour le passage en 2024 (14 déc.) ; chiffres du SRD 5.2.1 FR relus le 15 déc. (champ verification_15_dec) ; recettes Provisoires",
           "mode_emploi": "Chaque pouvoir générique est une capacité ; « param:x » se lit dans correctifs[monstre].parametres[capacité].x. "
                          "Un même générique lié deux fois prend le suffixe ~2. effets_propres = briques propres au monstre (id <monstre>@propres#n).",
           "pouvoirs_generiques": fiches, "correctifs_monstres": correctifs, "correctifs_j1_2024": correctifs_j1,
           "controle": {"monstres_v1": len(MONS), "couverts_ici": len(correctifs), "couverts_j1": sorted(J1), "sans_recette": sans,
                        "capacites_citees_absentes": absents, "sorts_cites_hors_v1": sorted(sorts_patch), "ids_inconnus": manquants}}
    json.dump(doc, open(F + "combat/v1/recettes_v1_monstres.json", "w"), ensure_ascii=False, indent=1)
    print(len(fiches), "pouvoirs génériques ;", len(correctifs), "monstres ;", json.dumps(doc["controle"], ensure_ascii=False))

if __name__ == "__main__":
    _main()
