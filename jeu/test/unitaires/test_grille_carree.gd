extends GutTest
## La grille du plan de combat ([02] 2.2 et 2.3) : cases carrées, diagonales 1-2-1
## (Validé), terrain difficile, coins de mur, abri par les coins, zones, grandes créatures.

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func test_distance_1_2_1() -> void:
	var g := GrilleCarree.new()
	assert_eq(g.distance(Vector2i(0, 0), Vector2i(1, 1)), 1)
	assert_eq(g.distance(Vector2i(0, 0), Vector2i(2, 2)), 3)
	assert_eq(g.distance(Vector2i(0, 0), Vector2i(4, 4)), 6, "4 cases en diagonale coûtent 6")
	assert_eq(g.distance(Vector2i(0, 0), Vector2i(6, 0)), 6)
	assert_eq(g.distance(Vector2i(0, 0), Vector2i(3, 1)), 3)


func test_cout_du_pas() -> void:
	var g := GrilleCarree.new()
	assert_eq(g.cout_du_pas(Vector2i(5, 5), Vector2i(6, 6), 0), 1, "1re diagonale : 1")
	assert_eq(g.cout_du_pas(Vector2i(5, 5), Vector2i(6, 6), 1), 2, "2e diagonale : 2")
	assert_eq(g.cout_du_pas(Vector2i(5, 5), Vector2i(6, 5), 1), 1)
	g.poser(Vector2i(6, 5), GrilleCarree.BROUSSAILLES)
	assert_eq(g.cout_du_pas(Vector2i(5, 5), Vector2i(6, 5), 0), 2, "terrain difficile : le double")
	g.poser(Vector2i(5, 6), GrilleCarree.MUR)
	assert_eq(g.cout_du_pas(Vector2i(5, 5), Vector2i(6, 6), 0), -1, "on ne coupe pas un coin de mur")
	assert_eq(g.cout_du_pas(Vector2i(4, 6), Vector2i(5, 6), 0), -1, "mur infranchissable")
	assert_eq(g.cout_du_pas(Vector2i(0, 0), Vector2i(-1, 0), 0), -1, "hors du plan")


func test_vitesse_6_en_diagonale() -> void:
	var heros := _guerrier()
	heros.case = Vector2i(5, 5)
	var combat := _combat([heros] as Array[Combattant])
	var accessibles := combat.cases_accessibles(heros, 6)
	assert_true(accessibles.has(Vector2i(9, 9)), "4 diagonales pour 6 cases")
	assert_false(accessibles.has(Vector2i(10, 10)), "5 diagonales coûtent 7")
	assert_true(accessibles.has(Vector2i(11, 5)))
	assert_eq(accessibles[Vector2i(9, 9)]["cout"], 6)


func test_abri_par_les_coins() -> void:
	var g := GrilleCarree.new()
	var a := Vector2i(0, 5)
	var b := Vector2i(6, 5)
	assert_eq(g.abri(a, b), 0)
	g.poser(Vector2i(3, 5), GrilleCarree.ROCHER)
	assert_eq(g.abri(a, b), GrillePlan.DEMI_ABRI, "un rocher seul : 2 lignes bloquées au mieux")
	g.poser(Vector2i(3, 4), GrilleCarree.MUR)
	g.poser(Vector2i(3, 6), GrilleCarree.MUR)
	assert_eq(g.abri(a, b), GrillePlan.ABRI_TOTAL, "un mur de 3 cases : abri total")
	assert_false(g.ligne_de_vue(a, b))
	var h := GrilleCarree.new()
	h.poser(Vector2i(3, 5), GrilleCarree.MURET)
	assert_eq(h.abri(a, b), GrillePlan.DEMI_ABRI, "un muret donne un demi-abri")
	assert_true(h.ligne_de_vue(a, b))
	var k := GrilleCarree.new()
	k.poser(Vector2i(5, 4), GrilleCarree.MUR)
	k.poser(Vector2i(5, 5), GrilleCarree.MUR)
	k.poser(Vector2i(4, 5), GrilleCarree.MUR)
	assert_eq(k.abri(Vector2i(0, 0), Vector2i(6, 6)), GrillePlan.ABRI_TOTAL, "derrière un coin de mur")
	assert_eq(k.abri(Vector2i(4, 4), Vector2i(6, 6)), GrillePlan.ABRI_TOTAL, "pas de vue au ras du coin")
	var trois_quarts := GrilleCarree.new()
	trois_quarts.poser(Vector2i(4, 4), GrilleCarree.MUR)
	trois_quarts.poser(Vector2i(4, 5), GrilleCarree.MUR)
	assert_eq(trois_quarts.abri(Vector2i(0, 5), Vector2i(5, 5)), GrillePlan.DEMI_ABRI, "2 lignes bloquées sur 4")
	var valeurs := {}
	for y in 11:
		for x in 4:
			valeurs[trois_quarts.abri(Vector2i(x, y), Vector2i(5, 5))] = true
	assert_true(valeurs.has(GrillePlan.TROIS_QUARTS), "sous un angle, 3 lignes bloquées : trois quarts")


