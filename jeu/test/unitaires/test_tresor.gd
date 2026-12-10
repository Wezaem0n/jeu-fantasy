extends GutTest
## Le trésor des groupes vaincus (fil [05], 10 décembre, Proposé).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _gobelins(n: int, tombes: int, type: String = "humanoide", rang: String = "commun") -> Array:
	var liste: Array = []
	for i in n:
		liste.append({"xp": 50, "type": type, "rang": rang, "tombe": i < tombes})
	return liste


func test_les_chiffres() -> void:
	assert_true(Tresor.actif())
	assert_false(bool(Tresor.donnees()["option_puits_or_active"]), "en attente d'Alexandre")
	assert_almost_eq(Tresor.po_par_xp(1), 0.1063, 0.0001)
	assert_eq(Tresor.palier_de(5), 2)
	assert_eq(Tresor.palier_de(9), 4)


func test_tresor_individuel() -> void:
	# 4 gobelins tués à l'anneau 1 : 25 % × 0,1063 × 200 XP ≈ 5,3 po en moyenne, × 2d6/7.
	var total := 0
	for n in 200:
		var t := Tresor.tirer(Hasard.flux(7, "butin", [n]), _gobelins(4, 4), 1, false, 200)
		assert_eq(t["objets"], [])
		assert_between(int(t["or_pc"]), 151, 1067, "entre 2/7 et 12/7 de la moyenne")
		total += int(t["or_pc"])
	assert_almost_eq(total / 200.0, 531.5, 40.0)
	assert_eq(Tresor.tirer(Hasard.flux(7, "butin", [1]), _gobelins(4, 2), 1, false, 200)["or_pc"],
		Tresor.tirer(Hasard.flux(7, "butin", [1]), _gobelins(2, 2), 1, false, 100)["or_pc"], "seuls les tombés portent leur or")
	assert_eq(Tresor.tirer(Hasard.flux(7, "butin", [1]), _gobelins(4, 4, "bete"), 1, false, 200)["or_pc"], 0, "les bêtes n'ont rien")
	assert_eq(Tresor.tirer(Hasard.flux(7, "butin", [1]), _gobelins(4, 4, "mort_vivant"), 1, false, 200)["or_pc"], 0, "ni les sources")


func test_amas_et_nommes() -> void:
	var avec_gemmes := 0
	var magiques := 0
	for n in 400:
		var t := Tresor.tirer(Hasard.flux(3, "butin", [n]), _gobelins(4, 4), 1, true, 200)
		for o: Dictionary in t["objets"]:
			if o["objet"] == Tresor.GEMMES:
				avec_gemmes += 1
				assert_gt(int(o["valeur_pc"]), 0)
			else:
				magiques += 1
				assert_eq(o["rarete"], "commun")
				assert_false(o["identifie"])
	assert_eq(avec_gemmes, 400, "30 % de l'amas en gemmes au palier 1")
	assert_almost_eq(magiques / 400.0, 0.25, 0.06, "un objet magique dans 25 % des amas")
	var chef := _gobelins(1, 1, "humanoide", "boss")
	var t := Tresor.tirer(Hasard.flux(3, "butin", [1]), chef, 6, false, 50)
	assert_eq(t["objets"].size(), 1, "un nommé laisse un objet magique assuré")
	assert_true(["peu commun", "rare"].has(t["objets"][0]["rarete"]))


func test_vendre_le_tresor() -> void:
	var partie := Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var gemmes := {"uid": partie.nouvel_uid(), "objet": Tresor.GEMMES, "etat": "neuf", "nom": "Gemmes et objets d'art", "valeur_pc": 3000}
	var magique := Tresor.objet_magique(Hasard.flux(1, "butin", [1]), "commun")
	magique["uid"] = partie.nouvel_uid()
	partie.coffre.append(gemmes)
	partie.coffre.append(magique)
	var tresor := partie.tresor_pc
	assert_eq(partie.executer(OrdreVendre.unique(gemmes["uid"])), "")
	assert_eq(partie.tresor_pc, tresor + 3000, "pleine valeur")
	assert_string_contains(partie.executer(OrdreVendre.unique(magique["uid"])), "tour de mage")
	partie.ville.batiments.append({"id": "batiments-tour-de-mage", "case": Vector2i.ZERO})
	assert_eq(partie.executer(OrdreVendre.unique(magique["uid"])), "")
	assert_eq(partie.tresor_pc, tresor + 3000 + 5000, "50 % des 100 po d'un objet commun")
	assert_true(partie.coffre.is_empty())
