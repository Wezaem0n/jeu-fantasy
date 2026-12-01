extends GutTest
## Tests de l'horloge : ordre action, crépuscule, nuit, aube, fin de mois ([01], tâche 1.1).

var _horloge: Horloge
var _suite: Array[String] = []


func before_each() -> void:
	_horloge = Horloge.new()
	_suite.clear()
	_horloge.action_terminee.connect(func(j: int, a: int) -> void: _suite.append("action %d.%d" % [j, a]))
	_horloge.crepuscule.connect(func(j: int, n: int) -> void: _suite.append("crepuscule %d (%d non jouees)" % [j, n]))
	_horloge.nuit.connect(func(j: int) -> void: _suite.append("nuit %d" % j))
	_horloge.aube.connect(func(j: int) -> void: _suite.append("aube %d" % j))
	_horloge.fin_de_mois.connect(func(m: int) -> void: _suite.append("fin du mois %d" % m))


func test_une_journee_complete_dans_le_bon_ordre() -> void:
	for i in 4:
		_horloge.terminer_actions()
	assert_eq(_suite, [
		"action 1.1", "action 1.2", "action 1.3", "action 1.4",
		"crepuscule 1 (0 non jouees)", "nuit 1", "aube 2",
	])
	assert_eq(_horloge.jour, 2)
	assert_eq(_horloge.actions_restantes(), 4)


func test_finir_la_journee_compte_les_actions_non_jouees() -> void:
	_horloge.terminer_actions()
	_horloge.finir_journee()
	assert_eq(_suite, ["action 1.1", "crepuscule 1 (3 non jouees)", "nuit 1", "aube 2"])


func test_un_repos_long_prend_la_journee() -> void:
	_horloge.terminer_actions(4)
	assert_eq(_horloge.jour, 2)
	assert_eq(_suite.size(), 7)


func test_la_fin_du_mois_tombe_a_l_aube_du_jour_31() -> void:
	for i in 29:
		_horloge.finir_journee()
	assert_eq(_horloge.jour, 30)
	assert_false(_suite.has("fin du mois 1"))
	_suite.clear()
	_horloge.finir_journee()
	assert_eq(_suite, ["crepuscule 30 (4 non jouees)", "nuit 30", "aube 31", "fin du mois 1"])
	assert_eq(_horloge.mois(), 2)


func test_le_deuxieme_mois_finit_au_jour_61() -> void:
	for i in 60:
		_horloge.finir_journee()
	assert_eq(_horloge.jour, 61)
	assert_true(_suite.has("fin du mois 2"))
	assert_eq(_suite.count("fin du mois 1"), 1)


func test_sauvegarde_de_l_horloge() -> void:
	_horloge.finir_journee()
	_horloge.terminer_actions(2)
	var copie := Horloge.new()
	copie.charger_dict(_horloge.vers_dict())
	assert_eq(copie.jour, 2)
	assert_eq(copie.action_en_cours(), 3)
