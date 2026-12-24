extends GutTest
## Tests de l'importeur des fiches de l'app et du catalogue.

const EXPORT_MINI := "res://test/donnees/export_mini.json"
const SORTIE := "user://tests_import/"


func before_each() -> void:
	_vider(SORTIE)


func after_all() -> void:
	_vider(SORTIE)


func test_importe_seulement_les_fiches_v1() -> void:
	var rapport := ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	assert_eq(rapport.crees, 9)
	assert_eq(rapport.ignores, 3)
	assert_false(FileAccess.file_exists(SORTIE + "sorts/sorts-plus-tard.tres"))
	var loup := load(SORTIE + "monstres/monstres-loup.tres") as FicheData
	assert_eq(loup.nom, "Loup")
	assert_eq(loup.categorie, &"monstres")
	assert_eq(loup.valeur("groupe")["max"], 6)
	assert_eq(loup.catalogue["Statut"], "[SRD]")
	assert_typeof(loup.valeur("groupe")["min"], TYPE_INT, "les nombres ronds restent des entiers")


func test_un_monstre_cree_dans_l_app_est_importe() -> void:
	var rapport := ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	var chef := load(SORTIE + "monstres/monstres-chef-de-meute.tres") as FicheData
	assert_not_null(chef)
	assert_eq(chef.nom, "Chef de meute")
	assert_eq(chef.tri, "v1")
	assert_eq(chef.valeur("stats_combat")["pv_max"], 16)
	assert_eq(chef.catalogue["Variante de"], "monstres-loup")
	assert_false(FileAccess.file_exists(SORTIE + "monstres/monstres-plus-tard.tres"), "version patch : pas importé")
	assert_true(Array(rapport.avertissements).any(func(a: String) -> bool: return a.contains("ressource")))


func test_les_etats_des_sorts_prennent_l_id_de_l_app() -> void:
	var rapport := ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	var onde := load(SORTIE + "sorts/sorts-onde-de-choc.tres") as FicheData
	assert_eq(onde.valeur("etat_inflige"), "etats-a-terre")
	assert_eq((load(SORTIE + "sorts/sorts-amitie.tres") as FicheData).valeur("etat_inflige"), "etats-charme")
	assert_eq(rapport.erreurs.size(), 1)
	assert_string_contains(rapport.erreurs[0], "inexistant")


func test_un_etat_hors_v1_n_est_pas_suivi() -> void:
	# Comme Lenteur et Ralenti dans l'app : le sort garde son propre effet.
	var rapport := ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	var lenteur := load(SORTIE + "sorts/sorts-lenteur.tres") as FicheData
	assert_eq(lenteur.valeur("etat_inflige"), "")
	assert_true(Array(rapport.avertissements).any(func(a: String) -> bool: return a.contains("etats-ralenti")))


func test_un_nouvel_import_garde_les_reglages_du_jeu() -> void:
	ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	var chemin := SORTIE + "monstres/monstres-loup.tres"
	var loup := load(chemin) as FicheData
	loup.reglages_jeu = {"groupe": {"min": 3, "max": 5}}
	ResourceSaver.save(loup, chemin)
	var rapport := ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	assert_eq(rapport.mis_a_jour, 9)
	var relu := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheData
	assert_eq(relu.reglages_jeu["groupe"]["max"], 5)
	assert_eq(relu.valeur("groupe")["max"], 5, "le réglage du jeu passe avant la fiche")
	assert_eq(relu.fiche["groupe"]["max"], 6, "la fiche de l'app est à jour")


func test_une_fiche_retiree_de_l_export_est_signalee_pas_effacee() -> void:
	ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	var en_trop := FicheData.new()
	en_trop.identifiant = &"monstres-disparu"
	ResourceSaver.save(en_trop, SORTIE + "monstres/monstres-disparu.tres")
	var rapport := ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	assert_eq(rapport.orphelins.size(), 1)
	assert_true(FileAccess.file_exists(SORTIE + "monstres/monstres-disparu.tres"))


func test_le_catalogue_retrouve_les_fiches_par_id_et_par_categorie() -> void:
	ImporteurFiches.importer(EXPORT_MINI, SORTIE)
	var catalogue := Catalogue.depuis_dossier(SORTIE)
	assert_eq(catalogue.nombre(), 9)
	assert_eq(catalogue.fiche(&"etats-charme").nom, "Charmé")
	assert_null(catalogue.fiche(&"monstres-dragon"))
	var sorts := catalogue.categorie(&"sorts")
	assert_eq(sorts.map(func(f: FicheData) -> String: return String(f.identifiant)),
		["sorts-amitie", "sorts-lenteur", "sorts-mysterieux", "sorts-onde-de-choc"], "toujours dans le même ordre")
	assert_false(catalogue.fiche(&"monstres-sans-fiche").est_remplie())


func test_les_fiches_du_jeu_sont_a_jour_avec_l_export() -> void:
	# Les fiches rangées dans donnees/fiches doivent correspondre à l'export de l'app.
	var catalogue := Catalogue.depuis_dossier()
	assert_eq(catalogue.categorie(&"monstres").size(), 137, "avec les 36 variantes des groupes de la carte (variantes_rencontres.json), le chef de bande gobelin léger de [02], les 4 chefs orcs de l'histoire de la horde, les 12 monstres de FP 12 à 20 passés en V1 (D4) et le jeune dragon vert (correctif de [06]) et les 12 chefs du dragon, du nécromancien et du diable de [02]")
	assert_eq(catalogue.categorie(&"classes").size(), 6)
	assert_eq(catalogue.categorie(&"especes").size(), 6)
	assert_eq(catalogue.categorie(&"biomes").size(), 6)
	assert_eq(catalogue.categorie(&"sorts").size(), 237, "Maléfice compris (SRD 5.2.1)")
	for nom in ["monstres-loup", "monstres-gobelin", "monstres-ogre", "monstres-chef-de-bande-gobelin-leger", "classes-guerrier", "classes-magicien"]:
		assert_true(catalogue.a(StringName(nom)), nom)
	for sort in catalogue.categorie(&"sorts"):
		var etat := str(sort.valeur("etat_inflige", ""))
		if not etat.is_empty():
			assert_true(catalogue.a(StringName(etat)), "%s inflige %s" % [sort.identifiant, etat])
	# Les liens des recettes de combat de [02] mènent à des fiches importées.
	for monstre in catalogue.categorie(&"monstres"):
		for champ in ["capacites", "immunites_etats"]:
			for lien: Variant in monstre.valeur(champ, []):
				assert_true(catalogue.a(StringName(str(lien).get_slice("~", 0))), "%s : %s %s" % [monstre.identifiant, champ, lien])
	assert_eq(catalogue.fiche(&"monstres-loup").valeur("capacites"), ["capacites-tactique-de-meute", "capacites-renverse-a-la-touche"], "recette 2024 de [02]")


func _vider(dossier: String) -> void:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return
	for sous_dossier in acces.get_directories():
		_vider(dossier.path_join(sous_dossier))
	for fichier in acces.get_files():
		acces.remove(fichier)
	DirAccess.remove_absolute(dossier)
