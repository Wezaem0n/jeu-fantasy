"""Fil [02] : recettes d'effets des sorts V1 classes 'recette' (correctifs_sorts_v1.json), meme schema que recettes_j1.json.
D&D 2024 sauf mention ; Provisoire. Ids des briques stables : <from>#<rang> (ne jamais renumeroter).
Les 4 sorts deja ecrits pour J1 (Armure de mage, Bouclier, Vague tonnante, Image silencieuse) restent dans recettes_j1.json.
Lancer : python3 recettes_v1_sorts.py -> recettes_v1_sorts.json"""
import json
T = 1796900000000
def D(n, f, b=0): return {"nombre": n, "faces": f, "bonus": b}
def dur(t, v=None): return {"type": t} if v is None else {"type": t, "valeur": v}
CONC1, CONC10, CONCH = dur("concentration", "rounds:10"), dur("concentration", "fin_action"), dur("concentration", "fin_action")
def deg(n, f, typ, quand="toujours", **k): return dict(brique="degats", quand=quand, des=D(n, f), type=typ, **k)
def mod(nom, chiffre, valeur, duree, quand="toujours", **k): return dict(brique="modificateur", quand=quand, nom=nom, chiffre=chiffre, valeur=valeur, duree=duree, **k)
def etat(e, duree, quand="toujours", **k): return dict(brique="etat", quand=quand, etat=e, duree=duree, **k)
def zone(forme, taille, duree, **k): return dict(brique="zone", quand="toujours", forme=forme, taille=taille, duree=duree, **k)
def decl(ev, eff, cond=None, limite="aucune"): return dict(brique="declencheur", quand="toujours", evenement=ev, condition=cond or [], limite=limite, effets=eff)
def sv(stat): return {"stat": stat}
R = {}
def S(slug, effets, **champs): R[slug] = dict(champs, effets=effets)
ENTRE_OU_FIN = ["entree_zone_1re_fois_du_tour", "fin_tour_dans_zone"]

# ---- niveau 0 ----
S("assistance", [mod("Assistance", "test_caracteristique", "+1d4", CONC1, filtre=["une_competence_choisie"])], duree_type="rounds", note="Surtout hors combat.")
S("coup-au-but", [dict(brique="attaque_arme", quand="toujours", carac="magie", type_option="radiant"),
                  deg(0, 6, "radiant", "si_touche", montee_tour_de_magie={"5": D(1, 6), "11": D(2, 6), "17": D(3, 6)})], duree_type="instantane")
S("gourdin-magique", [mod("Gourdin magique", "arme_baton_gourdin", {"des": D(1, 8), "carac": "magie", "type_option": "force"}, dur("rounds", 10),
                          montee_tour_de_magie={"5": D(1, 10), "11": D(1, 12), "17": D(2, 6)})], type_action="action_bonus", duree_type="rounds")
S("moquerie-cruelle", [deg(1, 6, "psychique", "si_echec", montee_tour_de_magie=True),
                       mod("Moquerie cruelle", "desavantage_prochaine_attaque", True, dur("fin_du_prochain_tour_cible"), "si_echec")], duree_type="instantane")
S("production-de-flamme", [zone("lumiere_portee", 4, dur("fin_action"), lumiere={"vive": 4, "faible": 4}),
                           dict(brique="action_accordee", quand="toujours", action="lancer_flamme", resolution="attaque_sort", portee=12,
                                effets=[deg(1, 8, "feu", "si_touche", montee_tour_de_magie=True)])], type_action="action_bonus", duree_type="fin_action")
# ---- niveau 1 ----
S("appel-de-familier", [dict(brique="invocation", quand="toujours", fiche="monstres-familier (forme au choix : chat, chouette, corbeau, rat, serpent...)", nombre=1,
                             duree=dur("dissipation"), joue="apres_invocateur", actions_permises=["aider", "se_deplacer", "se_cacher"])], duree_type="dissipation",
  note="Hors combat : eclaireur, partage des sens. Le familier ne fait pas d'attaque (D&D).")
