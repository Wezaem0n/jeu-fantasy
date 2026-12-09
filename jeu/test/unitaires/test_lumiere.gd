extends GutTest
## La lumière en combat ([02] 2.3 et D&D ; Provisoire, fil [06]).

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
	assert_eq(loup.vision_nuit, 0)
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
	assert_false(combat.voit(loup, gobelin), "le loup ne voit rien dans le noir")
	assert_true(combat.camp_voit(Combattant.MONSTRES, heros))
	assert_false(combat.camp_voit(Combattant.JOUEUR, gobelin))
	# Le gobelin entre dans la lumière de la torche : tout le monde se voit.
	gobelin.case = Vector2i(5, 8)
	assert_true(combat.voit(heros, gobelin))
	assert_eq(combat._avantage(heros, gobelin, {"portee": 1}), 0)


func test_lumiere_faible_la_nuit_et_obscurite_au_donjon() -> void:
	var partie := _partie()
	assert_eq(partie.lumiere_du_combat(-1), Combat.VIVE, "le jour")
	partie.combat_de_nuit = true
	assert_eq(partie.lumiere_du_combat(-1), Combat.FAIBLE, "la nuit dehors")
	partie.combat_de_nuit = false
	var id := partie.population().ajouter_groupe(-1, partie.position, {&"monstres-gobelin": 2}, &"", "site-essai", 1)
	assert_eq(partie.lumiere_du_combat(id), Combat.OBSCURITE, "dans un site")
	# La lumière faible ne gêne pas les attaques (seulement la Perception, D&D).
	var combat := _combat(partie)
	combat.eclairer(Combat.FAIBLE)
	assert_true(combat.voit(combat.combattants[0], combat.combattants[1]))


func test_combat_dans_le_noir_rejoue_a_l_identique() -> void:
	var partie := _partie()
	var bilans: Array = []
	for essai in 2:
		var combat := Combat.preparer(GrilleCarree.new(30, 30), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 3}],
			Hasard.flux(31, "combat", [7]), catalogue, reglages, 12, Combat.OBSCURITE)
		combat.commencer()
		combat.jouer_jusqu_a_la_fin()
		assert_false(combat.issue.is_empty())
		bilans.append(combat.bilan())
	assert_eq(bilans[0], bilans[1])
