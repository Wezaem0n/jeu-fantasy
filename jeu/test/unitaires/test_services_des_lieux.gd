extends GutTest
## Auberge et temple des villages PNJ et des villes de faction (Validé le 15 déc. : payants ;
## prix Proposés de [05]).

const SEED := 4242

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(SEED, {
		"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _lieu(partie: Partie, champ: String, valeur: bool) -> Dictionary:
	for lieu: Dictionary in partie.monde().etablissements.lieux:
		if not bool(lieu["hostile"]) and bool(lieu[champ]) == valeur:
			return lieu
	return {}


func test_les_lieux_ont_auberge_et_temple() -> void:
	var partie := _partie()
	for lieu: Dictionary in partie.monde().etablissements.lieux:
		assert_true(lieu.has("auberge") and lieu.has("temple"))
		if lieu["genre"] == "ville" or lieu["genre"] == "capitale":
			assert_true(lieu["auberge"] and lieu["temple"], "une ville de faction a les deux")
	for lieu in PoolPnj.lieux(partie.monde()):
		assert_true(lieu["auberge"], "les PNJ vivent là où il y a une auberge")


func test_nuit_payee_a_l_auberge() -> void:
	var partie := _partie()
	var lieu := _lieu(partie, "auberge", true)
	assert_false(lieu.is_empty())
	assert_ne(partie.executer(OrdreDormirALAuberge.new()), "", "pas d'auberge dans la ville du joueur")
	partie.position = lieu["case"]
	partie.tresor_pc = 1000
	assert_eq(ServicesDesLieux.prix_nuit_pc(partie), 50, "0,5 po par héros vivant")
	assert_eq(partie.executer(OrdreDormirALAuberge.new()), "")
	assert_eq(partie.tresor_pc, 950)
	assert_eq(partie.nuit_a_l_auberge, partie.horloge.jour)
	assert_ne(partie.executer(OrdreDormirALAuberge.new()), "", "déjà payée")
	partie.tresor_pc = 10
	partie.nuit_a_l_auberge = 0
	assert_ne(partie.executer(OrdreDormirALAuberge.new()), "", "trop pauvre")


func test_pas_de_rencontre_la_nuit_a_l_auberge() -> void:
	# Un groupe errant très agressif collé au héros : sans auberge il viendrait.
	var partie := _partie()
	var lieu := _lieu(partie, "auberge", true)
	partie.position = lieu["case"]
	partie.tresor_pc = 1000
	partie.camp = &"feu"
	var annonces: Array = []
	partie.bus.evenement.connect(func(nom: StringName, _d: Dictionary) -> void:
		if nom == &"rencontre_de_nuit":
			annonces.append(nom))
	for g in partie.population().groupes:
		if not g.has("site") and not bool(g["repaire"]) and Population.effectif(g) > 0:
			g["case"] = partie.position
	assert_eq(partie.executer(OrdreDormirALAuberge.new()), "")
	partie.executer(OrdreFinirJournee.new())
	assert_eq(annonces.size(), 0, "nuit sûre à l'auberge")


func test_soins_au_temple() -> void:
	var partie := _partie()
	var lieu := _lieu(partie, "temple", true)
	partie.position = lieu["case"]
	partie.tresor_pc = 100000
	var h := partie.heros_principal()
	assert_ne(partie.executer(OrdreSoignerAuTemple.new()), "", "personne à soigner")
	h.pv = 1
	assert_eq(partie.executer(OrdreSoignerAuTemple.new("soins", h.identifiant)), "")
	assert_eq(partie.tresor_pc, 100000 - 1000, "Soins : 10 po")
	assert_between(h.pv, mini(h.pv_max, 6), mini(h.pv_max, 20))
	h.pv = 1
	assert_eq(partie.executer(OrdreSoignerAuTemple.new("priere_de_guerison")), "")
	assert_eq(partie.tresor_pc, 100000 - 6000, "Prière de guérison : 50 po")
	assert_gt(h.pv, 1)
	assert_ne(partie.executer(OrdreSoignerAuTemple.new("rappel")), "", "sort inconnu")
	partie.position = _lieu(partie, "temple", false)["case"] if not _lieu(partie, "temple", false).is_empty() else partie.ville.case_ville
	h.pv = 1
	assert_ne(partie.executer(OrdreSoignerAuTemple.new()), "", "pas de temple ici")