S("bouclier-de-la-foi", [mod("Bouclier de la foi", "ca", 2, CONC10)], type_action="action_bonus", duree_type="fin_action")
S("benediction", [mod("Benediction", "attaque", "+1d4", CONC1), mod("Benediction", "sauvegarde", "+1d4", CONC1)], cibles_max=3, par_niveau_sup_cibles=1, duree_type="rounds")
S("enchevetrement", [zone("cube", 4, CONC1, terrain="difficile", a_l_apparition=[etat("etats-entrave", CONC1, sauvegarde=sv("force"))],
                          se_liberer={"action": True, "test": "force_athletisme", "contre": "dd_sorts"})], zone=4, duree_type="rounds", note="zone 2 corrigee en 4 (carre de 6 m, convention cube = cote).")
S("faveur-divine", [decl("attaque_touchee", [deg(1, 4, "radiant")], ["attaque_arme"])], type_action="action_bonus", concentration=False, duree_type="rounds", note="D&D 2024 : plus de concentration, 1 minute.")
S("fleau", [mod("Fleau", "attaque", "-1d4", CONC1, "si_echec"), mod("Fleau", "sauvegarde", "-1d4", CONC1, "si_echec")], cibles_max=3, par_niveau_sup_cibles=1, duree_type="rounds")
S("grande-foulee", [mod("Grande foulee", "vitesse", 2, dur("fin_action"))], par_niveau_sup_cibles=1, duree_type="fin_action")
S("heroisme", [mod("Heroisme", "immunite_etat", "etats-effraye", CONC1), decl("debut_tour", [dict(brique="soin", temporaire=True, fixe="mod_magie")])], duree_type="rounds")
S("lueurs-feeriques", [zone("cube", 4, dur("instantane"), a_l_apparition=[
    etat("lueurs", CONC1, sauvegarde=sv("dexterite"), effets_etat=[mod("Lueurs", "avantage_contre", True, CONC1), mod("Lueurs", "invisible_annule", True, CONC1),
                                                                   dict(brique="zone", forme="lumiere_portee", taille=2, lumiere={"faible": 2})])])], zone=4, duree_type="rounds", note="zone 2 corrigee en 4.")
S("marque-du-chasseur", [decl("attaque_touchee", [deg(1, 6, "force")], ["cible_marquee"]), mod("Marque", "avantage_perception_survie_contre", True, CONCH),
                         dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["deplacer_la_marque"], condition=["cible_marquee_a_0_pv"])],
  type_action="action_bonus", duree_type="fin_action")
S("nappe-de-brouillard", [zone("sphere", 4, CONCH, vue="bloquee", dissipe_par=["vent_fort", "bourrasque"])], duree_type="fin_action", par_niveau_sup_taille=4)
S("repli-expeditif", [dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["foncer"], duree=CONC10, immediat=True)], type_action="action_bonus", duree_type="fin_action")
S("represailles-infernales", [decl("degats_subis", [deg(2, 10, "feu", sauvegarde=sv("dexterite"), moitie_si_reussite=True, cible="auteur_des_degats")],
                                   ["auteur_vu_a_12_cases"], "1_par_round")], type_action="reaction", par_niveau_sup=1, duree_type="instantane")
S("eclair-tracant", [deg(4, 6, "radiant", "si_touche", par_niveau_sup=1), mod("Eclair tracant", "avantage_prochaine_attaque_contre", True, dur("fin_de_mon_prochain_tour"), "si_touche")],
  duree_type="instantane")
# ---- niveau 2 ----
S("agrandissement-retrecissement", [dict(brique="choix", options={
    "agrandir": [mod("Agrandi", "taille", 1, CONC1, "si_echec"), mod("Agrandi", "degats_arme", "+1d4", CONC1, "si_echec"), mod("Agrandi", "avantage_force", True, CONC1, "si_echec")],
    "retrecir": [mod("Retreci", "taille", -1, CONC1, "si_echec"), mod("Retreci", "degats_arme", "-1d4", CONC1, "si_echec"), mod("Retreci", "desavantage_force", True, CONC1, "si_echec")]})],
  sauvegarde_si="non_consentant", duree_type="rounds", note="Agrandi : occupe une case de plus de cote si la place le permet.")
