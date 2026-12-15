extends GutTest
## La jauge à bandes fixes (R15 de [03], Proposé (provisoire)).


func test_bandes() -> void:
	var seuils := DifficulteRencontre.seuils_du_groupe(1.0, 4) # rang 1, 4 héros : 100, 200, 300, 400
	assert_eq(DifficulteRencontre.bande(50, seuils, 4, 1), "favorable", "triviale")
	assert_eq(DifficulteRencontre.bande(150, seuils, 4, 1), "favorable", "facile")
	assert_eq(DifficulteRencontre.bande(350, seuils, 4, 1), "incertaine", "difficile")
	assert_eq(DifficulteRencontre.bande(440, seuils, 4, 1), "incertaine", "mortelle à 1,47 × le seuil difficile, groupe de 4")
	assert_eq(DifficulteRencontre.bande(460, seuils, 4, 1), "defavorable", "au-delà de 1,5 ×")
	var duo := DifficulteRencontre.seuils_du_groupe(1.0, 2)
	assert_eq(DifficulteRencontre.bande(210, duo, 2, 1), "defavorable", "mortelle pour un duo aux rangs 1 à 4")
	var duo5 := DifficulteRencontre.seuils_du_groupe(25.0, 2) # rang 5 : difficile 1500, mortel 2200
	assert_eq(DifficulteRencontre.bande(2900, duo5, 2, 5), "incertaine", "jusqu'à 2 × dès le rang 5")
	assert_eq(DifficulteRencontre.bande(3100, duo5, 2, 5), "defavorable")
	var seul := DifficulteRencontre.seuils_du_groupe(1.0, 1)
	assert_eq(DifficulteRencontre.bande(110, seul, 1, 1), "defavorable", "mortelle pour un héros seul")
	assert_eq(DifficulteRencontre.bande(30, seul, 1, 1, true), "incertaine", "lanceur seul au contact : un cran de plus")
	assert_eq(DifficulteRencontre.bande(80, seul, 1, 1, true), "defavorable")


func test_facteur_xp_des_monstres_sous_estimes() -> void:
	var reglages := Reglages.charger()
	assert_eq(DifficulteRencontre.xp_pour_la_jauge("monstres-ombre", "1/2", reglages), 150.0, "ombre ×1,5")
	assert_eq(DifficulteRencontre.xp_pour_la_jauge("monstres-troll", "5", reglages), 1800.0 * 1.3, "troll ×1,3")
	assert_eq(DifficulteRencontre.xp_pour_la_jauge("monstres-gobelin", "1/4", reglages), 50.0, "les autres : ×1")
