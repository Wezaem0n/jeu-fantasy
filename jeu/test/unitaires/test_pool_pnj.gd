extends GutTest
## Le pool des PNJ aventuriers (Alexandre, 15 déc., Validé ; chiffres Proposés de [03] et [05]).

const SEED := 4242

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(SEED, {
		"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func test_depart_selon_les_lieux() -> void:
	var partie := _partie()
	var attendus := 0
	for lieu in PoolPnj.lieux(partie.monde()):
		attendus += int(PoolPnj.PAR_GENRE[str(lieu["genre"])])
	assert_gt(attendus, 0)
	assert_eq(partie.pnj_pool.size(), attendus, "1 par village, 2 à la plaque tournante, 3 par ville de faction")
	for e in partie.pnj_pool:
		assert_between(float(e["m"]), 0.5, 1.2)
		assert_eq(int(e["personnage"]["niveau"]), PoolPnj.niveau_pour(float(e["m"]), 1, partie.reglages))
	for c in partie.candidats_auberge:
		assert_true(c.has("m"), "les candidats du jour 1 ont aussi leur m")
	assert_eq(_partie().pnj_pool, partie.pnj_pool, "même seed, même pool")


func test_niveau_m_fois_niveau_normal() -> void:
	var r := Reglages.charger()
	assert_eq(PoolPnj.niveau_pour(1.0, 30, r), roundi(Auberge.niveau_normal(30, r)))
	assert_eq(PoolPnj.niveau_pour(0.5, 1, r), 1)


func test_le_mois_fait_monter_arriver_et_partir() -> void:
	var partie := _partie()
	var avant := partie.pnj_pool.size()
	var niveaux_avant: Array = partie.pnj_pool.map(func(e: Dictionary) -> int: return int(e["personnage"]["niveau"]))
	for jour in 30:
		partie.executer(OrdreFinirJournee.new())
	assert_gte(partie.pnj_pool.size(), avant - 3, "arrivées et plafond de 3 par lieu")
	var monte := false
	for i in mini(niveaux_avant.size(), partie.pnj_pool.size()):
		if int(partie.pnj_pool[i]["personnage"]["niveau"]) > int(niveaux_avant[i]):
			monte = true
	assert_true(monte, "au bout d'un mois, les PNJ montent avec le niveau normal")
	for lieu in PoolPnj.lieux(partie.monde()):
		assert_lte(partie.pnj_pool.filter(func(e: Dictionary) -> bool: return e["lieu"] == lieu["id"]).size(), 3)


func test_plafond_par_lieu_le_plus_ancien_part() -> void:
	var liste: Array[Dictionary] = []
	for i in 4:
		liste.append({"lieu": "x", "jour": 10 - i, "personnage": {}, "prime_po": 0})
	PoolPnj.limiter(liste, "x", 3)
	assert_eq(liste.size(), 3)
	assert_false(liste.any(func(e: Dictionary) -> bool: return e["jour"] == 7), "le plus ancien (jour 7) part")


func test_recruter_dans_un_lieu() -> void:
	var partie := _partie()
	var e: Dictionary = partie.pnj_pool[0]
	var lieu := PoolPnj.lieu_de(partie.monde(), str(e["lieu"]))
	partie.position = lieu["case"]
	partie.tresor_pc = 100000000
	var ici := PoolPnj.presents(partie.pnj_pool, partie.monde(), partie.position)
	assert_true(ici.has(e))
	var avant := partie.pnj_pool.size()
	assert_eq(partie.executer(OrdreRecruterCompagnon.new(ici.find(e), true)), "")
	assert_eq(partie.pnj_pool.size(), avant - 1)
	assert_eq(partie.groupe.size(), 2)
	partie.position = partie.ville.case_ville
	assert_ne(partie.executer(OrdreRecruterCompagnon.new(5, true)), "", "personne ici")


func test_l_auberge_attire_le_plus_proche() -> void:
	var partie := _partie()
	var candidats: Array[Dictionary] = []
	var pool := partie.pnj_pool.duplicate()
	var venu := PoolPnj.attirer_a_l_auberge(pool, candidats, partie.ville.case_ville, 8, partie.monde(), partie.reglages)
	if venu.is_empty():
		pending("aucun lieu à 40 cases de la ville pour cette seed")
		return
	assert_eq(candidats.size(), 1)
	assert_eq(venu["lieu"], "ville")
	assert_eq(pool.size(), partie.pnj_pool.size() - 1)


func test_le_pool_survit_a_la_sauvegarde() -> void:
	var partie := _partie()
	var relue := Partie.depuis_dict(partie.vers_dict(), catalogue)
	assert_eq(relue.pnj_pool, partie.pnj_pool)
	assert_eq(relue.empreinte(), partie.empreinte())
