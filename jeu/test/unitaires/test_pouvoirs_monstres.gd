extends GutTest
## Pouvoirs des monstres de [02] (recettes_v1_monstres.json, Proposé (provisoire)) : capacités génériques
## réglées par les paramètres de chaque monstre, et leurs effets dans le moteur.

const SEED := 777

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func _monstre(id_fiche: String, numero: int = 1) -> Combattant:
	return Combattant.depuis_monstre(catalogue.fiche(StringName(id_fiche)), numero, catalogue)


func _heros() -> Combattant:
	var groupe := CalibrageCombats.heros_du_cas({"groupe": [{"classe": "Guerrier", "niveau_de_jeu": 1}]}, catalogue)
	return Combattant.depuis_personnage(groupe[0], catalogue, reglages)


func _combat(liste: Array[Combattant], numero: int = 1, regl: Reglages = null) -> Combat:
	var combat := Combat.new(GrilleCarree.new(), liste, Hasard.flux(SEED, "pouvoirs", [numero]), catalogue,
		regl if regl else reglages)
	combat.poser_effets_permanents()
	combat.commencer()
	return combat


func _tour_de(combat: Combat, c: Combattant) -> void:
	combat.index_tour = combat.ordre.find(c)
	c.actions = 1
	c.actions_bonus = 1
	c.reaction = true
	c.deplacement = c.vitesse()


func _mort_rare() -> Reglages:
	var donnees: Dictionary = reglages._donnees.duplicate(true)
	(donnees["combat"] as Dictionary)["letalite"] = "mort_rare"
	return Reglages.depuis_dict(donnees)


func test_recettes_reglees_par_monstre() -> void:
	var troll := _monstre("monstres-troll")
	assert_eq(troll.attaques_par_action, 3, "Multiattaque : 3 Saignées (D&D 2024)")
	var regeneration := troll.capacite(&"capacites-regeneration")
	var declencheur: Dictionary = (regeneration.valeur("effets", []) as Array)[0]
	assert_eq(declencheur["condition"], ["pv_au_moins_1", "pas_subi_acide_ou_feu_depuis_mon_tour"])
	var geant := _monstre("monstres-geant-de-pierre")
	var rochers := geant.attaques.filter(func(a: Dictionary) -> bool: return int(a["portee"]) == 12)
	assert_eq(rochers.size(), 1, "le Rocher de la fiche est remplacé par Lancer de rocher")
	assert_eq(int(rochers[0]["renverse_taille_max"]), 2, "D&D 2024 : à terre sans jet, taille G au plus")
	assert_eq(rochers[0]["des"], Vector3i(2, 8, 6))
	var ankheg := _monstre("monstres-ankheg")
	assert_false(ankheg.attaques.any(func(a: Dictionary) -> bool: return str(a["nom"]).begins_with("Jet")),
		"le Jet d'acide est un pouvoir de zone, plus une attaque")
	assert_eq(int(ankheg.ressources.get("capacites-jet-d-acide", 0)), 1)
	assert_eq(_monstre("monstres-dragon-vert-jeune").ressources.get("capacites-souffle"), 1)


func test_regeneration_sauf_acide_ou_feu() -> void:
	var troll := _monstre("monstres-troll")
	var heros := _heros()
	heros.case = Vector2i(5, 5)
	troll.case = Vector2i(20, 20)
	var combat := _combat([heros, troll] as Array[Combattant])
	troll.pv = 40
	combat._commencer_tour(troll)
	assert_eq(troll.pv, 55, "15 PV au début de son tour (D&D 2024)")
	combat.infliger_degats(troll, 5, "feu", false, heros)
	combat._commencer_tour(troll)
	assert_eq(troll.pv, 50, "pas de régénération après du feu")
	combat._commencer_tour(troll)
	assert_eq(troll.pv, 65, "elle reprend au tour suivant")


func test_fureur_du_peril_du_sanglier() -> void:
	# D&D 2024 : plus d'Implacable ; Avantage aux attaques quand il est En péril.
	var sanglier := _monstre("monstres-sanglier")
	var heros := _heros()
	heros.case = Vector2i(10, 10)
	sanglier.case = Vector2i(10, 11)
	var combat := _combat([heros, sanglier] as Array[Combattant])
	var defense := sanglier.attaques[0]
	assert_eq(combat._avantage(sanglier, heros, defense), 0, "PV pleins : pas d'Avantage")
	sanglier.pv = sanglier.pv_max / 2
	assert_eq(combat._avantage(sanglier, heros, defense), 1, "En péril : Avantage")


