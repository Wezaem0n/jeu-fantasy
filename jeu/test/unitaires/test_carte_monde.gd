extends GutTest
## La carte du monde tirée de la seed (6.8) et ses zones de population.

const SEED := 20261207

var catalogue: Catalogue
var carte: CarteMonde


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	carte = CarteMonde.generer(SEED, catalogue, Reglages.charger())


func test_hexagone_de_rayon_60_et_10_anneaux() -> void:
	assert_eq(carte.cases.size(), 3 * 60 * 61 + 1)
	assert_eq(carte.anneau(Vector2i.ZERO), 0, "la ville de départ")
	assert_eq(carte.anneau(Vector2i(1, 0)), 1)
	assert_eq(carte.anneau(Vector2i(6, 0)), 1)
	assert_eq(carte.anneau(Vector2i(7, -7)), 2)
	assert_eq(carte.anneau(Vector2i(0, 60)), 10)
	assert_false(carte.contient(Vector2i(61, 0)))


func test_meme_seed_meme_carte_autre_seed_autre_carte() -> void:
	CarteMonde.vider_le_cache()
	var meme := CarteMonde.generer(SEED, catalogue, Reglages.charger())
	assert_ne(meme, carte, "recalculée, pas reprise du cache")
	assert_eq(meme.empreinte(), carte.empreinte())
	assert_ne(CarteMonde.generer(SEED + 1, catalogue, Reglages.charger()).empreinte(), carte.empreinte())


func test_les_biomes_viennent_des_fiches_biome_de_v1() -> void:
	var parts := {}
	for c: Dictionary in carte.cases.values():
		parts[c["biome"]] = parts.get(c["biome"], 0) + 1
	for biome: StringName in parts:
		assert_not_null(catalogue.fiche(biome))
	var total_parts := 0.0
	for fiche in carte.biomes:
		total_parts += float((fiche.valeur("generation") as Dictionary)["part_carte_pct"])
	assert_eq(carte.biomes.size(), 6, "les 6 biomes de V1")
	for fiche in carte.biomes:
		var biome := fiche.identifiant
		var attendu := float((fiche.valeur("generation") as Dictionary)["part_carte_pct"]) / total_parts
		assert_almost_eq(float(parts.get(biome, 0)) / carte.cases.size(), attendu, 0.03, "part de %s proche de sa fiche" % biome)


func test_chaque_case_a_un_type_de_sa_fiche() -> void:
	for case_axiale: Vector2i in [Vector2i.ZERO, Vector2i(10, -3), Vector2i(-40, 25)]:
		var c: Dictionary = carte.cases[case_axiale]
		var noms: Array = (catalogue.fiche(c["biome"]).valeur("cases") as Array).map(func(t: Dictionary) -> String: return t["nom"])
		assert_has(noms, c["type"])


func test_zones_de_meme_biome_et_meme_anneau_d_un_seul_tenant() -> void:
	var dans_une_zone := 0
	for zone: Dictionary in carte.zones:
		var cases_zone: Array = zone["cases"]
		assert_lte(cases_zone.size(), 40)
		dans_une_zone += cases_zone.size()
		var siennes := {}
		var ecarts := 0
		for case_axiale: Vector2i in cases_zone:
			siennes[case_axiale] = true
			if carte.biome(case_axiale) != zone["biome"] or carte.anneau(case_axiale) != zone["anneau"] \
					or carte.zone_de(case_axiale) != zone["numero"]:
				ecarts += 1
		assert_eq(ecarts, 0, "zone %d : même biome, même anneau" % zone["numero"])
		# D'un seul tenant : un parcours depuis la première case les atteint toutes.
		var atteintes := {cases_zone[0]: true}
		var file: Array = [cases_zone[0]]
		while not file.is_empty():
			for voisine in CarteMonde.voisines(file.pop_back()):
				if siennes.has(voisine) and not atteintes.has(voisine):
					atteintes[voisine] = true
					file.append(voisine)
		assert_eq(atteintes.size(), cases_zone.size(), "zone %d d'un seul tenant" % zone["numero"])
	assert_eq(dans_une_zone, carte.cases.size() - 1, "toutes les cases sauf la ville")
	assert_eq(carte.zone_de(Vector2i.ZERO), -1)


func test_peu_de_petites_zones() -> void:
	var cases_petites := 0
	for zone: Dictionary in carte.zones:
		if (zone["cases"] as Array).size() < 15:
			cases_petites += (zone["cases"] as Array).size()
			# Une petite zone est une région entière, ou un reste qui ferait passer
			# chacune de ses voisines de même région au-dessus de 40 cases.
			for case_axiale: Vector2i in zone["cases"]:
				for voisine in CarteMonde.voisines(case_axiale):
					if carte.contient(voisine) and carte.biome(voisine) == zone["biome"] \
							and carte.anneau(voisine) == zone["anneau"] and carte.zone_de(voisine) != zone["numero"]:
						var autre: Array = carte.zones[carte.zone_de(voisine)]["cases"]
						assert_gt(autre.size() + (zone["cases"] as Array).size(), 40)
	assert_lt(float(cases_petites) / carte.cases.size(), 0.05, "moins de 5 % des cases en petites zones")


func test_la_partie_donne_sa_carte() -> void:
	var partie := Partie.new(SEED, catalogue)
	assert_eq(partie.monde().empreinte(), carte.empreinte())
	assert_same(partie.monde(), partie.monde(), "calculée une seule fois")