func test_une_creature_sur_la_ligne_donne_un_demi_abri() -> void:
	var tireur := Combattant.depuis_monstre(catalogue.fiche(&"monstres-gobelin"), 1, catalogue)
	var allie := Combattant.depuis_monstre(catalogue.fiche(&"monstres-gobelin"), 2, catalogue)
	var heros := _guerrier()
	tireur.case = Vector2i(5, 10)
	heros.case = Vector2i(5, 3)
	allie.case = Vector2i(20, 20)
	var combat := _combat([heros, tireur, allie] as Array[Combattant])
	assert_eq(combat.abri_depuis(tireur.case, 1, tireur, heros), 0)
	allie.case = Vector2i(5, 6)
	assert_eq(combat.abri_depuis(tireur.case, 1, tireur, heros), GrillePlan.DEMI_ABRI)


func test_formes_de_zone() -> void:
	var g := GrilleCarree.new()
	var o := Vector2i(10, 10)
	assert_eq(g.cases_de_zone("sphere", o, 1, Vector2i.ZERO).size(), 9)
	assert_eq(g.cases_de_zone("sphere", o, 2, Vector2i.ZERO).size(), 21, "les coins à 2 + 2 sont à distance 3")
	assert_eq(g.cases_de_zone("cube", o, 3, Vector2i.ZERO).size(), 9)
	var cube := g.cases_de_zone("cube", o, 4, Vector2i(1, 0))
	assert_eq(cube.size(), 16, "cube = côté en cases")
	assert_false(cube.has(o), "accolé au lanceur, pas sur lui")
	assert_true(cube.has(Vector2i(11, 10)))
	var cone := g.cases_de_zone("cone", o, 3, Vector2i(1, 0))
	assert_true(cone.has(Vector2i(11, 10)) and cone.has(Vector2i(12, 11)) and cone.has(Vector2i(13, 9)))
	assert_false(cone.has(Vector2i(11, 11)), "hors de l'angle de 53°")
	assert_false(cone.has(o))
	var ligne := g.cases_de_zone("ligne", o, 5, Vector2i(1, 0))
	assert_eq(ligne, [Vector2i(11, 10), Vector2i(12, 10), Vector2i(13, 10), Vector2i(14, 10), Vector2i(15, 10)] as Array[Vector2i])
	g.poser(Vector2i(12, 10), GrilleCarree.MUR)
	var arretee := g.cases_de_zone("ligne", o, 5, Vector2i(1, 0))
	assert_eq(arretee, [Vector2i(11, 10)] as Array[Vector2i], "un mur arrête la zone")
	assert_false(g.cases_de_zone("sphere", o, 3, Vector2i.ZERO).has(Vector2i(13, 10)), "pas derrière le mur")


func test_une_grande_creature_occupe_ses_cases() -> void:
	var ogre := Combattant.depuis_monstre(catalogue.fiche(&"monstres-ogre"), 1, catalogue)
	assert_eq(ogre.taille, 2)
	var heros := _guerrier()
	ogre.case = Vector2i(10, 10)
	heros.case = Vector2i(12, 12)
	var combat := _combat([heros, ogre] as Array[Combattant])
	for case in [Vector2i(10, 10), Vector2i(11, 10), Vector2i(10, 11), Vector2i(11, 11)]:
		assert_eq(combat.occupant(case), ogre)
	assert_true(combat.au_contact(ogre, heros), "l'allonge se mesure depuis sa case la plus proche")
	# Un couloir d'une case de large : le héros passe, l'ogre non (pas encore de « se faufiler »).
	var g := combat.grille as GrilleCarree
	for y in range(0, 30):
		if y != 20:
			g.poser(Vector2i(5, y), GrilleCarree.MUR)
	heros.case = Vector2i(4, 20)
	ogre.case = Vector2i(2, 19)
	combat.index_tour = combat.ordre.find(heros)
	assert_true(combat.cases_accessibles(heros, 3).has(Vector2i(6, 20)))
	assert_false(combat.cases_accessibles(ogre, 10).keys().any(func(c: Vector2i) -> bool: return c.x >= 5))


func test_cases_de_depart_sans_chevauchement() -> void:
	var g := GrilleCarree.new()
	var cases := g.cases_de_depart(1, [1, 2, 1, 2], 12)
	var prises := {}
	for i in cases.size():
		for case in Combat.empreinte(cases[i], [1, 2, 1, 2][i]):
			assert_false(prises.has(case))
			prises[case] = true


func _guerrier() -> Combattant:
	var p := Personnage.new()
	p.identifiant = "heros-1"
	p.nom = "Guerrier"
	p.espece = &"especes-humain"
	p.classe = &"classes-guerrier"
	p.pv_max = 12
	p.pv = 12
	return Combattant.depuis_personnage(p, catalogue, reglages)


func _combat(liste: Array[Combattant]) -> Combat:
	var combat := Combat.new(GrilleCarree.new(), liste, Hasard.flux(1, "combat", [1]), catalogue, reglages)
	combat.commencer()
	return combat
