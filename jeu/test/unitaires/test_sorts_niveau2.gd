extends GutTest
## Sorts de niveau 2 retenus pour la V1 (choix du coordinateur, 24 déc., Proposé (provisoire)) :
## Aide et Restauration partielle (Clerc), Rayon ardent (Occultiste), Image miroir (Magicien).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(classe: String, niveau: int) -> Partie:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ysolde", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	(partie.groupe[0] as Personnage).niveau = niveau
	return partie


func _combat(partie: Partie) -> Combat:
	var combat := Combat.preparer(GrilleCarree.new(20, 20), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 1}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	var h := combat.heros()[0]
	combat.commencer()
	combat.index_tour = combat.ordre.find(h)
	combat._commencer_tour(h)
	h.case = Vector2i(5, 5)
	h.mana = 50
	for c in combat.combattants:
		if c.camp == Combattant.MONSTRES:
			c.case = Vector2i(9, 5)
	return combat


func _gobelin(combat: Combat) -> Combattant:
	for c in combat.combattants:
		if c.camp == Combattant.MONSTRES:
			return c
	return null


func test_les_sorts_arrivent_au_niveau_de_sort_2() -> void:
	var r := _partie("classes-clerc", 1).reglages
	assert_false(Grimoire.lancables(_partie("classes-clerc", 1).groupe[0], r).has("sorts-aide"))
	var clerc: Personnage = _partie("classes-clerc", 11).groupe[0]
	assert_true(Grimoire.lancables(clerc, r).has("sorts-aide"))
	assert_true(Grimoire.lancables(clerc, r).has("sorts-restauration-partielle"))
	assert_true(Grimoire.lancables(_partie("classes-occultiste-warlock", 11).groupe[0], r).has("sorts-rayon-ardent"))
	assert_true(Grimoire.grimoire(_partie("classes-magicien", 11).groupe[0], r).has("sorts-image-miroir"))


func test_aide_et_retour_dans_la_partie() -> void:
	var partie := _partie("classes-clerc", 11)
	var combat := _combat(partie)
	var h := combat.heros()[0]
	var avant_max := h.pv_max
	var avant := h.pv
	assert_eq(combat.lancer_sort(h, &"sorts-aide", h.case), "")
	assert_eq(h.pv_max, avant_max + 5)
	assert_eq(h.pv, avant + 5)
	assert_eq(combat.lancer_sort(h, &"sorts-aide", h.case), "Plus d'action ce tour.")
	h.actions = 1
	combat.lancer_sort(h, &"sorts-aide", h.case)
	assert_eq(h.pv_max, avant_max + 5, "pas de cumul")
	# Après le combat, les PV du personnage ne dépassent pas son maximum.
	var p := h.personnage
	h.pv = h.pv_max
	p.pv = maxi(0, mini(h.pv, h.pv_max - h.pv_max_aide))
	assert_eq(p.pv, avant_max)


func test_restauration_partielle() -> void:
	var combat := _combat(_partie("classes-clerc", 11))
	var h := combat.heros()[0]
	h.etats[&"etats-empoisonne"] = {"source": "x", "round": 1}
	assert_eq(combat.lancer_sort(h, &"sorts-restauration-partielle", h.case), "")
	assert_false(h.a_etat(&"etats-empoisonne"))


func test_rayon_ardent_de_l_occultiste() -> void:
	var combat := _combat(_partie("classes-occultiste-warlock", 11))
	var h := combat.heros()[0]
	var g := _gobelin(combat)
	assert_eq(combat.lancer_sort(h, &"sorts-rayon-ardent", g.case), "")
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("Rayon ardent")))


func test_image_miroir() -> void:
	var partie := _partie("classes-magicien", 11)
	(partie.groupe[0] as Personnage).sorts_prepares.assign(["sorts-image-miroir", "sorts-projectile-magique"])
	var combat := _combat(partie)
	var h := combat.heros()[0]
	assert_ne(combat.lancer_sort(h, &"sorts-image-miroir", _gobelin(combat).case), "", "sur soi seulement")
	assert_eq(combat.lancer_sort(h, &"sorts-image-miroir", h.case), "")
	assert_eq(h.images_miroir, 3)
	# Les coups au but frappent des doubles tant que l'un des d6 fait 3 ou plus.
	var g := _gobelin(combat)
	g.case = Vector2i(6, 5)
	var pv := h.pv
	for i in 12:
		combat._resoudre_attaque(g, h, g.attaques[0])
	assert_lt(h.images_miroir, 3)
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("un double")))
	assert_true(h.pv <= pv)
