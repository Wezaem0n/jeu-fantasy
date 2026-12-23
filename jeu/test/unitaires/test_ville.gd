extends GutTest
## La ville de départ de J1 : territoire, aube de la ville, chantiers (étapes 6 et 7 de [05]).

const SEED := 20261207

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _ferme(partie: Partie) -> Dictionary:
	return partie.ville.batiments.filter(func(b: Dictionary) -> bool: return b["id"] == &"batiments-ferme")[0]


func test_la_ville_de_depart_de_j1() -> void:
	var partie := _partie()
	var ville := partie.ville
	assert_eq(ville.niveau, &"campement")
	assert_eq(ville.habitants, 10)
	assert_eq(ville.logements(partie.reglages), 10, "2 maisons")
	assert_eq(ville.stocks["nourriture"], 100)
	assert_eq(ville.plafond_stock("nourriture", partie.reglages), 1000)
	assert_eq(ville.plafond_stock("bois", partie.reglages), 100)
	var ferme := _ferme(partie)
	assert_eq(CarteMonde.distance(ferme["case"], Vector2i.ZERO), 1, "la ferme est sur une case voisine")
	assert_eq(partie.tresor_pc, 50000)


func test_le_rendement_suit_la_valeur_de_la_case() -> void:
	var partie := _partie()
	for c in CarteMonde.voisines(Vector2i.ZERO):
		var fiche := catalogue.fiche(partie.monde().biome(c))
		var valeur := 2
		for t: Dictionary in fiche.valeur("cases", []):
			if t["nom"] == partie.monde().cases[c]["type"]:
				valeur = int(t["nourriture"])
		assert_eq(Ville.multiplicateur(c, "nourriture", partie.monde(), catalogue), 0.5 + 0.25 * valeur)


func test_le_deroule_des_10_premiers_jours() -> void:
	var partie := _partie()
	var mult := Ville.multiplicateur(_ferme(partie)["case"], "nourriture", partie.monde(), catalogue)
	assert_eq(partie.executer(OrdreConstruire.new(&"batiments-palissade")), "")
	assert_eq(partie.executer(OrdreConstruire.new(&"batiments-maison")), "", "les logements ne prennent pas de place de chantier")
	assert_string_contains(partie.executer(OrdreConstruire.new(&"batiments-sanctuaire")), "places de chantier")
	assert_eq(partie.tresor_pc, 35000)
	var tresor_avant := partie.tresor_pc
	partie.executer(OrdreFinirJournee.new())
	var bilan := partie.ville.dernier_bilan
	assert_eq(bilan["travailleurs"], 2, "2 à la ferme")
	if is_equal_approx(mult, 1.0):
		assert_eq(bilan["production"]["nourriture"], 20)
		assert_eq(partie.ville.stocks["nourriture"], 110, "+20 produites, −10 mangées")
	assert_eq(partie.tresor_pc - tresor_avant, 30, "+3 pa : 8 pa d'impôts, 5 pa d'entretien de la ferme")
	var habitants_par_jour: Array[int] = []
	for jour in range(2, 12):
		partie.executer(OrdreFinirJournee.new())
		habitants_par_jour.append(partie.ville.habitants)
		if partie.horloge.jour == 5:
			assert_eq(partie.ville.logements(partie.reglages), 10, "la maison n'est pas encore finie")
		if partie.horloge.jour == 6:
			assert_eq(partie.ville.logements(partie.reglages), 15, "jour 6 : la maison est finie")
	# habitants_par_jour[i] = habitants à l'aube du jour i + 3.
	assert_eq(habitants_par_jour.slice(3, 7), [10, 12, 14, 15] as Array[int], "5 habitants arrivent en 3 jours, 2 par jour")
	var bilan_final := partie.ville.dernier_bilan
	assert_eq(bilan_final["impots_pc"], (15 - int(bilan_final["travailleurs"])) * 10)
	if is_equal_approx(mult, 1.0):
		assert_eq(bilan_final["impots_pc"], 130, "les impôts montent à 13 pa")
	assert_eq(partie.horloge.jour, 12)
	assert_has(partie.ville.enclos, Vector2i.ZERO, "jour 11 : la palissade est finie")


