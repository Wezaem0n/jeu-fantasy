extends GutTest
## Combats de test de [02] (combats_test_v1.json) rejoués par le moteur du jeu. Le banc complet
## (33 cas, 1000 tirages) tourne hors de la suite avec outils/calibrer_combats_cli.gd ; ici,
## les cas J1 qui servent de garde-fou, avec peu de tirages et la tolérance élargie en conséquence.
## (T24 en est sorti : Implacable et la Charge des recettes de [02] font perdre le guerrier plus souvent.)

const TIRAGES := 60
const CAS_GARDE_FOU := ["T01", "T02", "T03", "T33"]

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func _cas(id: String) -> Dictionary:
	for un_cas: Dictionary in CalibrageCombats.cas():
		if str(un_cas.get("id")) == id:
			return un_cas
	return {}


func test_les_33_cas_et_leurs_fiches() -> void:
	var tous := CalibrageCombats.cas()
	assert_eq(tous.size(), 33)
	var absentes: Array = []
	for un_cas: Dictionary in tous:
		for ennemi: Dictionary in un_cas.get("ennemis", []):
			if not catalogue.a(StringName(CalibrageCombats.fiche_ennemi(ennemi))):
				absentes.append(CalibrageCombats.fiche_ennemi(ennemi))
	assert_eq(absentes, [], "toutes les fiches des ennemis existent")


func test_heros_comme_la_reference() -> void:
	# Guerrier D&D 1 de sim_combat.py : 12 PV, CA 19 (style Défense), +5, 1d8 + 3 (+2 Duel).
	var g := CalibrageCombats.heros_du_cas({"groupe": [{"classe": "Guerrier", "niveau_de_jeu": 1}]}, catalogue)
	var c := Combattant.depuis_personnage(g[0], catalogue, reglages)
	assert_eq(c.pv_max, 12)
	assert_eq(c.attaques[0]["bonus"], 5)
	# Magicien : Armure du mage lancée avant le combat, CA 14 ou plus.
	g = CalibrageCombats.heros_du_cas({"groupe": [{"classe": "Magicien", "niveau_de_jeu": 1}]}, catalogue)
	c = Combattant.depuis_personnage(g[0], catalogue, reglages)
	assert_gte(c.ca(), 14)
	assert_eq(c.pv_max, 8)


func test_meme_graine_meme_resultat() -> void:
	var a := CalibrageCombats.jouer(_cas("T01"), catalogue, reglages, 8)
	var b := CalibrageCombats.jouer(_cas("T01"), catalogue, reglages, 8)
	assert_eq(a, b)
	assert_almost_eq(float(a["victoire"]) + float(a["defaite"]) + float(a["nul"]), 1.0, 0.0001)


func test_cas_j1_dans_la_tolerance() -> void:
	for id: String in CAS_GARDE_FOU:
		var un_cas := _cas(id)
		var resultat := CalibrageCombats.jouer(un_cas, catalogue, reglages, TIRAGES)
		assert_true(CalibrageCombats.victoire_dans_la_tolerance(un_cas, resultat),
			"%s : %.2f de victoires, %.3f attendu" % [id, resultat["victoire"], (un_cas["attendu"] as Dictionary)["victoire"]])
