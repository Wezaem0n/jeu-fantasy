extends GutTest
## Errants à l'aube, agressifs de jour et repos interrompu (écart E7 de [01]).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(31, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _errant(partie: Partie, agressif: bool) -> Dictionary:
	for g in partie.population().groupes:
		if g.has("site") or bool(g["repaire"]) or Population.effectif(g) == 0:
			continue
		var ids: Array = g["membres"].keys()
		ids.sort()
		if (partie.agressivite(Population.fiche_de(ids[0])) > 0) == agressif:
			return g
	return {}


func test_les_errants_bougent_dans_leur_zone() -> void:
	var partie := _partie()
	var avant := {}
	for g in partie.population().groupes:
		avant[int(g["id"])] = g["case"]
	partie.deplacer_errants(2)
	var bouges := 0
	for g in partie.population().groupes:
		var depart: Vector2i = avant[int(g["id"])]
		if g["case"] == depart:
			continue
		bouges += 1
		assert_false(bool(g["repaire"]) or g.has("site"), "les repaires et les sites restent")
		assert_eq(CarteMonde.distance(depart, g["case"]), 1, "une case")
		assert_eq(partie.monde().zone_de(g["case"]), partie.monde().zone_de(depart), "dans sa zone")
		assert_gte(CarteMonde.distance(g["case"], partie.ville.case_ville), 2, "loin de la ville")
	assert_gt(bouges, 0)
	# Même seed, même aube : mêmes déplacements.
	var autre := _partie()
	autre.deplacer_errants(2)
	for i in partie.population().groupes.size():
		assert_eq(autre.population().groupes[i]["case"], partie.population().groupes[i]["case"])


func test_un_agressif_vient_et_prend_l_action_suivante() -> void:
	var partie := _partie()
	var g := _errant(partie, true)
	if g.is_empty():
		pending("pas d'errant agressif")
		return
	var annonces: Array = []
	partie.bus.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"approche":
			annonces.append(d))
	# Les héros à côté du groupe, hors de la ville : on attend des actions jusqu'à ce qu'il vienne.
	for v in CarteMonde.voisines(g["case"]):
		if partie.monde().contient(v) and CarteMonde.distance(v, partie.ville.case_ville) > 1 and partie.population().groupes_sur(v).is_empty():
			partie.position = v
			break
	for jour in 10:
		for action in 3:
			if partie.rencontre_en_attente >= 0:
				break
			assert_eq(partie.executer(OrdreSeReposer.new(&"court").avec_des_de_vie(partie.heros_principal().identifiant, 0)), "")
		if partie.rencontre_en_attente >= 0:
			break
		partie.executer(OrdreFinirJournee.new())
		g["case"] = CarteMonde.voisines(partie.position)[0]  # il revient à côté après l'aube
	assert_eq(partie.rencontre_en_attente, int(g["id"]), "il finit par venir")
	assert_eq(g["case"], partie.position)
	assert_true(partie.rencontre_par_approche)
	assert_eq(annonces.size(), 1)
	var ordre := OrdreCombattre.contre_groupe(int(g["id"]))
	assert_eq(ordre.actions(partie), 1, "le combat prend l'action suivante")


func test_le_repos_interrompu_donne_la_duree_faite() -> void:
	var partie := _partie()
	var g := _errant(partie, true)
	if g.is_empty():
		pending("pas d'errant agressif")
		return
	for v in CarteMonde.voisines(g["case"]):
		if partie.monde().contient(v) and CarteMonde.distance(v, partie.ville.case_ville) > 1 and partie.population().groupes_sur(v).is_empty():
			partie.position = v
			break
	var interrompus: Array = []
	partie.bus.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"repos_interrompu":
			interrompus.append(d))
	for jour in 20:
		assert_eq(partie.executer(OrdreSeReposer.new(&"long")), "")
		if not interrompus.is_empty():
			break
		g["case"] = CarteMonde.voisines(partie.position)[0]
	if interrompus.is_empty():
		pending("le groupe n'est jamais venu pendant un repos long")
		return
	var d: Dictionary = interrompus[0]
	assert_eq(d["duree_faite"], String(Repos.duree_des_actions_libres(int(d["actions"]))))
	assert_eq(partie.horloge.actions_jouees, int(d["actions"]), "le repos s'arrête là")
	assert_eq(partie.rencontre_en_attente, int(g["id"]))


func test_pas_d_approche_en_ville_ni_desactivee() -> void:
	var partie := _partie()
	assert_true(partie.en_ville())
	for i in 3:
		assert_eq(partie.executer(OrdreSeReposer.new(&"court")), "")
	assert_eq(partie.rencontre_en_attente, -1)


func test_sauvegarde_de_l_approche() -> void:
	var partie := _partie()
	partie.rencontre_en_attente = 3
	partie.rencontre_par_approche = true
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_true(relue.rencontre_par_approche)
