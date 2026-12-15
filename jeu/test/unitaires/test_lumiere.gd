extends GutTest
## La lumière en combat ([02] 2.3 et D&D ; Proposé (provisoire), fil [06]).

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(31, {"nom": "Ilse", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


## Un héros humain (sans vision dans le noir) en (5, 5), un gobelin (12 cases) et un loup (aucune).
func _combat(partie: Partie) -> Combat:
	var heros := Combattant.depuis_personnage(partie.heros_principal(), catalogue, reglages)
	var gobelin := Combattant.depuis_monstre(catalogue.fiche(&"monstres-gobelin"), 1, catalogue)
	var loup := Combattant.depuis_monstre(catalogue.fiche(&"monstres-loup"), 1, catalogue)
	heros.case = Vector2i(5, 5)
	gobelin.case = Vector2i(5, 15)
	loup.case = Vector2i(5, 25)
	var liste: Array[Combattant] = [heros, gobelin, loup]
	return Combat.new(GrilleCarree.new(30, 30), liste, Hasard.flux(31, "combat", [1]), catalogue, reglages)


func test_le_jour_tout_le_monde_voit() -> void:
	var combat := _combat(_partie())
	combat.eclairer(Combat.VIVE)
	var heros := combat.combattants[0]
	var gobelin := combat.combattants[1]
	assert_false(heros.torche)
	assert_true(combat.voit(heros, gobelin))
	assert_eq(combat._avantage(heros, gobelin, {"portee": 1}), 0)


func test_obscurite_torche_et_vision_dans_le_noir() -> void:
	var combat := _combat(_partie())
	combat.eclairer(Combat.OBSCURITE)
	var heros := combat.combattants[0]
	var gobelin := combat.combattants[1]
	var loup := combat.combattants[2]
	assert_eq(gobelin.vision_nuit, 12)
	assert_eq(loup.vision_nuit, 12, "loup D&D 2024 : vision dans le noir")
	assert_true(heros.torche, "le héros sans vision dans le noir allume une torche")
	assert_false(gobelin.torche, "le gobelin voit dans le noir")
	assert_false(loup.torche, "une bête ne porte pas de torche")
	# Torche : vive sur 4 cases, faible sur 4 de plus.
	assert_eq(combat.lumiere_de_la_case(Vector2i(5, 9)), Combat.VIVE)
	assert_eq(combat.lumiere_de_la_case(Vector2i(5, 13)), Combat.FAIBLE)
	assert_eq(combat.lumiere_de_la_case(Vector2i(5, 14)), Combat.OBSCURITE)
	# Le héros ne voit pas le gobelin dans le noir ; le gobelin voit le porteur de torche.
	assert_false(combat.voit(heros, gobelin))
	assert_true(combat.voit(gobelin, heros))
	assert_eq(combat._avantage(gobelin, heros, {"portee": 1}), 1, "attaquant invisible : avantage")
	assert_eq(combat._avantage(heros, gobelin, {"portee": 1}), -1, "cible invisible : désavantage")
	# Vision dans le noir : le gobelin voit le loup à 10 cases dans l'obscurité, le héros non.
	assert_true(combat.voit(gobelin, loup))
	assert_false(combat.voit(heros, loup))
	assert_true(combat.voit(loup, gobelin), "le loup 2024 voit dans le noir")
	assert_true(combat.camp_voit(Combattant.MONSTRES, heros))
	assert_false(combat.camp_voit(Combattant.JOUEUR, gobelin))
	# Le gobelin entre dans la lumière de la torche : tout le monde se voit.
	gobelin.case = Vector2i(5, 8)
	assert_true(combat.voit(heros, gobelin))
	assert_eq(combat._avantage(heros, gobelin, {"portee": 1}), 0)


func test_eclairage_selon_le_moment() -> void:
	var partie := _partie()
	var jour := partie.eclairage_du_combat(-1)
	assert_eq([jour["ouvert"], jour["leger"], jour["dense"], jour["feu"]], [Combat.VIVE, Combat.VIVE, Combat.FAIBLE, false], "le jour")
	partie.combat_de_nuit = true
	var nuit := partie.eclairage_du_combat(-1)
	assert_eq([nuit["ouvert"], nuit["leger"], nuit["dense"], nuit["feu"]], [Combat.FAIBLE, Combat.OBSCURITE, Combat.OBSCURITE, false], "la nuit, camp caché : pas de feu")
	assert_eq(partie.executer(OrdreChoisirCamp.new(&"feu")), "")
	assert_true(partie.eclairage_du_combat(-1)["feu"], "camp avec feu")
	partie.combat_de_nuit = false
	var id := partie.population().ajouter_groupe(-1, partie.position, {&"monstres-gobelin": 2}, &"", "site-essai", 1)
	assert_eq(partie.eclairage_du_combat(id)["ouvert"], Combat.OBSCURITE, "dans un site")
	# La lumière faible ne gêne pas les attaques (seulement la Perception, D&D).
	var combat := _combat(partie)
	combat.eclairer(Combat.FAIBLE)
	assert_true(combat.voit(combat.combattants[0], combat.combattants[1]))
	assert_false(combat.combattants[0].torche, "pas de ténèbres : pas de torche")


func test_couvert_des_arbres() -> void:
	var foret := GenerateurPlan.pour_case(31, Vector2i(4, 4), "Forêt ancienne", reglages)
	assert_eq(foret.couvert.size(), 900, "Forêt ancienne : repli Forêt dense, tout sous le couvert")
	var clairiere := GenerateurPlan.pour_case(31, Vector2i(4, 4), "Clairière", reglages)
	assert_true(clairiere.couvert.has(Vector2i(0, 15)) and clairiere.couvert.has(Vector2i(29, 2)), "lisière")
	assert_false(clairiere.couvert.has(Vector2i(15, 15)), "centre ouvert")
	var bosquet := GenerateurPlan.pour_case(31, Vector2i(4, 4), "Bosquet", reglages)
	for case_plan: Vector2i in bosquet.decor:
		if bosquet.decor[case_plan] == GrilleCarree.ARBRE:
			assert_eq(bosquet.couvert.get(case_plan + Vector2i(1, 0), &"leger"), &"leger", "abords des arbres")
	assert_true(GenerateurPlan.pour_case(31, Vector2i(4, 4), "Prairie", reglages).couvert.is_empty())
	# La nuit dans la clairière : centre en lumière faible, lisière en ténèbres, feu du camp.
	var partie := _partie()
	partie.combat_de_nuit = true
	partie.camp = &"feu"
	var combat := Combat.preparer(clairiere, partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 2}],
		Hasard.flux(31, "combat", [3]), catalogue, reglages, 12, partie.eclairage_du_combat(-1))
	assert_eq(combat.moment, "nuit")
	assert_eq(combat.sources.size(), 1, "le feu du camp")
	assert_eq(combat.lumiere_de_la_case(Vector2i(15, 22)), Combat.FAIBLE, "centre ouvert, loin du feu et des torches")
	assert_eq(combat.lumiere_de_la_case(Vector2i(0, 25)), Combat.OBSCURITE, "lisière")
	assert_eq(combat.lumiere_de_la_case(combat.sources[0]["case"]), Combat.VIVE, "au feu")
	# Le jour en forêt dense : lumière faible partout, sans torche.
	var jour := Combat.preparer(foret, partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 2}],
		Hasard.flux(31, "combat", [3]), catalogue, reglages, 12, {"ouvert": Combat.VIVE, "leger": Combat.VIVE, "dense": Combat.FAIBLE})
	assert_eq(jour.lumiere_de_la_case(Vector2i(15, 15)), Combat.FAIBLE)
	assert_false(jour.heros()[0].torche)
	assert_false(jour.tout_en_vive())


func test_combat_dans_le_noir_rejoue_a_l_identique() -> void:
	var partie := _partie()
	var bilans: Array = []
	for essai in 2:
		var combat := Combat.preparer(GrilleCarree.new(30, 30), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 3}],
			Hasard.flux(31, "combat", [7]), catalogue, reglages, 12, {"ouvert": Combat.OBSCURITE})
		combat.commencer()
		combat.jouer_jusqu_a_la_fin()
		assert_false(combat.issue.is_empty())
		bilans.append(combat.bilan())
	assert_eq(bilans[0], bilans[1])
