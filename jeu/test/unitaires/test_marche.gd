extends GutTest
## Marcher sur la carte et rencontrer un groupe de monstres posé (étape 4 de [05]).

const SEED := 20261207

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


## Un chemin de case voisine en case voisine, en ligne droite.
static func _ligne(depart: Vector2i, arrivee: Vector2i) -> Array[Vector2i]:
	var chemin: Array[Vector2i] = []
	var n := CarteMonde.distance(depart, arrivee)
	var a := Vector3(depart.x, depart.y, -depart.x - depart.y)
	var b := Vector3(arrivee.x, arrivee.y, -arrivee.x - arrivee.y)
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n) + Vector3(1e-6, 2e-6, -3e-6)
		var r := Vector3(roundf(p.x), roundf(p.y), roundf(p.z))
		var d := (r - p).abs()
		if d.x > d.y and d.x > d.z:
			r.x = -r.y - r.z
		elif d.y > d.z:
			r.y = -r.x - r.z
		chemin.append(Vector2i(int(r.x), int(r.y)))
	return chemin


## Marche vers une case jusqu'à y arriver ou rencontrer un groupe.
func _marcher_vers(partie: Partie, cible: Vector2i) -> void:
	for essai in 12:
		if partie.position == cible or partie.rencontre_en_attente >= 0:
			return
		if partie.horloge.actions_restantes() == 0:
			assert_eq(partie.executer(OrdreFinirJournee.new()), "")
		assert_eq(partie.executer(OrdreMarcher.new(_ligne(partie.position, cible))), "")


func test_2_points_de_marche_par_action() -> void:
	var partie := _partie()
	var chemin := _ligne(Vector2i.ZERO, Vector2i(6, 0))
	var faits := OrdreMarcher.new(chemin).pas_faits(partie)
	var depense := 0
	for c in faits:
		depense += partie.monde().cout(c)
	assert_gt(faits.size(), 0)
	assert_true(depense <= 2, "2 points par action")
	var avant := partie.horloge.actions_jouees
	assert_eq(partie.executer(OrdreMarcher.new(chemin)), "")
	assert_eq(partie.horloge.actions_jouees, avant + 1)
	assert_eq(partie.position, faits.back())


func test_un_chemin_qui_saute_une_case_est_refuse() -> void:
	var partie := _partie()
	assert_string_contains(partie.executer(OrdreMarcher.new([Vector2i(2, 0)])), "voisine")
	assert_string_contains(partie.executer(OrdreMarcher.new([Vector2i(1, 0), Vector2i(3, 0)])), "voisine")
	assert_eq(partie.position, Vector2i.ZERO)


func test_rencontrer_un_groupe_et_le_combattre() -> void:
	var partie := _partie()
	var proche: Dictionary = partie.population().groupes[0]
	for g in partie.population().groupes:
		if CarteMonde.distance(g["case"], Vector2i.ZERO) < CarteMonde.distance(proche["case"], Vector2i.ZERO):
			proche = g
	assert_lte(CarteMonde.distance(proche["case"], Vector2i.ZERO), 6, "un groupe près de la ville")
	_marcher_vers(partie, proche["case"])
	assert_gte(partie.rencontre_en_attente, 0, "la marche s'arrête sur un groupe")
	var id := partie.rencontre_en_attente
	var cible: Dictionary = partie.population().groupes[id]
	assert_eq(cible["case"], partie.position)
	var zone: int = cible["zone"]
	var compteurs_avant := partie.population().compteurs(zone)
	var effectif_avant := Population.effectif(cible)
	var actions_avant := partie.horloge.actions_jouees
	var xp_avant := partie.heros_principal().xp
	var ordre := OrdreCombattre.contre_groupe(id)
	assert_eq(partie.executer(ordre), "")
	assert_eq(partie.horloge.actions_jouees, actions_avant, "le combat se joue dans l'action de la marche")
	assert_eq(partie.rencontre_en_attente, -1)
	var tues := effectif_avant - Population.effectif(cible)
	if ordre.bilan["issue"] == &"victoire":
		assert_eq(Population.effectif(cible), 0, "victoire : le groupe est vaincu")
		assert_gt(partie.heros_principal().xp, xp_avant)
	var total_avant := 0
	for e: StringName in compteurs_avant:
		total_avant += int(compteurs_avant[e])
	var total_apres := 0
	var apres := partie.population().compteurs(zone)
	for e: StringName in apres:
		total_apres += int(apres[e])
	assert_eq(total_avant - total_apres, tues, "le compteur de la zone baisse d'autant")
	# Rejouer le journal redonne la même partie, monstres tués compris.
	var rejouee := Partie.rejouer(partie.lancement, partie.journal_ordres, catalogue)
	assert_eq(rejouee.empreinte(), partie.empreinte())


