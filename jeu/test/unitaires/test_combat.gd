extends GutTest
## Tests du moteur de combat (tâches 2.1 à 2.8 de [02], Proposé), sur la grille
## carrée du plan (Validé).

const SEED := 424242

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func _heros(classe: String = "classes-guerrier", seed_partie: int = SEED) -> Personnage:
	var partie := Partie.lancer(Lancement.new(seed_partie, {
		"nom": "Aldric", "espece": "especes-humain", "classe": classe,
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	return partie.heros_principal()


func _monstres(id_fiche: String, nombre: int) -> Array[Combattant]:
	var liste: Array[Combattant] = []
	for n in nombre:
		liste.append(Combattant.depuis_monstre(catalogue.fiche(StringName(id_fiche)), n + 1, catalogue))
	return liste


func _combat(heros: Array[Combattant], monstres: Array[Combattant], numero: int) -> Combat:
	var liste: Array[Combattant] = []
	# Placement du moteur de référence : héros en ligne 3, monstres à 12 cases.
	for i in heros.size():
		heros[i].case = Vector2i(15 - heros.size() / 2 + i, 3)
		liste.append(heros[i])
	for i in monstres.size():
		monstres[i].case = Vector2i(15 - monstres.size() / 2 + i, 15 + i % 2)
		liste.append(monstres[i])
	var combat := Combat.new(GrilleCarree.new(), liste, Hasard.flux(SEED, "combat", [numero]), catalogue, reglages)
	combat.poser_effets_permanents()
	return combat


## Donne la main à c (sans passer par l'ordre d'initiative), pour tester une action.
func _tour_de(combat: Combat, c: Combattant) -> void:
	combat.index_tour = combat.ordre.find(c)
	c.actions = 1
	c.actions_bonus = 1
	c.reaction = true
	c.deplacement = c.vitesse()


func _combat_place(liste: Array[Combattant], numero: int = 1) -> Combat:
	var combat := Combat.new(GrilleCarree.new(), liste, Hasard.flux(SEED, "combat", [numero]), catalogue, reglages)
	combat.poser_effets_permanents()
	combat.commencer()
	return combat


# --- Résolution -----------------------------------------------------------------

func test_formule_de_reussite() -> void:
	assert_eq(RegleReussite.chance(4, 18), 35, "21 - (18 - 4) = 7 sur 20")
	assert_eq(RegleReussite.chance(5, 13), 65)
	assert_eq(RegleReussite.chance(4, 18, 1), 58, "avantage : 1 - 0,65²")
	assert_eq(RegleReussite.chance(4, 18, -1), 12, "désavantage : 0,35²")
	assert_eq(RegleReussite.chance(0, 40), 1, "jamais moins de 1 %")
	assert_eq(RegleReussite.chance(30, 10), 99, "jamais plus de 99 %")


func test_des_des_attaques_de_monstre() -> void:
	assert_eq(RegleReussite.des_depuis_texte("Morsure (2d4+2)"), Vector3i(2, 4, 2))
	assert_eq(RegleReussite.des_depuis_texte("Cimeterre (1d6 + 2)"), Vector3i(1, 6, 2))
	assert_eq(RegleReussite.des_depuis_texte("Morsure"), Vector3i.ZERO)
	var des := RegleReussite.des_depuis_bornes(4, 10)
	assert_eq([des.x + des.z, des.x * des.y + des.z], [4, 10], "les dés retrouvent le min et le max de la fiche")


func test_degats_minimum_d_une_arme_ordinaire() -> void:
	var flux := Hasard.flux(SEED, "combat", ["degats"])
	for i in 200:
		assert_gte(RegleReussite.degats(flux, Vector3i(1, 8, 3), false, "ordinaire"), 3 + 3, "moitié du max - 1, plus le bonus")


# --- Déroulement ----------------------------------------------------------------

func test_initiative_partagee_par_fiche() -> void:
	var loups := _monstres("monstres-loup", 3)
	var liste: Array[Combattant] = [Combattant.depuis_personnage(_heros(), catalogue, reglages)]
	liste.append_array(loups)
	var combat := _combat_place(liste)
	assert_eq(loups[0].initiative, loups[1].initiative)
	assert_eq(loups[1].initiative, loups[2].initiative)
	var places := loups.map(func(l: Combattant) -> int: return combat.ordre.find(l))
	places.sort()
	assert_eq(places[2] - places[0], 2, "les loups jouent à la suite")


func test_meme_seed_meme_combat() -> void:
	var journaux: Array = []
	for essai in 2:
		var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
		var combat := _combat([g] as Array[Combattant], _monstres("monstres-gobelin", 3), 7)
		combat.jouer_jusqu_a_la_fin()
		journaux.append(combat.journal)
	assert_eq(journaux[0], journaux[1])
	var autre := _combat([Combattant.depuis_personnage(_heros(), catalogue, reglages)] as Array[Combattant], _monstres("monstres-gobelin", 3), 8)
	autre.jouer_jusqu_a_la_fin()
	assert_ne(autre.journal, journaux[0], "une autre rencontre tire d'autres dés")


func test_un_combat_calcule_va_jusqu_au_bout_et_rend_un_bilan() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var combat := _combat([g] as Array[Combattant], _monstres("monstres-loup", 2), 1)
	var issue := combat.jouer_jusqu_a_la_fin()
	assert_true(issue in ["victoire", "monstres_fuient", "heros_fuient", "defaite"], issue)
	var bilan := combat.bilan()
	assert_eq(bilan["issue"], issue)
	assert_true(bilan["pv"].has(g.id))
	if issue == "victoire":
		assert_gt(bilan["xp"], 0)


# --- Déplacement et réactions ---------------------------------------------------

func test_on_ne_traverse_pas_un_ennemi_ni_un_mur() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var loup := _monstres("monstres-loup", 1)[0]
	g.case = Vector2i(5, 5)
	loup.case = Vector2i(20, 20)
	var combat := _combat_place([g, loup] as Array[Combattant])
	for y in [4, 5, 6]:
		(combat.grille as GrilleCarree).poser(Vector2i(6, y), GrilleCarree.MUR)
	_tour_de(combat, g)
	var accessibles := combat.cases_accessibles(g, 2)
	assert_false(accessibles.has(Vector2i(7, 5)), "le mur oblige à le contourner")
	assert_true(accessibles.has(Vector2i(4, 5)))
	loup.case = Vector2i(5, 6)
	accessibles = combat.cases_accessibles(g, 3)
	assert_false(accessibles.has(Vector2i(5, 6)), "pas d'arrêt sur une créature")
	for case: Vector2i in accessibles:
		assert_false((accessibles[case]["chemin"] as Array).has(loup.case), "on ne traverse pas un ennemi")


func test_attaque_d_opportunite_en_quittant_l_allonge() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var loup := _monstres("monstres-loup", 1)[0]
	g.case = Vector2i(10, 10)
	loup.case = Vector2i(10, 11)
	var combat := _combat_place([g, loup] as Array[Combattant])
	_tour_de(combat, g)
	loup.reaction = true
	assert_eq(combat.deplacer(g, Vector2i(10, 7)), "")
	assert_false(loup.reaction, "le loup a dépensé sa réaction")
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("attaque d'opportunité")))


func test_se_desengager_evite_l_attaque_d_opportunite() -> void:
	var gobelin := _monstres("monstres-gobelin", 1)[0]
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	g.case = Vector2i(10, 10)
	gobelin.case = Vector2i(10, 11)
	var combat := _combat_place([g, gobelin] as Array[Combattant])
	_tour_de(combat, gobelin)
	g.reaction = true
	assert_eq(combat.utiliser_capacite(gobelin, &"capacites-se-desengager", true), "", "Fuite agile : en action bonus")
	assert_eq(gobelin.actions, 1, "l'action reste libre")
	combat.deplacer(gobelin, Vector2i(10, 14))
	assert_true(g.reaction, "pas d'attaque d'opportunité")
	var loup := _monstres("monstres-loup", 1)[0]
	loup.case = Vector2i(20, 20)
	combat.combattants.append(loup)
	combat.ordre.append(loup)
	_tour_de(combat, loup)
	assert_ne(combat.utiliser_capacite(loup, &"capacites-se-desengager", true), "", "sans Fuite agile, pas en action bonus")


# --- Pouvoirs des fiches de J1 ----------------------------------------------------

func test_tactique_de_meute_donne_l_avantage() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var loups := _monstres("monstres-loup", 2)
	g.case = Vector2i(10, 10)
	loups[0].case = Vector2i(10, 11)
	loups[1].case = Vector2i(20, 20)
	var liste: Array[Combattant] = [g]
	liste.append_array(loups)
	var combat := _combat_place(liste)
	var seul := combat.chance_de_toucher(loups[0], g, loups[0].attaques[0])
	loups[1].case = Vector2i(11, 11)
	var en_meute := combat.chance_de_toucher(loups[0], g, loups[0].attaques[0])
	assert_gt(en_meute, seul)
	assert_eq(en_meute, RegleReussite.chance(loups[0].attaques[0]["bonus"], g.ca(), 1))


func test_morsure_du_loup_peut_renverser() -> void:
	var renverses := 0
	for n in 40:
		var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
		g.pv = 500
		g.pv_max = 500
		var loup := _monstres("monstres-loup", 1)[0]
		g.case = Vector2i(10, 10)
		loup.case = Vector2i(10, 11)
		var combat := _combat_place([g, loup] as Array[Combattant], 100 + n)
		_tour_de(combat, loup)
		combat.attaquer(loup, g, 0)
		if g.a_etat(&"etats-a-terre"):
			renverses += 1
	assert_gt(renverses, 0, "la sauvegarde de Force DD 11 rate parfois")
	assert_lt(renverses, 40)


func test_tenacite_du_zombie() -> void:
	var tenus := 0
	for n in 40:
		var zombie := _monstres("monstres-zombie", 1)[0]
		var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
		zombie.case = Vector2i(5, 5)
		var combat := _combat_place([g, zombie] as Array[Combattant], 200 + n)
		zombie.pv = 3
		combat.infliger_degats(zombie, 4, "tranchant", false, g)
		if not zombie.mort:
			assert_eq(zombie.pv, 1, "il reste à 1 PV")
			tenus += 1
	assert_gt(tenus, 0, "Constitution DD 5 + dégâts : réussi parfois")
	var zombie := _monstres("monstres-zombie", 1)[0]
	var combat := _combat_place([zombie] as Array[Combattant], 300)
	zombie.pv = 3
	combat.infliger_degats(zombie, 4, "radiant", false, null)
	assert_true(zombie.mort, "pas de Ténacité contre le radiant")
	zombie = _monstres("monstres-zombie", 1)[0]
	combat = _combat_place([zombie] as Array[Combattant], 301)
	zombie.pv = 3
	combat.infliger_degats(zombie, 4, "tranchant", true, null)
	assert_true(zombie.mort, "pas de Ténacité contre un critique")


func test_second_souffle_soigne_et_s_use() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var combat := _combat_place([g] as Array[Combattant])
	_tour_de(combat, g)
	g.pv = 1
	var avant := int(g.ressources["capacites-second-souffle"])
	assert_eq(combat.utiliser_capacite(g, &"capacites-second-souffle"), "")
	assert_gt(g.pv, 1)
	assert_eq(int(g.ressources["capacites-second-souffle"]), avant - 1)
	assert_eq(g.actions_bonus, 0, "c'est une action bonus")
	assert_ne(combat.utiliser_capacite(g, &"capacites-second-souffle"), "", "une seule action bonus par tour")


# --- Mort, moral et fin --------------------------------------------------------------

func test_heros_a_zero_pv_et_jets_contre_la_mort() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var loup := _monstres("monstres-loup", 1)[0]
	loup.case = Vector2i(20, 20)
	var combat := _combat_place([g, loup] as Array[Combattant])
	combat.infliger_degats(g, g.pv + 1, "perforant", false, loup)
	assert_eq(g.pv, 0)
	assert_false(g.mort, "à 0 PV, pas encore mort")
	combat.infliger_degats(g, 3, "perforant", true, loup)
	assert_eq(g.jets_rates, 2, "un critique sur un héros à terre compte deux échecs")
	combat.infliger_degats(g, 3, "perforant", false, loup)
	assert_true(g.mort)


func test_mort_sur_le_coup() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var combat := _combat_place([g] as Array[Combattant])
	combat.infliger_degats(g, g.pv + g.pv_max, "contondant", false, null)
	assert_true(g.mort, "dégâts en trop ≥ PV max : mort tout de suite")


func test_les_jets_contre_la_mort_vont_au_bout_apres_une_defaite() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var loup := _monstres("monstres-loup", 1)[0]
	loup.case = Vector2i(20, 20)
	var combat := _combat_place([g, loup] as Array[Combattant])
	combat.infliger_degats(g, g.pv, "perforant", false, loup)
	combat.finir_tour()
	assert_eq(combat.issue, "defaite")
	assert_true(g.mort or g.stable, "personne ne reste entre la vie et la mort")


func test_moral_au_premier_mort_puis_fuite() -> void:
	var fuites := 0
	for n in 30:
		var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
		var gobelins := _monstres("monstres-gobelin", 3)
		g.case = Vector2i(15, 15)
		for i in 3:
			gobelins[i].case = Vector2i(2 + i, 2)
		var liste: Array[Combattant] = [g]
		liste.append_array(gobelins)
		var combat := _combat_place(liste, 400 + n)
		combat.infliger_degats(gobelins[0], 100, "tranchant", false, g)
		assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("moral")), "test de moral au premier mort")
		if gobelins[1].en_fuite:
			fuites += 1
			while combat.issue.is_empty() and combat.round < 10:
				var c := combat.acteur()
				if c == g:
					combat.finir_tour()
				else:
					combat.jouer_ia(c)
			assert_eq(combat.issue, "victoire", "un mort et des fuyards : victoire")
			assert_true(gobelins[1].sorti and gobelins[2].sorti, "les fuyards quittent le plan par le bord")
			assert_eq(combat.bilan()["xp"], 50 + 25 + 25, "XP entière pour le mort, moitié pour les fuyards")
	assert_gt(fuites, 0, "Sagesse DD 10 : le moral flanche parfois")