func test_plus_d_immunite_aux_armes_ordinaires_en_2024() -> void:
	var loup_garou := _monstre("monstres-loup-garou")
	var heros := _heros()
	var combat := _combat([heros, loup_garou] as Array[Combattant])
	var pv := loup_garou.pv
	assert_eq(combat.infliger_degats(loup_garou, 10, "tranchant", false, heros, true), 10, "épée ordinaire : touché (SRD 5.2)")
	assert_eq(loup_garou.pv, pv - 10)


func test_drain_de_force_avec_la_mort_rare() -> void:
	var ombre := _monstre("monstres-ombre")
	var heros := _heros()
	heros.caracteristiques["force"] = 1
	var combat := _combat([heros, ombre] as Array[Combattant], 1, _mort_rare())
	var drain: Dictionary = ((ombre.capacite(&"capacites-drain-de-force").valeur("effets", []) as Array)[0]["effets"] as Array)[0]
	combat._appliquer_brique(drain, ombre, heros, {}, "capacites-drain-de-force")
	assert_eq(heros.pv, 0, "Force à 0 : à terre")
	assert_true(heros.stable)
	assert_false(heros.mort, "Mort rare : pas mort")


func test_drain_de_force_baisse_les_attaques_a_la_force() -> void:
	var heros := _heros()
	var a_la_force: Array = heros.attaques.filter(func(x: Dictionary) -> bool: return str(x.get("carac", "")) == "force")
	assert_false(a_la_force.is_empty(), "le Guerrier frappe à la Force")
	var attaque: Dictionary = a_la_force[0]
	var bonus := int(attaque["bonus"])
	var des: Vector3i = attaque["des"]
	var avant := heros.modificateur_de("force")
	heros.perdre_force(4)
	var ecart := heros.modificateur_de("force") - avant
	assert_eq(ecart, -2, "4 points de Force : −2 au modificateur")
	assert_eq(int(attaque["bonus"]), bonus + ecart, "toucher")
	assert_eq((attaque["des"] as Vector3i).z, des.z + ecart, "dégâts")


func test_absorption_de_vie_et_seuil_des_degats_massifs() -> void:
	var necrophage := _monstre("monstres-necrophage-wight")
	var heros := _heros()
	var combat := _combat([heros, necrophage] as Array[Combattant], 1, _mort_rare())
	var pv_max := heros.pv_max
	combat._absorber_la_vie(heros, 5, necrophage)
	assert_eq(heros.pv_max, pv_max - 5)
	assert_eq(heros.pv_max_fiche, pv_max, "le seuil des dégâts massifs garde les PV max de départ")
	heros.pv = 1
	combat.infliger_degats(heros, 1 + 2 * (pv_max - 5) + 1, "contondant", false, necrophage)
	assert_false(heros.mort, "sous 2 × PV max de départ : pas tué sur le coup")


func test_souffle_du_jeune_dragon() -> void:
	var dragon := _monstre("monstres-dragon-vert-jeune")
	var heros := _heros()
	heros.case = Vector2i(10, 10)
	dragon.case = Vector2i(10, 14)
	var combat := _combat([heros, dragon] as Array[Combattant])
	_tour_de(combat, dragon)
	var pv := heros.pv
	assert_true(combat._ia_pouvoir_de_zone(dragon, [heros]), "le héros est dans le cône")
	assert_lt(heros.pv, pv)
	assert_eq(dragon.ressources["capacites-souffle"], 0, "à recharger (5-6)")
	assert_false(combat._ia_pouvoir_de_zone(dragon, [heros]))


func test_paralysie_de_la_goule() -> void:
	var goule := _monstre("monstres-goule")
	var heros := _heros()
	heros.caracteristiques["constitution"] = 1
	heros.sauvegardes_maitrisees.erase("constitution")
	heros.case = Vector2i(10, 10)
	goule.case = Vector2i(10, 11)
	var combat := _combat([heros, goule] as Array[Combattant])
	var griffes: Dictionary = goule.attaques.filter(func(a: Dictionary) -> bool: return a["nom"] == "Griffe")[0]
	for i in 30:
		if heros.a_etat(&"etats-paralyse") or heros.pv <= 0:
			break
		heros.pv = heros.pv_max
		combat._resoudre_attaque(goule, heros, griffes)
	assert_true(heros.a_etat(&"etats-paralyse"), "Con DD 10 ratée")
	assert_false(combat._commencer_tour(heros), "paralysé : pas de tour")
	assert_true(combat.chance_de_toucher(goule, heros, griffes) > 0)
