extends GutTest
## Le combat joué au clic (D2) et la létalité en réglage.

const SEED := 424242

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(seed_partie: int = SEED) -> Partie:
	return Partie.lancer(Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


## Une stratégie simple de joueur : marcher vers l'ennemi debout le plus proche, frapper, finir.
func _jouer_un_tour(joue: CombatJoue) -> void:
	var c := joue.heros_actif()
	var cibles := joue.combat.ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout())
	if cibles.is_empty():
		assert_eq(joue.finir_tour(), "")
		return
	cibles.sort_custom(func(a: Combattant, b: Combattant) -> bool: return joue.combat.distance_entre(c, a) < joue.combat.distance_entre(c, b))
	var cible: Combattant = cibles[0]
	if joue.meilleure_attaque_contre(c, cible) < 0:
		var accessibles := joue.combat.cases_accessibles(c)
		var meilleure := c.case
		for case_possible: Vector2i in accessibles:
			if joue.combat.grille.distance(case_possible, cible.case) < joue.combat.grille.distance(meilleure, cible.case):
				meilleure = case_possible
		assert_eq(joue.deplacer(meilleure), "")
	if joue.heros_actif() == c and joue.meilleure_attaque_contre(c, cible) >= 0:
		assert_eq(joue.attaquer(cible), "")
	if joue.heros_actif() == c:
		assert_eq(joue.finir_tour(), "")


func test_le_combat_joue_est_rejoue_a_l_identique() -> void:
	var partie := _partie()
	var ordre := OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}])
	var empreinte_avant := partie.empreinte()
	var joue := CombatJoue.ouvrir(partie, ordre)
	assert_not_null(joue)
	var tours := 0
	while not joue.combat.est_fini() and tours < 200:
		_jouer_un_tour(joue)
		tours += 1
	assert_true(joue.combat.est_fini())
	assert_eq(partie.empreinte(), empreinte_avant, "l'aperçu ne change pas la partie")
	assert_gt(joue.decisions.size(), 0)
	var apercu := joue.combat.bilan()
	var final := joue.ordre_final()
	assert_eq(partie.executer(final), "")
	assert_eq(final.bilan, apercu, "même plan, mêmes dés, mêmes décisions : même combat")
	assert_eq(partie.journal_ordres.back()["parametres"]["decisions"], joue.decisions)
	var relu := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relu.empreinte(), partie.empreinte())
	var rejouee := Partie.rejouer(partie.lancement, relu.journal_ordres, catalogue)
	assert_eq(rejouee.empreinte(), partie.empreinte(), "le rejeu du journal redonne le combat joué")


func test_decisions_refusees_non_notees() -> void:
	var partie := _partie()
	var joue := CombatJoue.ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}]))
	var c := joue.heros_actif()
	if c == null:
		pending("le gobelin a fini le combat avant le premier tour du héros")
		return
	assert_ne(joue.deplacer(c.case + Vector2i(25, 0)), "", "trop loin")
	var gobelin: Combattant = joue.combat.ennemis_de(c)[0]
	if joue.meilleure_attaque_contre(c, gobelin) < 0:
		assert_ne(joue.decider({"type": "attaquer", "cible": gobelin.id, "attaque": 0}), "", "hors de portée")
	assert_ne(joue.decider({"type": "voler"}), "")
	assert_eq(joue.decisions.size(), 0)


func test_finir_avec_l_ia() -> void:
	var partie := _partie(7)
	var joue := CombatJoue.ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-loup", "nombre": 1}]))
	joue.finir_avec_l_ia()
	assert_true(joue.combat.est_fini())
	var apercu := joue.combat.bilan()
	var final := joue.ordre_final()
	assert_eq(partie.executer(final), "")
	assert_eq(final.bilan, apercu)


func test_combat_calcule_inchange_sans_decisions() -> void:
	var a := _partie(11)
	var b := _partie(11)
	var calcule := OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}])
	a.executer(calcule)
	var joue := OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}])
	joue.joue = true
	b.executer(joue)
	assert_eq(joue.bilan, calcule.bilan, "un combat joué sans décision = le combat calculé")


func _reglages(letalite: String) -> Reglages:
	var texte := FileAccess.get_file_as_string(Reglages.CHEMIN_PAR_DEFAUT)
	var donnees: Dictionary = JSON.parse_string(texte)
	donnees["combat"]["letalite"] = letalite
	return Reglages.depuis_dict(donnees)


func test_letalite_mort_rare() -> void:
	var morts := {"jets_contre_la_mort": 0, "mort_rare": 0}
	for regle in morts.keys():
		for s in range(1, 31):
			var partie := _partie(s)
			partie.reglages = _reglages(regle)
			partie.executer(OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 3}]))
			if partie.groupe.is_empty() or partie.heros_principal() == null:
				morts[regle] += 1
	gut.p("Morts sur 30 combats d'un Guerrier seul contre 3 gobelins : %s" % morts)
	assert_gt(morts["jets_contre_la_mort"], morts["mort_rare"], "Mort rare : bien moins de morts")
	assert_lte(morts["mort_rare"], 3)