func test_moral_premier_puis_moitie_meme_avec_un_endormi() -> void:
	for n in 20:
		var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
		var loups := _monstres("monstres-loup", 4)
		g.case = Vector2i(15, 15)
		for i in 4:
			loups[i].case = Vector2i(2 + i, 2)
		var liste: Array[Combattant] = [g]
		liste.append_array(loups)
		var combat := _combat_place(liste, 600 + n)
		loups[3].etats[&"etats-inconscient"] = {"endormi": true}
		combat.infliger_degats(loups[0], 100, "tranchant", false, g)
		assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("(premier)")), "le premier mort teste « premier »")
		if loups[1].en_fuite:
			continue
		combat.infliger_degats(loups[1], 100, "tranchant", false, g)
		assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("(moitie)")), "le second mort teste « moitié »")
		return


func test_le_heros_frappe_le_dernier_ennemi_endormi() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var loup := _monstres("monstres-loup", 1)[0]
	g.case = Vector2i(10, 10)
	loup.case = Vector2i(11, 10)
	var combat := _combat_place([g, loup] as Array[Combattant])
	loup.etats[&"etats-inconscient"] = {"endormi": true}
	combat.index_tour = combat.ordre.find(g)
	g.actions = 1
	g.attaques_restantes = 0
	combat.jouer_ia(g)
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("Loup (")),
		"il frappe le loup endormi au lieu d'attendre")


