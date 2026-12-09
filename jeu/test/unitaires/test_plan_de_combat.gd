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
