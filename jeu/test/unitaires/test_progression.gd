extends GutTest
## Table d'XP (facteur 2,6, Validé) et passage de niveau (rangs, paliers, PV, Proposé).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(seed_partie: int = 31) -> Partie:
	return Partie.lancer(Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func test_table_d_xp_validee() -> void:
	assert_eq(Progression.xp_pour_niveau(1), 0)
	assert_eq(Progression.xp_pour_niveau(2), 40)
	assert_eq(Progression.xp_pour_niveau(5), 321)
	assert_eq(Progression.xp_pour_niveau(10), 1981)
	assert_eq(Progression.xp_pour_niveau(50), 564611)
	assert_eq(Progression.xp_pour_niveau(100), 7678611, "7 678 611 XP au total")
	for niveau in range(2, 101):
		assert_gt(Progression.xp_pour_niveau(niveau), Progression.xp_pour_niveau(niveau - 1))


func test_niveau_rang_palier() -> void:
	assert_eq(Progression.niveau_pour_xp(0), 1)
	assert_eq(Progression.niveau_pour_xp(39), 1)
	assert_eq(Progression.niveau_pour_xp(40), 2)
	assert_eq(Progression.niveau_pour_xp(99999999), 100)
	assert_eq([Progression.rang(1), Progression.rang(5), Progression.rang(6), Progression.rang(100)], [1, 1, 2, 20])
	assert_eq([Progression.palier(1), Progression.palier(10), Progression.palier(11), Progression.palier(100)], [1, 1, 2, 10])


func test_monter_de_niveau_et_pv_par_cinquiemes() -> void:
	var partie := _partie()
	var heros := partie.heros_principal()
	var pv_1 := heros.pv_max
	var annonces: Array = []
	partie.bus.ecouter(&"niveau_gagne", func(d: Dictionary) -> void: annonces.append(d))
	partie.donner_xp(heros, Progression.xp_pour_niveau(5))
	assert_eq(heros.niveau, 5)
	assert_eq(annonces.size(), 4)
	assert_eq(heros.pv_max, pv_1, "les niveaux 2 à 5 restent dans le rang 1 : le niveau 1 a tout donné")
	var gain := Progression.pv_du_rang(heros, 2, partie.hasard.seed_partie, catalogue)
	assert_between(gain, 1, 10 + heros.modificateur("constitution"))
	partie.donner_xp(heros, Progression.xp_pour_niveau(8) - heros.xp)
	assert_eq(heros.niveau, 8)
	assert_eq(heros.pv_max, pv_1 + gain * 3 / 5, "3 niveaux sur 5 du rang 2")
	partie.donner_xp(heros, Progression.xp_pour_niveau(10) - heros.xp)
	assert_eq(heros.pv_max, pv_1 + gain, "au bout du rang, tout le niveau D&D 2")
	assert_eq(heros.pv, heros.pv_max, "les PV gagnés s'ajoutent")


func test_le_tirage_ne_depend_pas_de_l_ordre_des_montees() -> void:
	var a := _partie(77)
	var b := _partie(77)
	a.donner_xp(a.heros_principal(), Progression.xp_pour_niveau(30))
	for niveau in range(2, 31):
		b.donner_xp(b.heros_principal(), Progression.xp_pour_niveau(niveau) - b.heros_principal().xp)
	assert_eq(a.heros_principal().pv_max, b.heros_principal().pv_max)
	assert_eq(a.empreinte(), b.empreinte())
