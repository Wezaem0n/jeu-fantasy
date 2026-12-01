extends GutTest
## Tests du lancement et de la création du héros (tâche 6.3, règle R10 de [03]).

const SEED := 123456789
## Les 3 séries de la seed ci-dessus. Si ce test casse, les tirages ont changé :
## voir test_hasard.gd (version du hasard).
const REFERENCE_SERIES := [[17, 14, 16, 11, 15, 16], [16, 9, 13, 12, 15, 15], [14, 8, 15, 16, 12, 13]]

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _choix(espece := "especes-nain", classe := "classes-guerrier") -> Dictionary:
	return {"nom": "Aldric", "espece": espece, "classe": classe, "serie": 1, "placement": [5, 4, 3, 2, 1, 0]}


func test_trois_series_de_six_valeurs_entre_3_et_18() -> void:
	var series := CreationHeros.series(SEED)
	assert_eq(series.size(), 3)
	for serie: Array in series:
		assert_eq(serie.size(), 6)
		for valeur: int in serie:
			assert_between(valeur, 3, 18)


func test_meme_seed_memes_series_autre_seed_autres_series() -> void:
	assert_eq(CreationHeros.series(SEED), CreationHeros.series(SEED), "pas de relance : même seed, mêmes séries")
	assert_ne(CreationHeros.series(SEED), CreationHeros.series(SEED + 1))


func test_les_series_de_reference_ne_changent_pas() -> void:
	assert_eq(CreationHeros.series(SEED), REFERENCE_SERIES)


func test_les_choix_invalides_sont_refuses_avec_une_raison() -> void:
	var cas := {
		"nom": ["   ", "nom"],
		"espece": ["classes-guerrier", "Espèce"],
		"classe": ["especes-nain", "Classe"],
		"serie": [3, "séries"],
		"placement": [[0, 0, 1, 2, 3, 4], "une seule fois"],
	}
	assert_eq(CreationHeros.verifier(_choix(), catalogue), "")
	for champ: String in cas:
		var choix := _choix()
		choix[champ] = cas[champ][0]
		assert_string_contains(CreationHeros.verifier(choix, catalogue), cas[champ][1], champ)
	var trop_court := _choix()
	trop_court["placement"] = [0, 1, 2]
	assert_ne(CreationHeros.verifier(trop_court, catalogue), "")


func test_les_valeurs_placees_recoivent_le_bonus_d_espece() -> void:
	var serie: Array = CreationHeros.series(SEED)[1]
	var nain := CreationHeros.creer(_choix(), SEED, catalogue)
	# placement [5, 4, 3, 2, 1, 0] : la force reçoit la 6e valeur, le charisme la 1re.
	assert_eq(nain.caracteristiques["force"], serie[5])
	assert_eq(nain.caracteristiques["constitution"], serie[3] + 2, "nain : +2 en Constitution")
	assert_eq(nain.caracteristiques["charisme"], serie[0])
	var humain := CreationHeros.creer(_choix("especes-humain"), SEED, catalogue)
	for i in Personnage.CARACTERISTIQUES.size():
		assert_eq(humain.caracteristiques[Personnage.CARACTERISTIQUES[i]], serie[5 - i] + 1, "humain : +1 partout")


func test_pv_de_depart_de_vie_au_maximum_plus_constitution() -> void:
	var guerrier := CreationHeros.creer(_choix(), SEED, catalogue)
	assert_eq(guerrier.pv_max, 10 + guerrier.modificateur("constitution"))
	var magicien := CreationHeros.creer(_choix("especes-nain", "classes-magicien"), SEED, catalogue)
	assert_eq(magicien.pv_max, 6 + magicien.modificateur("constitution"))
	assert_eq(magicien.pv, magicien.pv_max)


func test_modificateur_de_dnd() -> void:
	assert_eq(Personnage.modificateur_de(10), 0)
	assert_eq(Personnage.modificateur_de(11), 0)
	assert_eq(Personnage.modificateur_de(9), -1)
	assert_eq(Personnage.modificateur_de(3), -4)
	assert_eq(Personnage.modificateur_de(18), 4)


func test_les_choix_de_j1_existent_dans_les_fiches() -> void:
	for id in CreationHeros.ESPECES_J1 + CreationHeros.CLASSES_J1:
		assert_true(catalogue.a(id), "fiche %s" % id)


func test_lancer_cree_le_heros_sans_toucher_aux_des_de_la_partie() -> void:
	var partie := Partie.lancer(Lancement.new(SEED, _choix()), catalogue)
	assert_not_null(partie)
	assert_eq(partie.groupe.size(), 1)
	assert_eq(partie.heros_principal().nom, "Aldric")
	assert_eq(partie.hasard.vers_dict(), EtatHasard.new(SEED).vers_dict(), "le héros ne change pas les dés du monde")


func test_un_lancement_refuse_ne_cree_pas_de_partie() -> void:
	var lancement := Lancement.new(SEED, _choix())
	lancement.mode_jeu = &"un_contre_un"
	assert_string_contains(lancement.verifier(catalogue), "Mode de jeu")
	assert_null(Partie.lancer(lancement, catalogue))
	assert_push_error("Lancement refusé")


func test_le_lancement_se_relit_a_l_identique() -> void:
	var lancement := Lancement.new(Hasard.MAX_SEED, _choix())
	var relu := Lancement.depuis_dict(JSON.parse_string(JSON.stringify(lancement.vers_dict())))
	assert_eq(relu.vers_dict(), lancement.vers_dict())
	assert_eq(relu.seed_partie, Hasard.MAX_SEED, "une seed de 40 bits survit au JSON")
	assert_eq(relu.verifier(catalogue), "", "les nombres relus du JSON restent valables")


func test_sauvegarder_et_rejouer_une_partie_lancee() -> void:
	var lancement := Lancement.new(SEED, _choix())
	var partie := Partie.lancer(lancement, catalogue)
	partie.executer(OrdreSeReposer.new(&"long"))
	partie.executer(OrdreSeReposer.new(&"court"))
	var chemin := "user://tests_creation/partie.sav"
	assert_eq(Sauvegarde.ecrire(partie, chemin), OK)
	var rechargee := Sauvegarde.lire(chemin, catalogue)
	assert_eq(rechargee.empreinte(), partie.empreinte())
	assert_eq(rechargee.heros_principal().vers_dict(), partie.heros_principal().vers_dict())
	var rejouee := Partie.rejouer(rechargee.lancement, rechargee.journal_ordres, catalogue)
	assert_eq(rejouee.empreinte(), partie.empreinte())
	for nom in ["partie.sav", "partie.sav.bak"]:
		if FileAccess.file_exists("user://tests_creation/" + nom):
			DirAccess.remove_absolute("user://tests_creation/" + nom)
