extends GutTest
## Les écrans Inventaire et Dons de palier : ils montrent l'état et donnent des ordres.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _textes(noeud: Node) -> Array[String]:
	var liste: Array[String] = []
	if noeud is Label:
		liste.append((noeud as Label).text)
	elif noeud is Button:
		liste.append((noeud as Button).text)
	for enfant in noeud.get_children():
		if not enfant.is_queued_for_deletion():
			liste.append_array(_textes(enfant))
	return liste


func test_inventaire() -> void:
	var partie := _partie()
	partie.changer_le_coffre("equipement-armures-intermediaires", "bon", 1)
	partie.deposer_butin(partie.position, [{"objet": "armes-cimeterre", "etat": "use", "nombre": 2}], 0, true)
	var ecran := EcranInventaire.new()
	add_child_autofree(ecran)
	ecran.ouvrir(partie)
	var textes := _textes(ecran)
	assert_has(textes, "Ce qu'Aldric porte")
	assert_has(textes, "Armure")
	assert_has(textes, "Dans le sac")
	assert_has(textes, ecran.ligne_de_charge(partie.groupe[0]))
	assert_has(textes, "Sac d'Aldric")
	assert_has(textes, "Au sol", "le butin au sol se choisit à droite")
	assert_has(textes, "Coffre de la ville")
	assert_has(textes, "19", "la défense d'Aldric, comme en combat")
	assert_eq(EcranInventaire._de("Mira"), "de Mira")
	# L'armure portée : son nom et « Ranger dans le sac ».
	ecran.choisir("porte", "armure")
	textes = _textes(ecran)
	assert_has(textes, "Cotte de mailles")
	assert_has(textes, "Armure, défense 16")
	assert_has(textes, "Ranger dans le sac")
	# Les rations du sac : leur nombre et ce qu'on peut en faire.
	ecran.choisir("sac", 1)
	textes = _textes(ecran)
	assert_has(textes, "10 × Ration (1 jour)", "rations de départ (Vivres)")
	assert_has(textes, "Laisser au sol")
	assert_has(textes, "Au coffre")
	ecran.choisir_source("coffre")
	ecran.choisir("coffre", 0)
	assert_has(_textes(ecran), "Chemise de mailles (bon)")
	ecran.choisir_source("sol")
	assert_has(_textes(ecran), "Butin au sol (à partager)")
	ecran.choisir("sol", 0)
	assert_has(_textes(ecran), "2 × Cimeterre (usé)")
	assert_has(_textes(ecran), "Prendre pour Aldric")
	assert_not_null(ecran.image_objet({"objet": "armes-epee-longue"}))
	assert_not_null(ecran.image_objet({"objet": "armes-cimeterre"}))
	assert_not_null(ecran.image_objet({"objet": "objet-inconnu"}), "une icône par défaut")
	var p := partie.groupe[0]
	assert_eq(ecran.donner(OrdreDeplacerObjet.new("sol", p.identifiant, "", "armes-cimeterre", "use", 2)), "")
	assert_eq(ecran.donner(OrdreEquiper.new(p.identifiant, "seconde_main", "", "armes-cimeterre", "use")),
		"La seconde main tient déjà : bouclier.", "le bouclier tient la seconde main")
	assert_eq(ecran.message, "La seconde main tient déjà : bouclier.")
	assert_eq(ecran.donner(OrdreEquiper.new(p.identifiant, "bouclier")), "")
	assert_eq(ecran.donner(OrdreEquiper.new(p.identifiant, "seconde_main", "", "armes-cimeterre", "use")), "")
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.attaques.size(), 2, "épée longue et cimeterre")
	assert_eq(ecran.nom_objet({"objet": "equipement-ration_1_jour", "etat": "neuf", "nombre": 3}), "3 × Ration (1 jour)")


func test_dons() -> void:
	var partie := _partie()
	var p := partie.groupe[0]
	var ecran := EcranDons.new()
	add_child_autofree(ecran)
	ecran.ouvrir(partie)
	assert_has(_textes(ecran), "Aucun don à choisir pour l'instant.")
	p.xp = Progression.xp_pour_niveau(10)
	Progression.appliquer(p, partie.hasard.seed_partie, catalogue)
	ecran.ouvrir(partie)
	assert_eq(ecran.a_choisir().size(), 1)
	var textes := _textes(ecran)
	assert_true(textes.any(func(t: String) -> bool: return t.contains("palier 10 « Novice »")))
	assert_true(textes.any(func(t: String) -> bool: return t.begins_with("+1 Dextérité")))
	assert_eq(ecran.options_du_don(DonsPalier.don("studieux")["don"]).size(), 18)
	assert_eq(ecran.choisir(p.identifiant, "studieux", "intelligence", "Perception"), "")
	assert_true(p.a_le_don("studieux"))
	assert_eq(ecran.a_choisir().size(), 0)
