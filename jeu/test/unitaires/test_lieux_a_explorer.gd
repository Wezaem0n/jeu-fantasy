extends GutTest
## Les lieux à explorer (lieux_et_raids_v1 de [05], partie 1, Proposé) : tests L01 à L07.

const SEED := 4242

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	var l := Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	return Partie.lancer(l, catalogue)


## Un site de la carte vidé de ses occupants, sur un biome donné.
func _site_vierge(partie: Partie, biome: String = "biomes-foret-temperee") -> Dictionary:
	var s: Dictionary = LieuxAExplorer.sites(partie)[0]
	for g in LieuxAExplorer.groupes(partie, s):
		(g["membres"] as Dictionary).clear()
	partie.monde().cases[s["case"]]["biome"] = biome
	return s


func _poser(partie: Partie, s: Dictionary, membres: Dictionary) -> Dictionary:
	var id := partie.population().ajouter_groupe(int(s["zone"]), s["case"], membres)
	return partie.population().groupes[id]


func _devant(partie: Partie, s: Dictionary) -> void:
	partie.position = s["case"]
	partie.trouver_lieu(str(s["id"]), s["case"])


func test_l01_crypte_en_salles_le_plus_fort_au_fond() -> void:
	var partie := _partie()
	var s := _site_vierge(partie)
	var fortes := _poser(partie, s, {&"monstres-goule": 2})
	var faible := _poser(partie, s, {&"monstres-goule": 1})
	var loups := _poser(partie, s, {&"monstres-loup": 3})
	assert_eq(LieuxAExplorer.type_de(partie, s), "crypte")
	assert_eq(LieuxAExplorer.plan(partie, s), "salles")
	assert_string_starts_with(LieuxAExplorer.nom(partie, s), "Crypte des goules")
	_devant(partie, s)
	assert_string_contains(LieuxAExplorer.raison_combat(partie, fortes), "Entrez d'abord")
	assert_eq(partie.executer(OrdreEntrerLieu.new(str(s["id"]))), "")
	var salles: Array = LieuxAExplorer.etat(partie, s)["salles"]
	assert_eq(salles.size(), 3, "une salle par groupe")
	assert_eq(int(salles.back()), int(fortes["id"]), "le groupe le plus fort au fond")
	assert_eq(int(salles[0]), int(loups["id"]), "les loups (150 points) avant la goule seule (200)")
	assert_eq(int(salles[1]), int(faible["id"]))
	assert_string_contains(LieuxAExplorer.raison_combat(partie, fortes), "salle 1")
	assert_eq(LieuxAExplorer.raison_combat(partie, loups), "")
	assert_string_contains(partie.executer(OrdreEntrerLieu.new(str(s["id"]))), "déjà entré", "une seule entrée")
	partie.groupe_en_combat = int(fortes["id"])
	var plan := Partie.plan_par_defaut(partie, 1)
	assert_eq((plan as GrilleCarree).type_case, GrilleCarree.SALLE_DE_DONJON)
	assert_eq(partie.eclairage_du_combat(int(fortes["id"]))["moment"], "donjon")


func test_l02_antre_de_loups_en_foret_plan_exterieur() -> void:
	var partie := _partie()
	var s := _site_vierge(partie, "biomes-foret-temperee")
	var loups := _poser(partie, s, {&"monstres-loup": 4})
	assert_eq(LieuxAExplorer.type_de(partie, s), "antre")
	assert_eq(LieuxAExplorer.plan(partie, s), "exterieur")
	assert_eq(LieuxAExplorer.dd(partie, s), 12)
	_devant(partie, s)
	assert_eq(partie.executer(OrdreEntrerLieu.new(str(s["id"]))), "")
	partie.groupe_en_combat = int(loups["id"])
	assert_ne((Partie.plan_par_defaut(partie, 1) as GrilleCarree).type_case, GrilleCarree.SALLE_DE_DONJON)
	assert_ne(partie.eclairage_du_combat(int(loups["id"]))["moment"], "donjon")


