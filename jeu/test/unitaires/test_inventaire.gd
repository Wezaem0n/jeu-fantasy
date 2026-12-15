extends GutTest
## L'inventaire de J1 (R11 de [03], Proposé (provisoire)) : équipement porté, sacs, coffre de la
## ville, butin au sol, charge et harmonisation.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(classe: String = "classes-guerrier") -> Partie:
	return Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


## Le héros, sans ses rations de départ (Vivres) : ces essais regardent les objets uniques.
func _heros(partie: Partie) -> Personnage:
	var p := partie.groupe[0]
	Inventaire.changer(p.sac, Vivres.RATION, "neuf", -Inventaire.combien(p.sac, Vivres.RATION, "neuf"))
	return p


func test_equipement_de_depart_et_combat() -> void:
	var partie := _partie()
	var p := _heros(partie)
	assert_eq(Inventaire.porte(p, "armure")["objet"], "equipement-armures-lourdes")
	assert_eq(Inventaire.porte(p, "bouclier")["objet"], "equipement-boucliers")
	assert_eq(Inventaire.porte(p, "main_principale")["objet"], "armes-epee-longue")
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.ca(), 19, "cotte de mailles 16 + bouclier 2 + style Défense (D&D 2024)")
	assert_eq(c.attaques.size(), 1)
	assert_eq(c.attaques[0]["nom"], "Épée longue")
	assert_false(c.sans_armure)
	var mage := Combattant.depuis_personnage(_heros(_partie("classes-magicien")), catalogue, partie.reglages)
	assert_true(mage.sans_armure, "le bâton seul laisse Armure de mage possible")
	assert_eq(mage.attaques[0]["nom"], "Bâton")


func test_le_coffre_le_sac_et_l_armure() -> void:
	var partie := _partie()
	var p := _heros(partie)
	partie.changer_le_coffre("equipement-armures-intermediaires", "bon", 1)
	assert_eq(partie.executer(OrdreDeplacerObjet.new("coffre", p.identifiant, "", "equipement-armures-intermediaires", "bon", 1)), "")
	assert_eq(partie.dans_le_coffre("equipement-armures-intermediaires", "bon"), 0)
	assert_eq(Inventaire.combien(p.sac, "equipement-armures-intermediaires", "bon"), 1)
	assert_eq(partie.executer(OrdreEquiper.new(p.identifiant, "armure", "", "equipement-armures-intermediaires", "bon")), "")
	assert_eq(Inventaire.porte(p, "armure")["objet"], "equipement-armures-intermediaires")
	assert_eq(Inventaire.porte(p, "armure")["etat"], "bon")
	assert_eq(Inventaire.places_prises(p, partie.reglages), 1, "la cotte de mailles est retournée au sac")
	var cotte: Dictionary = p.sac.filter(func(o: Dictionary) -> bool: return o["objet"] == "equipement-armures-lourdes")[0]
	var dex := p.modificateur("dexterite")
	assert_eq(Inventaire.ca(p, catalogue), 13 + mini(dex, 2) + 2, "intermédiaire : Dex 2 au plus, + bouclier")
	assert_ne(partie.executer(OrdreEquiper.new(p.identifiant, "bouclier", "", "equipement-armures-intermediaires", "bon")), "")
	assert_ne(partie.executer(OrdreEquiper.new(p.identifiant, "amulette", cotte["uid"])), "", "pas un emplacement d'armure")
	# Ranger, puis le coffre seulement en ville.
	assert_eq(partie.executer(OrdreEquiper.new(p.identifiant, "bouclier")), "")
	assert_true(Inventaire.porte(p, "bouclier").is_empty())
	partie.position += Vector2i(1, 0)
	assert_ne(partie.executer(OrdreDeplacerObjet.new(p.identifiant, "coffre", cotte["uid"])), "", "le coffre est en ville")


func test_arme_a_deux_mains() -> void:
	var partie := _partie()
	var p := _heros(partie)
	Inventaire.changer(p.sac, "armes-epee-a-deux-mains", "neuf", 1)
	assert_eq(partie.executer(OrdreEquiper.new(p.identifiant, "main_principale", "", "armes-epee-a-deux-mains", "neuf")), "")
	assert_true(Inventaire.porte(p, "bouclier").is_empty(), "le bouclier part au sac")
	var bouclier_uid := ""
	for o in p.sac:
		if o.get("objet") == "equipement-boucliers":
			bouclier_uid = o["uid"]
	assert_ne(bouclier_uid, "")
	assert_ne(partie.executer(OrdreEquiper.new(p.identifiant, "bouclier", bouclier_uid)), "", "deux mains prises")
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.ca(), 17, "cotte de mailles 16 + Défense")
	assert_eq(c.attaques[0]["nom"], "Épée à deux mains")


