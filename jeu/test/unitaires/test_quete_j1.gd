extends GutTest
## La quête de J1 de [04] : « Les gobelins du tertre aux ronces ».

const SEED := 20261207

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(seed_partie: int = SEED) -> Partie:
	return Partie.lancer(Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _salles_du_site(partie: Partie) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for g in partie.population().groupes:
		if g.has("site"):
			liste.append(g)
	return liste


func test_la_quete_du_jour_1() -> void:
	var nombres := {}
	var captifs := 0
	for s in range(1, 41):
		var partie := _partie(s)
		assert_eq(partie.quetes.filter(func(x: Dictionary) -> bool: return not TableauQuetes.est_du_tableau(x)).size(), 1,
			"une seule quête du jour 1 (le tableau de la ville est à part)")
		var q := partie.quetes[0]
		var salles: Array = q["site"]["salles"]
		nombres[salles.size()] = true
		assert_between(salles.size(), 3, 6)
		assert_eq(salles[0]["groupe"], [["monstres-gobelin", 1]], "un gobelin en salle 1")
		assert_eq(salles.back()["groupe"], [["monstres-chef-de-bande-gobelin-leger", 1]], "le chef au fond")
		captifs += 1 if salles.back()["captif"] else 0
		var case_site := QueteJ1.case_du_site(q)
		assert_between(CarteMonde.distance(case_site, Vector2i.ZERO), 4, 6)
		assert_false(["Ruisseau", "Pic infranchissable"].has(partie.monde().cases[case_site]["type"]))
		assert_between(int(q["delai_jours"]), 7, 60)
		assert_eq(q["statut"], "offerte")
		assert_eq(q["accepter_avant"], 8)
		assert_eq(q["conseille"], "2 personnages")
		assert_between(int(q["or_po"]), roundi(int(q["points_menace"]) * 0.45) - 1, roundi(int(q["points_menace"]) * 0.55) + 1)
	assert_eq(nombres.size(), 4, "3 à 6 salles selon la seed")
	assert_between(captifs, 10, 30, "un captif 1 fois sur 2")
	assert_eq(_partie(5).quetes, _partie(5).quetes, "même seed, même quête")


func test_points_de_menace_comme_04() -> void:
	# Exemple de [04] : gobelin, coffre, 2 gobelins, loup, chef = 50 + 150 + 50 + 100 = 350.
	var salles := [{"groupe": [["monstres-gobelin", 1]]}, {"groupe": []}, {"groupe": [["monstres-gobelin", 2]]},
		{"groupe": [["monstres-loup", 1]]}, {"groupe": [["monstres-chef-de-bande-gobelin-leger", 1]]}]
	assert_eq(QueteJ1.points_de_menace(salles, catalogue), 350)
	assert_eq(QueteJ1.xp_de_recompense({"xp_part": 0.25}, 5), 45, "seul, niveau 5")
	assert_eq(QueteJ1.xp_de_recompense({"xp_part": 0.25}, 3), 24, "duo, niveau 3")


func test_les_salles_sont_dans_la_population_et_dans_l_ordre() -> void:
	var partie := _partie()
	var q := partie.quetes[0]
	var salles := _salles_du_site(partie)
	assert_eq(salles.size(), QueteJ1.salles_habitees(q).size())
	for g in salles:
		assert_eq(g["case"], QueteJ1.case_du_site(q))
	assert_eq(salles.back()["chef"], &"monstres-chef-de-bande-gobelin-leger")
	partie.position = QueteJ1.case_du_site(q)
	# Le site est caché (Vision, dd_cache 12) tant qu'on ne l'a pas trouvé.
	assert_eq(partie.executer(OrdreCombattre.contre_groupe(salles.back()["id"])), "Vous n'avez pas encore trouvé ce lieu.")
	partie.trouver_lieu(str(q["site"]["id"]), QueteJ1.case_du_site(q))
	assert_string_contains(partie.executer(OrdreCombattre.contre_groupe(salles.back()["id"])), "salle 1")
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())
	assert_eq(_salles_du_site(relue).size(), salles.size())


