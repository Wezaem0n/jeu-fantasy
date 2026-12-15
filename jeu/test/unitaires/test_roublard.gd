extends GutTest
## Le Roublard de la V1 (D&D 2024 ; recettes de capacités de [02], Proposé (provisoire)).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(niveau: int = 1) -> Partie:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Sable", "espece": "especes-humain",
		"classe": "classes-roublard", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p: Personnage = partie.groupe[0]
	p.caracteristiques["dexterite"] = 16
	if niveau > 1:
		p.xp = Progression.xp_pour_niveau(niveau)
		Progression.appliquer(p, partie.hasard.seed_partie, catalogue)
	return partie


func _combat(partie: Partie, monstres: int = 1) -> Combat:
	return Combat.preparer(GrilleCarree.new(20, 20), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": monstres}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)


func _roublard(combat: Combat) -> Combattant:
	return combat.heros()[0]


func _gobelin(combat: Combat) -> Combattant:
	for c in combat.combattants:
		if c.camp == Combattant.MONSTRES:
			return c
	return null


func test_depart_et_finesse() -> void:
	var partie := _partie()
	var p: Personnage = partie.groupe[0]
	# Archer au départ (paquetage des combats de test de [02], 14 déc.) : l'épée courte et la
	# dague restent au sac.
	assert_eq(Inventaire.porte(p, "main_principale")["objet"], "armes-arc-court")
	assert_true(Inventaire.porte(p, "seconde_main").is_empty())
	assert_eq(Inventaire.combien(p.sac, "armes-epee-courte", "neuf"), 1)
	assert_eq(Inventaire.combien(p.sac, "armes-dague", "neuf"), 1)
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.ca(), 11 + 3, "armure de cuir + Dex")
	assert_eq(c.attaques[0]["nom"], "Arc court")
	assert_eq(c.attaques[0]["bonus"], 3 + 2, "Dextérité + maîtrise")
	assert_false(Combattant.est_au_contact(c.attaques[0]))
	# L'épée courte en main : finesse.
	p.equipe["main_principale"] = Inventaire.nouvel_unique(partie.nouvel_uid(), "armes-epee-courte")
	c = Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.attaques[0]["nom"], "Épée courte")
	assert_eq(c.attaques[0]["bonus"], 3 + 2, "finesse : Dextérité + maîtrise")
	assert_true(c.attaques[0]["finesse"])
	assert_not_null(c.capacite(&"capacites-attaque-sournoise"))
	assert_null(c.capacite(&"capacites-ruse"), "Ruse au niveau D&D 2")


func test_attaque_sournoise() -> void:
	var partie := _partie()
	var combat := _combat(partie)
	var r := _roublard(combat)
	var g := _gobelin(combat)
	assert_eq(combat._des_de_brique("ceil(niveau_dnd/2) d6", r), {"nombre": 1, "faces": 6, "bonus": 0})
	r.niveau = 21
	assert_eq(combat._des_de_brique("ceil(niveau_dnd/2) d6", r)["nombre"], 3, "3d6 au niveau D&D 5")
	r.niveau = 1
	var conditions := ["arme_finesse_ou_distance", "avantage_ou_allie_au_contact_cible", "pas_de_desavantage"]
	r.case = Vector2i(5, 5)
	g.case = Vector2i(6, 5)
	assert_false(combat._conditions_vraies(conditions, r, g, r.attaques[0], {"avantage": 0}), "seul, sans avantage")
	assert_true(combat._conditions_vraies(conditions, r, g, r.attaques[0], {"avantage": 1}), "avec l'avantage")
	assert_false(combat._conditions_vraies(conditions, r, g, r.attaques[0], {"avantage": -1}))
	assert_false(combat._conditions_vraies(conditions, r, g, {"nom": "Gourdin", "portee": 1}, {"avantage": 1}), "ni finesse ni distance")
	# Un coup qui touche avec l'avantage fait plus que les dégâts de l'arme.
	g.pv = 500
	g.pv_max = 500
	var vu := false
	for i in 40:
		r.deja_ce_tour.clear()
		var avant := g.pv
		var resultat := combat._resoudre_attaque(r, g, {"nom": "Épée courte", "bonus": 30, "des": Vector3i(1, 6, 3), "portee": 1,
			"type": "perforant", "qualite": "ordinaire", "finesse": true, "arme": true})
		if resultat["touche"]:
			assert_gt(avant - g.pv, int(resultat["degats"]) if int(resultat["avantage"]) > 0 else -1)
			if int(resultat["avantage"]) > 0:
				vu = true
		g.etats[&"etats-a-terre"] = {"source": "", "round": 0, "origine": "test"}
	assert_true(vu, "au moins un coup avec l'avantage (cible à terre)")


func test_esquive_evasion_insaisissable() -> void:
	var partie := _partie(86)
	var combat := _combat(partie)
	var r := _roublard(combat)
	var g := _gobelin(combat)
	assert_not_null(r.capacite(&"capacites-esquive-instinctive"))
	assert_true(combat._action_bonus_permise(r, "se_desengager"), "Ruse")
	r.reaction = true
	assert_eq(combat._esquive_instinctive(r, g), 0.5)
	assert_false(r.reaction)
	assert_eq(combat._esquive_instinctive(r, g), 1.0, "une seule réaction")
	combat.poser_effets_permanents()
	assert_true(r.a_modificateur("sauvegarde_dexterite_moitie"))
	var brique := {"brique": "degats", "des": {"nombre": 0, "faces": 1, "bonus": 10}, "type": "feu", "moitie_si_reussite": true,
		"sauvegarde": {"stat": "dexterite", "dd": 1}}
	var pv := r.pv
	combat._appliquer_brique(brique, g, r, {}, "test")
	assert_eq(r.pv, pv, "Évasion : sauvegarde réussie, aucun dégât")
	brique["sauvegarde"] = {"stat": "dexterite", "dd": 99}
	combat._appliquer_brique(brique, g, r, {}, "test")
	assert_eq(r.pv, pv - 5, "ratée : la moitié")
	r.etats[&"etats-a-terre"] = {"source": "", "round": 0, "origine": "test"}
	g.case = r.case + Vector2i(1, 0)
	assert_eq(combat._avantage(g, r, g.attaques[0]), 0, "Insaisissable : pas d'avantage contre lui")
