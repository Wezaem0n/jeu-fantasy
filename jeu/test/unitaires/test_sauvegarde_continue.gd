extends GutTest
## La sauvegarde continue, comportement par défaut en attendant D1.

const CHEMIN := "user://tests_continue/partie.sav"

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func after_each() -> void:
	for suffixe in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(CHEMIN + suffixe):
			DirAccess.remove_absolute(CHEMIN + suffixe)


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(4321, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func test_chaque_ordre_reecrit_la_sauvegarde() -> void:
	var partie := _partie()
	var continue_ := SauvegardeContinue.brancher(partie, CHEMIN)
	assert_true(continue_.active, "active par défaut")
	partie.executer(OrdreSeReposer.new(&"court"))
	assert_eq(continue_.ecritures, 1)
	partie.executer(OrdreSeReposer.new(&"moyen"))
	assert_eq(continue_.ecritures, 2)
	var relue := Sauvegarde.lire(CHEMIN, catalogue)
	assert_eq(relue.empreinte(), partie.empreinte(), "le fichier suit la partie")
	assert_ne(partie.executer(OrdreSeReposer.new(&"long")), "", "ordre refusé : 1 action restante")
	assert_eq(continue_.ecritures, 2, "un ordre refusé n'écrit rien")


func test_reglable() -> void:
	var partie := _partie()
	partie.reglages = Reglages.depuis_dict({"sauvegarde": {"continue": false}})
	var continue_ := SauvegardeContinue.brancher(partie, CHEMIN)
	partie.executer(OrdreSeReposer.new(&"court"))
	assert_eq(continue_.ecritures, 0)
	assert_false(FileAccess.file_exists(CHEMIN))
	assert_eq(continue_.sauvegarder_maintenant(), OK, "en quittant, on peut toujours écrire")


func test_la_fin_de_partie_est_sauvegardee() -> void:
	var partie := _partie()
	var continue_ := SauvegardeContinue.brancher(partie, CHEMIN)
	partie.executer(OrdreAbandonner.new())
	assert_gte(continue_.ecritures, 1)
	assert_true(Sauvegarde.lire(CHEMIN, catalogue).est_terminee())
