extends GutTest
## Le plan de combat d'une case de carte : décor selon le type de case ([02]).

var reglages: Reglages
var catalogue: Catalogue


func before_all() -> void:
	reglages = Reglages.charger()
	catalogue = Catalogue.depuis_dossier()


func _compter(grille: GrilleCarree) -> Dictionary:
	var parts := {}
	for c: Vector2i in grille.decor:
		parts[grille.decor[c]] = int(parts.get(grille.decor[c], 0)) + 1
	return parts


func test_densites_de_la_table_de_02() -> void:
	var foret := _compter(GenerateurPlan.pour_case(1, Vector2i(3, 4), "Forêt dense", reglages))
	assert_almost_eq(int(foret.get(&"arbre", 0)), 225, 25, "25 % d'arbres")
	assert_almost_eq(int(foret.get(&"broussailles", 0)), 225, 25)
	var prairie := _compter(GenerateurPlan.pour_case(1, Vector2i(3, 4), "Prairie", reglages))
	assert_almost_eq(int(prairie.get(&"hautes_herbes", 0)), 180, 20)
	assert_lt(int(prairie.get(&"arbre", 0)), 15)
	var ruisseau := _compter(GenerateurPlan.pour_case(1, Vector2i(3, 4), "Ruisseau", reglages))
	assert_gt(int(ruisseau.get(&"eau", 0)), 50)


func test_meme_case_meme_plan() -> void:
	var a := GenerateurPlan.pour_case(5, Vector2i(2, -1), "Bosquet", reglages)
	var b := GenerateurPlan.pour_case(5, Vector2i(2, -1), "Bosquet", reglages)
	var c := GenerateurPlan.pour_case(5, Vector2i(2, 0), "Bosquet", reglages)
	assert_eq(a.decor, b.decor)
	assert_ne(a.decor, c.decor)


func test_deploiement_libre_et_chemin_entre_les_camps() -> void:
	for s in range(1, 21):
		for type_case in ["Forêt dense", "Affleurement rocheux", "Ruines", "Pic infranchissable", "inconnu"]:
			var g := GenerateurPlan.pour_case(s, Vector2i(s, -s), type_case, reglages)
			for x in g.largeur:
				for y in [2, 3, 4, 14, 15, 16, 17]:
					assert_true(g.est_franchissable(Vector2i(x, y)), "%s : ligne %d libre" % [type_case, y])
			assert_true(GenerateurPlan.chemin_libre(g, Vector2i(15, 3), Vector2i(15, 15)), type_case)


func test_le_combat_de_la_partie_se_joue_sur_le_plan_de_sa_case() -> void:
	var partie := Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var plan: GrilleCarree = Partie.plan_par_defaut(partie, 1)
	var type_case := str(partie.monde().cases[partie.position]["type"])
	assert_eq(plan.decor, GenerateurPlan.pour_case(2024, partie.position, type_case, partie.reglages).decor)
	assert_eq(partie.executer(OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}])), "")


func test_salle_de_donjon() -> void:
	var a := GenerateurPlan.salle_de_donjon(7, Vector2i(5, 2), 1, reglages)
	var b := GenerateurPlan.salle_de_donjon(7, Vector2i(5, 2), 1, reglages)
	assert_eq(a.decor, b.decor, "même salle, même plan")
	assert_eq(a.lumieres, b.lumieres)
	assert_between(a.ecart_de_depart, 4, 10)
	assert_eq(a.decor.get(Vector2i(0, 0)), GrilleCarree.MUR, "murée")
	assert_true(GenerateurPlan.chemin_libre(a, Vector2i(15, 3), Vector2i(15, 3 + a.ecart_de_depart)))
	var eclairees := 0
	for salle in range(1, 21):
		eclairees += int(not GenerateurPlan.salle_de_donjon(7, Vector2i(5, 2), salle, reglages).lumieres.is_empty())
	assert_between(eclairees, 4, 16, "environ 1 salle sur 2 éclairée")
	# Douze gobelins tiennent dans la salle, tous sur des cases libres.
	var partie := Partie.lancer(Lancement.new(7, {"nom": "Ilse", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var combat := Combat.preparer(a, partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 12}],
		Hasard.flux(7, "combat", [1]), catalogue, reglages, 12, {"moment": "donjon", "ouvert": Combat.OBSCURITE})
	var prises := {}
	for c in combat.combattants:
		assert_true(a.est_franchissable(c.case), "%s sur une case libre" % c.nom)
		assert_false(prises.has(c.case))
		prises[c.case] = true
	assert_eq(combat.sources.size(), a.lumieres.size(), "les torches murales éclairent")


func test_le_donjon_de_la_quete_se_joue_dans_une_salle() -> void:
	var partie := Partie.lancer(Lancement.new(7, {"nom": "Ilse", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var id := partie.population().ajouter_groupe(-1, partie.position, {&"monstres-gobelin": 2}, &"", "site-essai", 2)
	var combat := OrdreCombattre.contre_groupe(id).preparer_combat(partie)
	assert_true((combat.grille as GrilleCarree).ecart_de_depart >= 0, "plan de salle")
	assert_eq(combat.moment, "donjon")
	assert_eq(partie.groupe_en_combat, -1)


func test_portes_couloirs_et_fosses_de_la_salle() -> void:
	var portes := 0
	for salle in range(1, 13):
		var g := GenerateurPlan.salle_de_donjon(7, Vector2i(5, 2), salle, reglages)
		# Le couloir d'entrée mène au bord du plan : on peut fuir.
		assert_true(GenerateurPlan.chemin_libre(g, Vector2i(15, 3), Vector2i(15, 0)), "salle %d : couloir d'entrée" % salle)
		for bord in [Vector2i(0, -1), Vector2i(29, -1), Vector2i(-1, 29)]:
			for i in 30:
				var c := Vector2i(bord.x if bord.x >= 0 else i, bord.y if bord.y >= 0 else i)
				if g.est_franchissable(c) and GenerateurPlan.chemin_libre(g, Vector2i(15, 3), c):
					portes += 1
					break
	assert_gt(portes, 0, "des salles ont d'autres portes")
	# Une fosse : on y tombe.
	var partie := Partie.lancer(Lancement.new(7, {"nom": "Ilse", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var grille := GrilleCarree.new(30, 30)
	grille.poser(Vector2i(15, 5), GrilleCarree.FOSSE)
	var combat := Combat.preparer(grille, partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 1}],
		Hasard.flux(7, "combat", [1]), catalogue, reglages, 12)
	combat.commencer()
	var heros := combat.heros()[0]
	while combat.acteur() != heros and not combat.est_fini():
		combat.jouer_ia(combat.acteur())
	if combat.acteur() != heros:
		pending("combat fini avant le tour du héros")
		return
	heros.case = Vector2i(15, 3)
	var pv := heros.pv
	assert_eq(combat.deplacer(heros, Vector2i(15, 5)), "")
	assert_eq(heros.case, Vector2i(15, 5))
	assert_lt(heros.pv, pv, "1d6 en tombant")
	assert_true(heros.a_etat(&"etats-a-terre"))
	assert_eq(heros.deplacement, 0)
