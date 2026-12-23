extends GutTest
## Fléau et Injonction (Clerc), manifestations de l'Occultiste (liste de [02] du jour 30 ; recettes de [02]).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _combat(monstres: int) -> Combat:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ysolde", "espece": "especes-humain",
		"classe": "classes-clerc", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	(partie.groupe[0] as Personnage).caracteristiques["sagesse"] = 30
	var combat := Combat.preparer(GrilleCarree.new(20, 20), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": monstres}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	var h := combat.heros()[0]
	combat.commencer()
	combat.index_tour = combat.ordre.find(h)
	h.case = Vector2i(5, 5)
	h.mana = 50
	h.actions = 1
	var x := 8
	for c in _gobelins(combat):
		c.case = Vector2i(x, 5)
		x += 1
	return combat


func _gobelins(combat: Combat) -> Array[Combattant]:
	var liste: Array[Combattant] = []
	for c in combat.combattants:
		if c.camp == Combattant.MONSTRES:
			liste.append(c)
	return liste


func test_modificateur_negatif() -> void:
	assert_eq(Combat._valeur_de_modificateur("-1d4"), -3)
	assert_eq(Combat._valeur_de_modificateur("+1d4"), 3)


func test_fleau_sur_trois_ennemis() -> void:
	var combat := _combat(4)
	var h := combat.heros()[0]
	var g := _gobelins(combat)
	assert_eq(combat.acteur(), h)
	assert_eq(combat.lancer_sort(h, &"sorts-fleau", g[0].case), "")
	var frappes := g.filter(func(x: Combattant) -> bool: return x.total_modificateurs("attaque") == -3)
	assert_eq(frappes.size(), 3, "3 ennemis au plus, DD 8 + 2 + 10")
	assert_eq((frappes[0] as Combattant).total_modificateurs("sauvegarde"), -3)
	combat.finir_concentration(h)
	assert_eq((frappes[0] as Combattant).total_modificateurs("attaque"), 0, "fin de la concentration")


func test_injonction_rampe() -> void:
	var combat := _combat(1)
	var h := combat.heros()[0]
	var g := _gobelins(combat)[0]
	assert_eq(combat.lancer_sort(h, &"sorts-injonction", g.case), "")
	assert_true(g.a_etat(&"etats-a-terre"))
	assert_false(combat._commencer_tour(g), "son tour est perdu")
	assert_false(g.a_etat(&"etats-commande"))


func test_manifestations_de_l_occultiste() -> void:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Morn", "espece": "especes-humain",
		"classe": "classes-occultiste-warlock", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p: Personnage = partie.groupe[0]
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_true(c.avantage_concentration, "Esprit occulte au niveau D&D 1")
	assert_eq(c.pv_temporaires, 0)
	p.niveau = 6
	c = Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.pv_temporaires, 12, "Vigueur fiélonne au niveau D&D 2")
	var combat := Combat.preparer(GrilleCarree.new(20, 20), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 1}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	var h := combat.heros()[0]
	var pv := h.pv
	combat.infliger_degats(h, 5, "tranchant", false, null)
	assert_eq(h.pv, pv, "les PV temporaires d'abord")
	assert_eq(h.pv_temporaires, 7)
	combat.infliger_degats(h, 10, "tranchant", false, null)
	assert_eq(h.pv, pv - 3)
	assert_eq(h.pv_temporaires, 0)


func _heros(classe: String, niveau: int) -> Partie:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ash", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p: Personnage = partie.groupe[0]
	p.niveau = niveau
	p.caracteristiques["charisme"] = 16
	return partie


func _combat_de(partie: Partie, monstres: int = 1) -> Combat:
	var combat := Combat.preparer(GrilleCarree.new(20, 20), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": monstres}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	combat.heros()[0].case = Vector2i(5, 5)
	var x := 6
	for c in _gobelins(combat):
		c.case = Vector2i(x, 5)
		x += 1
	return combat


func test_tueur_de_colosses() -> void:
	var combat := _combat_de(_heros("classes-rodeur", 11))
	var h := combat.heros()[0]
	assert_not_null(h.capacite(&"capacites-chasseur-proie-du-chasseur"), "Chasseur au niveau D&D 3")
	var g := _gobelins(combat)[0]
	g.pv_max = 500
	g.pv = 500
	var coup := {"nom": "Arc", "bonus": 40, "des": Vector3i(0, 1, 1), "portee": 1, "type": "perforant", "qualite": "", "arme": true}
	var r := combat._resoudre_attaque(h, g, coup)
	assert_eq(500 - g.pv, int(r["degats"]))
	var pv := g.pv
	r = combat._resoudre_attaque(h, g, coup)
	assert_gt(pv - g.pv, 1, "cible blessée : 1d8 de plus")
	pv = g.pv
	combat._resoudre_attaque(h, g, coup)
	assert_eq(pv - g.pv, 1, "une fois par tour")


func test_benediction_du_tenebreux() -> void:
	var combat := _combat_de(_heros("classes-occultiste-warlock", 11))
	var h := combat.heros()[0]
	h.pv_temporaires = 0
	var g := _gobelins(combat)[0]
	combat.infliger_degats(g, 999, "force", false, h)
	assert_eq(h.pv_temporaires, 3 + 3, "Charisme + niveau D&D")


func test_disciple_de_la_vie() -> void:
	var partie := _heros("classes-clerc", 11)
	var combat := _combat_de(partie)
	var h := combat.heros()[0]
	h.pv_max = 500
	h.pv = 1
	assert_true(combat._lancer_soin_ou_renfort(h, catalogue.fiche(&"sorts-mot-de-guerison"), h.case))
	assert_gte(h.pv - 1, 1 + 2 + 1 + h.modificateur_de("sagesse"), "dé + Sagesse + 2 + niveau du sort")


func test_athlete_remarquable_et_tour_de_magie_puissant() -> void:
	var combat := _combat_de(_heros("classes-guerrier", 11))
	assert_not_null(combat.heros()[0].capacite(&"capacites-champion-athlete-remarquable"))
	combat.commencer()
	assert_eq(combat.ordre.size(), 2)
	var mage := _combat_de(_heros("classes-magicien", 11)).heros()[0]
	assert_not_null(mage.capacite(&"capacites-evocation-tour-de-magie-puissant"), "Évocation au niveau D&D 3")