func test_mains_nues() -> void:
	var partie := _partie()
	var p := _heros(partie)
	assert_eq(partie.executer(OrdreEquiper.new(p.identifiant, "main_principale")), "")
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.attaques.size(), 1)
	assert_eq(c.attaques[0]["nom"], "Mains nues")


func test_pas_de_poids_un_sac_en_places() -> void:
	var partie := _partie()
	var p := _heros(partie)
	assert_eq(Inventaire.places_du_sac(p, partie.reglages), 20, "sac à dos de départ : 20 places")
	var avant := Inventaire.places_prises(p, partie.reglages)
	var avait := p.sac.any(func(o: Dictionary) -> bool: return o["objet"] == "equipement-ration_1_jour")
	Inventaire.changer(p.sac, "equipement-ration_1_jour", "neuf", 200)
	assert_eq(OrdreMarcher.points_par_action(partie), 2, "pas de poids : la charge ne ralentit pas")
	assert_eq(Inventaire.places_prises(p, partie.reglages), avant + (0 if avait else 1), "une pile = une place")
	p.sac = p.sac.filter(func(o: Dictionary) -> bool: return o["objet"] != "equipement-sac_a_dos")
	assert_eq(Inventaire.places_du_sac(p, partie.reglages), 6, "sans sac : 6 places")
	var trop: Array = []
	for i in 10:
		trop.append({"uid": "test-%d" % i, "objet": "armes-dague", "etat": "neuf"})
	assert_string_contains(Inventaire.raison_sac_plein(trop, p, catalogue, partie.reglages), "plein")
	assert_eq(Inventaire.raison_sac_plein([{"objet": "equipement-ration_1_jour", "etat": "neuf", "nombre": 5}], p, catalogue, partie.reglages), "",
		"une pile déjà là ne prend pas de place")


func test_butin_des_gobelins() -> void:
	var partie := _partie()
	var combat := Combat.preparer(GrilleCarree.new(20, 20), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": 2}],
		Hasard.flux(1, "combat", [1]), catalogue, partie.reglages)
	assert_eq(OrdreCombattre.butin(combat, catalogue), [])
	for c in combat.combattants:
		if c.camp == Combattant.MONSTRES:
			c.mort = true
	assert_eq(OrdreCombattre.butin(combat, catalogue), [
		{"objet": "armes-cimeterre", "etat": "use", "nombre": 2},
		{"objet": "armes-arc-court", "etat": "use", "nombre": 2}])


func test_partage_puis_ramasser_puis_perdu() -> void:
	var partie := _partie()
	var p := _heros(partie)
	partie.deposer_butin(partie.position, [{"objet": "armes-cimeterre", "etat": "use", "nombre": 2}], 150, true)
	assert_eq(partie.executer(OrdreDeplacerObjet.new("sol", p.identifiant, "", "armes-cimeterre", "use", 1)), "")
	assert_eq(Inventaire.combien(p.sac, "armes-cimeterre", "use"), 1)
	assert_eq(partie.executer(OrdreSeReposer.new(&"court")), "")
	assert_ne(partie.executer(OrdreDeplacerObjet.new("sol", p.identifiant, "", "armes-cimeterre", "use", 1)), "",
		"après une action, reprendre le butin demande Ramasser")
	var actions := partie.horloge.actions_restantes()
	var tresor := partie.tresor_pc
	assert_eq(partie.executer(OrdreRamasser.new(p.identifiant)), "")
	assert_eq(partie.horloge.actions_restantes(), actions - 1)
	assert_eq(partie.tresor_pc, tresor + 150)
	assert_eq(Inventaire.combien(p.sac, "armes-cimeterre", "use"), 2)
	assert_true(partie.butin_au_sol.is_empty())
	# Laissé au sol : effacé à l'aube du 30e jour.
	var uid: String = Inventaire.porte(p, "bouclier")["uid"]
	assert_eq(partie.executer(OrdreEquiper.new(p.identifiant, "bouclier")), "")
	assert_eq(partie.executer(OrdreDeplacerObjet.new(p.identifiant, "sol", uid)), "")
	assert_eq(partie.butin_au_sol.size(), 1)
	for i in 29:
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_eq(partie.butin_au_sol.size(), 1)
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_true(partie.butin_au_sol.is_empty())


