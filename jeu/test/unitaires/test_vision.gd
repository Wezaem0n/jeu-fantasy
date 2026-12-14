extends GutTest
## Vision, brouillard, lieux cachés, Explorer et Fourrager (écarts E6 et E9 de [01]).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(31, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


## Une case du monde dont le bonus de vision vaut v, ou (9999, 9999).
func _case_de_vision(partie: Partie, test: Callable) -> Vector2i:
	for c: Vector2i in partie.monde().cases:
		if partie.monde().anneau(c) <= 3 and test.call(partie.monde().vision(c)):
			return c
	return Vector2i(9999, 9999)


func test_ville_connue_au_depart() -> void:
	var partie := _partie()
	assert_eq(Vision.etat(partie, partie.ville.case_ville), Vision.VISIBLE)
	assert_true(partie.cases_connues.has(partie.ville.case_ville + Vector2i(2, 0)))
	assert_false(partie.cases_connues.has(partie.ville.case_ville + Vector2i(6, 0)))
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.cases_connues.size(), partie.cases_connues.size())


func test_portee_selon_le_terrain() -> void:
	var partie := _partie()
	var ouverte := _case_de_vision(partie, func(v: int) -> bool: return v > 0)
	if ouverte.x != 9999:
		partie.position = ouverte
		assert_eq(Vision.portee(partie), clampi(2 + partie.monde().vision(ouverte), 1, 5))
	var couverte := _case_de_vision(partie, func(v: int) -> bool: return v <= -1)
	if couverte.x == 9999:
		pending("pas de case sous couvert")
		return
	partie.position = couverte
	assert_eq(Vision.portee(partie), maxi(1, 2 + partie.monde().vision(couverte)))
	# Une case sous couvert ne se voit qu'à 1 case.
	for v in CarteMonde.voisines(couverte):
		for w in CarteMonde.voisines(v):
			if CarteMonde.distance(w, couverte) == 2 and partie.monde().vision(w) < 0:
				partie.position = w + (w - couverte)  # à 2 cases de w, de l'autre côté
				if CarteMonde.distance(partie.position, w) == 2 and Vision.portee(partie) >= 2:
					assert_false(Vision.est_visible(partie, w), "couvert à 2 cases : invisible")
				partie.position = v
				assert_true(Vision.est_visible(partie, w) == (CarteMonde.distance(v, w) <= 1), "couvert vu à 1 case")
				return


func test_groupes_vus_et_annonce() -> void:
	var partie := _partie()
	var annonces: Array = []
	partie.bus.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"groupe_vu":
			annonces.append(d))
	var g: Dictionary = {}
	for groupe in partie.population().groupes:
		if not groupe.has("site") and Population.effectif(groupe) > 0:
			g = groupe
			break
	partie.position = g["case"]
	partie.voir()
	assert_true(partie.groupes_vus.has(int(g["id"])))
	assert_eq(int(partie.groupes_vus[int(g["id"])]["jour"]), 1)
	assert_true(annonces.any(func(d: Dictionary) -> bool: return int(d["groupe"]) == int(g["id"])))
	var nombre := annonces.size()
	partie.voir()
	assert_eq(annonces.size(), nombre, "une seule annonce par groupe")


func test_lieu_cache_trouve_par_perception_ou_explorer() -> void:
	var partie := _partie()
	var q := partie.quetes[0]
	var site := QueteJ1.case_du_site(q)
	var id := str(q["site"]["id"])
	assert_true(Vision.site_cache(partie, id))
	var p := partie.heros_principal()
	p.caracteristiques["sagesse"] = 10  # Perception passive 10 < 12
	partie.position = site
	partie.voir()
	assert_true(Vision.site_cache(partie, id), "passe à côté sans le voir")
	assert_true(OrdreMarcher.groupes_visibles_sur(partie, site).filter(func(g: Dictionary) -> bool: return g.has("site")).is_empty())
	# Explorer jusqu'à le trouver (une fois par mois : on change de mois pour réessayer).
	var xp := p.xp
	for essai in 12:
		if not Vision.site_cache(partie, id):
			break
		if partie.horloge.actions_restantes() == 0:
			partie.executer(OrdreFinirJournee.new())
		assert_eq(partie.executer(OrdreExplorer.new()), "")
		assert_eq(partie.executer(OrdreExplorer.new()), "Déjà explorée ce mois-ci.")
		partie.cases_explorees.clear()
	assert_false(Vision.site_cache(partie, id), "trouvé en explorant")
	assert_gt(p.xp, xp, "XP d'exploration")
	# Perception passive suffisante : trouvé en passant.
	var autre := _partie()
	autre.heros_principal().caracteristiques["sagesse"] = 14  # 10 + 2 = 12
	autre.position = QueteJ1.case_du_site(autre.quetes[0]) + Vector2i(1, 0)
	autre.voir()
	assert_false(Vision.site_cache(autre, str(autre.quetes[0]["site"]["id"])))


func test_explorer_rien_d_autre_ici() -> void:
	var partie := _partie()
	var messages: Array = []
	partie.bus.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"exploration":
			messages.append(d["message"]))
	assert_eq(partie.executer(OrdreExplorer.new()), "")
	assert_eq(messages, ["Rien d'autre ici."])
	assert_eq(partie.horloge.actions_jouees, 1)
	assert_eq(partie.executer(OrdreExplorer.new()), "Déjà explorée ce mois-ci.")


func test_fourrager() -> void:
	var partie := _partie()
	assert_eq(partie.executer(OrdreFourrager.new()), "On ne fourrage pas en ville.")
	var riche := Vector2i(9999, 9999)
	for c: Vector2i in partie.monde().cases:
		if partie.monde().anneau(c) == 1 and not partie.monde().cases.is_empty() and int(partie.monde().valeur_de_case(c, "nourriture", 0)) >= 2 \
				and CarteMonde.distance(c, partie.ville.case_ville) > 1:
			riche = c
			break
	if riche.x == 9999:
		pending("pas de case riche en nourriture")
		return
	partie.position = riche
	assert_eq(OrdreFourrager.dd(partie, riche), 20 - 5 * int(partie.monde().valeur_de_case(riche, "nourriture", 0)))
	var avant := Vivres.rations(partie.groupe)
	var resultats: Array = []
	partie.bus.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"fourrage":
			resultats.append(d))
	assert_eq(partie.executer(OrdreFourrager.new()), "")
	assert_eq(partie.executer(OrdreFourrager.new()), "Déjà fouillée aujourd'hui.")
	var r: Dictionary = resultats[0]
	assert_eq(Vivres.rations(partie.groupe), avant + int(r["rations"]))
	assert_eq(int(r["rations"]) > 0, int(r["jet"]) >= int(r["dd"]))
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())
