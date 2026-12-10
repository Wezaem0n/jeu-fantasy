extends GutTest
## Étape 9 de [05] : une journée type de J1 (marché, gouverner, marche, combat, retour,
## changement de semaine et de mois) survit à la sauvegarde, au rejeu et au retour à l'aube.

const SEED := 20261207
const CHEMIN := "user://tests_j1/partie.sav"

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func after_each() -> void:
	var dossier := DirAccess.open(CHEMIN.get_base_dir())
	if dossier:
		for nom in dossier.get_files():
			DirAccess.remove_absolute(CHEMIN.get_base_dir().path_join(nom))


func _partie() -> Partie:
	var lancement := Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	lancement.mode_sauvegarde = &"recit"
	return Partie.lancer(lancement, catalogue)


## Un pas vers la cible par case voisine (la plus proche de la cible, la moins chère).
func _pas_vers(partie: Partie, cible: Vector2i) -> Array[Vector2i]:
	var chemin: Array[Vector2i] = []
	var ici := partie.position
	while ici != cible and chemin.size() < 3:
		var meilleure := ici
		for v in CarteMonde.voisines(ici):
			if partie.monde().contient(v) and CarteMonde.distance(v, cible) < CarteMonde.distance(meilleure, cible):
				meilleure = v
		ici = meilleure
		chemin.append(ici)
	return chemin


## Marche jusqu'à la cible ; combat chaque groupe rencontré en route.
func _aller(partie: Partie, cible: Vector2i) -> int:
	var combats := 0
	for essai in 40:
		if partie.est_terminee() or partie.position == cible or partie.heritier_a_creer():
			break
		if partie.rencontre_en_attente >= 0:
			assert_eq(partie.executer(OrdreCombattre.contre_groupe(partie.rencontre_en_attente)), "")
			combats += 1
			continue
		if partie.horloge.actions_restantes() == 0 or partie.groupe.all(func(p: Personnage) -> bool: return p.pv <= 0):
			assert_eq(partie.executer(OrdreFinirJournee.new()), "")
			continue
		assert_eq(partie.executer(OrdreMarcher.new(_pas_vers(partie, cible))), "")
	return combats


func test_une_partie_de_j1_survit_a_la_sauvegarde() -> void:
	var partie := _partie()
	SauvegardeContinue.brancher(partie, CHEMIN)
	# Au marché, puis gouverner.
	assert_eq(partie.executer(OrdreAcheter.new("equipement-torche", "neuf", 2)), "")
	assert_eq(partie.executer(OrdreAcheter.new("bois", "neuf", 3)), "")
	assert_eq(partie.executer(OrdreChangerImpots.new(&"bas")), "")
	assert_eq(partie.executer(OrdreConstruire.new(&"batiments-maison")), "")
	# La créature seule la plus proche (FP ≤ ¼ près de la ville), puis retour en ville.
	var proche: Dictionary = {}
	for g in partie.population().groupes:
		if Population.effectif(g) == 1 and (proche.is_empty()
				or CarteMonde.distance(g["case"], Vector2i.ZERO) < CarteMonde.distance(proche["case"], Vector2i.ZERO)):
			proche = g
	var combats := _aller(partie, proche["case"])
	if partie.rencontre_en_attente >= 0:
		assert_eq(partie.executer(OrdreCombattre.contre_groupe(partie.rencontre_en_attente)), "")
		combats += 1
	assert_gt(combats, 0, "au moins un combat")
	assert_false(partie.heritier_a_creer() or partie.est_terminee(), "seed choisie pour un héros qui revient")
	if partie.heros_principal() == null:
		return
	_aller(partie, partie.ville.case_ville)
	assert_eq(partie.position, partie.ville.case_ville)
	if partie.heros_principal():
		assert_eq(partie.executer(OrdreVendre.new("equipement-torche", "neuf", 1)), "")
	# Jusqu'au mois 2 : nouvelles semaines du marchand, mise à jour de la population.
	var mois := []
	partie.bus.ecouter(&"population_mise_a_jour", func(d: Dictionary) -> void: mois.append(d))
	while partie.horloge.jour < 32 and not partie.est_terminee():
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_eq(partie.horloge.jour, 32)
	assert_eq(mois.size(), 1, "un passage de mois")
	assert_eq(partie.marchand.semaine, 5)
	# Fichier, rejeu, aube.
	var lue := Sauvegarde.lire(CHEMIN, catalogue)
	assert_not_null(lue)
	assert_eq(lue.empreinte(), partie.empreinte(), "la sauvegarde continue redonne la partie")
	assert_eq(lue.ville.vers_dict(), partie.ville.vers_dict())
	assert_eq(lue.marchand.vers_dict(), partie.marchand.vers_dict())
	assert_eq(lue.population().vers_dict(), partie.population().vers_dict())
	assert_eq(lue.coffre, partie.coffre)
	var rejouee := Partie.rejouer(partie.lancement, partie.journal_ordres, catalogue)
	assert_eq(rejouee.empreinte(), partie.empreinte(), "même seed, mêmes ordres, même partie")
	var aubes := Sauvegarde.aubes_disponibles(CHEMIN)
	assert_eq(aubes, [30, 31, 32])
	var veille := Sauvegarde.revenir_a_l_aube(CHEMIN, 30, catalogue)
	assert_eq(veille.horloge.jour, 30)
	assert_eq(veille.horloge.mois(), 1)
	assert_eq(OrdreFinirJournee.new().verifier(veille), "")
	veille.executer(OrdreFinirJournee.new())
	veille.executer(OrdreFinirJournee.new())
	assert_eq(veille.population().vers_dict(), partie.population().vers_dict(), "le mois repasse de la même façon")
	assert_eq(veille.marchand.vers_dict(), partie.marchand.vers_dict())
