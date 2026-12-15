extends GutTest
## Les 11 points ouverts de la Progression en drapeaux ([03], reglages_defaut.json,
## Proposé (provisoire)) : l'option A par défaut, et chaque autre lettre codable sans toucher au code.


func _avec(drapeaux: Dictionary) -> Reglages:
	var regles := Reglages.charger()
	var donnees: Dictionary = regles._donnees.duplicate(true)
	for drapeau: String in drapeaux:
		var morceaux := drapeau.split(".")
		var section: Dictionary = donnees["options"][morceaux[0]]
		section[morceaux[1]] = drapeaux[drapeau]
	return Reglages.depuis_dict(donnees)


func test_les_11_drapeaux_sont_a_par_defaut() -> void:
	var regles := Reglages.charger()
	for drapeau: String in OptionsV1.POINTS:
		assert_eq(OptionsV1.choix(regles, drapeau), "A", drapeau)
		assert_false(OptionsV1.parametres(regles, drapeau).is_empty(), drapeau)
	assert_eq(OptionsV1.choix(null, "prog.courbe"), "A", "sans réglages : le défaut de [03]")
	assert_eq(OptionsV1.choix(_avec({"prog.courbe": "Z"}), "prog.courbe"), "A", "lettre inconnue : le défaut")


func test_courbe() -> void:
	assert_almost_eq(OptionsV1.mult_xp_courbe(Reglages.charger()), 1.0, 0.0001)
	var rapide := _avec({"prog.courbe": "B"})
	assert_almost_eq(OptionsV1.mult_xp_courbe(rapide), 1.5, 0.0001, "niveau 100 vers le jour 800")
	assert_almost_eq(OptionsV1.mult_xp_courbe(_avec({"prog.courbe": "C"})), 0.75, 0.0001)
	# Le joueur normal suit la courbe : niveau L au jour 0,18 × coef / 0,12 × (L² − 1).
	assert_almost_eq(Auberge.niveau_du_joueur_normal(120, rapide), sqrt(120 / 0.12 + 1.0), 0.001)
	assert_almost_eq(Auberge.niveau_du_joueur_normal(120), sqrt(120 / 0.18 + 1.0), 0.001)


func test_sources_d_xp() -> void:
	var regles := Reglages.charger()
	for source in ["monstres", "quetes", "exploration", "evenements", "ville"]:
		assert_almost_eq(OptionsV1.mult_xp_source(regles, source), 1.0, 0.0001, source)
	var b := _avec({"prog.sources_xp": "B"})
	assert_almost_eq(OptionsV1.mult_xp_source(b, "monstres"), 0.8, 0.0001)
	assert_almost_eq(OptionsV1.mult_xp_source(b, "quetes"), 1.4, 0.0001)
	var c_rapide := _avec({"prog.sources_xp": "C", "prog.courbe": "B"})
	assert_almost_eq(OptionsV1.mult_xp_source(c_rapide, "monstres"), 1.2 * 1.5, 0.0001, "part et courbe se multiplient")
	var quete := {"xp_part": 0.25}
	var normale := QueteJ1.xp_de_recompense(quete, 5, regles)
	assert_eq(QueteJ1.xp_de_recompense(quete, 5, b), roundi(normale * 1.4))


func test_xp_selon_la_difficulte() -> void:
	var regles := Reglages.charger()
	assert_true(OptionsV1.xp_selon_difficulte(regles))
	var attendus := [0.1, 0.5, 1.0, 1.0, 1.25]
	for d in 5:
		assert_almost_eq(OptionsV1.mult_xp_difficulte(regles, d), float(attendus[d]), 0.0001)
	assert_almost_eq(OptionsV1.mult_xp_ecart(regles, 1.0, 90.0), 1.0, 0.0001, "A : pas d'écart de niveau")
	var b := _avec({"prog.xp_selon": "B"})
	assert_false(OptionsV1.xp_selon_difficulte(b))
	assert_almost_eq(OptionsV1.mult_xp_difficulte(b, 0), 1.0, 0.0001)
	# B : niveau du monstre = 5 × FP ; −40 et plus bas ×0,1 ; −20 ×0,5 ; +10 ×1,25.
	assert_almost_eq(OptionsV1.mult_xp_ecart(b, 1.0, 50.0), 0.1, 0.0001, "écart −45")
	assert_almost_eq(OptionsV1.mult_xp_ecart(b, 2.0, 35.0), 0.5, 0.0001, "écart −25")
	assert_almost_eq(OptionsV1.mult_xp_ecart(b, 2.0, 15.0), 1.0, 0.0001, "écart −5")
	assert_almost_eq(OptionsV1.mult_xp_ecart(b, 5.0, 10.0), 1.25, 0.0001, "écart +15")
	var c := _avec({"prog.xp_selon": "C"})
	assert_almost_eq(OptionsV1.mult_xp_ecart(c, 1.0, 20.0), 0.5, 0.0001, "écart −15")
	assert_almost_eq(OptionsV1.mult_xp_ecart(c, 1.0, 30.0), 0.1, 0.0001, "écart −25")
	assert_almost_eq(OptionsV1.mult_xp_ecart(c, 5.0, 10.0), 1.0, 0.0001, "pas de bonus au-dessus")


