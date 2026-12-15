extends GutTest
## Les dons de palier (fil [03], 9 décembre, Proposé (provisoire)) : niveaux 10, 20… 100.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(niveau: int, classe: String = "classes-guerrier") -> Partie:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ilse", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p: Personnage = partie.groupe[0]
	p.xp = Progression.xp_pour_niveau(niveau)
	Progression.appliquer(p, partie.hasard.seed_partie, catalogue)
	return partie


func test_les_donnees() -> void:
	var paliers: Array = DonsPalier.donnees()["paliers"]
	assert_eq(paliers.size(), 10)
	for pal: Dictionary in paliers:
		assert_eq((pal["dons"] as Array).size(), 3, "3 dons au palier %d" % pal["niveau"])
	assert_eq(DonsPalier.don("vif")["niveau"], 10)
	assert_eq(DonsPalier.don("dernier-rempart")["niveau"], 100)


func test_choisir_aux_paliers() -> void:
	var partie := _partie(9)
	var p: Personnage = partie.groupe[0]
	assert_eq(DonsPalier.paliers_a_choisir(p), [] as Array[int])
	assert_ne(partie.executer(OrdreChoisirDon.new(p.identifiant, "vif", "dexterite")), "", "pas encore niveau 10")
	partie = _partie(24)
	p = partie.groupe[0]
	assert_eq(DonsPalier.paliers_a_choisir(p), [10, 20] as Array[int])
	var dex := int(p.caracteristiques["dexterite"])
	assert_ne(partie.executer(OrdreChoisirDon.new(p.identifiant, "vif", "force")), "", "Vif monte la Dextérité")
	assert_eq(partie.executer(OrdreChoisirDon.new(p.identifiant, "vif", "dexterite")), "")
	assert_eq(p.caracteristiques["dexterite"], dex + 1)
	assert_ne(partie.executer(OrdreChoisirDon.new(p.identifiant, "endurci", "constitution")), "", "palier 10 déjà choisi")
	assert_ne(partie.executer(OrdreChoisirDon.new(p.identifiant, "pas-leger", "dexterite")), "", "palier 40 pas atteint")
	assert_eq(partie.executer(OrdreChoisirDon.new(p.identifiant, "oeil-exerce", "sagesse")), "")
	assert_eq(DonsPalier.paliers_a_choisir(p), [] as Array[int])
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.bonus_initiative, 1)
	assert_eq(c.bonus_perception_passive, 2)
	# Sauvegarde et rejeu.
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())
	assert_true(relue.groupe[0].a_le_don("vif"))


func test_endurci_et_constitution() -> void:
	var partie := _partie(12)
	var p: Personnage = partie.groupe[0]
	p.caracteristiques["constitution"] = 13 # +1 → 14 : le modificateur passe de +1 à +2.
	Progression.recalculer(p, partie.hasard.seed_partie, catalogue)
	var avant := p.pv_max
	var rang := Progression.rang(p.niveau)
	assert_eq(partie.executer(OrdreChoisirDon.new(p.identifiant, "endurci", "constitution")), "")
	# +1 par rang (Endurci) et +1 par rang pour la Constitution (niveau 1 et chaque rang tiré),
	# les rangs entamés comptant au prorata comme pour tout gain de PV.
	assert_gt(p.pv_max, avant + rang)
	assert_eq(p.pv, p.pv_max)
	# Monter de niveau garde le bonus.
	var max_au_niveau_12 := p.pv_max
	p.xp = Progression.xp_pour_niveau(20)
	Progression.appliquer(p, partie.hasard.seed_partie, catalogue)
	assert_gt(p.pv_max, max_au_niveau_12)
	var sans_don := Personnage.depuis_dict(p.vers_dict())
	sans_don.dons.clear()
	assert_eq(Progression.pv_max_au_niveau(p, 0, 20, partie.hasard.seed_partie, catalogue)
		- Progression.pv_max_au_niveau(sans_don, 0, 20, partie.hasard.seed_partie, catalogue), Progression.rang(20))


func test_plafond_et_options() -> void:
	var partie := _partie(20)
	var p: Personnage = partie.groupe[0]
	p.caracteristiques["dexterite"] = 20
	assert_ne(partie.executer(OrdreChoisirDon.new(p.identifiant, "vif", "dexterite")), "", "plafond 20")
	assert_eq(partie.executer(OrdreChoisirDon.new(p.identifiant, "studieux", "sagesse")), "Ce don demande un choix (competence).")
	assert_eq(partie.executer(OrdreChoisirDon.new(p.identifiant, "studieux", "sagesse", "competences-perception")), "")
	partie = _partie(50)
	p = partie.groupe[0]
	for choix in [["endurci", "constitution", ""], ["marcheur", "constitution", ""], ["tacticien", "intelligence", ""],
			["pas-leger", "dexterite", ""]]:
		assert_eq(partie.executer(OrdreChoisirDon.new(p.identifiant, choix[0], choix[1], choix[2])), "")
	assert_ne(partie.executer(OrdreChoisirDon.new(p.identifiant, "resolution", "force", "")), "")
	assert_eq(partie.executer(OrdreChoisirDon.new(p.identifiant, "resolution", "force", "sagesse")), "")
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_true(c.sauvegardes_maitrisees.has("sagesse"))
	assert_eq(c.initiative_aux_allies, 1)
	var vitesse_espece := int(catalogue.fiche(p.espece).valeur("deplacement", 6))
	assert_eq(c.vitesse_base, vitesse_espece + 1, "Pas léger : +1,5 m")


func test_incantation_et_nom_immortel() -> void:
	var partie := _partie(100, "classes-magicien")
	var p: Personnage = partie.groupe[0]
	var d: Dictionary = DonsPalier.don("economie-de-mana")["don"]
	assert_eq(DonsPalier.caracteristiques_possibles(p, d, catalogue), ["intelligence"] as Array[String])
	p.caracteristiques["intelligence"] = 20
	assert_eq(partie.executer(OrdreChoisirDon.new(p.identifiant, "nom-immortel", "intelligence")), "")
	assert_eq(p.caracteristiques["intelligence"], 21)
	assert_eq(DonsPalier.plafond(p, "intelligence"), 22)
	assert_eq(DonsPalier.plafond(p, "force"), 20)
