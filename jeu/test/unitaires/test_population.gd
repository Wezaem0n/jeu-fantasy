extends GutTest
## Les groupes de monstres posés au début de la partie et les compteurs par espèce et par zone.

const SEED := 20261207
const CHEMIN := "user://tests_population/partie.sav"

var catalogue: Catalogue
var carte: CarteMonde
var population: Population


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	carte = CarteMonde.generer(SEED, catalogue, Reglages.charger())
	population = Population.creer(carte, catalogue, Reglages.charger())


func after_each() -> void:
	for suffixe in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(CHEMIN + suffixe):
			DirAccess.remove_absolute(CHEMIN + suffixe)


func test_difficulte_d_une_rencontre_selon_d_and_d() -> void:
	assert_eq(DifficulteRencontre.fp_en_nombre("1/4"), 0.25)
	assert_eq(DifficulteRencontre.xp_du_fp("1/4"), 50)
	assert_eq(DifficulteRencontre.multiplicateur(1, 4), 1.0)
	assert_eq(DifficulteRencontre.multiplicateur(4, 4), 2.0)
	assert_eq(DifficulteRencontre.multiplicateur(4, 1), 2.5, "petit groupe de héros : un cran au-dessus")
	var seuils := DifficulteRencontre.seuils_du_groupe(5.0, 4)
	assert_eq(seuils, [100.0, 200.0, 300.0, 400.0] as Array[float], "4 héros de niveau D&D 1")
	assert_eq(DifficulteRencontre.difficulte(250.0, seuils), DifficulteRencontre.MOYENNE)


func test_le_stock_de_chaque_anneau_est_pose() -> void:
	var stocks := [22, 60, 100, 150, 195, 240, 280, 325, 365, 410]
	var par_anneau := {}
	for groupe in population.groupes:
		var p := carte.anneau(groupe["case"])
		par_anneau[p] = int(par_anneau.get(p, 0)) + 1
		assert_eq(carte.zone_de(groupe["case"]), groupe["zone"])
	for p in range(1, 11):
		assert_between(int(par_anneau.get(p, 0)), stocks[p - 1] - 3, stocks[p - 1], "anneau %d" % p)


func test_le_compteur_est_la_somme_des_groupes() -> void:
	var zone: int = population.groupes[40]["zone"]
	var attendu := {}
	for groupe in population.groupes:
		if groupe["zone"] == zone:
			for id: StringName in groupe["membres"]:
				attendu[id] = int(attendu.get(id, 0)) + int(groupe["membres"][id])
	assert_eq(population.compteurs(zone), attendu)
	for id: StringName in attendu:
		assert_eq(population.compteur(zone, id), attendu[id])
		assert_eq(population.plafonds[zone][id], ceili(attendu[id] / 0.8), "départ à 80 % du plafond")
	var groupe: Dictionary = population.groupes_de_la_zone(zone)[0]
	var espece: StringName = (groupe["membres"] as Dictionary).keys()[0]
	var avant := population.compteur(zone, espece)
	var copie := Population.depuis_dict(population.vers_dict())
	copie.retirer(groupe["id"], espece, 1)
	assert_eq(copie.compteur(zone, espece), avant - 1, "un monstre tué est retiré pour de bon")


func test_rien_n_est_tire_du_neant() -> void:
	var especes_ok := 0
	var tailles_ok := 0
	for groupe in population.groupes:
		var zone: int = groupe["zone"]
		var dans_la_zone: Array = population.especes[zone]
		if (groupe["membres"] as Dictionary).keys().all(func(id: StringName) -> bool: return dans_la_zone.has(id)) \
				or CarteMonde.distance(groupe["case"], Vector2i.ZERO) <= 6:
			especes_ok += 1
		if Population.effectif(groupe) >= 1 and Population.effectif(groupe) <= 8:
			tailles_ok += 1
	assert_eq(especes_ok, population.groupes.size(), "chaque groupe est fait d'espèces de sa zone")
	assert_eq(tailles_ok, population.groupes.size(), "de 1 à 8 créatures")
	for zone: int in population.especes:
		assert_lte((population.especes[zone] as Array).size(), 8)


func test_deux_groupes_sur_trois_en_repaire() -> void:
	var en_repaire := population.groupes.filter(func(g: Dictionary) -> bool: return g["repaire"]).size()
	assert_almost_eq(float(en_repaire) / population.groupes.size(), 2.0 / 3.0, 0.04)
	for groupe in population.groupes:
		if groupe["repaire"]:
			assert_has(population.sites[groupe["zone"]], groupe["case"])


func test_autour_de_la_ville() -> void:
	var a_4_6 := 0
	var petits := 0
	for groupe in population.groupes:
		var d := CarteMonde.distance(groupe["case"], Vector2i.ZERO)
		var membres: Dictionary = groupe["membres"]
		assert_gte(d, 2, "aucun groupe à 1 case de la ville")
		if d <= 3:
			assert_eq(Population.effectif(groupe), 1, "une seule créature à 2 ou 3 cases")
			assert_lte(_fp(groupe, membres.keys()[0]), 0.25)
		if d < 4:
			assert_false(membres.has(Population.ARAIGNEE_GEANTE), "pas d'araignée géante à moins de 4 cases")
		if d >= 4 and d <= 6:
			a_4_6 += 1
			if membres.size() == 1 and Population.effectif(groupe) <= 3 and \
					_fp(groupe, membres.keys()[0]) <= 0.25:
				petits += 1
	assert_gte(petits * 2, a_4_6, "au moins un groupe sur deux reste petit de 4 à 6 cases")


func _fp(groupe: Dictionary, id: StringName) -> float:
	var biome := String(carte.biome(groupe["case"]))
	return float(Population.especes_des_biomes(catalogue)[biome][String(id)]["f"])


func test_les_variantes_de_05_sont_posees() -> void:
	var variantes := 0
	for groupe in population.groupes:
		for id: StringName in groupe["membres"]:
			if not Population.variante_de(id).is_empty():
				variantes += 1
				assert_true(catalogue.a(Population.fiche_de(id)), "la variante garde sa fiche")
	assert_gt(variantes, 0, "âges des dragons et profils de PNJ")
	var plaines: Dictionary = Population.especes_des_biomes(catalogue)["biomes-plaines-et-prairies"]
	assert_true(plaines.has("monstres-pnj-combattants-garde-bandit-chef-bandit-chevalier-#bandit"))


func test_meme_seed_meme_population() -> void:
	var autre := Population.creer(carte, catalogue, Reglages.charger())
	assert_eq(JSON.stringify(autre.vers_dict()), JSON.stringify(population.vers_dict()))


func test_la_population_suit_la_sauvegarde() -> void:
	var partie := Partie.lancer(Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	assert_false(partie.vers_dict().has("population"), "pas écrite tant qu'elle n'est pas posée")
	var groupe: Dictionary = partie.population().groupes[0]
	partie.population().retirer(groupe["id"], (groupe["membres"] as Dictionary).keys()[0], 1)
	assert_eq(Sauvegarde.ecrire(partie, CHEMIN), OK)
	var relue := Sauvegarde.lire(CHEMIN, catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())
	assert_eq(relue.population().compteurs(groupe["zone"]), partie.population().compteurs(groupe["zone"]))