func _combat_contre_un_loup(niveau: int, catalogue: Catalogue) -> Combat:
	var groupe := CalibrageCombats.heros_du_cas({"groupe": [{"classe": "Guerrier", "niveau_de_jeu": niveau}]}, catalogue)
	var combat := Combat.preparer(GrilleCarree.new(30, 30), groupe, [{"fiche": "monstres-loup", "nombre": 1}],
		Hasard.flux(1, "options", [niveau]), catalogue, Reglages.charger(), 12)
	for c in combat.combattants:
		if c.camp == Combattant.MONSTRES:
			c.mort = true
	return combat


func test_xp_d_un_combat() -> void:
	var catalogue := Catalogue.depuis_dossier()
	var regles := Reglages.charger()
	# Un loup (50 XP) face à un héros de niveau 5 (D&D 1, seuils 25 / 50 / 75 / 100) : moyenne.
	assert_eq(OrdreCombattre.xp_selon_options(_combat_contre_un_loup(5, catalogue), catalogue, regles), 50, "moyenne : ×1")
	# Le même loup face à un héros de niveau 50 (D&D 10) : triviale ×0,1.
	var haut := _combat_contre_un_loup(50, catalogue)
	assert_eq(OrdreCombattre.xp_selon_options(haut, catalogue, regles), 5, "triviale : ×0,1")
	assert_eq(OrdreCombattre.xp_selon_options(haut, catalogue, _avec({"prog.xp_selon": "C"})), 5,
		"C : FP 1/4 = niveau 1,25, écart −48,75 → ×0,1")
	assert_eq(OrdreCombattre.xp_selon_options(haut, catalogue, _avec({"prog.sources_xp": "C"})), 6, "C : monstres ×1,2")


func test_arrivee_des_compagnons() -> void:
	var regles := Reglages.charger()
	assert_almost_eq(OptionsV1.niveau_d_arrivee(regles, 40.0, 20.0), sqrt(1600.0 - 670.0), 0.001, "A : le plus grand")
	assert_almost_eq(OptionsV1.niveau_d_arrivee(regles, 20.0, 12.0), 12.0, 0.001, "A : le marché")
	assert_almost_eq(OptionsV1.niveau_d_arrivee(_avec({"groupe.arrivee": "B"}), 20.0, 12.0), 1.0, 0.001, "B : sans marché")
	assert_almost_eq(OptionsV1.niveau_d_arrivee(_avec({"groupe.arrivee": "C"}), 40.0, 20.0), 20.0, 0.001, "C : le marché seul")
	var n := Auberge.niveau_d_arrivee_pour(40.0, 20.0, 1.0, _avec({"groupe.arrivee": "C"}))
	assert_eq(n, 20)


func test_resurrection() -> void:
	var regles := Reglages.charger()
	assert_eq([OrdreRessusciter.prix_po(10, regles), OrdreRessusciter.prix_po(50, regles), OrdreRessusciter.prix_po(100, regles)],
		[1000, 13000, 50500], "exemples de [03]")
	assert_eq(OrdreRessusciter.prix_po(100, _avec({"groupe.resurrection": "B"})), 500)
	var c := _avec({"groupe.resurrection": "C"})
	assert_eq(OrdreRessusciter.prix_po(100, c), 50500)
	assert_false(OptionsV1.quete_de_resurrection(regles, 80))
	assert_false(OptionsV1.quete_de_resurrection(c, 50))
	assert_true(OptionsV1.quete_de_resurrection(c, 51))


func test_prime() -> void:
	var regles := Reglages.charger()
	assert_eq([Auberge.prime_po(20, regles), Auberge.prime_part_po(20, regles)], [2000, 1000])
	var b := _avec({"groupe.prime": "B"})
	assert_eq([Auberge.prime_po(20, b), Auberge.prime_part_po(20, b)], [1000, 500])
	var c := _avec({"groupe.prime": "C"})
	assert_eq([Auberge.prime_po(20, c), Auberge.prime_part_po(20, c)], [2000, 1000])
	assert_eq(Auberge.prime_selon_statut(3, &"solde", c, true), 150, "jour 1 : 50 × N jusqu'au niveau 10")
	assert_eq(Auberge.prime_selon_statut(3, &"solde", c, false), 300)


func test_dons_de_palier_et_murs() -> void:
	var regles := Reglages.charger()
	var p := Personnage.depuis_dict({"identifiant": "h", "nom": "Aldric", "classe": "classes-guerrier",
		"espece": "especes-humain", "xp": Progression.xp_pour_niveau(10)})
	p.niveau = 10
	assert_eq(DonsPalier.paliers_a_choisir(p, regles), [10] as Array[int])
	assert_eq(DonsPalier.paliers_a_choisir(p, _avec({"prog.gains_etapes": "C"})), [] as Array[int], "C : pas d'étapes")
	assert_almost_eq(OptionsV1.mult_mur(regles, "palissade", "soldats"), 2.0, 0.0001)
	assert_almost_eq(OptionsV1.mult_mur(regles, "fort", "monstres_lies"), 3.5, 0.0001, "fort comme muraille")
	assert_almost_eq(OptionsV1.mult_mur(regles, "chateau", "heros"), 1.0, 0.0001, "A : pas les héros")
	assert_almost_eq(OptionsV1.mult_mur(_avec({"ville.murs": "B"}), "chateau", "heros"), 2.0, 0.0001, "B : tout le monde")
