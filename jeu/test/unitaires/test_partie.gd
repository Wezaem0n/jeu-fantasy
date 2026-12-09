extends GutTest
## Tests de la partie, des ordres et de la sauvegarde.
## Critères de J1 : sauvegarder puis recharger redonne le même état et les mêmes dés ;
## même seed et mêmes choix = même partie.

const SEED := 987654321
const DOSSIER_TEST := "user://tests_sauvegarde/"


func after_each() -> void:
	for nom in ["partie.sav", "partie.sav.bak", "partie.sav.tmp"]:
		if FileAccess.file_exists(DOSSIER_TEST + nom):
			DirAccess.remove_absolute(DOSSIER_TEST + nom)


## Un système d'essai : à chaque nuit, il tire un d20 dans un flux du jour,
## comme le fera le test de rencontre de nuit.
func _brancher_des_de_nuit(partie: Partie, jets: Array[int]) -> void:
	partie.horloge.nuit.connect(func(jour: int) -> void:
		jets.append(partie.hasard.flux("essai.nuit", [jour]).de(20))
		partie.hasard.fermer("essai.nuit", [jour]))


func _jouer_quelques_jours(partie: Partie) -> void:
	for ordre: Ordre in [
		OrdreSeReposer.new(&"court"), OrdreSeReposer.new(&"moyen"), OrdreFinirJournee.new(),
		OrdreSeReposer.new(&"long"), OrdreFinirJournee.new(), OrdreSeReposer.new(&"court"),
	]:
		assert_eq(partie.executer(ordre), "")


func test_un_ordre_impossible_est_refuse_sans_rien_changer() -> void:
	var partie := Partie.new(SEED)
	partie.executer(OrdreSeReposer.new(&"moyen"))
	partie.executer(OrdreSeReposer.new(&"court"))
	var avant := partie.empreinte()
	var raison := partie.executer(OrdreSeReposer.new(&"long"))
	assert_string_contains(raison, "Il ne reste que 1 action")
	assert_eq(partie.empreinte(), avant)
	assert_eq(partie.journal_ordres.size(), 2)


func test_l_horloge_passe_sur_le_bus() -> void:
	var partie := Partie.new(SEED)
	var entendus: Array[StringName] = []
	partie.bus.evenement.connect(func(nom: StringName, _d: Dictionary) -> void: entendus.append(nom))
	partie.executer(OrdreSeReposer.new(&"long"))
	assert_eq(entendus, [&"repos", &"crepuscule", &"nuit", &"aube", &"ordre_joue"], "puis « ordre joué », qui déclenche la sauvegarde continue")


func test_meme_seed_et_memes_ordres_donnent_la_meme_partie() -> void:
	var jets_a: Array[int] = []
	var partie := Partie.new(SEED)
	_brancher_des_de_nuit(partie, jets_a)
	_jouer_quelques_jours(partie)
	var rejouee := Partie.rejouer(SEED, partie.journal_ordres)
	assert_eq(rejouee.empreinte(), partie.empreinte())
	assert_eq(rejouee.horloge.jour, 4)


func test_sauvegarder_puis_recharger_redonne_le_meme_etat_et_les_memes_des() -> void:
	var jets_avant: Array[int] = []
	var partie := Partie.new(SEED)
	_brancher_des_de_nuit(partie, jets_avant)
	_jouer_quelques_jours(partie)
	partie.hasard.flux("essai.combat", [1]).des(5, 20) # un combat entamé
	var chemin := DOSSIER_TEST + "partie.sav"
	assert_eq(Sauvegarde.ecrire(partie, chemin), OK)

	# La partie d'origine continue : on note la suite des dés.
	var combat_attendu := [partie.hasard.flux("essai.combat", [1]).de(20), partie.hasard.flux("essai.combat", [1]).de(20)]
	partie.executer(OrdreFinirJournee.new())

	var rechargee := Sauvegarde.lire(chemin)
	assert_not_null(rechargee)
	var jets_apres: Array[int] = []
	_brancher_des_de_nuit(rechargee, jets_apres)
	var combat_recharge := [rechargee.hasard.flux("essai.combat", [1]).de(20), rechargee.hasard.flux("essai.combat", [1]).de(20)]
	assert_eq(combat_recharge, combat_attendu)
	rechargee.executer(OrdreFinirJournee.new())
	assert_eq(rechargee.empreinte(), partie.empreinte())
	assert_eq(jets_apres.back(), jets_avant.back(), "même d20 de nuit après rechargement")


func test_une_sauvegarde_abimee_se_rattrape_avec_la_copie_de_secours() -> void:
	var partie := Partie.new(SEED)
	var chemin := DOSSIER_TEST + "partie.sav"
	assert_eq(Sauvegarde.ecrire(partie, chemin), OK)
	partie.executer(OrdreSeReposer.new(&"court"))
	assert_eq(Sauvegarde.ecrire(partie, chemin), OK)
	assert_true(FileAccess.file_exists(chemin + ".bak"))
	assert_false(FileAccess.file_exists(chemin + ".tmp"))
	# On abîme le fichier principal.
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	fichier.store_string("pas une sauvegarde")
	fichier.close()
	var rechargee := Sauvegarde.lire(chemin)
	assert_not_null(rechargee, "la copie de secours prend le relais")
	assert_eq(rechargee.horloge.actions_jouees, 0, "c'est l'écriture précédente")


func test_une_sauvegarde_d_un_autre_format_est_refusee() -> void:
	var donnees := Partie.new(SEED).vers_dict()
	donnees["format"] = Partie.VERSION_FORMAT + 1
	assert_null(Partie.depuis_dict(donnees))
	assert_push_error("format")


func test_le_chemin_est_range_par_code_de_seed() -> void:
	assert_eq(Sauvegarde.chemin_pour(Partie.new(SEED)), "user://parties/%s/partie.sav" % Hasard.seed_vers_code(SEED))


func test_chaque_ordre_connu_se_relit_depuis_le_journal() -> void:
	for type: StringName in Ordres.types():
		var ordre: Ordre = (Ordres.types()[type] as GDScript).new()
		assert_eq(ordre.type(), type, "le nom dans Ordres.types() est celui de l'ordre")
		var relu := Ordres.depuis_dict(ordre.vers_dict())
		assert_eq(relu.vers_dict(), ordre.vers_dict())
	var repos := Ordres.depuis_dict(OrdreSeReposer.new(&"moyen").vers_dict()) as OrdreSeReposer
	assert_eq(repos.duree, &"moyen")