func test_on_ne_pose_pas_n_importe_ou() -> void:
	var partie := _partie()
	var ferme := _ferme(partie)
	assert_string_contains(partie.executer(OrdreConstruire.new(&"batiments-camp-de-bucherons", Vector2i(5, 0))), "territoire")
	assert_ne(partie.executer(OrdreConstruire.new(&"batiments-cabane-de-chasseur", ferme["case"])), "")
	var raison := partie.ville.raison_case(&"batiments-cabane-de-chasseur", ferme["case"], partie.reglages, partie.monde(), partie.population())
	assert_true(raison.contains("déjà") or raison.contains("Il faut"), raison)


func test_gouverner_demande_d_etre_en_ville() -> void:
	var partie := _partie()
	partie.position = Vector2i(2, 0)
	assert_string_contains(partie.executer(OrdreConstruire.new(&"batiments-maison")), "dans sa ville")
	assert_string_contains(partie.executer(OrdreChangerImpots.new(&"bas")), "dans sa ville")
	partie.position = Vector2i.ZERO
	assert_eq(partie.executer(OrdreChangerImpots.new(&"bas")), "")
	partie.executer(OrdreFinirJournee.new())
	assert_eq(partie.ville.prosperite, 1.25, "impôts bas : prospérité ×1,25")
	assert_eq(partie.ville.dernier_bilan["impots_pc"], 8 * 5)


func test_famine_un_sur_dix_part() -> void:
	var partie := _partie()
	partie.ville.batiments = partie.ville.batiments.filter(func(b: Dictionary) -> bool: return b["id"] != &"batiments-ferme")
	partie.ville.stocks["nourriture"] = 0
	partie.executer(OrdreFinirJournee.new())
	assert_eq(partie.ville.habitants, 9, "10 non nourris : 1 part")


func test_la_ville_suit_la_sauvegarde() -> void:
	var partie := _partie()
	partie.executer(OrdreConstruire.new(&"batiments-maison"))
	partie.executer(OrdreFinirJournee.new())
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.ville.vers_dict(), partie.ville.vers_dict())
	assert_eq(relue.empreinte(), partie.empreinte())
	relue.executer(OrdreFinirJournee.new())
	partie.executer(OrdreFinirJournee.new())
	assert_eq(relue.empreinte(), partie.empreinte())


func test_la_ferme_de_depart_jamais_sur_l_eau_ni_sur_un_pic() -> void:
	var reglages := Reglages.charger()
	var exclus: Array = reglages.valeur("ville.types_de_case_exclus_du_repli", [])
	assert_eq(exclus, ["Ruisseau", "Pic infranchissable"])
	for seed_carte in [1, 2, 3, 4]:
		var carte := CarteMonde.generer(seed_carte, catalogue, reglages)
		var ville := Ville.de_depart(reglages, carte)
		for b in ville.batiments:
			if b["case"] != Ville.SANS_CASE:
				assert_false(exclus.has(carte.cases[b["case"]]["type"]), "seed %d : %s" % [seed_carte, b["id"]])


## Sans terrain qui convient, le refus dit lequel il faut au lieu de demander une case.
func test_un_batiment_sans_terrain_dit_ce_qu_il_faut() -> void:
	var partie := _partie()
	partie.tresor_pc = 1000000
	var ordre := OrdreConstruire.new(&"batiments-camp-de-bucherons")
	var libre := partie.ville.meilleure_case_libre(&"batiments-camp-de-bucherons", partie.reglages, partie.monde(), partie.population())
	if libre != Ville.SANS_CASE:
		assert_eq(ordre.verifier(partie), "Choisissez une case du territoire.")
		# Toutes les cases prises : plus aucune ne convient.
		for c in CarteMonde.cases_de_l_hexagone(partie.ville.rayon(partie.reglages)):
			partie.ville.batiments.append({"id": &"batiments-ferme", "case": c + partie.ville.case_ville})
	assert_string_contains(ordre.verifier(partie), "il faut : ")
	assert_string_contains(ordre.verifier(partie), "Forêt")