func test_l02_types_selon_les_occupants_et_la_case() -> void:
	var partie := _partie()
	var s := _site_vierge(partie, "biomes-montagnes")
	var g := _poser(partie, s, {&"monstres-loup": 2})
	assert_eq(LieuxAExplorer.type_de(partie, s), "mine", "bêtes en montagne")
	partie.monde().cases[s["case"]]["biome"] = "biomes-plaines-et-prairies"
	assert_eq(LieuxAExplorer.type_de(partie, s), "chateau", "bêtes en plaine")
	(g["membres"] as Dictionary).clear()
	_poser(partie, s, {&"monstres-gobelin": 4})
	assert_eq(LieuxAExplorer.type_de(partie, s), "camp")
	_poser(partie, s, {&"monstres-dragon-rouge": 1})
	assert_eq(LieuxAExplorer.type_de(partie, s), "dragon")
	assert_eq(LieuxAExplorer.dd(partie, s), 18)


func test_l03_decouverte_selon_la_perception_passive() -> void:
	var partie := _partie()
	var s := _site_vierge(partie)
	_poser(partie, s, {&"monstres-loup": 3})
	var voisine: Vector2i = s["case"]
	for c in partie.monde().cases_autour(s["case"], 1):
		if c != s["case"]:
			voisine = c
			break
	for p in partie.groupe:
		p.caracteristiques["sagesse"] = 12
	partie.position = voisine
	partie.voir()
	assert_false(partie.lieux_trouves.has(str(s["id"])), "Perception passive 11 < DD 12")
	var xp_avant := partie.groupe[0].xp
	for p in partie.groupe:
		p.caracteristiques["sagesse"] = 16
	partie.voir()
	assert_true(partie.lieux_trouves.has(str(s["id"])), "Perception passive 13 ≥ 12")
	assert_eq(partie.groupe[0].xp - xp_avant, Vision.xp_d_un_lieu(partie), "XP d'exploration")


func test_l03_sur_la_case_le_lieu_est_trouve() -> void:
	var partie := _partie()
	var s := _site_vierge(partie)
	_poser(partie, s, {&"monstres-dragon-rouge": 1})
	for p in partie.groupe:
		p.caracteristiques["sagesse"] = 8
	partie.position = s["case"]
	partie.voir()
	assert_true(partie.lieux_trouves.has(str(s["id"])))


func test_l04_piege_tranche_dd_et_perception() -> void:
	var partie := _partie()
	var s := _site_vierge(partie)
	_poser(partie, s, {&"monstres-goule": 2})
	for p in partie.groupe:
		p.niveau = 11
	assert_eq(RegleReussite.niveau_dnd(11), 3)
	assert_eq(LieuxAExplorer.tranche_de_piege(partie), {"tranche": 1, "des": 1})
	var declenches := 0
	for occupation in range(1, 40):
		for p in partie.groupe:
			p.caracteristiques["sagesse"] = 12
			p.pv = p.pv_max
		var b := LieuxAExplorer.piege(partie, s, occupation)
		if not bool(b["declenche"]):
			continue
		declenches += 1
		assert_eq(int(b["dd"]), 12)
		assert_false(bool(b["evite"]), "Perception passive 11 < 12")
		assert_between(int(b["degats"]), 0, 10, "1d10, moitié si le JS est réussi")
		for p in partie.groupe:
			p.caracteristiques["sagesse"] = 14
			p.pv = p.pv_max
		var evite := LieuxAExplorer.piege(partie, s, occupation)
		assert_true(bool(evite["evite"]), "Perception passive 12 : évité")
		assert_eq(int(evite["degats"]), 0)
	assert_between(declenches, 10, 30, "la crypte piège une entrée sur deux")