S("aide", [mod("Aide", "pv_max", 5, dur("crepuscule")), dict(brique="soin", quand="toujours", fixe=5)], cibles_max=3, par_niveau_sup_valeur=5, duree_type="crepuscule")
S("amelioration-de-caracteristique", [mod("Amelioration", "avantage_tests_caracteristique", "au_choix", CONCH)], duree_type="fin_action", note="Surtout hors combat.")
S("apaisement-des-emotions", [zone("sphere", 4, dur("instantane"), a_l_apparition=[dict(brique="choix", quand="si_echec", options={
    "suspendre": [mod("Apaise", "suspend_etats", ["etats-charme", "etats-effraye"], CONC1)], "indifference": [mod("Apaise", "hostilite_suspendue", True, CONC1, fin_si=["attaque_ou_degats"])]})])],
  sauvegarde_stat="charisme", duree_type="rounds")
S("arme-magique", [mod("Arme magique", "arme_bonus", 1, dur("fin_action"))], type_action="action_bonus", concentration=False, par_niveau_sup_note="+2 au niveau 4, +3 au niveau 6", duree_type="fin_action")
S("bourrasque", [zone("ligne", 12, CONC1, largeur=2, a_l_apparition=[dict(brique="deplacement", quand="si_echec", mode="pousser", cases=3, depuis="lanceur", sauvegarde=sv("force"))],
                      debut_tour_dedans=[dict(brique="deplacement", quand="si_echec", mode="pousser", cases=3, depuis="lanceur", sauvegarde=sv("force"))],
                      terrain="double_vers_le_lanceur", dissipe=["gaz", "brouillard"], eteint=["flammes_non_protegees"])],
  action_bonus_par_tour="changer_direction", duree_type="rounds")
S("chauffer-le-metal", [deg(2, 8, "feu"), dict(brique="choix_cible", quand="toujours", condition=["tient_objet_metal"],
                                               effets=[dict(brique="lacher_objet", sauvegarde=sv("constitution"), quand="si_echec"),
                                                       mod("Metal brulant", "desavantage_attaques_tests", True, dur("debut_de_mon_prochain_tour"), "si_reussite_et_garde")]),
                        dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["redegats_2d8"], duree=CONC1)],
  filtre="objet de metal porte (arme ou armure de metal)", par_niveau_sup=1, duree_type="rounds")
S("croissance-d-epines", [zone("sphere", 4, CONC10, terrain="difficile", par_case_parcourue=[deg(2, 4, "perforant")],
                               camoufle={"test": "sagesse_perception", "contre": "dd_sorts"})], duree_type="fin_action")
S("flou", [mod("Flou", "desavantage_contre", True, CONC1, sauf=["vision_aveugle", "vision_veritable"])], duree_type="rounds")
S("lame-de-feu", [dict(brique="action_accordee", quand="toujours", action="frappe_lame", resolution="attaque_sort_contact", effets=[deg(3, 6, "feu", "si_touche", bonus="mod_magie")]),
                  zone("lumiere_portee", 2, CONC10, lumiere={"vive": 2, "faible": 2})], type_action="action_bonus", par_niveau_sup=1, duree_type="fin_action")
S("lien-de-protection", [mod("Lien de protection", "ca", 1, dur("fin_action")), mod("Lien de protection", "sauvegarde", 1, dur("fin_action")),
                         mod("Lien de protection", "resistance", "tous", dur("fin_action")), decl("degats_subis", [dict(brique="degats_copie", cible="lanceur")])],
  fin_si=["lanceur_a_0_pv", "distance_plus_de_12_cases"], duree_type="fin_action")
S("pas-brumeux", [dict(brique="deplacement", quand="toujours", mode="teleporter", cases=6, vers="case_vue_libre")], type_action="action_bonus", duree_type="instantane")
S("pattes-d-araignee", [mod("Pattes d'araignee", "deplacement", "escalade_murs_plafonds_mains_libres", CONCH)], categorie_combat="recette", duree_type="fin_action",
  note="Brique modificateur et non zone (correction du classement).")
