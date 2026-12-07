extends GutTest
## Le test de rencontre de nuit ([01] 1.4, cas 4).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(seed_partie: int) -> Partie:
	return Partie.lancer(Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


## Le groupe errant agressif le plus proche de la ville, ou {}.
func _errant_agressif(partie: Partie) -> Dictionary:
	var choisi: Dictionary = {}
	for g in partie.population().groupes:
		if g.has("site") or g["repaire"] or Population.effectif(g) == 0:
			continue
		var ids: Array = g["membres"].keys()
		if partie.agressivite(Population.fiche_de(ids[0])) < 50:
			continue
		if choisi.is_empty() or CarteMonde.distance(g["case"], Vector2i.ZERO) < CarteMonde.distance(choisi["case"], Vector2i.ZERO):
			choisi = g
	return choisi


func test_aucune_rencontre_en_ville() -> void:
	var partie := _partie(3)
	var nuits: Array = []
	partie.bus.ecouter(&"rencontre_de_nuit", func(d: Dictionary) -> void: nuits.append(d))
	for i in 10:
		partie.executer(OrdreFinirJournee.new())
	assert_eq(nuits.size(), 0)


func test_agressivite_selon_la_fiche_ou_le_type() -> void:
	var partie := _partie(3)
	assert_eq(partie.agressivite(&"monstres-loup"), 50, "champ Agressivité (%) de la fiche")
	assert_eq(partie.agressivite(&"monstres-gobelin"), 50, "gobelin : 50 % par la fiche (25 par type)")
	assert_eq(partie.agressivite(&"inconnu"), 0)


func test_un_groupe_errant_proche_peut_venir_la_nuit() -> void:
	var venus := 0
	var reperes := 0
	var combats := 0
	for s in range(1, 41):
		var partie := _partie(s)
		var g := _errant_agressif(partie)
		if g.is_empty():
			continue
		# Le héros campe à 1 case du groupe (posé là pour l'essai).
		for v in CarteMonde.voisines(g["case"]):
			if v != partie.ville.case_ville and partie.monde().contient(v):
				partie.position = v
				break
		var copie := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
		var nuits: Array = []
		var fins: Array = []
		partie.bus.ecouter(&"rencontre_de_nuit", func(d: Dictionary) -> void: nuits.append(d))
		partie.bus.ecouter(&"combat_fini", func(d: Dictionary) -> void: fins.append(d))
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")
		assert_eq(partie.horloge.jour, 2, "un combat de nuit ne coûte aucune action")
		venus += nuits.size()
		if not nuits.is_empty() and nuits[0]["repere"]:
			reperes += 1
			combats += fins.size()
			assert_eq(fins.size(), 1)
		else:
			assert_eq(fins.size(), 0)
		copie.executer(OrdreFinirJournee.new())
		assert_eq(copie.empreinte(), partie.empreinte(), "même seed, même nuit")
	assert_gt(venus, 0, "des groupes viennent")
	assert_lt(venus, 40, "pas toutes les nuits")
	assert_eq(combats, reperes)
	gut.p("Nuits avec un groupe qui vient : %d, camp repéré : %d" % [venus, reperes])
