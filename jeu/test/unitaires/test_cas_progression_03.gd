extends GutTest
## Les cas de test de progression de [03] (cas_de_test_progression.json, Proposé (provisoire)).
## T06 et T07 gardent le niveau du joueur normal de [03] (√(jour / 0,18 + 1)) : depuis le
## 14 décembre, le jeu prend niveau_normal(jour), qui baisse après le jour 15 ; ces cas
## vérifient donc les formules avec la valeur donnée.

var catalogue: Catalogue
var reglages: Reglages
var cas := {}


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Partie.new(1, catalogue).reglages
	for c: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://test/donnees/cas_de_test_progression.json")) as Dictionary)["cas"]:
		cas[c["id"]] = c


func test_t01_table_d_xp() -> void:
	var entree: Array = cas["T01"]["entree"]["xp"]
	var attendu: Array = cas["T01"]["attendu"]["niveau"]
	for i in entree.size():
		assert_eq(Progression.niveau_pour_xp(int(entree[i])), int(attendu[i]))
	assert_eq(Progression.xp_pour_niveau(6), 501)
	assert_eq(Progression.xp_pour_niveau(100), 7678611)


func test_t02_pv_en_cinq_parts() -> void:
	var attendu: Dictionary = cas["T02"]["attendu"]["pv_max_par_niveau"]
	for niveau: String in attendu:
		assert_eq(Progression.pv_max_avec_gains(12, {2: 9, 3: 7}, int(niveau)), int(attendu[niveau]), "niveau " + niveau)


func test_t03_mana_au_cinquieme() -> void:
	var clerc := Personnage.new()
	clerc.classe = &"classes-clerc"
	var rodeur := Personnage.new()
	rodeur.classe = &"classes-rodeur"
	var attendu: Dictionary = cas["T03"]["attendu"]
	for niveau: String in attendu["Clerc_complet"]:
		clerc.niveau = int(niveau)
		rodeur.niveau = int(niveau)
		assert_eq(Mana.reserve(clerc, catalogue, reglages), int(attendu["Clerc_complet"][niveau]), "Clerc " + niveau)
		assert_eq(Mana.reserve(rodeur, catalogue, reglages), int(attendu["Rodeur_demi"][niveau]), "Rôdeur " + niveau)
	clerc.niveau = 11
	assert_eq(Mana.sort_max(clerc, catalogue, reglages), 2)
	clerc.niveau = 100
	assert_eq(Mana.sort_max(clerc, catalogue, reglages), 5, "pas de sort de niveau 6 à 9 en V1")


func test_t04_partage_arrondi_vers_le_bas() -> void:
	# Le partage du jeu : XP de la rencontre ÷ héros, arrondi vers le bas (R5 et la cohésion
	# viendront plus tard).
	for difficulte: String in cas["T04"]["attendu"]:
		var ligne: Dictionary = cas["T04"]["attendu"][difficulte]
		assert_eq(int(ligne["xp_rencontre"]) / 3, int(ligne["par_personnage_avant_cohesion"]), difficulte)


func test_t05_rattrapage_x3() -> void:
	for c: Dictionary in cas["T05"]["cas"]:
		var creditee := Progression.xp_creditee(int(c["xp"]), int(c["xp_gagnee"]), Progression.xp_pour_niveau(int(c["niveau_moyen_groupe"])))
		assert_eq(creditee, int(c["xp_creditee"]))
		assert_eq(int(c["xp"]) + creditee, int(c["xp_apres"]))
		assert_eq(Progression.niveau_pour_xp(int(c["xp_apres"])), int(c["niveau_apres"]))
	assert_eq(Progression.xp_creditee(300000, 1000, 253611), 1000, "au-dessus du niveau moyen : ×1")


func test_t06_niveau_d_arrivee() -> void:
	var entrees: Array = cas["T06"]["entree"]
	var attendus: Array = cas["T06"]["attendu"]
	for i in entrees.size():
		var e: Dictionary = entrees[i]
		var normal := Auberge.niveau_du_joueur_normal(int(e["jour"]))
		assert_eq(Auberge.niveau_d_arrivee_pour(float(e["niveau_moyen"]), normal, float(e["tirage_marche"]), reglages),
			int(attendus[i]["niveau"]), "T06 cas %d" % (i + 1))


func test_t07_heritier_sans_compagnon() -> void:
	for c: Dictionary in cas["T07"]["cas"]:
		var heritage := floori(0.2 * int(c["xp_mort"]))
		assert_eq(heritage, int(c["heritage_20pct"]))
		var xp := maxi(Progression.xp_pour_niveau(int(c["niveau_0_5_normal"])), heritage)
		assert_eq(Progression.niveau_pour_xp(xp), int(c["niveau_heros"]))


func test_t08_le_mort_ne_compte_pas_dans_la_moyenne() -> void:
	var t: Dictionary = cas["T08"]
	var moyen := (34.0 + 38.0) / 2.0
	assert_eq(moyen, float(t["attendu"]["niveau_moyen"]))
	var niveau := Auberge.niveau_d_arrivee_pour(moyen, Auberge.niveau_du_joueur_normal(410), 0.0, reglages)
	assert_eq(niveau, int(t["attendu"]["niveau_regle_arrivee (jour 410)"]))


func test_t09_resurrection() -> void:
	for c: Dictionary in cas["T09"]["cas"]:
		assert_eq(OrdreRessusciter.prix_po(int(c["niveau"]), reglages), int(c["prix_po"]))
		var xp := Progression.xp_pour_niveau_fractionnaire(Progression.niveau_fractionnaire(int(c["xp"])) * 0.975)
		assert_eq(xp, int(c["xp_apres"]), "niveau %d" % int(c["niveau"]))
		assert_eq(Progression.niveau_pour_xp(xp), int(c["niveau_apres"]))


func test_t10_primes_et_salaires() -> void:
	for c: Dictionary in cas["T10"]["attendu"]:
		var n := int(c["niveau"])
		assert_eq(Auberge.prime_po(n), int(c["prime_solde"]))
		assert_eq(Auberge.prime_part_po(n), int(c["prime_part"]))
		assert_eq(Auberge.salaire_pc(n), int(c["salaire_pc_jour"]))
		assert_eq(Auberge.prime_po(n) - Auberge.prime_part_po(n), int(c["passage_part_vers_solde_po"]))