S("peau-d-ecorce", [mod("Peau d'ecorce", "ca_min", 17, dur("fin_action"))], type_action="action_bonus", concentration=False, duree_type="fin_action")
S("protection-contre-le-poison", [dict(brique="dissipation", quand="toujours", famille="etats-empoisonne", niveau_max="tous"),
                                  mod("Protection", "resistance", "poison", dur("fin_action")), mod("Protection", "avantage_sauvegarde_contre", "etats-empoisonne", dur("fin_action"))], duree_type="fin_action")
S("rayon-affaiblissant", [mod("Affaibli", "desavantage_force_d20", True, CONC1, "si_echec", sauvegarde_fin_tour=sv("constitution")),
                          mod("Affaibli", "degats_infliges", "-1d8", CONC1, "si_echec"),
                          mod("Affaibli", "desavantage_prochaine_attaque", True, dur("debut_de_mon_prochain_tour"), "si_reussite")], duree_type="rounds")
S("rayon-de-lune", [zone("cylindre", 1, CONC1, declenche=ENTRE_OU_FIN, effets=[deg(2, 10, "radiant", sauvegarde=sv("constitution"), moitie_si_reussite=True),
                                                                              mod("Lumiere lunaire", "metamorphe_reprend_forme", True, dur("instantane"), "si_echec")],
                         lumiere={"faible": 1}, deplacable={"action": "action_bonus", "cases": 12})], par_niveau_sup=1, duree_type="rounds")
S("silence", [zone("sphere", 4, CONC10, effets_dedans=[etat("etats-assourdi", dur("tant_que_dedans")), mod("Silence", "immunite", "tonnerre", dur("tant_que_dedans")),
                                                       mod("Silence", "interdit_sorts_verbaux", True, dur("tant_que_dedans"))])], rituel=True, duree_type="fin_action")
S("sphere-de-feu", [zone("objet_mobile", 1, CONC1, occupe_case=True, lumiere={"vive": 4, "faible": 4}, declenche=["fin_tour_a_1_case"],
                         effets=[deg(2, 6, "feu", sauvegarde=sv("dexterite"), moitie_si_reussite=True)],
                         deplacable={"action": "action_bonus", "cases": 6, "percuter": [deg(2, 6, "feu", sauvegarde=sv("dexterite"), moitie_si_reussite=True)]})],
  par_niveau_sup=1, duree_type="rounds", note="La sphere occupe 1 case ; ses degats touchent qui finit son tour a 1 case.")
S("toile-d-araignee", [zone("cube", 4, CONCH, terrain="difficile", vue="legere", declenche=["apparition", "entree_zone", "debut_tour_dans_zone"],
                            effets=[etat("etats-entrave", CONCH, sauvegarde=sv("dexterite"))], se_liberer={"action": True, "test": "force_athletisme", "contre": "dd_sorts"},
                            inflammable={"par_cube_de_1_case": deg(2, 4, "feu")})], duree_type="fin_action")
S("tenebres", [zone("sphere", 3, CONC10, vue="tenebres_magiques", vision_dans_le_noir_inutile=True, attachable_objet=True)], duree_type="fin_action")
# ---- niveau 3 ----
S("appel-de-la-foudre", [zone("cylindre", 1, dur("instantane"), effets=[deg(3, 10, "foudre", sauvegarde=sv("dexterite"), moitie_si_reussite=True)]),
                         dict(brique="action_accordee", quand="toujours", action="nouvel_eclair", duree=CONC10, effets=[deg(3, 10, "foudre", sauvegarde=sv("dexterite"), moitie_si_reussite=True)])],
  bonus_si="orage dehors : +1d10", par_niveau_sup=1, duree_type="fin_action")