func test_dialogue_sans_action_et_tests_une_seule_fois() -> void:
	var partie := _partie()
	var q := partie.quetes[0]
	assert_eq(partie.executer(OrdreParlerQuete.new("details")), "")
	assert_eq(partie.executer(OrdreParlerQuete.new("negocier")), "")
	assert_string_contains(partie.executer(OrdreParlerQuete.new("negocier")), "ne se retente pas")
	assert_eq(int(q["or_po"]), roundi(int(q["or_base_po"]) * 1.25) if q["tests"]["negocier"] else int(q["or_base_po"]))
	assert_eq(q["revele"].size(), 2 if q["tests"]["details"] else 0)
	assert_eq(partie.executer(OrdreParlerQuete.new("accepter")), "")
	assert_eq(q["echeance"], 1 + int(q["delai_jours"]))
	assert_eq(partie.horloge.actions_jouees, 0, "parler ne coûte aucune action")
	assert_ne(partie.executer(OrdreParlerQuete.new("rendre")), "", "objectif pas rempli")
	# Même seed : mêmes résultats de tests.
	var autre := _partie()
	autre.executer(OrdreParlerQuete.new("details"))
	autre.executer(OrdreParlerQuete.new("negocier"))
	assert_eq(autre.quetes[0]["tests"], q["tests"])
	# La chance affichée suit la formule Validée (Persuasion avec avantage : donneur amical).
	var heros := partie.heros_principal()
	assert_eq(QueteJ1.chance_du_test(q, "negocier", heros, partie.reglages),
		RegleReussite.chance(heros.modificateur("charisme"), 12, 1))


func test_accepter_trop_tard_ou_hors_de_la_ville() -> void:
	var partie := _partie()
	partie.position = Vector2i(2, 0)
	assert_string_contains(partie.executer(OrdreParlerQuete.new("accepter")), "en ville")
	partie.position = Vector2i.ZERO
	for i in 8:
		partie.executer(OrdreFinirJournee.new())
	assert_eq(partie.horloge.jour, 9)
	assert_string_contains(partie.executer(OrdreParlerQuete.new("accepter")), "quelqu'un d'autre")


func test_echeance_passee_la_ferme_est_pillee() -> void:
	var partie := _partie()
	var q := partie.quetes[0]
	var echecs: Array = []
	partie.bus.ecouter(&"quete_echouee", func(d: Dictionary) -> void: echecs.append(d))
	assert_eq(partie.executer(OrdreParlerQuete.new("accepter")), "")
	while partie.horloge.jour <= int(q["echeance"]):
		partie.executer(OrdreFinirJournee.new())
	assert_eq(q["statut"], "echouee")
	assert_eq(q["cause_echec"], "echeance depassee")
	assert_eq(echecs.size(), 1)
	assert_eq(partie.renommee[q["donneur"]["faction"]], -1)
	var ferme: Dictionary = partie.ville.batiments.filter(func(b: Dictionary) -> bool: return b["id"] == &"batiments-ferme")[0]
	assert_eq(int(ferme.get("arret", 0)), 6, "7 jours d'arrêt, le premier vient de passer")
	assert_false(partie.ville.dernier_bilan["production"].has("nourriture") and partie.ville.dernier_bilan["production"]["nourriture"] > 0,
		"la ferme pillée ne produit plus")
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())
	for i in 6:
		partie.executer(OrdreFinirJournee.new())
	assert_false(ferme.has("arret"), "la ferme reprend")


func test_abandonner() -> void:
	var partie := _partie()
	assert_ne(partie.executer(OrdreParlerQuete.new("abandonner")), "", "pas encore acceptée")
	partie.executer(OrdreParlerQuete.new("accepter"))
	partie.position = Vector2i(3, 0)
	assert_eq(partie.executer(OrdreParlerQuete.new("abandonner")), "")
	assert_eq(partie.quetes[0]["statut"], "echouee")
	assert_true(partie.quetes[0]["pillage_a_venir"])
	partie.executer(OrdreFinirJournee.new())
	assert_false(partie.quetes[0]["pillage_a_venir"], "la bande pille à l'aube suivante")


