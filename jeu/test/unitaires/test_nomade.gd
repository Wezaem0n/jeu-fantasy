extends GutTest
## Partir sans ville (nomade, Alexandre, 15 déc., Validé ; règles de [05], nomade_v1.json).

const SEED := 4242

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _lancement(nomade: bool) -> Lancement:
	var l := Lancement.new(SEED, {
		"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	l.nomade = nomade
	return l


func test_depart_sans_ville() -> void:
	var partie := Partie.lancer(_lancement(true), catalogue)
	assert_true(partie.est_nomade())
	assert_null(partie.ville)
	assert_null(partie.marchand)
	assert_true(partie.villes.is_empty())
	assert_true(partie.candidats_auberge.is_empty())
	assert_eq(partie.quetes.size(), 1)
	assert_false(partie.pnj_pool.is_empty(), "les PNJ de la carte existent aussi")
	assert_ne(partie.peut_gouverner(), "", "rien à gouverner")
	var avec := Partie.lancer(_lancement(false), catalogue)
	assert_eq(partie.monde().empreinte(), avec.monde().empreinte(), "même carte qu'avec ville (N3)")
	assert_false(avec.est_nomade())
	for i in 10:
		partie.executer(OrdreFinirJournee.new())
	assert_false(partie.est_terminee())


func test_le_nomade_a_la_quete_du_jour_1() -> void:
	var partie := Partie.lancer(_lancement(true), catalogue)
	assert_eq(partie.quetes.size(), 1, "donnée au village PNJ le plus proche")
	var q := partie.quetes[0]
	var village := QueteJ1.village_le_plus_proche(partie.monde(), Vector2i.ZERO)
	assert_eq(QueteJ1.case_du_donneur(q, null), village["case"])
	assert_between(CarteMonde.distance(QueteJ1.case_du_site(q), village["case"]), 4, 6)
	assert_string_contains(partie.executer(OrdreParlerQuete.new("accepter")), str(village["nom"]))
	partie.position = village["case"]
	assert_eq(partie.executer(OrdreParlerQuete.new("accepter")), "")
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())


func test_le_lancement_garde_le_choix() -> void:
	var l := Lancement.depuis_dict(_lancement(true).vers_dict())
	assert_true(l.nomade)
	assert_false(Lancement.depuis_dict({}).nomade)


func test_fonder_sa_ville() -> void:
	var partie := Partie.lancer(_lancement(true), catalogue)
	# La case de départ est à plus de 3 cases de tout lieu (la carte les place loin).
	assert_eq(partie.executer(OrdreFonderVille.new()), "")
	assert_false(partie.est_nomade())
	assert_not_null(partie.ville)
	assert_eq(partie.ville.case_ville, partie.position)
	assert_true(partie.en_ville())
	assert_not_null(partie.marchand)
	assert_eq(partie.horloge.actions_restantes(), Horloge.ACTIONS_PAR_JOUR - 1)
	assert_ne(partie.executer(OrdreFonderVille.new()), "", "une seule fois")
	var relue := Partie.depuis_dict(partie.vers_dict(), catalogue)
	assert_not_null(relue.ville)
	assert_eq(relue.ville.case_ville, partie.position)


func test_pas_pres_d_un_lieu() -> void:
	var partie := Partie.lancer(_lancement(true), catalogue)
	partie.position = partie.monde().etablissements.lieux[0]["case"]
	assert_ne(partie.executer(OrdreFonderVille.new()), "")
	assert_true(partie.est_nomade())
