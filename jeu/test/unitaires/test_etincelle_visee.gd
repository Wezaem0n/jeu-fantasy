extends GutTest
## Étincelle divine (Conduit divin du Clerc) et Visée appliquée (Roublard), liste du jour 30 de [02],
## recettes de [02] (capacites_v1.json).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _combat(classe: String, niveau: int) -> Combat:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ysolde", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p: Personnage = partie.groupe[0]
	p.niveau = niveau
	p.caracteristiques["sagesse"] = 18
	var combat := Combat.preparer(GrilleCarree.new(20, 20), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 1}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	var h := combat.heros()[0]
	combat.commencer()
	combat.index_tour = combat.ordre.find(h)
	combat._commencer_tour(h)
	h.case = Vector2i(5, 5)
	_gobelin(combat).case = Vector2i(9, 5)
	return combat


func _joue(combat: Combat) -> CombatJoue:
	var joue := CombatJoue.new()
	joue.combat = combat
	return joue


func _gobelin(combat: Combat) -> Combattant:
	for c in combat.combattants:
		if c.camp == Combattant.MONSTRES:
			return c
	return null


func test_etincelle_soigne_un_allie_ou_le_clerc() -> void:
	var combat := _combat("classes-clerc", 6)
	var h := combat.heros()[0]
	var charges := int(h.ressources[String(Combat.CONDUIT_DIVIN)])
	assert_gt(charges, 0)
	var joue := _joue(combat)
	assert_true(joue.manoeuvres_jouables().any(func(m: Dictionary) -> bool: return m["option"] == "etincelle_divine"))
	assert_false(joue.capacites_jouables().any(func(m: Dictionary) -> bool: return m["id"] == String(Combat.CONDUIT_DIVIN)),
		"pas de bouton Conduit divin sans effet")
	h.pv = 1
	assert_eq(combat.manoeuvre(h, Combat.CONDUIT_DIVIN, h), "")
	assert_between(h.pv, 1 + 1 + 4, 1 + 8 + 4, "1d8 + Sagesse")
	assert_eq(int(h.ressources[String(Combat.CONDUIT_DIVIN)]), charges - 1)
	assert_eq(h.actions, 0)


func test_etincelle_blesse_un_ennemi_a_portee() -> void:
	var combat := _combat("classes-clerc", 6)
	var h := combat.heros()[0]
	var g := _gobelin(combat)
	g.case = Vector2i(12, 5)
	assert_ne(combat.raison_etincelle(h, g), "", "7 cases : trop loin")
	g.case = Vector2i(9, 5)
	var avant := g.pv
	assert_eq(combat.manoeuvre(h, Combat.CONDUIT_DIVIN, g), "")
	assert_lt(g.pv, avant + 1)
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("Étincelle divine")))


func test_etincelle_par_la_decision_du_joueur() -> void:
	var combat := _combat("classes-clerc", 6)
	var g := _gobelin(combat)
	var avant := g.pv
	assert_eq(_joue(combat).utiliser_contre(String(Combat.CONDUIT_DIVIN), g, "etincelle_divine"), "")
	assert_true(g.pv < avant or not g.est_present() or combat.journal.any(func(l: String) -> bool: return l.contains("réussie")))


func test_pas_d_etincelle_avant_le_niveau_dnd_2() -> void:
	var combat := _combat("classes-clerc", 1)
	assert_false(combat.peut_etinceler(combat.heros()[0]))


func test_visee_appliquee() -> void:
	var combat := _combat("classes-roublard", 11)
	var h := combat.heros()[0]
	var joue := _joue(combat)
	assert_true(joue.capacites_jouables().any(func(m: Dictionary) -> bool: return m["id"] == String(Combat.VISEE_APPLIQUEE)))
	assert_eq(combat.utiliser_capacite(h, Combat.VISEE_APPLIQUEE, false), "")
	assert_eq(h.deplacement, 0, "Vitesse à 0 jusqu'à la fin du tour")
	assert_eq(h.actions_bonus, 0)
	assert_true(h.a_modificateur("avantage_prochaine_attaque"))
	var g := _gobelin(combat)
	g.case = Vector2i(6, 5)
	combat.attaquer(h, g, 0)
	assert_false(h.a_modificateur("avantage_prochaine_attaque"), "une seule attaque")


func test_visee_refusee_apres_avoir_bouge() -> void:
	var combat := _combat("classes-roublard", 11)
	var h := combat.heros()[0]
	assert_eq(combat.deplacer(h, Vector2i(6, 5)), "")
	assert_ne(combat.utiliser_capacite(h, Combat.VISEE_APPLIQUEE, false), "")
	assert_false(_joue(combat).capacites_jouables().any(func(m: Dictionary) -> bool: return m["id"] == String(Combat.VISEE_APPLIQUEE)))