S("cercle-magique", [zone("cylindre", 2, dur("fin_action"), type_vise="au choix (celeste, elementaire, fee, fielon, mort-vivant)",
                          effets_type=[mod("Cercle", "entree_interdite", True, dur("fin_action"), sauvegarde=sv("charisme")),
                                       mod("Cercle", "desavantage_attaques_vers_dedans", True, dur("fin_action")),
                                       mod("Cercle", "immunite_dedans", ["etats-charme", "etats-effraye", "etats-possession"], dur("fin_action"))], inversable="prison")],
  duree_type="fin_action")
S("contresort", [decl("sort_en_cours", [dict(brique="dissipation", famille="sort_en_cours", sauvegarde=sv("constitution"), quand="si_echec", mana_garde=True)],
                      ["lanceur_vu_a_12_cases"], "1_par_round")], type_action="reaction", duree_type="instantane", note="D&D 2024 : la cible sauvegarde (Con) ; ratee, son sort echoue et son mana est garde.")
S("dissipation-de-la-magie", [dict(brique="dissipation", quand="toujours", famille="sorts", niveau_max=3, au_dela={"test": "carac_magie", "dd": "10+niveau_du_sort"})],
  par_niveau_sup_niveau_max=1, duree_type="instantane")
S("esprits-gardiens", [zone("aura", 3, CONC10, filtre="creatures choisies", vitesse_mult=0.5, declenche=ENTRE_OU_FIN,
                            effets=[deg(3, 8, "radiant_ou_necrotique", sauvegarde=sv("sagesse"), moitie_si_reussite=True)])], par_niveau_sup=1, duree_type="fin_action")
S("fusion-dans-la-pierre", [dict(brique="etat", quand="toujours", etat="dans_la_pierre", duree=dur("crepuscule"), effets_etat=["hors_du_plan", "sortir_case_voisine"])], duree_type="crepuscule",
  note="Hors combat surtout : cachette sure.")
S("hate", [mod("Hate", "vitesse_mult", 2, CONC1), mod("Hate", "ca", 2, CONC1), mod("Hate", "avantage_sauvegarde", "dexterite", CONC1),
           dict(brique="ressource", quand="toujours", ressource="action_limitee", usage=["une_attaque", "foncer", "se_desengager", "se_cacher", "utiliser_objet"], duree=CONC1),
           decl("fin_de_l_effet", [etat("etats-neutralise", dur("fin_du_prochain_tour_cible"))])], duree_type="rounds")
S("invocation-d-animaux", [zone("objet_mobile", 2, CONC10, intangible=True, declenche=["entree_a_2_cases", "fin_tour_a_2_cases", "meute_passe_a_2_cases"], limite="1_par_tour",
                                effets=[deg(3, 10, "tranchant", sauvegarde=sv("dexterite"))], deplacable={"action": "action_bonus", "cases": 6},
                                allies_proches=[mod("Meute", "avantage_sauvegarde", "force", dur("tant_que_proche"))])], par_niveau_sup=1, duree_type="fin_action",
  note="D&D 2024 : une meute spectrale (Grande, 2 x 2 cases) et non des betes invoquees.")
S("lenteur", [dict(brique="retiree", quand="toujours", retiree=True, note="ancienne brique etat etats-ralenti (etat trie Patch) : remplacee par #2 a #8"),
              mod("Lenteur", "vitesse_mult", 0.5, CONC1, "si_echec", sauvegarde_fin_tour=sv("sagesse")),
              mod("Lenteur", "ca", -2, CONC1, "si_echec"), mod("Lenteur", "sauvegarde_dexterite", -2, CONC1, "si_echec"),
              mod("Lenteur", "reaction", "aucune", CONC1, "si_echec"), mod("Lenteur", "action_ou_action_bonus", "une_seule", CONC1, "si_echec"),
              mod("Lenteur", "attaques_max", 1, CONC1, "si_echec"),
              mod("Lenteur", "sort_differe", "sort d une action : sur 11 ou plus au d20, il ne prend effet qu au tour suivant (D&D 2014, a verifier en 2024)", CONC1, "si_echec")],
  forme_zone="cube", zone=8, cibles_max=6, etat_inflige="", duree_type="rounds",
  note="Sans etat maison (Ralenti trie Patch) : effets D&D directs. Tous les modificateurs portent le nom Lenteur et tombent ensemble (sauvegarde de Sagesse a la fin de chaque tour de la cible). zone corrigee : cube de 12 m.")
