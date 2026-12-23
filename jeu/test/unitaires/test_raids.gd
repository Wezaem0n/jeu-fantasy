extends GutTest
## Les raids sur la ville (raids_v1.json et lieux_et_raids_v1 de [05], partie 2) : cas de
## test de [05] et R24 à R27.

const SEED := 4242

var catalogue: Catalogue
var cas: Array = []


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	var lu: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://test/donnees/raids_v1_tests.json"))
	cas = lu if lu is Array else []


func _partie(nomade := false) -> Partie:
	var l := Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	l.nomade = nomade
	var partie := Partie.lancer(l, catalogue)
	# Les raids sont codés mais éteints dans regles.json : on les allume pour les tester.
	(partie.reglages._donnees["raids"] as Dictionary)["actif"] = true
	return partie


func test_les_cas_de_05() -> void:
	var partie := _partie()
	assert_gt(cas.size(), 20, "les 23 cas de raids_v1.json")
	for c: Dictionary in cas:
		match str(c["fn"]):
			"puissance_ref":
				assert_almost_eq(Raids.puissance_ref(int(c["jour"])), float(c["attendu"]), 0.1, "P(%d)" % int(c["jour"]))
			"chance_raid":
				assert_almost_eq(Raids.chance_raid(partie, int(c["tresor"])), float(c["attendu"]), 0.0001)
			"p_victoire":
				assert_almost_eq(Raids.p_victoire(partie, float(c["r"])), float(c["attendu"]), 0.0001)
			"defense_calculee":
				var mult := float(partie.reglages.valeur("raids.murs", {})[str(c["murs"])])
				var r := (float(c["compagnons"]) + float(c["soldats"]) * mult) / float(c["raid"])
				assert_almost_eq(r, float(c["attendu_r"]), 0.0001)
				assert_almost_eq(Raids.p_victoire(partie, r), float(c["attendu_p"]), 0.0001)
			"raid_perdu_or":
				assert_eq(Raids.or_perdu(partie, float(c["raid"]), int(c["tresor"])), int(c["attendu"]))


func test_r24_milice_et_palissade() -> void:
	var partie := _partie()
	partie.ville.habitants = 200
	partie.ville.batiments.append({"id": &"batiments-palissade", "case": Ville.SANS_CASE})
	assert_eq(Raids.milice(partie), 500)
	assert_almost_eq(Raids.defense(partie), 1000.0, 0.001)
	assert_almost_eq(Raids.p_victoire(partie, Raids.defense(partie) / 500.0), 0.8218, 0.0001)


## Un raid posé à la main : les groupes errants les plus proches.
func _raid(partie: Partie) -> void:
	partie.tresor_pc = 60000 * 100
	for mois in range(1, 40):
		Raids.fin_de_mois(partie, mois)
		if not partie.raid.is_empty():
			return


func test_tirage_du_mois_et_masse_aux_portes() -> void:
	var partie := _partie()
	_raid(partie)
	assert_false(partie.raid.is_empty(), "avec 60 000 po, un raid finit par venir")
	var masse := Vector2i(int(partie.raid["case"][0]), int(partie.raid["case"][1]))
	assert_eq(CarteMonde.distance(masse, partie.ville.case_ville), 2)
	for gid: int in partie.raid["groupes"]:
		var g: Dictionary = partie.population().groupes[gid]
		assert_eq(g["case"], masse)
		assert_false(Population.est_errant(g), "le raid ne rôde plus")
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte(), "raid sauvegardé")
	assert_eq(relue.raid, partie.raid)


func test_tribut_le_raid_repart() -> void:
	var partie := _partie()
	_raid(partie)
	partie.position = partie.ville.case_ville
	var tribut := Raids.tribut_po(partie)
	var tresor := partie.tresor_pc
	assert_eq(partie.executer(OrdrePayerTribut.new()), "")
	assert_eq(tresor - partie.tresor_pc, tribut * 100)
	assert_true(partie.raid.is_empty())
	assert_eq(str(partie.raids_historique.back()["issue"]), "tribut")


func test_defense_calculee_sans_heros_en_ville() -> void:
	var partie := _partie()
	_raid(partie)
	partie.position = partie.ville.case_ville + Vector2i(5, 0)
	var habitants := partie.ville.habitants
	Raids.aube(partie, int(partie.raid["arrivee"]))
	assert_true(partie.raid.is_empty(), "le raid est réglé à l'arrivée")
	var h: Dictionary = partie.raids_historique.back()
	assert_true(str(h["issue"]) in ["repousse", "perdu"])
	if h["issue"] == "perdu":
		assert_true(partie.ville.habitants <= habitants)
		assert_eq(partie.ville.pillage_jours, 30)


func test_un_heros_en_ville_le_combat_se_joue() -> void:
	var partie := _partie()
	_raid(partie)
	partie.position = partie.ville.case_ville
	Raids.aube(partie, int(partie.raid["arrivee"]))
	assert_true(bool(partie.raid["en_ville"]))
	assert_eq(partie.rencontre_en_attente, int(Raids.groupes_debout(partie)[0]))
	for gid: int in Raids.groupes_debout(partie):
		var g: Dictionary = partie.population().groupes[gid]
		for m: StringName in (g["membres"] as Dictionary).keys():
			partie.population().retirer(gid, m, 99)
		partie.noter_combat(gid, "victoire")
	assert_true(partie.raid.is_empty())
	assert_eq(str(partie.raids_historique.back()["issue"]), "repousse")


func test_r25_ville_rasee_si_r_sous_un_quart() -> void:
	var partie := _partie()
	_raid(partie)
	Raids.perdre(partie, 500.0, 0.2)
	assert_false(partie.villes.has(Partie.VILLE_DE_DEPART), "perdre_ville")
	assert_false(partie.est_terminee(), "la partie continue tant qu'un héros vit")


func test_r26_deux_raids_perdus_en_30_jours() -> void:
	var partie := _partie()
	partie.raids_historique.append({"jour": 300, "issue": "perdu", "source": "", "points": 0})
	partie.horloge.jour = 320
	_raid(partie)
	Raids.perdre(partie, 100.0, 1.0)
	assert_false(partie.villes.has(Partie.VILLE_DE_DEPART))


func test_r26_un_seul_raid_perdu_pille_sans_raser() -> void:
	var partie := _partie()
	partie.tresor_pc = 1000 * 100
	_raid(partie)
	partie.tresor_pc = 1000 * 100
	var bois := int(partie.ville.stocks["bois"])
	var pris := Raids.or_perdu(partie, 100.0, 1000)
	assert_eq(pris, 460, "400 po + 10 % des 600 qui restent")
	Raids.perdre(partie, 100.0, 1.0)
	assert_true(partie.villes.has(Partie.VILLE_DE_DEPART))
	assert_eq(partie.tresor_pc, (1000 - pris) * 100)
	assert_eq(int(partie.ville.stocks["bois"]), bois - floori(bois * 0.1))


func test_r27_nomade_pas_de_raid() -> void:
	var partie := _partie(true)
	partie.tresor_pc = 60000 * 100
	for mois in range(1, 40):
		Raids.fin_de_mois(partie, mois)
	assert_true(partie.raid.is_empty())


func test_eteints_par_defaut() -> void:
	var l := Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	var partie := Partie.lancer(l, catalogue)
	partie.tresor_pc = 60000 * 100
	for mois in range(1, 40):
		Raids.fin_de_mois(partie, mois)
	assert_true(partie.raid.is_empty(), "regles.json : raids.actif = false")