func test_l05_amas_de_tout_le_site() -> void:
	assert_almost_eq(float(Tresor.valeur_amas(1000.0, false, 1, 7)["amas"]), 1125.0, 0.01, "112,5 %")
	var partie := _partie()
	var s := _site_vierge(partie)
	var a := _poser(partie, s, {&"monstres-goule": 2})
	var b := _poser(partie, s, {&"monstres-loup": 3})
	_devant(partie, s)
	assert_eq(partie.executer(OrdreEntrerLieu.new(str(s["id"]))), "")
	var total := LieuxAExplorer.points(a, catalogue) + LieuxAExplorer.points(b, catalogue)
	assert_eq(total, 550)
	(b["membres"] as Dictionary).clear()
	assert_eq(LieuxAExplorer.apres_combat(partie, b), 0, "pas d'amas avant la dernière salle")
	(a["membres"] as Dictionary).clear()
	assert_eq(LieuxAExplorer.apres_combat(partie, a), 550, "l'amas compte tous les groupes du site")
	assert_eq(int(LieuxAExplorer.etat(partie, s)["vide_le"]), partie.horloge.jour)


func test_l05_dragon_double_l_amas() -> void:
	var partie := _partie()
	var s := _site_vierge(partie)
	var d := _poser(partie, s, {&"monstres-dragon-rouge": 1})
	var xp := LieuxAExplorer.points(d, catalogue)
	_devant(partie, s)
	assert_eq(partie.executer(OrdreEntrerLieu.new(str(s["id"]))), "")
	(d["membres"] as Dictionary).clear()
	assert_eq(LieuxAExplorer.apres_combat(partie, d), xp * 2)


func test_l06_repousse_apres_le_delai_et_amas_reduit() -> void:
	var partie := _partie()
	var s := _site_vierge(partie)
	var g := _poser(partie, s, {&"monstres-loup": 3})
	_devant(partie, s)
	assert_eq(partie.executer(OrdreEntrerLieu.new(str(s["id"]))), "")
	(g["membres"] as Dictionary).clear()
	partie.horloge.jour = 100
	assert_gt(LieuxAExplorer.apres_combat(partie, g), 0)
	partie.horloge.jour = 134
	assert_true(LieuxAExplorer.sites_fermes(partie).has(s["case"]), "antre : 5 semaines")
	partie.horloge.jour = 135
	assert_false(LieuxAExplorer.sites_fermes(partie).has(s["case"]))
	var nouveaux := _poser(partie, s, {&"monstres-loup": 2})
	assert_eq(partie.executer(OrdreEntrerLieu.new(str(s["id"]))), "")
	assert_true(bool(LieuxAExplorer.etat(partie, s)["repeuple"]))
	(nouveaux["membres"] as Dictionary).clear()
	assert_eq(LieuxAExplorer.apres_combat(partie, nouveaux), 50, "nouvel amas à 50 %")


func test_l06_les_naissances_evitent_un_site_ferme() -> void:
	var partie := _partie()
	var pop := partie.population()
	var fermes := {}
	for s in LieuxAExplorer.sites(partie):
		fermes[s["case"]] = true
	var avant := pop.groupes.size()
	pop.mise_a_jour_du_mois(partie.monde(), catalogue, partie.reglages, 1, fermes)
	for i in range(avant, pop.groupes.size()):
		assert_false(fermes.has(pop.groupes[i]["case"]) and bool(pop.groupes[i]["repaire"]), "aucun groupe dans un site fermé")


func test_l07_meme_seed_meme_plan_meme_piege() -> void:
	var resultats: Array = []
	for i in 2:
		var partie := _partie()
		var s := _site_vierge(partie)
		var g := _poser(partie, s, {&"monstres-goule": 2})
		_devant(partie, s)
		partie.executer(OrdreEntrerLieu.new(str(s["id"])))
		partie.groupe_en_combat = int(g["id"])
		var plan := Partie.plan_par_defaut(partie, 1) as GrilleCarree
		resultats.append([plan.decor.size(), plan.decor.keys(), LieuxAExplorer.piege(partie, s, 1), partie.groupe[0].pv])
	assert_eq(resultats[0], resultats[1])


func test_l07_l_etat_des_lieux_se_sauvegarde() -> void:
	var partie := _partie()
	var s := _site_vierge(partie)
	_poser(partie, s, {&"monstres-goule": 2})
	_poser(partie, s, {&"monstres-loup": 1})
	_devant(partie, s)
	assert_eq(partie.executer(OrdreEntrerLieu.new(str(s["id"]))), "")
	var relu := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relu.lieux_etat, partie.lieux_etat)
