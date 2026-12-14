extends GutTest
## L'affinité entre membres du groupe ([03], affinite_compagnons.json, Proposé).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie_avec_compagnon(seed_partie: int = 2024) -> Partie:
	var partie := Partie.lancer(Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	partie.tresor_pc = 1000000
	assert_eq(partie.executer(OrdreRecruterCompagnon.new(0)), "")
	return partie


func _perso(id: String, espece: StringName, role: StringName = &"compagnon") -> Personnage:
	var p := Personnage.depuis_dict({"identifiant": id, "nom": id, "classe": "classes-guerrier", "espece": String(espece)})
	p.role = role
	for c in Personnage.CARACTERISTIQUES:
		p.caracteristiques[c] = 10
	return p


func test_valeur_de_depart() -> void:
	var a := _perso("a", &"especes-humain")
	var b := _perso("b", &"especes-humain")
	var orc := _perso("c", &"especes-orc")
	var nain := _perso("d", &"especes-nain")
	assert_eq(Affinites.relation("Nain", "Orc"), "guerre")
	assert_eq(Affinites.relation("Orc", "Nain"), "guerre", "table lue dans les deux sens")
	assert_between(Affinites.depart(a, b, 1), 15, 25, "mêmes peuples +20, ± 5")
	assert_between(Affinites.depart(a, orc, 1), -15, -5, "méfiants −10")
	assert_between(Affinites.depart(nain, orc, 1), -45, -35, "guerre −40")
	assert_eq(Affinites.depart(a, b, 1), Affinites.depart(a, b, 1), "même seed, même tirage")
	# Le Charisme du héros principal : +5 × modificateur, sur ses paires seulement.
	var chef := _perso("e", &"especes-humain", &"heros_principal")
	chef.caracteristiques["charisme"] = 16
	var sans := Affinites.depart(a, b, 7)
	var avec := Affinites.depart(chef, b, 7)
	assert_between(avec - sans, 15 - 10, 15 + 10, "+15 pour Charisme 16, à ± 10 près des tirages")


func test_recrutement_et_loyaute() -> void:
	var partie := _partie_avec_compagnon()
	var heros := partie.heros_principal()
	var compagnon: Personnage = partie.groupe[1]
	var v := partie.affinites.valeur(heros.identifiant, compagnon.identifiant)
	assert_ne(v, 0)
	assert_eq(compagnon.affinite, v, "loyauté = affinité avec le héros principal")
	var relu := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relu.affinites.paires, partie.affinites.paires, "sauvegardé")
	assert_eq(relu.empreinte(), partie.empreinte())


func test_combat_gagne_et_veillee_plafonnes() -> void:
	var partie := _partie_avec_compagnon()
	var heros := partie.heros_principal()
	var compagnon: Personnage = partie.groupe[1]
	var depart := partie.affinites.valeur(heros.identifiant, compagnon.identifiant)
	for i in 5:
		partie.evenement_affinite("combat_gagne", partie.groupe)
	assert_eq(partie.affinites.valeur(heros.identifiant, compagnon.identifiant), depart + 6, "+2, 3 fois par jour")
	partie.evenement_affinite("veillee", partie.groupe)
	partie.evenement_affinite("veillee", partie.groupe)
	assert_eq(partie.affinites.valeur(heros.identifiant, compagnon.identifiant), depart + 7, "+1, 1 fois par jour")
	assert_eq(compagnon.affinite, depart + 7)
	partie.horloge.charger_dict(partie.horloge.vers_dict().merged({"jour": partie.horloge.jour + 1}, true))
	partie.evenement_affinite("combat_gagne", partie.groupe)
	assert_eq(partie.affinites.valeur(heros.identifiant, compagnon.identifiant), depart + 9, "un nouveau jour")


func test_cohesion_paliers_et_xp() -> void:
	var a := Affinites.new()
	a.ajuster("x", "y", 70)
	a.ajuster("x", "z", 50)
	a.ajuster("y", "z", 60)
	var ids: Array[String] = ["x", "y", "z"]
	assert_almost_eq(a.cohesion(ids), 60.0, 0.001)
	assert_eq(str(Affinites.palier(60.0)["nom"]), "Soudé")
	assert_eq(str(Affinites.palier(20.0)["nom"]), "Uni")
	assert_eq(str(Affinites.palier(0.0)["nom"]), "Neutre")
	assert_eq(str(Affinites.palier(-30.0)["nom"]), "Tendu")
	assert_eq(str(Affinites.palier(-80.0)["nom"]), "Brisé")
	assert_almost_eq(Affinites.mult_xp(60.0), 1.06, 0.0001, "+6 %")
	assert_almost_eq(Affinites.mult_xp(-150.0), 0.9, 0.0001, "−10 % au plus")
	assert_eq(a.ajuster("x", "y", 500), 30, "borné à +100")
	assert_eq(a.valeur("y", "x"), 100)


func test_mentor_et_eleve() -> void:
	var a := Affinites.new()
	var mentor := _perso("m", &"especes-humain")
	var eleve := _perso("e", &"especes-humain")
	mentor.niveau = 8
	eleve.niveau = 5
	var presents: Array[Personnage] = [mentor, eleve]
	a.ajuster("m", "e", 39)
	assert_false(a.est_eleve(eleve, presents))
	a.ajuster("m", "e", 1)
	assert_true(a.est_eleve(eleve, presents), "affinité 40 et 3 niveaux d'écart")
	assert_false(a.est_eleve(mentor, presents), "le mentor n'est pas élève")


func test_depart_d_un_compagnon() -> void:
	var partie := _partie_avec_compagnon()
	var heros := partie.heros_principal()
	var compagnon: Personnage = partie.groupe[1]
	compagnon.sac.append({"uid": partie.nouvel_uid(), "objet": "armes-dague", "etat": "neuf"})
	var coffre := partie.coffre.size() + compagnon.sac.size()
	partie.affinites.ajuster(heros.identifiant, compagnon.identifiant, -300)
	var departs: Array = []
	partie.bus.ecouter(&"compagnon_parti", func(d: Dictionary) -> void: departs.append(d))
	partie._payer_les_salaires()
	assert_eq(departs.size(), 1, "loyauté −100 : il part")
	assert_eq(str(departs[0]["raison"]), "loyauté perdue")
	assert_true(partie.affinites.paires.is_empty(), "ses paires sont effacées")
	assert_eq(partie.coffre.size(), coffre, "les objets du sac restent au groupe")


func test_resurrection_rapproche() -> void:
	var partie := _partie_avec_compagnon()
	var heros := partie.heros_principal()
	var compagnon: Personnage = partie.groupe[1]
	var avant := partie.affinites.valeur(heros.identifiant, compagnon.identifiant)
	partie.faire_mourir(heros, "test")
	assert_eq(partie.affinites.valeur(heros.identifiant, compagnon.identifiant), avant, "le mort garde ses paires")
	partie.ressusciter(heros)
	assert_eq(partie.affinites.valeur(heros.identifiant, compagnon.identifiant), avant + 5, "+5 avec les autres")