func test_nettoyer_le_site_et_rendre_la_quete() -> void:
	# Le site est joué salle par salle, le héros soigné entre deux salles (essai) ; on
	# vérifie la mécanique : salles cochées, captif, objectif, récompense.
	var partie := _partie()
	var q := partie.quetes[0]
	partie.executer(OrdreParlerQuete.new("accepter"))
	partie.position = QueteJ1.case_du_site(q)
	var evenements: Array = []
	for nom in [&"groupe_detruit", &"site_nettoye", &"captif_libere", &"quete_reussie"]:
		partie.bus.ecouter(nom, func(d: Dictionary) -> void: evenements.append(nom))
	var candidats := partie.candidats_auberge.size()
	for g in _salles_du_site(partie):
		# Les salles tombent comme si le combat était gagné (le moteur est testé ailleurs).
		for id: StringName in g["membres"].keys():
			partie.population().retirer(g["id"], id, int(g["membres"][id]))
		partie.noter_combat(g["id"], "victoire")
	assert_eq(q["statut"], "objectif_rempli")
	assert_eq((q["salles_faites"] as Array).size(), QueteJ1.salles_habitees(q).size())
	var captif: bool = q["site"]["salles"].back()["captif"]
	assert_eq(partie.candidats_auberge.size(), candidats + (1 if captif else 0))
	if captif:
		assert_eq(partie.candidats_auberge.back()["prime_po"], 0, "captif libéré : candidat sans prime")
	assert_string_contains(partie.executer(OrdreParlerQuete.new("rendre")), "en ville")
	partie.position = Vector2i.ZERO
	var tresor := partie.tresor_pc
	var xp := partie.heros_principal().xp
	var attendu := QueteJ1.xp_de_recompense(q, partie.heros_principal().niveau)
	assert_eq(partie.executer(OrdreParlerQuete.new("rendre")), "")
	assert_eq(partie.tresor_pc, tresor + int(q["or_po"]) * 100)
	assert_eq(partie.heros_principal().xp, xp + attendu)
	assert_eq(partie.renommee[q["donneur"]["faction"]], 2)
	assert_eq(q["statut"], "reussie")
	assert_true(evenements.has(&"site_nettoye") and evenements.has(&"quete_reussie"))


func test_chef_enfui_moitie_de_l_or() -> void:
	var partie := _partie()
	var q := partie.quetes[0]
	partie.executer(OrdreParlerQuete.new("accepter"))
	for g in _salles_du_site(partie):
		if int(g["salle"]) != QueteJ1.derniere_salle(q):
			for id: StringName in g["membres"].keys():
				partie.population().retirer(g["id"], id, int(g["membres"][id]))
		partie.noter_combat(g["id"], "victoire" if int(g["salle"]) != QueteJ1.derniere_salle(q) else "monstres_fuient")
	assert_true(q["chef_enfui"])
	assert_eq(q["statut"], "objectif_rempli")
	var tresor := partie.tresor_pc
	assert_eq(partie.executer(OrdreParlerQuete.new("rendre")), "")
	assert_eq(partie.tresor_pc, tresor + roundi(int(q["or_po"]) * 0.5) * 100)


func test_fuir_le_site_fait_echouer() -> void:
	var partie := _partie()
	var q := partie.quetes[0]
	partie.executer(OrdreParlerQuete.new("accepter"))
	partie.noter_combat(_salles_du_site(partie)[0]["id"], "heros_fuient")
	assert_eq(q["statut"], "echouee")
	assert_eq(q["cause_echec"], "fuite du site")


func test_un_vrai_combat_dans_la_salle_1() -> void:
	var partie := _partie()
	var q := partie.quetes[0]
	partie.executer(OrdreParlerQuete.new("accepter"))
	partie.position = QueteJ1.case_du_site(q)
	partie.trouver_lieu(str(q["site"]["id"]), partie.position)
	var salle_1: Dictionary = _salles_du_site(partie)[0]
	for g in partie.population().groupes_sur(partie.position):
		if not g.has("site"):
			# Les monstres de l'entrée d'abord (groupes de la zone posés sur la même case).
			assert_eq(partie.executer(OrdreCombattre.contre_groupe(g["id"])), "")
	var ordre := OrdreCombattre.contre_groupe(salle_1["id"])
	assert_eq(partie.executer(ordre), "")
	if ordre.bilan["issue"] == "victoire":
		assert_true((q["salles_faites"] as Array).has(1))
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())
