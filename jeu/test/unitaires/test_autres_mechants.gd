extends GutTest
## Les trois autres grands méchants de [04] (dragon, diable, nécromancien) sur le moteur de la
## horde (Proposé (provisoire), fil [06], vu avec [04] le 23 déc.).

const HISTOIRES := [&"le_dragon_30j", &"le_diable_30j", &"le_necromancien_30j"]

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(histoire: StringName, seed_partie: int = 4242) -> Partie:
	var l := Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	l.histoire = histoire
	return Partie.lancer(l, catalogue)


func _relue(partie: Partie) -> Partie:
	return Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)


func _ouvrir(partie: Partie, id: String) -> Dictionary:
	var h := partie.histoire
	h.evenements.clear()
	h.quetes.clear()
	var e := h.evenement(id)
	h.faits.assign(e["requiert"])
	partie.horloge.jour = int(e["jours"][0])
	h._declencher(partie, e, partie.horloge.jour)
	return QuetesHistoire.de(h, id)


func test_chaque_histoire_se_distribue_et_se_relit() -> void:
	for id: StringName in HISTOIRES:
		var partie := _partie(id)
		var h := partie.histoire
		assert_not_null(h, String(id))
		if h == null:
			continue
		assert_false(h.nom_du_mechant().is_empty(), "nom du méchant")
		for nom: String in (h.config["lieux"] as Dictionary):
			assert_true(h.lieux.has(nom), "%s : %s placé" % [id, nom])
		# Tous les marqueurs des textes sont remplis.
		for e: Dictionary in h.contenu["evenements"]:
			for texte: String in e["annonce"]:
				assert_false(h.remplir(texte).contains("{"), "%s %s : %s" % [id, e["id"], h.remplir(texte)])
		var relue := _relue(partie)
		assert_eq(relue.histoire.id, id)
		assert_eq(relue.histoire.lieux, h.lieux)
		assert_eq(relue.histoire.config, h.config)


