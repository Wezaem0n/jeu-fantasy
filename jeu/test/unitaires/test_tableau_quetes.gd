extends GutTest
## Le tableau des quêtes de la capitale (fil [04], quetes_v1.json, Proposé) : offres de la
## semaine sur des groupes réels, renouvelées chaque semaine, acceptées et rendues comme
## la quête du jour 1.

const SEED := 4242

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(nomade: bool = false) -> Partie:
	var l := Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	l.nomade = nomade
	return Partie.lancer(l, catalogue)


func _offres(partie: Partie) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for q in partie.quetes:
		if TableauQuetes.est_du_tableau(q):
			liste.append(q)
	return liste


func test_offres_du_jour_1_sur_des_groupes_reels() -> void:
	var partie := _partie()
	var offres := _offres(partie)
	assert_between(offres.size(), 1, 5)
	var vus := {}
	for q in offres:
		assert_eq(q["statut"], "offerte")
		assert_true(q["type"] in ["nettoyer", "chasser", "explorer", "parler"])
		var dmax := int(partie.reglages.valeur("quetes.tableau.distance_max", {})[q["taille"]])
		for g: int in q["cibles"]:
			assert_false(vus.has(g), "un groupe n'est visé qu'une fois")
			vus[g] = true
			var groupe: Dictionary = partie.population().groupes[g]
			assert_gt(Population.effectif(groupe), 0)
			assert_true(CarteMonde.distance(groupe["case"], partie.ville.case_ville) <= dmax)
		if q["type"] == "nettoyer":
			assert_gt((q["cibles"] as Array).size(), 1, "un repaire a 2 groupes au moins")
		for cle: String in q["textes"]:
			var t := str(q["textes"][cle])
			assert_false(t.contains("{") or t.contains("[") or t.contains("monstres-"), "texte rempli : " + t)
		assert_gt(int(q["or_po"]), 0)
		assert_between(int(q["delai_jours"]), 7, 60)


func test_le_tableau_change_chaque_semaine() -> void:
	var partie := _partie()
	var avant := _offres(partie).map(func(q: Dictionary) -> String: return str(q["id"]))
	for i in 7:
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_eq(partie.horloge.jour, 8)
	for q in _offres(partie):
		assert_false(avant.has(str(q["id"])), "les offres du jour 1 sont parties")
		assert_eq(int(q["offerte_le"]), 8)


func test_accepter_remplir_et_rendre() -> void:
	var partie := _partie()
	var q: Dictionary = _offres(partie).filter(func(x: Dictionary) -> bool: return x["type"] in ["nettoyer", "chasser"])[0]
	var id := str(q["id"])
	assert_eq(partie.executer(OrdreParlerQuete.new("accepter", id)), "")
	assert_eq(q["statut"], "acceptee")
	for g: int in q["cibles"]:
		var groupe: Dictionary = partie.population().groupes[g]
		for m: StringName in (groupe["membres"] as Dictionary).keys():
			partie.population().retirer(g, m, 99)
		partie.noter_combat(g, "victoire")
	assert_eq(q["statut"], "objectif_rempli")
	var tresor := partie.tresor_pc
	assert_eq(partie.executer(OrdreParlerQuete.new("rendre", id)), "")
	assert_eq(q["statut"], "reussie")
	assert_eq(partie.tresor_pc - tresor, int(q["or_po"]) * 100)


func test_cinq_quetes_au_plus() -> void:
	var partie := _partie()
	for i in 5:
		var fausse := (_offres(partie)[0] as Dictionary).duplicate(true)
		fausse["id"] = "fausse-%d" % i
		fausse["statut"] = "acceptee"
		partie.quetes.append(fausse)
	var q: Dictionary = _offres(partie).filter(func(x: Dictionary) -> bool: return x["type"] in ["nettoyer", "chasser"])[0]
	assert_string_contains(partie.executer(OrdreParlerQuete.new("accepter", str(q["id"]))), "5 quêtes")


func test_sauvegarde_et_nomade() -> void:
	var partie := _partie()
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())
	assert_eq(_offres(relue).size(), _offres(partie).size())
	assert_true(_offres(_partie(true)).is_empty(), "sans ville, pas de tableau de capitale")


func _offre_de_type(partie: Partie, type: String) -> Dictionary:
	for jour in [1, 8, 15, 22, 29]:
		var q := TableauQuetes.generer_offre(partie, jour, 0, {})
		for num in 12:
			q = TableauQuetes.generer_offre(partie, jour, num, {})
			if q.get("type", "") == type:
				q["id"] = "essai-" + type
				return q
	return {}


func test_explorer_une_case_jamais_vue() -> void:
	var partie := _partie()
	var q := _offre_de_type(partie, "explorer")
	assert_false(q.is_empty(), "une offre Explorer")
	var c := QueteJ1.case_du_site(q)
	assert_false(partie.cases_connues.has(c), "une case jamais vue")
	partie.quetes.append(q)
	assert_eq(partie.executer(OrdreParlerQuete.new("accepter", str(q["id"]))), "")
	partie.position = c
	partie.voir()
	assert_eq(q["statut"], "objectif_rempli", "entrer sur la case suffit ; il reste à rentrer")
	partie.position = partie.ville.case_ville
	assert_eq(partie.executer(OrdreParlerQuete.new("rendre", str(q["id"]))), "")


func test_parler_convaincre_ou_payer() -> void:
	var partie := _partie()
	var pris := {}
	var q := {}
	# Une offre Parler forcée sur un groupe humanoïde proche, pour tester l'ordre.
	for taille in ["petite", "moyenne", "majeure"]:
		var seuils := DifficulteRencontre.seuils_du_groupe(1.0, 1)
		var cands := TableauQuetes.candidats(partie, "parler", taille, seuils, pris)
		if not cands.is_empty():
			q = TableauQuetes._construire(partie, Hasard.flux(1, "test", []), 1, 99, "parler", taille,
				{"id": "pnj-pretre", "role": "prêtre", "faction": "eglise_de_la_lumiere"}, cands[0], 1.0)
			break
	assert_false(q.is_empty(), "un groupe qui peut parlementer")
	partie.quetes.append(q)
	assert_eq(partie.executer(OrdreParlerQuete.new("accepter", str(q["id"]))), "")
	var gid := int(q["cibles"][0])
	assert_string_contains(partie.executer(OrdreConvaincre.new(str(q["id"]))), "pas ici")
	partie.position = partie.population().groupes[gid]["case"]
	partie.tresor_pc = 0
	assert_string_contains(partie.executer(OrdreConvaincre.new(str(q["id"]), true)), "po")
	partie.tresor_pc = int(q["payer_po"]) * 100
	assert_eq(partie.executer(OrdreConvaincre.new(str(q["id"]), true)), "")
	assert_eq(Population.effectif(partie.population().groupes[gid]), 0, "le groupe part")
	assert_eq(q["statut"], "objectif_rempli")
	assert_eq(partie.tresor_pc, 0)