func test_la_scene_de_carte_montre_la_carte_de_la_partie() -> void:
	var dessin: Carte = autofree(Carte.new())
	dessin.afficher_monde(carte, catalogue)
	assert_eq(dessin.case_de_depart(), Vector2i.ZERO, "le héros part de la ville")
	var compte := 0
	for case_axiale: Vector2i in [Vector2i(5, -2), Vector2i(-30, 11), Vector2i(17, 40)]:
		var case_dessin := GrilleHex.axial_vers_case(case_axiale)
		assert_true(dessin.case_existe(case_dessin))
		var type_fiche: Dictionary = (catalogue.fiche(carte.biome(case_axiale)).valeur("cases") as Array).filter(
			func(t: Dictionary) -> bool: return t["nom"] == carte.cases[case_axiale]["type"])[0]
		assert_eq(dessin.cout_pour_entrer(case_dessin), int(type_fiche["cout_deplacement"]), "coût de la fiche")
		compte += 1
	assert_eq(compte, 3)
	assert_eq(GrilleHex.case_vers_axial(GrilleHex.axial_vers_case(Vector2i(-7, -13))), Vector2i(-7, -13))


func test_des_rivieres_descendent_des_hauteurs_jusqu_a_un_exutoire() -> void:
	assert_gt(carte.rivieres.size(), 4, "une dizaine de rivières")
	for trace: Array in carte.rivieres:
		assert_gte(trace.size(), 8)
		assert_gte(float(carte.cases[trace[0]]["altitude"]), 0.8, "la source est sur une hauteur")
		for i in range(1, trace.size()):
			assert_eq(CarteMonde.distance(trace[i - 1], trace[i]), 1, "la rivière avance de case en case")
		var fin: Vector2i = trace.back()
		var au_bord := CarteMonde.distance(fin, Vector2i.ZERO) == carte.rayon
		var confluent := carte.riviere(fin) != carte.riviere(trace[0])
		assert_true(au_bord or confluent or Rivieres.est_aquatique(carte, fin),
			"elle finit au bord, dans un lac ou dans une autre rivière")


func test_traverser_une_riviere_coute_au_moins_2() -> void:
	var trace: Array = carte.rivieres[0]
	for case_axiale: Vector2i in trace.slice(0, trace.size() - 1):
		assert_gte(carte.cout(case_axiale), 2)


func test_villes_de_faction_loin_du_joueur_et_les_unes_des_autres() -> void:
	var e := carte.etablissements
	var villes := e.lieux.filter(func(l: Dictionary) -> bool: return l["genre"] in ["capitale", "ville"])
	assert_gt(villes.size(), 10)
	for ville: Dictionary in villes:
		var d := CarteMonde.distance(ville["case"], Vector2i.ZERO)
		assert_gte(d, 30 if ville["hostile"] else 18, "%s loin de la ville du joueur" % ville["id"])
		assert_false(Rivieres.est_aquatique(carte, ville["case"]), "pas dans l'eau")
		for autre: Dictionary in villes:
			if autre != ville:
				assert_gte(CarteMonde.distance(ville["case"], autre["case"]), 12)
	var royaume := e.villes_de("royaume_des_hommes")
	assert_eq(royaume.size(), 4, "villes_depart du Royaume des Hommes")
	for ville in royaume.slice(1):
		var d := CarteMonde.distance(ville["case"], royaume[0]["case"])
		assert_true(d >= 8 and d <= 20, "autres villes à 8 à 20 cases de la capitale")


func test_plaque_tournante_et_douze_villages() -> void:
	var e := carte.etablissements
	var plaques := e.lieux.filter(func(l: Dictionary) -> bool: return l["genre"] == "plaque_tournante")
	assert_eq(plaques.size(), 1)
	var d := CarteMonde.distance(plaques[0]["case"], Vector2i.ZERO)
	assert_true(d >= 8 and d <= 12, "à 8 à 12 cases de la ville du joueur")
	var villages := e.lieux.filter(func(l: Dictionary) -> bool: return l["genre"] in ["village", "plaque_tournante"])
	assert_eq(villages.size(), 12, "12 villages au départ, plaque tournante comprise")
	for v: Dictionary in villages:
		for lieu: Dictionary in e.lieux:
			if lieu != v:
				assert_gte(CarteMonde.distance(v["case"], lieu["case"]), 6)


func test_les_routes_partent_de_la_plaque_tournante_et_coutent_1() -> void:
	var e := carte.etablissements
	assert_gt(e.routes.size(), 0)
	var plaque: Vector2i = e.lieux.filter(func(l: Dictionary) -> bool: return l["genre"] == "plaque_tournante")[0]["case"]
	var vers_le_joueur := false
	for route: Array in e.routes:
		assert_eq(route[0], plaque)
		vers_le_joueur = vers_le_joueur or route.back() == Vector2i.ZERO
		for i in range(1, route.size()):
			assert_eq(CarteMonde.distance(route[i - 1], route[i]), 1)
		for c: Vector2i in route:
			assert_eq(carte.cout(c), 1, "une route (et un pont sur une rivière) coûte 1")
	assert_true(vers_le_joueur, "la plaque tournante est reliée à la ville du joueur")


func test_biomes_du_texte_des_fiches() -> void:
	assert_eq(Etablissements.biomes_du_texte("plaines, collines, rivières"),
		["plaines_et_prairies", "collines", "rivieres_et_lacs"] as Array[String])
	assert_eq(Etablissements.biomes_du_texte("forêts, marais"),
		["foret_temperee", "foret_ancienne_et_feerique", "marais"] as Array[String])