S("lueur-d-espoir", [mod("Espoir", "avantage_sauvegarde", "sagesse", CONC1), mod("Espoir", "soins_recus_maximum", True, CONC1)], duree_type="rounds",
  note="L'avantage aux jets contre la mort de D&D est sans objet avec la regle Mort rare.")
S("lumiere-du-jour", [zone("sphere", 12, dur("fin_action"), lumiere={"vive": 12, "faible": 12}, attachable_objet=True,
                           a_l_apparition=[dict(brique="dissipation", famille="tenebres_magiques", niveau_max=3)])], duree_type="fin_action")
S("malediction", [dict(brique="choix", quand="si_echec", options={
    "faiblesse": [mod("Malediction", "desavantage_tests_sauvegardes", "une_carac", CONC1)],
    "contre_moi": [mod("Malediction", "desavantage_attaques_contre_lanceur", True, CONC1)],
    "torpeur": [decl("debut_tour", [etat("perd_son_action", dur("fin_de_son_tour"), sauvegarde=sv("sagesse"), quand="si_echec")])],
    "fleau": [decl("attaque_touchee", [deg(1, 8, "necrotique")], ["attaquant_lanceur"])]})], etat_inflige="etats-malediction-sort", duree_type="rounds")
S("motif-hypnotique", [zone("cube", 6, dur("instantane"), a_l_apparition=[etat("etats-charme", CONC1, "si_echec", sauvegarde=sv("sagesse"),
                       effets_etat=[etat("etats-neutralise", CONC1), mod("Fascine", "vitesse", 0, CONC1)], fin_si=["degats_subis", "secoue_par_allie"])])], duree_type="rounds")
S("mur-de-vent", [zone("mur", 10, CONC1, hauteur=3, a_l_apparition=[deg(4, 8, "contondant", sauvegarde=sv("force"), moitie_si_reussite=True)],
                       bloque=["projectiles_ordinaires", "gaz", "creatures_volantes_petites"])], duree_type="rounds")
S("nuage-puant", [zone("sphere", 4, CONC1, vue="bloquee", declenche=["debut_tour_dans_zone"],
                       effets=[etat("etats-empoisonne", dur("fin_de_son_tour"), sauvegarde=sv("constitution"), quand="si_echec", effets_etat=["pas_d_action_ni_action_bonus"])])],
  duree_type="rounds")
S("protection-contre-les-energies", [mod("Protection", "resistance", "au_choix (acide, froid, feu, foudre, tonnerre)", CONCH)], duree_type="fin_action")
S("tempete-de-neige", [zone("cylindre", 8, CONC1, hauteur=4, terrain="difficile", vue="bloquee", eteint=["flammes"], declenche=["entree_zone", "debut_tour_dans_zone"],
                            effets=[etat("etats-a-terre", dur("instantane"), sauvegarde=sv("dexterite"), quand="si_echec")],
                            concentration_dedans={"sauvegarde": sv("constitution"), "dd": "dd_sorts"})], duree_type="rounds")
S("terreur", [etat("etats-effraye", CONC1, "si_echec", effets_etat=["lache_ce_qu_il_tient", "doit_foncer_pour_s_eloigner"],
                   sauvegarde_fin_tour={"stat": "sagesse", "si": "hors_de_vue_du_lanceur"})], duree_type="rounds")
S("vol", [mod("Vol", "vitesse_vol", 12, CONC10), decl("fin_de_l_effet", [dict(brique="chute_si_en_l_air")])], par_niveau_sup_cibles=1, duree_type="fin_action")
# ---- niveau 4 ----
S("coercition", [etat("etats-charme", CONC1, "si_echec", sauvegarde_fin_tour=sv("sagesse")),
                 dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["imposer_direction"], duree=CONC1,
                      effets=[dict(brique="deplacement", mode="force_volontaire", cases="vitesse", vers="direction_choisie", cible="charmes")])], portee=6, duree_type="rounds")