func test_victoire_quand_tous_les_monstres_sont_tombes() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var loup := _monstres("monstres-loup", 1)[0]
	loup.case = Vector2i(20, 20)
	var combat := _combat_place([g, loup] as Array[Combattant])
	combat.infliger_degats(loup, 100, "tranchant", false, g)
	combat.finir_tour()
	assert_eq(combat.issue, "victoire")
	assert_eq(combat.bilan()["morts"], [loup.id])


## Le Guerrier et le Magicien de D&D 1 du moteur de référence (sim_combat.py), pour comparer.
func _heros_de_reference(classe: String) -> Combattant:
	var p := Personnage.new()
	p.identifiant = "heros-1"
	p.nom = "Guerrier" if classe == "classes-guerrier" else "Magicien"
	p.espece = &"especes-humain"
	p.classe = StringName(classe)
	p.niveau = 1
	if classe == "classes-guerrier":
		p.caracteristiques = {"force": 16, "dexterite": 13, "constitution": 14, "intelligence": 10, "sagesse": 12, "charisme": 10}
		p.pv_max = 12
	else:
		p.caracteristiques = {"force": 8, "dexterite": 14, "constitution": 14, "intelligence": 16, "sagesse": 12, "charisme": 10}
		p.pv_max = 8
	p.pv = p.pv_max
	return Combattant.depuis_personnage(p, catalogue, reglages)


