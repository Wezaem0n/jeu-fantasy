extends GutTest
## L'auberge du jour 1, le recrutement et les salaires (Proposé (provisoire), [03]).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(seed_partie: int = 2024) -> Partie:
	return Partie.lancer(Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func test_chiffres_des_compagnons() -> void:
	assert_eq([Auberge.prime_po(1), Auberge.prime_po(3), Auberge.prime_po(10), Auberge.prime_po(20)], [50, 150, 500, 2000])
	assert_eq(Auberge.salaire_pc(1), 318, "3 × 1,06 po")
	assert_eq(Auberge.salaire_pc(10), 537)
	assert_almost_eq(Auberge.niveau_du_joueur_normal(1), 2.56, 0.01)


func test_candidats_du_jour_1() -> void:
	var tailles := {}
	for seed_partie in range(1, 40):
		var partie := _partie(seed_partie)
		tailles[partie.candidats_auberge.size()] = true
		for candidat in partie.candidats_auberge:
			var p := Personnage.depuis_dict(candidat["personnage"])
			assert_between(p.niveau, 1, 3, "niveau 1 à 3 au jour 1")
			assert_eq(candidat["prime_po"], Auberge.prime_selon_statut(p.niveau, p.statut))
			assert_eq(p.statut, p.preference)
			assert_true(p.espece in CreationHeros.ESPECES_J1 and p.classe in CreationHeros.CLASSES_J1)
			assert_gt(p.pv_max, 0)
			assert_eq(p.pv, p.pv_max)
	assert_eq(tailles.keys().size(), 2, "1 ou 2 candidats selon la seed")
	assert_eq(_partie(5).candidats_auberge, _partie(5).candidats_auberge, "même seed, mêmes candidats")


func test_le_heros_ne_change_pas_les_candidats() -> void:
	var a := _partie(9)
	var b := Partie.lancer(Lancement.new(9, {"nom": "Brune", "espece": "especes-nain",
		"classe": "classes-magicien", "serie": 2, "placement": [5, 4, 3, 2, 1, 0]}), catalogue)
	assert_eq(a.candidats_auberge, b.candidats_auberge)


func test_recruter_puis_payer_les_salaires() -> void:
	var partie := _partie()
	var tresor := partie.tresor_pc
	var candidat: Dictionary = partie.candidats_auberge[0]
	var nombre := partie.candidats_auberge.size()
	assert_eq(partie.executer(OrdreRecruterCompagnon.new(0)), "")
	assert_eq(partie.groupe.size(), 2)
	var compagnon := partie.groupe[1]
	assert_eq(compagnon.role, &"compagnon")
	assert_eq(compagnon.nom, candidat["personnage"]["nom"])
	assert_eq(partie.tresor_pc, tresor - int(candidat["prime_po"]) * 100)
	assert_eq(partie.candidats_auberge.size(), nombre - 1)
	assert_eq(partie.horloge.actions_jouees, 1)
	var avant := partie.tresor_pc
	partie.executer(OrdreFinirJournee.new())
	var ville: Dictionary = partie.ville.dernier_bilan
	assert_eq(partie.tresor_pc, avant + int(ville["impots_pc"]) - int(ville["entretien_pc"]) - Auberge.salaire_pc(compagnon.niveau),
		"salaire payé à l'aube, après les impôts et l'entretien de la ville")
	var rejouee := Partie.rejouer(partie.lancement, partie.journal_ordres, catalogue)
	assert_eq(rejouee.empreinte(), partie.empreinte())
	assert_eq(Partie.depuis_dict(partie.vers_dict(), catalogue).empreinte(), partie.empreinte())


func test_refus_et_depart_faute_de_salaire() -> void:
	var partie := _partie()
	partie.tresor_pc = 1000
	assert_string_contains(partie.executer(OrdreRecruterCompagnon.new(0)), "prime")
	assert_ne(partie.executer(OrdreRecruterCompagnon.new(7)), "")
	partie.tresor_pc = int(partie.candidats_auberge[0]["prime_po"]) * 100
	assert_eq(partie.executer(OrdreRecruterCompagnon.new(0)), "")
	var departs: Array = []
	partie.bus.ecouter(&"compagnon_parti", func(d: Dictionary) -> void: departs.append(d))
	# Trésor vide : −3 d'affinité par jour impayé, et il part au 7e jour d'affilée ([03]).
	for jour in 6:
		partie.executer(OrdreFinirJournee.new())
	assert_eq(departs.size(), 0, "6 jours impayés : il reste")
	assert_eq(partie.groupe[1].jours_impayes, 6)
	partie.executer(OrdreFinirJournee.new())
	assert_eq(departs.size(), 1, "7e jour impayé : le compagnon s'en va")
	assert_eq(partie.groupe.size(), 1)


func test_un_compagnon_garde_ses_pv_de_rang_en_rejoignant_le_groupe() -> void:
	var partie := _partie()
	partie.tresor_pc = 1000000
	partie.executer(OrdreRecruterCompagnon.new(0))
	var compagnon := partie.groupe[1]
	var pv := compagnon.pv_max
	partie.donner_xp(compagnon, Progression.xp_pour_niveau(5) - compagnon.xp)
	assert_eq(compagnon.pv_max, pv, "toujours dans le rang 1")
