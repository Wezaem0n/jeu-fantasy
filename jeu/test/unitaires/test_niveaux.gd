extends GutTest
## Le combat aux niveaux D&D 5 et 10 : Attaque supplémentaire, grimoire qui grandit,
## sorts à jet d'attaque, correctifs de [02] (Proposé, provisoire).

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func _partie(classe: String, niveau: int) -> Partie:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ilse", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	partie.heros_principal().niveau = niveau
	return partie


func test_correctifs_de_02() -> void:
	assert_eq(str(catalogue.fiche(&"sorts-eclair").valeur("forme_zone", "")), "ligne")
	assert_eq(str(catalogue.fiche(&"sorts-boule-de-feu").valeur("forme_zone", "")), "sphere")
	assert_eq(str(catalogue.fiche(&"sorts-cone-de-froid").valeur("forme_zone", "")), "cone")
	assert_false(str(catalogue.fiche(&"sorts-bouclier").valeur("effets", "")).begins_with("A_ECRIRE"), "les effets à écrire ne remplacent rien")


func test_attaque_supplementaire() -> void:
	assert_eq(Combattant.depuis_personnage(_partie("classes-guerrier", 1).heros_principal(), catalogue, reglages).attaques_par_action, 1)
	assert_eq(Combattant.depuis_personnage(_partie("classes-guerrier", 21).heros_principal(), catalogue, reglages).attaques_par_action, 2, "niveau D&D 5")
	assert_eq(Combattant.depuis_personnage(_partie("classes-guerrier", 51).heros_principal(), catalogue, reglages).attaques_par_action, 3, "niveau D&D 11")
	var partie := _partie("classes-guerrier", 21)
	var heros := Combattant.depuis_personnage(partie.heros_principal(), catalogue, reglages)
	heros.case = Vector2i(5, 5)
	var ogre := Combattant.depuis_monstre(catalogue.fiche(&"monstres-ogre"), 1, catalogue)
	ogre.case = Vector2i(5, 6)
	ogre.pv = 500
	var liste: Array[Combattant] = [heros, ogre]
	var combat := Combat.new(GrilleCarree.new(30, 30), liste, Hasard.flux(31, "combat", [1]), catalogue, reglages)
	combat.commencer()
	while combat.acteur() != heros:
		combat.finir_tour()
	ogre.case = Vector2i(5, 6)
	assert_eq(combat.attaquer(heros, ogre, 0), "")
	assert_eq(heros.actions, 0)
	assert_eq(heros.attaques_restantes, 1)
	assert_eq(combat.attaquer(heros, ogre, 0), "", "deuxième attaque de la même action")
	assert_string_contains(combat.attaquer(heros, ogre, 0), "Plus d'action")


func test_grimoire_du_magicien_au_rang_5() -> void:
	var p := _partie("classes-magicien", 21).heros_principal()
	var livre := Grimoire.grimoire(p, reglages)
	assert_true(livre.has("sorts-boule-de-feu") and livre.has("sorts-rayon-ardent"))
	assert_false(livre.has("sorts-cone-de-froid"), "niveau de sort 5 pas encore atteint")
	var prets := Grimoire.lancables(p, reglages)
	assert_eq(prets.size(), 9, "9 sorts préparés au rang 5")
	assert_true(prets.has("sorts-boule-de-feu"))
	assert_eq(Grimoire.grimoire(_partie("classes-magicien", 46).heros_principal(), reglages).has("sorts-cone-de-froid"), true, "rang 10")


func test_rayon_ardent_trois_rayons() -> void:
	var partie := _partie("classes-magicien", 21)
	var mage := Combattant.depuis_personnage(partie.heros_principal(), catalogue, reglages)
	mage.case = Vector2i(5, 5)
	var ogre := Combattant.depuis_monstre(catalogue.fiche(&"monstres-ogre"), 1, catalogue)
	ogre.case = Vector2i(5, 12)
	ogre.pv = 500
	var liste: Array[Combattant] = [mage, ogre]
	var combat := Combat.new(GrilleCarree.new(30, 30), liste, Hasard.flux(31, "combat", [2]), catalogue, reglages)
	combat.commencer()
	while combat.acteur() != mage:
		combat.finir_tour()
	ogre.case = Vector2i(5, 12)
	assert_eq(combat.lancer_sort(mage, &"sorts-rayon-ardent", ogre.case), "")
	var rayons := combat.journal.filter(func(l: String) -> bool: return l.contains("Rayon ardent")).size()
	assert_eq(rayons, 4, "le lancement, puis 3 rayons")


func test_combats_aux_rangs_5_et_10() -> void:
	for cas in [[21, "monstres-ogre", 2], [46, "monstres-ogre", 6]]:
		for classe in ["classes-guerrier", "classes-magicien"]:
			var partie := _partie(classe, cas[0])
			partie.heros_principal().pv_max = 10 * RegleReussite.niveau_dnd(cas[0]) + 10
			partie.heros_principal().pv = partie.heros_principal().pv_max
			var combat := Combat.preparer(GrilleCarree.new(30, 30), partie.groupe, [{"fiche": cas[1], "nombre": cas[2]}],
				Hasard.flux(31, "combat", [cas[0]]), catalogue, reglages, 12)
			assert_false(combat.jouer_jusqu_a_la_fin().is_empty(), "%s niveau %d : le combat se termine" % [classe, cas[0]])
			if classe == "classes-magicien":
				assert_true(combat.journal.any(func(l: String) -> bool: return l.contains(" lance ")), "le Magicien lance des sorts")