S("gardien-de-la-foi", [zone("objet_fixe", 1, dur("crepuscule"), occupe_case=True, filtre="ennemis", declenche=["entree_a_2_cases_1re_fois_du_tour", "debut_tour_a_2_cases"],
                             effets=[dict(brique="degats", des=D(0, 0, 20), type="radiant", sauvegarde=sv("dexterite"), moitie_si_reussite=True)], fin_si="60_degats_infliges")],
  duree_type="crepuscule")
S("insecte-geant", [dict(brique="invocation", quand="toujours", fiche="monstres-insecte-geant-esprit", forme_au_choix=["mille-pattes", "araignee", "guepe"], niveau_du_sort="niveau_lance",
                         nombre=1, duree=CONC10, joue="apres_invocateur")], duree_type="fin_action", note="Demande une fiche Monstre d'esprit qui monte avec le niveau du sort (D&D 2024).")
S("invocation-d-elementaires-mineurs", [zone("aura", 3, CONC10, terrain_ennemis="difficile", effets_dedans=[
    decl("attaque_touchee", [deg(2, 8, "au_choix (acide, froid, feu, foudre)")], ["attaquant_lanceur_ou_allie", "cible_dans_l_aura"], "1_par_tour")])],
  par_niveau_sup_des=1, duree_type="fin_action")
S("invocation-d-etres-sylvestres", [zone("aura", 2, CONC10, filtre="creatures choisies", declenche=["aura_passe_sur", "entree_zone", "fin_tour_dans_zone"], limite="1_par_tour",
                                         effets=[deg(5, 8, "force", sauvegarde=sv("sagesse"), moitie_si_reussite=True)]),
                                    dict(brique="ressource", quand="toujours", ressource="action_bonus", usage=["se_desengager"], duree=CONC10)], par_niveau_sup=1, duree_type="fin_action")
S("liberte-de-mouvement", [mod("Liberte", "ignore_terrain_difficile", True, dur("fin_action")), mod("Liberte", "immunite_etat", ["etats-paralyse", "etats-entrave"], dur("fin_action")),
                           mod("Liberte", "vitesse_non_reductible_magie", True, dur("fin_action")), mod("Liberte", "echapper_agrippe", "1_case", dur("fin_action")),
                           mod("Liberte", "pas_de_malus_sous_l_eau", True, dur("fin_action"))], duree_type="fin_action")
S("mur-de-feu", [zone("mur", 12, CONC1, variante="anneau rayon 4", hauteur=4, vue="bloquee", cote_brulant="au_choix",
                      a_l_apparition=[deg(5, 8, "feu", sauvegarde=sv("dexterite"), moitie_si_reussite=True)],
                      declenche=["fin_tour_dedans_ou_a_2_cases_cote_brulant", "entree_zone"], effets=[deg(5, 8, "feu", sauvegarde=sv("dexterite"), moitie_si_reussite=True)])],
  par_niveau_sup=1, duree_type="rounds")
S("peau-de-pierre", [mod("Peau de pierre", "resistance", ["contondant", "perforant", "tranchant"], CONCH)], duree_type="fin_action")
S("porte-dimensionnelle", [dict(brique="deplacement", quand="toujours", mode="teleporter", cases=100, vers="lieu_vu_ou_decrit", passager="1 creature consentante au contact")],
  duree_type="instantane")
S("tempete-de-grele", [deg(2, 10, "contondant", sauvegarde=sv("dexterite"), moitie_si_reussite=True), deg(4, 6, "froid", sauvegarde=sv("dexterite"), moitie_si_reussite=True),
                       zone("cylindre", 4, dur("fin_de_mon_prochain_tour"), terrain="difficile")], par_niveau_sup=1, duree_type="instantane")