func test_mort_rare_coup_massif_a_deux_fois_les_pv() -> void:
	var partie := _partie()
	partie.reglages = _reglages("mort_rare")
	var combat := OrdreCombattre.new([{"fiche": "monstres-loup", "nombre": 1}]).preparer_combat(partie)
	combat.commencer()
	var g: Combattant = combat.heros()[0]
	combat.infliger_degats(g, g.pv + g.pv_max, "contondant", false, null)
	assert_false(g.mort, "Mort rare : PV max en trop ne suffit plus")
	assert_eq(g.pv, 0)
	g.pv = g.pv_max
	combat.infliger_degats(g, g.pv + 2 * g.pv_max, "contondant", false, null)
	assert_true(g.mort, "2 × PV max en trop : mort sur le coup")


func test_bascule_vers_le_combat_joue() -> void:
	var partie := _partie()
	var ordre := OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}])
	assert_true(partie.combat_sur_le_plan(ordre), "un héros est là : le combat se joue sur le plan")
	partie.heros_principal().pv = 0
	assert_false(partie.combat_sur_le_plan(ordre))


func test_l_ecran_de_combat_joue_et_rend_l_ordre() -> void:
	var partie := _partie()
	var ecran := EcranCombat.new()
	add_child_autofree(ecran)
	assert_eq(ecran.ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}])), "")
	var rendus: Array = []
	ecran.combat_termine.connect(func(o: OrdreCombattre) -> void: rendus.append(o))
	var tours := 0
	while not ecran.joue.combat.est_fini() and tours < 200:
		var c := ecran.joue.heros_actif()
		var cibles := ecran.joue.combat.ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout())
		if not cibles.is_empty() and ecran.joue.meilleure_attaque_contre(c, cibles[0]) >= 0:
			ecran._cliquer(cibles[0].case)
		elif not cibles.is_empty():
			var meilleure := c.case
			for case_possible: Vector2i in ecran.plan.accessibles:
				if ecran.joue.combat.grille.distance(case_possible, cibles[0].case) < ecran.joue.combat.grille.distance(meilleure, cibles[0].case):
					meilleure = case_possible
			ecran._cliquer(meilleure)
		if ecran.joue.heros_actif() == c:
			ecran._bouton_finir.pressed.emit()
		tours += 1
	# La feuille de fin attend le dernier coup ; un clic, ou ceci, passe les animations.
	ecran.plan.passer_les_animations()
	assert_true(ecran._fin.visible, "le bilan s'affiche en fin de combat")
	ecran._fin.get_child(1).pressed.emit()
	assert_eq(rendus.size(), 1)
	assert_eq(partie.executer(rendus[0]), "")
	assert_eq(rendus[0].bilan, ecran.joue.combat.bilan())


func test_capacites_jouables_au_clic() -> void:
	var partie := _partie()
	var joue := CombatJoue.ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}]))
	var c := joue.heros_actif()
	if c == null:
		pending("le combat a fini avant le premier tour du héros")
		return
	var ids := joue.capacites_jouables().map(func(cap: Dictionary) -> String: return cap["id"])
	assert_true(ids.has("capacites-esquiver"), "Esquiver est proposé")
	assert_true(ids.has("capacites-second-souffle"), "Second souffle du Guerrier")
	assert_eq(joue.utiliser("capacites-esquiver"), "")
	assert_eq(c.actions, 0, "Esquiver coûte l'action")
	assert_false(joue.capacites_jouables().any(func(cap: Dictionary) -> bool: return cap["id"] == "capacites-esquiver"))
	assert_eq(joue.utiliser("capacites-second-souffle"), "")
	assert_false(joue.capacites_jouables().any(func(cap: Dictionary) -> bool: return cap["id"] == "capacites-second-souffle"),
		"Second souffle utilisé : plus proposé")
	joue.finir_tour()
	joue.finir_avec_l_ia()
	var apercu := joue.combat.bilan()
	var final := joue.ordre_final()
	assert_eq(partie.executer(final), "")
	assert_eq(final.bilan, apercu, "rejoué à l'identique, capacités comprises")


func test_manoeuvre_jouee_et_rejouee() -> void:
	var partie := _partie(3)
	var joue := CombatJoue.ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}]))
	var faite := false
	var tours := 0
	while not joue.combat.est_fini() and tours < 60:
		tours += 1
		var c := joue.heros_actif()
		var gobelin: Combattant = joue.combat.ennemis_de(c)[0]
		if not faite and joue.combat.au_contact(c, gobelin):
			assert_eq(joue.utiliser_contre("capacites-bousculer", gobelin, "a_terre"), "")
			faite = true
			if joue.heros_actif() == c:
				assert_eq(joue.finir_tour(), "")
			continue
		_jouer_un_tour(joue)
	assert_true(faite, "la manœuvre a été jouée")
	var apercu := joue.combat.bilan()
	var final := joue.ordre_final()
	assert_eq(partie.executer(final), "")
	assert_eq(final.bilan, apercu)
	assert_true(joue.decisions.any(func(d: Dictionary) -> bool: return d.get("option") == "a_terre"))