func test_on_ne_combat_que_le_groupe_de_sa_case() -> void:
	var partie := _partie()
	var loin: Dictionary = partie.population().groupes[100]
	assert_string_contains(partie.executer(OrdreCombattre.contre_groupe(loin["id"])), "pas sur votre case")


func test_la_position_suit_la_sauvegarde() -> void:
	var partie := _partie()
	partie.executer(OrdreMarcher.new(_ligne(Vector2i.ZERO, Vector2i(0, 5))))
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.position, partie.position)
	assert_eq(relue.rencontre_en_attente, partie.rencontre_en_attente)


func test_les_points_restent_jusqu_au_crepuscule() -> void:
	var partie := _partie()
	partie.points_de_marche = 1
	var chemin := _ligne(Vector2i.ZERO, Vector2i(6, 0))
	var faits := OrdreMarcher.new(chemin).pas_faits(partie)
	var depense := 0
	for c in faits:
		depense += partie.monde().cout(c)
	assert_true(depense <= 3, "2 points de l'action + 1 qui restait")
	assert_eq(partie.executer(OrdreMarcher.new(chemin)), "")
	assert_eq(partie.points_de_marche, maxi(0, 3 - depense) if depense <= 3 else 0)
	partie.points_de_marche = 1
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_eq(partie.points_de_marche, 0, "perdus au crépuscule")


func test_le_pic_infranchissable_ne_se_traverse_pas_a_pied() -> void:
	var partie := _partie()
	for c: Vector2i in partie.monde().cases:
		if str(partie.monde().cases[c].get("type", "")) != "Pic infranchissable":
			continue
		for v in CarteMonde.voisines(c):
			if partie.monde().contient(v):
				partie.position = v
				assert_string_contains(partie.executer(OrdreMarcher.new([c])), "ne se traverse pas")
				return
	pending("pas de Pic sur cette carte")


## Case plus chère que les points de l'action : le groupe attend et garde ses points
## (Validé par Alexandre, option A de Q1 de [01]).
func test_une_case_trop_chere_fait_attendre_en_gardant_les_points() -> void:
	var partie := _partie()
	var d: Dictionary = partie.reglages._donnees.duplicate(true)
	(d["marche"] as Dictionary)["points_par_action"] = 1
	partie.reglages = Reglages.depuis_dict(d)
	assert_eq(OrdreMarcher.points_par_action(partie), 1)
	for c: Vector2i in partie.monde().cases:
		if partie.monde().cout(c) != 2 or not partie.population().groupes_sur(c).is_empty():
			continue
		for v in CarteMonde.voisines(c):
			if not partie.monde().contient(v) or partie.monde().cout(v) > 2:
				continue
			partie.position = v
			if not OrdreMarcher.new([c]).verifier(partie).is_empty():
				continue
			assert_eq(partie.executer(OrdreMarcher.new([c])), "")
			assert_eq(partie.position, v, "1 point < 2 : il attend")
			assert_eq(partie.points_de_marche, 1, "et garde son point")
			assert_eq(partie.horloge.actions_jouees, 1)
			assert_eq(partie.executer(OrdreMarcher.new([c])), "")
			assert_eq(partie.position, c, "1 + 1 = 2 : il entre")
			assert_eq(partie.points_de_marche, 0)
			return
	pending("pas de case de coût 2 sur cette carte")


## Le chemin cherché tout droit vers le but (A*) coûte autant que le meilleur de tous.
func test_le_chemin_tout_droit_n_est_jamais_plus_cher() -> void:
	var partie := _partie()
	for cible: Vector2i in [Vector2i(6, 0), Vector2i(-9, 4), Vector2i(3, 14), Vector2i(12, -20)]:
		var large := OrdreMarcher.cases_atteignables(partie, 1000000)
		var chemin := OrdreMarcher.chemin_vers(partie, cible)
		assert_eq(chemin.is_empty(), not large.has(cible) or cible == partie.position, str(cible))
		if chemin.is_empty():
			continue
		assert_eq(chemin[-1], cible)
		var cout := 0
		var precedente := partie.position
		for c in chemin:
			assert_eq(CarteMonde.distance(precedente, c), 1, "cases voisines")
			cout += partie.monde().cout(c)
			precedente = c
		assert_eq(cout, int(large[cible]["cout"]), "coût vers %s" % cible)