S("tentacules-noirs", [zone("cube", 4, CONC1, terrain="difficile", declenche=["apparition", "entree_zone", "fin_tour_dans_zone"],
                            effets=[deg(3, 6, "contondant", sauvegarde=sv("force")), etat("etats-entrave", CONC1, "si_echec")],
                            se_liberer={"action": True, "test": "force_ou_dexterite", "contre": "dd_sorts"})], duree_type="rounds")
# ---- niveau 5 ----
S("aura-anti-vie", [zone("aura", 2, CONCH, bloque_entree="creatures sauf morts-vivants et artificiels", fin_si="le_lanceur_pousse_l_aura_sur_une_creature")], duree_type="fin_action")
S("brume-mortelle", [zone("sphere", 4, CONC10, vue="bloquee", declenche=ENTRE_OU_FIN, effets=[deg(5, 8, "poison", sauvegarde=sv("constitution"), moitie_si_reussite=True)],
                          derive={"debut_tour_lanceur": 2, "sens": "loin_du_lanceur"})], par_niveau_sup=1, duree_type="fin_action")
S("fleau-d-insectes", [zone("sphere", 4, CONC10, vue="legere", terrain="difficile", declenche=["apparition"] + ENTRE_OU_FIN,
                            effets=[deg(4, 10, "perforant", sauvegarde=sv("constitution"), moitie_si_reussite=True)])], forme_zone="sphere", par_niveau_sup=1, duree_type="fin_action",
  note="forme corrigee : sphere de 6 m de rayon (fiche : cylindre).")
S("invocation-d-elementaire", [zone("objet_mobile", 2, CONC10, intangible=True, declenche=["entree_dans_sa_case", "debut_tour_a_1_case"],
                                    effets=[deg(8, 8, "selon_element", sauvegarde=sv("dexterite")), etat("etats-entrave", CONC10, "si_echec")],
                                    se_liberer={"action": True, "test": "dexterite_ou_force", "contre": "dd_sorts"})], par_niveau_sup=1, duree_type="fin_action",
  note="D&D 2024 : esprit elementaire intangible (Grand), pas un elementaire invoque.")
S("mur-de-force", [zone("mur", 10, CONC10, panneaux="10 de 2 x 2 cases, ou sphere/dome de rayon 2", invisible=True, infranchissable=True, immunise_degats=True,
                        detruit_par=["desintegration"])], duree_type="fin_action")
S("mur-de-pierre", [zone("mur", 20, CONC10, panneaux="10 de 2 x 2 cases", ca=15, pv_par_panneau=180, permanent_si_concentration_tenue=True,
                         a_l_apparition=[dict(brique="deplacement", mode="pousser_cote_au_choix", cases=1, sauvegarde=sv("dexterite"))])], duree_type="fin_action")

def numeroter(liste, base):
    for i, b in enumerate(liste, 1):
        if not isinstance(b, dict): continue
        b["id"] = f"{base}#{i}" if "#" not in base else f"{base}.{i}"
        for v in list(b.values()):
            if isinstance(v, list) and v and isinstance(v[0], dict) and "brique" in v[0]: numeroter(v, b["id"])
            if isinstance(v, dict):
                for l in v.values():
                    if isinstance(l, list) and l and isinstance(l[0], dict) and "brique" in l[0]: numeroter(l, b["id"])
def _main():
    fiches = []
    for slug, data in R.items():
        numeroter(data["effets"], "sorts-" + slug)
        fiches.append({"type": "sort", "from": "sorts-" + slug, "t": T, "data": data})
    json.dump({"fil": "[02] Combat", "statut": "Provisoire (D&D 2024 sauf mention)", "schema": "voir recettes_j1.json (schema_effets) ; briques ajoutees : choix, action_accordee, attaque_arme, degats_copie, lacher_objet, chute_si_en_l_air",
               "regle_ids": "id de brique = <from>#<rang> ; jamais renumerote : ajout en fin de liste, brique retiree marquee retiree=true.", "fiches": fiches},
              open("/mnt/project-files/combat/v1/recettes_v1_sorts.json", "w"), ensure_ascii=False, indent=1)
    print(len(fiches), "recettes")

if __name__ == "__main__":
    _main()