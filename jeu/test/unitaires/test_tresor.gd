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
	assert_true(bool(Tresor.donnees()["option_puits_or_active"]), "Validé par Alexandre le 14 décembre")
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
	assert_eq(t["objets"][0]["rarete"], "rare", "anneau 6 = palier 3 : rare assuré")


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
	assert_eq(partie.tresor_pc, tresor + 3000 + int(magique["valeur_pc"]) / 2, "50 % du prix D&D de l'objet")
	assert_true(partie.coffre.is_empty())


## Les 10 cas de test de [05] (tests_tresor_v1.json), 2d6 fixé.
func test_cas_de_test_de_05() -> void:
	var cas := {}
	for c: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://test/donnees/tests_tresor_v1.json")) as Dictionary)["cas"]:
		cas[c["id"]] = c
	assert_almost_eq(Tresor.valeur_groupe(3, 2027), float(cas["T01"]["attendu"]["V"]), 0.01, "T01")
	assert_almost_eq(Tresor.valeur_individuelle(Tresor.valeur_groupe(3, 2027), "humanoide", 7), 59.49, 0.01, "T02")
	assert_eq(Tresor.valeur_individuelle(Tresor.valeur_groupe(1, 100), "bete", 7), 0.0, "T03")
	var t04 := Tresor.valeur_amas(Tresor.valeur_groupe(1, 100), true, 1, 7)
	assert_almost_eq(float(t04["amas"]), 15.95, 0.01, "T04")
	assert_almost_eq(float(t04["pieces"]), 11.16, 0.01, "T04")
	assert_almost_eq(float(t04["gemmes"]), 4.78, 0.01, "T04")
	var t05 := Tresor.valeur_amas(Tresor.valeur_groupe(9, 20000), false, 4, 10)
	assert_almost_eq(float(t05["amas"]), 7248.21, 0.01, "T05")
	assert_almost_eq(float(t05["pieces"]), 3624.11, 0.01, "T05")
	assert_almost_eq(Tresor.valeur_individuelle(Tresor.valeur_groupe(3, 2027), "humanoide", 2), 17.0, 0.01, "T06")
	assert_almost_eq(Tresor.valeur_groupe(7, 18000, true), 1998.0, 0.01, "T07")
	assert_eq(Tresor.rarete_assuree(3), "rare", "T07")
	assert_eq(Tresor.valeur_individuelle(Tresor.valeur_groupe(5, 4000), "mort_vivant", 7), 0.0, "T08")
	var t08 := Tresor.tirer(Hasard.flux(1, "butin", [8]), [{"xp": 4000, "type": "mort_vivant", "rang": "", "tombe": true}], 5, false, 4000)
	assert_eq(int(t08["or_pc"]), 0, "T08 : source hors repaire, rien")
	assert_true(t08["objets"].is_empty())
	# T09 et T10 : la vente (test_vendre_le_tresor, et ci-dessous la limite de la bourse).
	var partie := Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	partie.ville.batiments.append({"id": "batiments-tour-de-mage", "case": Vector2i.ZERO})
	var arme := {"uid": partie.nouvel_uid(), "objet": Tresor.OBJET_MAGIQUE, "etat": "neuf", "nom": "Arme +2", "valeur_pc": 400000}
	partie.coffre.append(arme)
	partie.marchand.bourse_pc = 200000
	assert_eq(OrdreVendre.prix_unique(partie, arme), 200000, "T10 : 50 % de 4 000 po")
	assert_eq(partie.executer(OrdreVendre.unique(arme["uid"])), "")
	assert_eq(partie.marchand.bourse_pc, 0, "T10 : bourse vidée")


func test_objets_magiques_de_05() -> void:
	assert_eq(Tresor.objets().size(), 56)
	assert_true(catalogue.a(&"objet_magique-potion_de_soins"), "les objets sont dans le catalogue")
	var consommables := 0
	var tirages := 600
	for n in tirages:
		var o := Tresor.objet_magique(Hasard.flux(4, "butin", [n]), "commun")
		assert_eq(o["rarete"], "commun")
		assert_true(catalogue.a(StringName(o["objet"])), o["objet"])
		assert_false(o["identifie"])
	var rares := 0
	for n in 1000:
		if Tresor.rarete_tiree(Hasard.flux(4, "rarete", [n]), {"commun": 0.6, "peu commun": 0.4}) == "peu commun":
			rares += 1
	assert_almost_eq(rares / 1000.0, 0.4, 0.05, "répartition du palier 2")
	assert_true(bool(Tresor.donnees()["option_academie_tres_rares_active"]), "Validé par Alexandre le 14 décembre")


func test_nomme_en_repaire_peut_laisser_deux_objets() -> void:
	var deux := 0
	for n in 200:
		var t := Tresor.tirer(Hasard.flux(9, "butin", [n]), [{"xp": 1000, "type": "geant", "rang": "boss", "tombe": true}], 7, true, 1000)
		var magiques := (t["objets"] as Array).filter(func(o: Dictionary) -> bool: return o["objet"] != Tresor.GEMMES)
		assert_gte(magiques.size(), 1, "objet assuré")
		if magiques.size() == 2:
			deux += 1
	assert_almost_eq(deux / 200.0, 0.5, 0.1, "plus la chance de l'amas (50 % au palier 3)")
