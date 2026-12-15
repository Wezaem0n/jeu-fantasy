extends GutTest
## Marque du chasseur (recette de [02]) : posée en action bonus, gratuite avec Ennemi juré,
## +1d6 de force à chaque coup qui touche la cible marquée ; déplacée quand la cible tombe.
## Et l'allonge des monstres : une Massue à 3 cases est une attaque au contact.

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func _combat(classe: String, monstre: String, nombre: int = 2) -> Combat:
	var groupe := CalibrageCombats.heros_du_cas({"groupe": [{"classe": classe, "niveau_de_jeu": 1}]}, catalogue)
	var combat := Combat.preparer(GrilleCarree.new(30, 30), groupe, [{"fiche": monstre, "nombre": nombre}],
		Hasard.flux(3, "marque", [1]), catalogue, reglages, 12)
	combat.commencer()
	return combat


func test_marque_du_chasseur_avec_ennemi_jure() -> void:
	var combat := _combat("Rôdeur", "monstres-gobelin")
	var rodeur := combat.heros()[0]
	var gobelins := combat.combattants.filter(func(c: Combattant) -> bool: return c.camp == Combattant.MONSTRES)
	combat.index_tour = combat.ordre.find(rodeur)
	rodeur.actions_bonus = 1
	var mana := rodeur.mana
	combat._ia_marquer(rodeur, gobelins, true)
	assert_eq(str(rodeur.marque.get("origine", "")), "sorts-marque-du-chasseur")
	assert_eq(rodeur.mana, mana, "Ennemi juré : sans mana")
	assert_eq(rodeur.ressources["capacites-ennemi-jure"], 1)
	assert_eq(rodeur.actions_bonus, 0)
	var marque := combat._par_id(str(rodeur.marque["cible"]))
	marque.pv = 500
	marque.pv_max = 500
	var en_plus := false
	for i in 30:
		var avant := marque.pv
		var resultat := combat._resoudre_attaque(rodeur, marque, rodeur.attaques[0].merged({"bonus": 40}))
		if resultat["touche"] and avant - marque.pv > (rodeur.attaques[0]["des"] as Vector3i).y + 3:
			en_plus = true
	assert_true(en_plus, "les dés de la marque s'ajoutent")
	# La cible tombe : la marque passe à une autre en action bonus, sans nouveau lancer.
	marque.pv = 0
	marque.mort = true
	rodeur.actions_bonus = 1
	combat._ia_marquer(rodeur, gobelins.filter(func(g: Combattant) -> bool: return not g.mort), true)
	assert_ne(str(rodeur.marque["cible"]), marque.id)
	assert_eq(rodeur.ressources["capacites-ennemi-jure"], 1, "déplacer la marque ne coûte rien")


func test_allonge_des_monstres() -> void:
	var geant := Combattant.depuis_monstre(catalogue.fiche(&"monstres-geant-de-pierre"), 1, catalogue)
	var massue: Dictionary = geant.attaques.filter(func(a: Dictionary) -> bool: return a["nom"] == "Gourdin de pierre")[0]
	assert_true(Combattant.est_au_contact(massue), "allonge 3 cases : au contact")
	assert_true(geant.attaques_au_contact().has(massue))
	assert_false(geant.attaques_a_distance().has(massue))
