extends GutTest
## La sauvegarde continue (Héroïque, par défaut) et le mode Récit en option (D1).

const CHEMIN := "user://tests_continue/partie.sav"

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func after_each() -> void:
	var dossier := DirAccess.open(CHEMIN.get_base_dir())
	if dossier:
		for nom in dossier.get_files():
			DirAccess.remove_absolute(CHEMIN.get_base_dir().path_join(nom))


func _partie(mode: StringName = &"heroique") -> Partie:
	var lancement := Lancement.new(4321, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	lancement.mode_sauvegarde = mode
	return Partie.lancer(lancement, catalogue)


func _finir_des_journees(partie: Partie, combien: int) -> void:
	for i in combien:
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")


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


func test_heroique_par_defaut_sans_retour_en_arriere() -> void:
	var partie := _partie()
	assert_eq(partie.mode_sauvegarde(), &"heroique")
	SauvegardeContinue.brancher(partie, CHEMIN)
	_finir_des_journees(partie, 2)
	assert_eq(Sauvegarde.aubes_disponibles(CHEMIN), [] as Array[int], "aucune aube gardée en Héroïque")
	assert_null(Sauvegarde.revenir_a_l_aube(CHEMIN, 2, catalogue))


func test_recit_garde_les_aubes_des_3_derniers_jours() -> void:
	var partie := _partie(&"recit")
	SauvegardeContinue.brancher(partie, CHEMIN)
	assert_eq(Sauvegarde.aubes_disponibles(CHEMIN), [1] as Array[int], "l'aube du jour 1 dès le lancement")
	_finir_des_journees(partie, 4)
	assert_eq(partie.horloge.jour, 5)
	assert_eq(Sauvegarde.aubes_disponibles(CHEMIN), [3, 4, 5] as Array[int])


func test_recit_revenir_a_l_aube_redonne_la_journee_et_ses_des() -> void:
	var partie := _partie(&"recit")
	SauvegardeContinue.brancher(partie, CHEMIN)
	_finir_des_journees(partie, 2)
	var empreinte_aube_3 := partie.empreinte()
	var des_du_jour_3 := partie.hasard.flux("essai.recit", [3]).des(3, 20)
	partie.executer(OrdreSeReposer.new(&"court"))
	_finir_des_journees(partie, 1)
	assert_eq(Sauvegarde.aubes_disponibles(CHEMIN), [2, 3, 4] as Array[int])

	var revenue := Sauvegarde.revenir_a_l_aube(CHEMIN, 3, catalogue)
	assert_not_null(revenue)
	assert_eq(revenue.horloge.jour, 3)
	assert_eq(revenue.horloge.actions_jouees, 0)
	assert_eq(revenue.empreinte(), empreinte_aube_3, "la partie telle qu'à l'aube du jour 3")
	assert_eq(revenue.hasard.flux("essai.recit", [3]).des(3, 20), des_du_jour_3, "mêmes dés")
	assert_eq(Sauvegarde.lire(CHEMIN, catalogue).empreinte(), empreinte_aube_3, "c'est maintenant la partie en cours")
	assert_eq(Sauvegarde.aubes_disponibles(CHEMIN), [2, 3] as Array[int], "l'aube du jour 4 n'a pas eu lieu")


func test_recit_aube_trop_ancienne_refusee() -> void:
	var partie := _partie(&"recit")
	SauvegardeContinue.brancher(partie, CHEMIN)
	_finir_des_journees(partie, 4)
	assert_null(Sauvegarde.revenir_a_l_aube(CHEMIN, 1, catalogue))


func test_le_mode_de_sauvegarde_est_dans_le_lancement() -> void:
	var lancement := Lancement.new(4321, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	assert_eq(lancement.mode_sauvegarde, &"heroique")
	lancement.mode_sauvegarde = &"recit"
	assert_eq(Lancement.depuis_dict(lancement.vers_dict()).mode_sauvegarde, &"recit")
	lancement.mode_sauvegarde = &"sans_mort"
	assert_string_contains(lancement.verifier(catalogue), "Mode de sauvegarde")
	assert_eq(Lancement.depuis_dict({"seed": "1"}).mode_sauvegarde, &"heroique", "anciennes sauvegardes : Héroïque")