func test_harmonisation() -> void:
	var partie := _partie()
	var p := _heros(partie)
	var magiques: Array[Dictionary] = []
	for i in 4:
		var o := Inventaire.nouvel_unique(partie.nouvel_uid(), "equipement-objets-magiques-classiques")
		o["harmonisation"] = true
		p.sac.append(o)
		magiques.append(o)
	assert_ne(partie.executer(OrdreSeReposer.new(&"court", {}).avec_harmonisation(p.identifiant, Inventaire.porte(p, "armure")["uid"])), "",
		"une armure ordinaire ne s'harmonise pas")
	for i in 3:
		assert_eq(partie.executer(OrdreSeReposer.new(&"court").avec_harmonisation(p.identifiant, magiques[i]["uid"])), "")
	assert_eq(p.harmonises.size(), 3)
	assert_ne(partie.executer(OrdreSeReposer.new(&"court").avec_harmonisation(p.identifiant, magiques[3]["uid"])), "", "3 au plus")
	assert_eq(partie.executer(OrdreDeplacerObjet.new(p.identifiant, "sol", magiques[0]["uid"])), "")
	assert_eq(p.harmonises.size(), 2, "l'objet laissé perd l'harmonisation")


func test_sauvegarde_et_rejeu() -> void:
	var partie := _partie()
	var p := _heros(partie)
	partie.changer_le_coffre("equipement-armures-legeres", "neuf", 1)
	assert_eq(partie.executer(OrdreDeplacerObjet.new("coffre", p.identifiant, "", "equipement-armures-legeres", "neuf", 1)), "")
	assert_eq(partie.executer(OrdreEquiper.new(p.identifiant, "armure", "", "equipement-armures-legeres", "neuf")), "")
	partie.deposer_butin(partie.position, [{"objet": "armes-dague", "etat": "use", "nombre": 3}], 0)
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())
	assert_eq(Inventaire.porte(relue.groupe[0], "armure")["objet"], "equipement-armures-legeres")
	assert_eq(relue.butin_au_sol[0]["objets"], [{"objet": "armes-dague", "etat": "use", "nombre": 3}])
	assert_eq(relue.nouvel_uid(), partie.nouvel_uid())
	# Rejeu : les mêmes ordres redonnent la même partie (uids compris).
	var jouee := _partie()
	var h := jouee.groupe[0]  # avec ses rations : le rejeu part du même lancement
	assert_eq(jouee.executer(OrdreEquiper.new(h.identifiant, "bouclier")), "")
	assert_eq(jouee.executer(OrdreEquiper.new(h.identifiant, "bouclier", h.sac[h.sac.size() - 1]["uid"])), "")
	assert_eq(jouee.executer(OrdreDeplacerObjet.new(h.identifiant, "sol", "", "", "neuf", 1)), "Il n'y en a pas assez.")
	var rejouee := Partie.rejouer(jouee.lancement, jouee.journal_ordres, catalogue)
	assert_eq(rejouee.empreinte(), jouee.empreinte())


func test_objets_de_l_app() -> void:
	assert_eq(int(catalogue.fiche(&"equipement-armures-intermediaires").valeur("ca")), 13)
	assert_eq(catalogue.fiche(&"equipement-armures-intermediaires").valeur("type_armure"), "intermediaire")
	assert_eq(Inventaire.nom_objet("equipement-armures-legeres", catalogue), "Armure de cuir")
	assert_eq(Inventaire.emplacements_pour(catalogue.fiche(&"equipement-boucliers")), ["bouclier"] as Array[String])
	assert_eq(Inventaire.emplacements_pour(catalogue.fiche(&"equipement-ration_1_jour")), [] as Array[String])
	assert_eq(Inventaire.emplacements_pour(catalogue.fiche(&"equipement-20_fleches")), ["munitions"] as Array[String])


func test_armures_de_05() -> void:
	var partie := _partie("classes-magicien")
	var p := _heros(partie)
	p.caracteristiques["force"] = 10
	p.caracteristiques["dexterite"] = 16
	Inventaire.changer(p.sac, "equipement-harnois", "neuf", 1)
	Inventaire.changer(p.sac, "equipement-armure_de_cuir_cloute", "neuf", 1)
	var base := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(partie.executer(OrdreEquiper.new(p.identifiant, "armure", "", "equipement-harnois", "neuf")), "")
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.ca(), 18, "harnois : CA 18, sans Dex")
	assert_eq(c.vitesse_base, base.vitesse_base - 2, "Force 10 sous un harnois (Force 15) : −3 m")
	assert_eq(c.malus_discretion, -5)
	assert_eq(partie.executer(OrdreEquiper.new(p.identifiant, "armure", "", "equipement-armure_de_cuir_cloute", "neuf")), "")
	c = Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.ca(), 12 + 3, "cuir clouté : CA 12 + Dex complète")
	assert_eq(c.vitesse_base, base.vitesse_base)
	assert_eq(c.malus_discretion, 0)
	assert_eq(Inventaire.nom_objet("equipement-harnois", catalogue), "Harnois")