func _statistiques(classe: String, id_fiche: String, nombre: int, parties: int, ajuster: Callable = Callable()) -> Dictionary:
	var victoires := 0
	var morts := 0
	var rounds := 0
	for n in parties:
		var h := _heros_de_reference(classe)
		if ajuster.is_valid():
			ajuster.call(h)
		var combat := _combat([h] as Array[Combattant], _monstres(id_fiche, nombre), 1000 + n)
		var issue := combat.jouer_jusqu_a_la_fin()
		if issue in Combat.ISSUES_VICTOIRE:
			victoires += 1
		if h.mort:
			morts += 1
		rounds += combat.round
	return {"victoire": float(victoires) / parties, "mort": float(morts) / parties, "rounds": float(rounds) / parties}


## Chiffres de sim_combat.py de [02] en D&D 2024 (fiches SRD 5.2.1, 15 décembre ; 3 000
## combats, Guerrier D&D 1 seul, jets contre la mort D&D) : victoire et mort.
## Marge de 15 points : 150 combats ici, et le moteur de référence tire les PV des
## monstres et fait charger l'orc. Le Magicien n'est pas comparé.
const REFERENCE := [
	["monstres-loup", 2, 0.58, 0.17],
	["monstres-gobelin", 3, 0.41, 0.24],
	["monstres-orc", 1, 0.58, 0.17],
	["monstres-zombie", 2, 0.68, 0.13],
	["monstres-hobgobelin", 2, 0.15, 0.37],
]