func test_au_hasard_tire_les_quatre() -> void:
	var vus := {}
	for graine in range(1, 40):
		var l := Lancement.new(graine, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
			"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
		l.histoire = Histoire.AU_HASARD
		var partie := Partie.lancer(l, catalogue)
		if partie.histoire:
			vus[partie.histoire.id] = true
	assert_eq(vus.size(), 4, str(vus.keys()))


func test_chaque_quete_s_ouvre() -> void:
	for id: StringName in HISTOIRES:
		var partie := _partie(id)
		for e: Dictionary in partie.histoire.contenu["evenements"]:
			if e["quete"] == null:
				continue
			var q := _ouvrir(partie, str(e["id"]))
			assert_false(q.is_empty(), "%s %s" % [id, e["id"]])
			if q["etape"] == "vaincre":
				assert_gt(int(q["groupe"]), -1, "%s %s : un groupe posé" % [id, e["id"]])
				var membres: Dictionary = partie.population().groupes[int(q["groupe"])]["membres"]
				assert_false(membres.is_empty())
				for m: StringName in membres:
					assert_true(catalogue.a(Population.fiche_de_combat(m, catalogue)), "%s : %s" % [e["id"], m])


func test_enquete_avec_les_temoins_de_04() -> void:
	var partie := _partie(&"le_dragon_30j")
	var q := _ouvrir(partie, "culte")
	assert_eq(q["etape"], "enqueter")
	assert_eq(QuetesHistoire.temoins(partie.histoire, "culte"), ["donneur", "allie", "aubergiste"] as Array[String])
	partie.position = partie.histoire.lieux["base"]
	for pnj in ["donneur", "allie", "aubergiste"]:
		assert_eq(partie.executer(OrdreParlerHistoire.new("interroger", "culte", pnj)), "")
	assert_eq(partie.executer(OrdreParlerHistoire.new("accuser", "culte")), "")
	assert_ne(q["statut"], "en_cours")


func test_convaincre_au_village() -> void:
	var partie := _partie(&"le_diable_30j")
	var q := _ouvrir(partie, "ames_village")
	assert_eq(q["etape"], "convaincre")
	assert_eq(QuetesHistoire.case_du_test(partie.histoire, q), partie.histoire.lieux["village"])
	partie.position = partie.histoire.lieux["base"]
	assert_ne(partie.executer(OrdreParlerHistoire.new("convaincre", "ames_village")), "", "il faut être au village")


func test_retour_apres_la_baliste() -> void:
	var partie := _partie(&"le_dragon_30j")
	var q := _ouvrir(partie, "baliste")
	partie.noter_combat(int(q["groupe"]), "victoire")
	assert_eq(q["etape"], "revenir")
	assert_eq(q["statut"], "en_cours")


func test_finale_au_repaire_et_nom_du_dragon() -> void:
	var partie := _partie(&"le_dragon_30j")
	var h := partie.histoire
	partie.horloge.jour = 30
	h.aube(partie, 30)
	assert_eq(h.finale["etat"], "raid")
	var derniere: Dictionary = partie.population().groupes[int(h.finale["vagues"].back())]
	assert_eq(derniere["case"], h.lieux["repaire"], "les vagues attendent au repaire")
	assert_eq((derniere["noms"] as Dictionary).values()[0], h.nom_du_mechant())
	var ordre := OrdreCombattre.new([], int(h.finale["vagues"].back()))
	assert_true(ordre.composition(partie).any(func(l: Dictionary) -> bool: return l.get("nom", "") == h.nom_du_mechant()))
	# Personne n'est venu : défaite, avec le journal « absent » de [04].
	partie.horloge.jour = 31
	h.aube(partie, 31)
	assert_eq(h.finale["etat"], "defaite")
	var absents: Array = h.contenu["finale"]["fins"]["defaite"]["journal_absent"]
	assert_true(absents.map(func(t: String) -> String: return h.remplir(t)).has(h.journal.back()["texte"]))


func test_finale_du_diable_en_ville() -> void:
	var partie := _partie(&"le_diable_30j")
	var h := partie.histoire
	partie.horloge.jour = 30
	h.aube(partie, 30)
	assert_eq(partie.population().groupes[int(h.finale["vagues"][0])]["case"], h.lieux["base"])


func test_reglage_des_finales_de_02() -> void:
	var horde := _partie(&"la_horde_30j")
	var dragon := _partie(&"le_dragon_30j")
	var necro := _partie(&"le_necromancien_30j")
	var diable := _partie(&"le_diable_30j")
	var base := GroupesHistoire.budget_de_la_finale(horde, 1.0)
	assert_almost_eq(GroupesHistoire.budget_de_la_finale(dragon, 1.0), base * 0.6, base * 0.01, "seul : × 0,6")
	assert_almost_eq(GroupesHistoire.budget_de_la_finale(diable, 1.0), base, base * 0.01)
	assert_almost_eq(GroupesHistoire.budget_de_la_finale(necro, 1.55), base * 0.85 * 1.55, base * 0.01, "exposant 1")
	assert_almost_eq(GroupesHistoire.budget_de_la_finale(horde, 1.55), base * 1.55 * 1.55, base * 0.01, "horde : exposant 2")
	# La jauge lit la table de l'histoire.
	for partie: Partie in [dragon, necro]:
		partie.horloge.jour = 30
		partie.histoire.aube(partie, 30)
	var jd := JaugeFinale.calculer(dragon.histoire, dragon)
	var jn := JaugeFinale.calculer(necro.histoire, necro)
	assert_false(jd.is_empty())
	assert_eq(dragon.histoire.reglage(dragon, "finale.jauge", {})["par_nombre_de_heros"][0]["chances"][2], [80.0, 80.0, 43.0])
	assert_eq(horde.histoire.reglage(horde, "finale.jauge", {})["par_nombre_de_heros"][0]["chances"][2], [84.0, 77.0, 36.0])
	assert_false(jn.is_empty())
