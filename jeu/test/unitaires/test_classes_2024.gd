extends GutTest
## Classes en D&D 2024 (choix d'Alexandre du 10 décembre) : capacités et sous-classes
## jusqu'au niveau D&D 10, recettes 2024 de [02], fiches créées en attendant l'app.

const CLASSES := ["classes-guerrier", "classes-roublard", "classes-clerc", "classes-rodeur", "classes-occultiste-warlock", "classes-magicien"]

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _heros(classe: String, niveau: int) -> Array:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ilse", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p: Personnage = partie.groupe[0]
	if niveau > 1:
		p.xp = Progression.xp_pour_niveau(niveau)
		Progression.appliquer(p, partie.hasard.seed_partie, catalogue)
	return [partie, p]


func test_fiches_creees_par_les_recettes() -> void:
	var fiche := catalogue.fiche(&"capacites-champion-critique-ameliore")
	assert_not_null(fiche)
	assert_eq(fiche.nom, "Critique amélioré")
	assert_eq(fiche.categorie, &"capacites")
	assert_eq(int(fiche.valeur("niveau_obtention", 0)), 3)
	assert_eq(str(catalogue.fiche(&"capacites-conduit-divin").valeur("recharge", "")), "repos_court")


func test_capacites_selon_le_niveau_dnd() -> void:
	var r: Array = _heros("classes-guerrier", 1)
	var c := Combattant.depuis_personnage(r[1], catalogue, (r[0] as Partie).reglages)
	assert_not_null(c.capacite(&"capacites-second-souffle"))
	assert_null(c.capacite(&"capacites-champion-critique-ameliore"), "Champion au niveau D&D 3")
	r = _heros("classes-guerrier", 11)
	c = Combattant.depuis_personnage(r[1], catalogue, (r[0] as Partie).reglages)
	assert_not_null(c.capacite(&"capacites-champion-critique-ameliore"), "niveau 11 = D&D 3")
	assert_null(c.capacite(&"capacites-indomptable"))


func test_utilisations_selon_un_modificateur() -> void:
	var r: Array = _heros("classes-rodeur", 46)
	var p: Personnage = r[1]
	var fiche := catalogue.fiche(&"capacites-infatigable")
	assert_eq(Combattant.utilisations_de(fiche, 10, p), maxi(1, p.modificateur("sagesse")))
	var c := Combattant.depuis_personnage(p, catalogue, (r[0] as Partie).reglages)
	assert_eq(int(c.ressources.get("capacites-infatigable", 0)), maxi(1, p.modificateur("sagesse")))


func test_critique_ameliore_du_champion() -> void:
	var r: Array = _heros("classes-guerrier", 11)
	var partie: Partie = r[0]
	var groupe: Array[Personnage] = [r[1]]
	var combat := Combat.preparer(GrilleCarree.new(20, 20), groupe, [{"fiche": "monstres-gobelin", "nombre": 1}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	combat.commencer()
	assert_eq(combat.chance_critique(combat.heros()[0]), 10, "19-20 : deux faces")
	var r1: Array = _heros("classes-guerrier", 1)
	var groupe_1: Array[Personnage] = [r1[1]]
	var combat_1 := Combat.preparer(GrilleCarree.new(20, 20), groupe_1, [{"fiche": "monstres-gobelin", "nombre": 1}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	combat_1.commencer()
	assert_eq(combat_1.chance_critique(combat_1.heros()[0]), 5)


## Chaque classe, aux niveaux D&D 1, 3, 6 et 10, joue un combat entier sans erreur.
func test_chaque_classe_joue_ses_combats() -> void:
	for classe in CLASSES:
		for niveau in [1, 11, 26, 46]:
			var r: Array = _heros(classe, niveau)
			var partie: Partie = r[0]
			var ordre := OrdreCombattre.new([{"fiche": "monstres-ogre", "nombre": 1}])
			assert_eq(partie.executer(ordre), "", "%s niveau %d" % [classe, niveau])
			assert_false(str(ordre.bilan.get("issue", "")).is_empty(), "%s niveau %d : combat fini" % [classe, niveau])