func test_statistiques_comparees_au_moteur_de_reference() -> void:
	for cas: Array in REFERENCE:
		var r := _statistiques("classes-guerrier", cas[0], cas[1], 150, _comme_la_reference)
		gut.p("Guerrier contre %d %s : victoire %d %% (réf. %d %%), mort %d %% (réf. %d %%), rounds %.1f" % [
			cas[1], cas[0], roundi(r.victoire * 100), roundi(cas[2] * 100), roundi(r.mort * 100), roundi(cas[3] * 100), r.rounds])
		assert_almost_eq(r.victoire, cas[2], 0.15, "victoires contre %s" % cas[0])
		assert_almost_eq(r.mort, cas[3], 0.15, "morts contre %s" % cas[0])


## Le Guerrier du moteur de référence a CA 19 et 1d8+3 (Défense seule, D&D 2024) : on
## l'aligne pour comparer les moteurs, pas les paquetages.
func _comme_la_reference(c: Combattant) -> void:
	if c.personnage.classe == &"classes-guerrier":
		c.ca_base = 19
		c.attaques[0]["des"] = Vector3i(1, 8, 3)
		# Le moteur de référence (15 déc.) n'a pas les bottes d'arme : Sape ferait passer les
		# victoires contre 2 loups de 58 % à 75 % (23 déc.).
		c.attaques[0].erase("botte")


func test_un_tireur_degage_sa_ligne_de_tir() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var gobelins := _monstres("monstres-gobelin", 2)
	assert_false(gobelins[0].attaques_a_distance().is_empty(), "le gobelin a un arc")
	g.case = Vector2i(15, 3)
	gobelins[0].case = Vector2i(15, 12)
	gobelins[1].case = Vector2i(15, 8)
	var liste: Array[Combattant] = [g]
	liste.append_array(gobelins)
	var combat := _combat_place(liste)
	assert_eq(combat.abri_depuis(gobelins[0].case, 1, gobelins[0], g), GrillePlan.DEMI_ABRI, "son allié est sur la ligne")
	_tour_de(combat, gobelins[0])
	combat.jouer_ia(gobelins[0])
	assert_ne(gobelins[0].case, Vector2i(15, 12), "il s'est déplacé")
	assert_eq(combat.abri_depuis(gobelins[0].case, 1, gobelins[0], g), 0, "ligne dégagée")
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("Gobelin") and (l.contains("touche") or l.contains("attaque"))))
	assert_eq(gobelins[1].pv, gobelins[1].pv_max, "un tir ne blesse jamais un allié")


