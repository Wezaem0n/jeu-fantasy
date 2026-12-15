extends GutTest
## Se cacher dans les hautes herbes, les broussailles ou le noir ([02] 2.3, D&D 2024 ;
## Proposé (provisoire), fil [06]).

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func _partie(classe: String = "classes-roublard") -> Partie:
	return Partie.lancer(Lancement.new(31, {"nom": "Ilse", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


static func _herbes(grille: GrilleCarree) -> GrilleCarree:
	for x in grille.largeur:
		for y in grille.hauteur:
			grille.decor[Vector2i(x, y)] = GrilleCarree.HAUTES_HERBES
	return grille


## Un héros en (5, 5) dans une touffe d'herbes hautes, un gobelin en (5, 12) à découvert.
func _combat(partie: Partie) -> Combat:
	var heros := Combattant.depuis_personnage(partie.heros_principal(), catalogue, reglages)
	var gobelin := Combattant.depuis_monstre(catalogue.fiche(&"monstres-gobelin"), 1, catalogue)
	heros.case = Vector2i(5, 5)
	gobelin.case = Vector2i(5, 12)
	var grille := GrilleCarree.new(30, 30)
	grille.decor[Vector2i(5, 5)] = GrilleCarree.HAUTES_HERBES
	var liste: Array[Combattant] = [heros, gobelin]
	return Combat.new(grille, liste, Hasard.flux(31, "combat", [1]), catalogue, reglages)


func test_ou_se_cacher() -> void:
	var combat := _combat(_partie())
	var heros := combat.combattants[0]
	var gobelin := combat.combattants[1]
	assert_eq(combat.raison_cachette(heros), "", "dans les hautes herbes, en plein jour")
	assert_string_contains(combat.raison_cachette(gobelin), "hautes herbes", "à découvert, le héros le voit")
	gobelin.case = Vector2i(5, 6)
	assert_string_contains(combat.raison_cachette(heros), "contact")
	# Dans le noir, hors de la vue de tous les ennemis, on se cache sans herbes.
	gobelin.case = Vector2i(5, 20)
	combat.eclairer(Combat.OBSCURITE)
	assert_eq(combat.raison_cachette(gobelin), "", "le gobelin est dans le noir pour le héros")
	assert_eq(combat.discretion(heros), heros.modificateur_de("dexterite") + 2, "Roublard : maîtrise")
	assert_eq(combat.discretion(gobelin), 2 + 2, "Fuite agile : maîtrise")


func test_cache_on_ne_le_voit_pas_jusqu_a_ce_qu_on_le_trouve() -> void:
	var combat := _combat(_partie())
	var heros := combat.combattants[0]
	var gobelin := combat.combattants[1]
	heros.cache = 16
	assert_false(combat.voit(gobelin, heros))
	assert_eq(combat._avantage(heros, gobelin, {"portee": 1}), 1, "attaquant caché : avantage")
	assert_eq(combat._avantage(gobelin, heros, {"portee": 1}), -1, "cible cachée : désavantage")
	assert_eq(combat.perception_passive(gobelin, heros), 10 - 1 - 5, "Sagesse 8, hautes herbes")
	combat._verifier_les_cachettes()
	assert_eq(heros.cache, 16, "la Perception passive du gobelin ne suffit pas")
	# Hors des herbes, à la lumière : trouvé.
	heros.case = Vector2i(6, 5)
	combat._verifier_les_cachettes()
	assert_eq(heros.cache, 0)
	# Au contact : trouvé.
	heros.case = Vector2i(5, 5)
	heros.cache = 16
	gobelin.case = Vector2i(5, 6)
	combat._verifier_les_cachettes()
	assert_eq(heros.cache, 0)


func test_le_joueur_se_cache_et_le_combat_rejoue_a_l_identique() -> void:
	var partie := _partie()
	partie.fabrique_de_plan = func(_p: Partie, _n: int) -> GrillePlan: return _herbes(GrilleCarree.new(30, 30))
	var joue := CombatJoue.ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-loup", "nombre": 1}]))
	var c := joue.heros_actif()
	if c == null:
		pending("le combat a fini avant le tour du héros")
		return
	var ids := joue.capacites_jouables().map(func(x: Dictionary) -> String: return x["id"])
	assert_has(ids, "capacites-se-cacher")
	assert_eq(joue.utiliser("capacites-se-cacher"), "")
	assert_eq(c.actions, 0, "se cacher coûte l'action")
	assert_true(joue.combat.journal.any(func(l: String) -> bool: return l.contains("se cache") or l.contains("parvient pas")))
	joue.finir_avec_l_ia()
	var final := joue.ordre_final()
	var apercu := joue.combat.bilan()
	assert_eq(partie.executer(final), "")
	assert_eq(final.bilan, apercu, "rejoué à l'identique")


func test_le_gobelin_tire_puis_se_cache_avec_fuite_agile() -> void:
	var partie := _partie("classes-guerrier")
	var caches := 0
	for numero in range(1, 9):
		var combat := Combat.preparer(_herbes(GrilleCarree.new(30, 30)), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 3}],
			Hasard.flux(31, "combat", [numero]), catalogue, reglages, 12)
		combat.jouer_jusqu_a_la_fin()
		caches += combat.journal.filter(func(l: String) -> bool: return l.contains("Gobelin") and l.contains("se cache (")).size()
	assert_gt(caches, 0, "des gobelins se cachent après avoir tiré")
