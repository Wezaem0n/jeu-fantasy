extends GutTest
## Clerc, Rôdeur et Occultiste de la V1 (Proposé, provisoire) : départ, soins, renforts, attaques.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(classe: String, niveau: int = 1) -> Partie:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ilse", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p: Personnage = partie.groupe[0]
	if niveau > 1:
		p.xp = Progression.xp_pour_niveau(niveau)
		Progression.appliquer(p, partie.hasard.seed_partie, catalogue)
	return partie


## Un combat du héros de la partie et d'un guerrier allié contre un gobelin ; le héros joue.
func _combat(partie: Partie) -> Combat:
	var allie := Personnage.new()
	allie.identifiant = "allie"
	allie.nom = "Bran"
	allie.classe = &"classes-guerrier"
	allie.espece = &"especes-humain"
	allie.pv_max = 20
	allie.pv = 20
	var groupe: Array[Personnage] = [partie.groupe[0], allie]
	var combat := Combat.preparer(GrilleCarree.new(20, 20), groupe, [{"fiche": "monstres-gobelin", "nombre": 1}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	combat.commencer()
	combat.index_tour = combat.ordre.find(combat.heros()[0])
	return combat


func test_les_classes_jouables() -> void:
	for classe in ["classes-clerc", "classes-rodeur", "classes-occultiste-warlock", "classes-roublard"]:
		assert_true(CreationHeros.CLASSES_J1.has(StringName(classe)))
		var partie := _partie(classe)
		var p: Personnage = partie.groupe[0]
		assert_false(Inventaire.porte(p, "main_principale").is_empty(), classe)
		var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
		assert_gt(c.attaques.size(), 0, classe)
	var clerc := Combattant.depuis_personnage(_partie("classes-clerc").groupe[0], catalogue, Reglages.charger())
	assert_eq(clerc.sorts.size(), 7, "5 de départ + Fléau et Injonction (23 déc.)")
	assert_eq(clerc.carac_incantation, "sagesse")
	var occultiste := Combattant.depuis_personnage(_partie("classes-occultiste-warlock").groupe[0], catalogue, Reglages.charger())
	assert_true(occultiste.attaques.any(func(a: Dictionary) -> bool: return a["nom"] == "Décharge occulte"))
	var rodeur := Combattant.depuis_personnage(_partie("classes-rodeur", 21).groupe[0], catalogue, Reglages.charger())
	assert_eq(rodeur.attaques_par_action, 2, "Attaque supplémentaire au niveau D&D 5")


func test_soins_et_renforts() -> void:
	var partie := _partie("classes-clerc")
	var combat := _combat(partie)
	var clerc: Combattant = combat.heros()[0]
	var allie: Combattant = combat.heros()[1]
	clerc.case = Vector2i(5, 5)
	allie.case = Vector2i(6, 5)
	combat.combattants.filter(func(x: Combattant) -> bool: return x.camp == Combattant.MONSTRES)[0].case = Vector2i(15, 15)
	clerc.mana = 50
	clerc.actions = 1
	clerc.actions_bonus = 1
	allie.pv = 5
	assert_eq(combat.lancer_sort(clerc, &"sorts-mot-de-guerison", allie.case), "")
	assert_gt(allie.pv, 5)
	assert_eq(clerc.actions_bonus, 0, "Mot de guérison : action bonus")
	assert_eq(clerc.actions, 1)
	var attaque_avant := allie.total_modificateurs("attaque")
	assert_eq(combat.lancer_sort(clerc, &"sorts-benediction", clerc.case), "")
	assert_eq(clerc.total_modificateurs("attaque"), 3, "+1d4 compté pour sa moyenne arrondie")
	assert_eq(allie.total_modificateurs("attaque"), attaque_avant + 3)
	assert_eq(allie.total_modificateurs("sauvegarde"), 3)
	assert_eq(clerc.concentration, &"sorts-benediction")
	combat.finir_concentration(clerc)
	assert_eq(allie.total_modificateurs("attaque"), attaque_avant, "fin de concentration")
	assert_ne(combat.raison_sort(clerc, &"sorts-soins", Vector2i(15, 15)), "", "pas de soin sur un ennemi")


func test_l_ia_soigne() -> void:
	var partie := _partie("classes-clerc")
	var combat := _combat(partie)
	var clerc: Combattant = combat.heros()[0]
	var allie: Combattant = combat.heros()[1]
	clerc.case = Vector2i(5, 5)
	allie.case = Vector2i(6, 5)
	clerc.mana = 50
	clerc.actions = 1
	clerc.actions_bonus = 1
	allie.pv = 3
	var cibles := combat.ennemis_de(clerc)
	combat._ia_sort(clerc, cibles)
	assert_gt(allie.pv, 3, "l'allié blessé est soigné")