# --- Aider, Agripper, Bousculer (D&D 2024) -----------------------------------------

func _duel(numero: int) -> Array:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var gobelin := _monstres("monstres-gobelin", 1)[0]
	g.case = Vector2i(10, 10)
	gobelin.case = Vector2i(11, 10)
	var combat := _combat_place([g, gobelin] as Array[Combattant], numero)
	_tour_de(combat, g)
	return [combat, g, gobelin]


func test_manoeuvre_au_contact_seulement() -> void:
	var r := _duel(1)
	var combat: Combat = r[0]
	var g: Combattant = r[1]
	var gobelin: Combattant = r[2]
	gobelin.case = Vector2i(14, 10)
	assert_string_contains(combat.manoeuvre(g, &"capacites-agripper", gobelin), "contact")
	assert_eq(g.actions, 1, "refusée : l'action reste")


func test_agripper_puis_la_prise_cesse_quand_on_s_eloigne() -> void:
	var agrippes := 0
	for n in 30:
		var r := _duel(100 + n)
		var combat: Combat = r[0]
		var g: Combattant = r[1]
		var gobelin: Combattant = r[2]
		assert_eq(combat.manoeuvre(g, &"capacites-agripper", gobelin), "")
		assert_eq(g.actions, 0)
		if gobelin.a_etat(&"etats-agrippe"):
			agrippes += 1
			assert_eq(gobelin.vitesse(), 0, "agrippé : vitesse 0")
			assert_eq(combat.deplacer(g, Vector2i(8, 10)), "")
			assert_false(gobelin.a_etat(&"etats-agrippe"), "la prise cesse à plus d'une case")
	# DD 8 + Force + maîtrise contre la meilleure sauvegarde du gobelin (Dex +2).
	assert_between(agrippes, 10, 28)


func test_bousculer_repousse_ou_met_a_terre() -> void:
	var pousses := 0
	var a_terre := 0
	for n in 30:
		var r := _duel(200 + n)
		var combat: Combat = r[0]
		var g: Combattant = r[1]
		var gobelin: Combattant = r[2]
		var option := "pousser" if n % 2 == 0 else "a_terre"
		assert_eq(combat.manoeuvre(g, &"capacites-bousculer", gobelin, option), "")
		if gobelin.case == Vector2i(12, 10):
			pousses += 1
		if gobelin.a_etat(&"etats-a-terre"):
			a_terre += 1
	assert_gt(pousses, 0, "repoussé d'une case")
	assert_gt(a_terre, 0, "mis à terre")


func test_aider_donne_l_avantage_au_prochain_allie_une_fois() -> void:
	var g := Combattant.depuis_personnage(_heros(), catalogue, reglages)
	var m := Combattant.depuis_personnage(_heros("classes-magicien", 7), catalogue, reglages)
	m.id = "allie"
	var gobelin := _monstres("monstres-gobelin", 1)[0]
	g.case = Vector2i(10, 10)
	m.case = Vector2i(12, 10)
	gobelin.case = Vector2i(11, 10)
	var combat := _combat_place([g, m, gobelin] as Array[Combattant], 3)
	_tour_de(combat, g)
	var attaque := m.attaques_au_contact()[0] if not m.attaques_au_contact().is_empty() else m.attaques[0]
	var sans := combat.chance_de_toucher(m, gobelin, attaque)
	assert_eq(combat.manoeuvre(g, &"capacites-aider", gobelin), "")
	assert_gt(combat.chance_de_toucher(m, gobelin, attaque), sans, "avantage pour l'allié")
	assert_eq(combat.chance_de_toucher(g, gobelin, g.attaques[0]), combat.chance_de_toucher(g, gobelin, g.attaques[0]),
		"pas pour l'aidant lui-même")
	_tour_de(combat, m)
	assert_eq(combat.attaquer(m, gobelin, m.attaques.find(attaque)), "")
	assert_eq(combat.chance_de_toucher(m, gobelin, attaque), sans, "l'aide ne sert qu'une fois")
