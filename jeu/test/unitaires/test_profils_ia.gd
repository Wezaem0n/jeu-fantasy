extends GutTest
## Profils d'IA des monstres de [02] (profils_ia_v1.json) : rôle, cibles préférées, héros à
## terre (« ignore » ou « achever », Mort rare) et moral (immunisé, repli sous 25 % PV).

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	var donnees: Dictionary = Reglages.charger()._donnees.duplicate(true)
	(donnees["combat"] as Dictionary)["letalite"] = "mort_rare"
	reglages = Reglages.depuis_dict(donnees)


func _monstre(id: String, numero: int = 1) -> Combattant:
	return Combattant.depuis_monstre(catalogue.fiche(StringName(id)), numero, catalogue)


func _heros(classe: String = "Guerrier") -> Combattant:
	var groupe := CalibrageCombats.heros_du_cas({"groupe": [{"classe": classe, "niveau_de_jeu": 1}]}, catalogue)
	var c := Combattant.depuis_personnage(groupe[0], catalogue, reglages)
	c.id = "heros-%s" % classe
	return c


func _combat(liste: Array[Combattant]) -> Combat:
	var combat := Combat.new(GrilleCarree.new(), liste, Hasard.flux(11, "profils", [1]), catalogue, reglages)
	combat.poser_effets_permanents()
	combat.commencer()
	return combat


func _tour_de(combat: Combat, c: Combattant) -> void:
	combat.index_tour = combat.ordre.find(c)
	c.actions = 1
	c.actions_bonus = 1
	c.deplacement = c.vitesse()


func test_profils_lus() -> void:
	var loup := _monstre("monstres-loup")
	assert_eq(loup.role, "melee")
	assert_eq(loup.a_terre, "ignore")
	assert_eq(loup.cibles_preferees, ["cible_de_la_meute", "isolee"])
	var vampire := _monstre("monstres-vampire")
	assert_eq(vampire.a_terre, "achever")
	assert_true(_monstre("monstres-zombie").moral_immunise)
	assert_true(_monstre("monstres-gobelin").repli_sous_25)
	assert_eq(_monstre("monstres-dragon-vert-jeune").a_terre, _monstre("monstres-dragon-vert").a_terre, "variante : profil de la base")


func test_ignore_ne_frappe_pas_un_heros_a_terre() -> void:
	var heros := _heros()
	var loup := _monstre("monstres-loup")
	heros.case = Vector2i(10, 10)
	loup.case = Vector2i(10, 11)
	var combat := _combat([heros, loup] as Array[Combattant])
	heros.pv = 0
	heros.stable = true
	_tour_de(combat, loup)
	combat._ia_monstre(loup)
	assert_eq(heros.jets_rates, 0, "le loup ne s'acharne pas")
	assert_eq(loup.actions, 1)


func test_achever_frappe_un_heros_a_terre() -> void:
	var heros := _heros()
	var autre := _heros("Clerc")
	var vampire := _monstre("monstres-vampire")
	heros.case = Vector2i(10, 10)
	autre.case = Vector2i(25, 25)
	vampire.case = Vector2i(10, 11)
	var combat := _combat([heros, autre, vampire] as Array[Combattant])
	heros.pv = 0
	heros.stable = true
	_tour_de(combat, vampire)
	assert_true(combat._ia_achever(vampire), "personne debout au contact : il achève")
	assert_eq(vampire.actions, 0)


func test_cible_preferee_lanceur() -> void:
	var guerrier := _heros()
	var magicien := _heros("Magicien")
	var gobelin := _monstre("monstres-gobelin")
	guerrier.case = Vector2i(10, 10)
	magicien.case = Vector2i(14, 10)
	gobelin.case = Vector2i(10, 12)
	var combat := _combat([guerrier, magicien, gobelin] as Array[Combattant])
	var cimeterre: Dictionary = gobelin.attaques_au_contact()[0]
	assert_eq(combat._choisir_cible(gobelin, [guerrier, magicien], cimeterre), magicien,
		"le gobelin vise d'abord le lanceur à sa portée")


func test_repli_sous_25_pc() -> void:
	var heros := _heros()
	var gobelin := _monstre("monstres-gobelin")
	var combat := _combat([heros, gobelin] as Array[Combattant])
	gobelin.pv = gobelin.pv_max
	combat.infliger_degats(gobelin, gobelin.pv_max - 1, "tranchant", false, heros)
	assert_true(gobelin.moral_sous_25_teste, "sous 25 % : test de moral individuel")
