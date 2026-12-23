extends GutTest
## Maîtrise des armes (bottes d'arme du SRD 5.2, D&D 2024 ; recette de [02], table de regles.json).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(classe: String = "classes-guerrier") -> Partie:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Brune", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p: Personnage = partie.groupe[0]
	p.caracteristiques["force"] = 16
	return partie


func _combat(partie: Partie, monstres: int = 1) -> Combat:
	var combat := Combat.preparer(GrilleCarree.new(20, 20), partie.groupe, [{"fiche": "monstres-gobelin", "nombre": monstres}],
		Hasard.flux(5, "combat", [1]), catalogue, partie.reglages)
	var h := combat.heros()[0]
	h.case = Vector2i(5, 5)
	var x := 6
	for c in _gobelins(combat):
		c.case = Vector2i(x, 5) if x == 6 else Vector2i(6, 6)
		c.pv = 500
		c.pv_max = 500
		x += 1
	return combat


func _gobelins(combat: Combat) -> Array[Combattant]:
	var liste: Array[Combattant] = []
	for c in combat.combattants:
		if c.camp == Combattant.MONSTRES:
			liste.append(c)
	return liste


func _coup(botte: String, bonus: int = 40) -> Dictionary:
	return {"nom": "Arme", "bonus": bonus, "des": Vector3i(1, 8, 3), "portee": 1, "type": "tranchant",
		"qualite": "ordinaire", "arme": true, "carac": "force", "botte": botte, "dd_botte": 60}


func test_bottes_des_armes_en_main() -> void:
	var partie := _partie()
	var c := Combattant.depuis_personnage(partie.groupe[0], catalogue, partie.reglages)
	assert_eq(c.attaques[0]["nom"], "Épée longue")
	assert_eq(c.attaques[0]["botte"], "sape")
	assert_eq(c.attaques[0]["dd_botte"], 8 + 3 + 2, "8 + Force + maîtrise")
	var r := _partie("classes-roublard")
	var cr := Combattant.depuis_personnage(r.groupe[0], catalogue, r.reglages)
	assert_eq(cr.attaques[0]["botte"], "vexation", "arc court")
	var m := _partie("classes-magicien")
	for attaque: Dictionary in Combattant.depuis_personnage(m.groupe[0], catalogue, m.reglages).attaques:
		assert_false(attaque.has("botte"), "le magicien n'a pas la maîtrise des armes")
	var combat := _combat(partie)
	assert_false(_gobelins(combat)[0].attaques[0].has("botte"))


func test_sape_et_vexation() -> void:
	var combat := _combat(_partie())
	var h := combat.heros()[0]
	var g := _gobelins(combat)[0]
	var attaque_g: Dictionary = g.attaques[0]
	var sans := combat._avantage(g, h, attaque_g)
	combat._resoudre_attaque(h, g, _coup("sape"))
	assert_eq(combat._avantage(g, h, attaque_g), sans - 1, "Sape : désavantage à sa prochaine attaque")
	combat._resoudre_attaque(g, h, attaque_g)
	assert_eq(combat._avantage(g, h, attaque_g), sans, "une seule attaque")
	var avant := combat._avantage(h, g, _coup(""))
	combat._resoudre_attaque(h, g, _coup("vexation"))
	assert_eq(combat._avantage(h, g, _coup("")), avant + 1, "Vexation : avantage contre lui")
	combat._resoudre_attaque(h, g, _coup(""))
	assert_eq(combat._avantage(h, g, _coup("")), avant)
	# Vexation dure jusqu'à la fin de son prochain tour, pas seulement du tour en cours.
	combat._resoudre_attaque(h, g, _coup("vexation"))
	combat._expirer(h, "fin_tour")
	assert_true(g.a_modificateur("vexe_par", h.id))
	combat.round += 1
	combat._expirer(h, "fin_tour")
	assert_false(g.a_modificateur("vexe_par", h.id))


func test_ralentissement_renversement_poussee() -> void:
	var combat := _combat(_partie())
	var h := combat.heros()[0]
	var g := _gobelins(combat)[0]
	var vitesse := g.vitesse()
	combat._resoudre_attaque(h, g, _coup("ralentissement"))
	combat._resoudre_attaque(h, g, _coup("ralentissement"))
	assert_eq(g.vitesse(), vitesse - 2, "−3 m, sans cumul")
	combat._expirer(h, "debut_tour")
	assert_eq(g.vitesse(), vitesse)
	combat._resoudre_attaque(h, g, _coup("renversement"))
	assert_true(g.a_etat(&"etats-a-terre"), "DD 60 : renversé")
	g.etats.erase(&"etats-a-terre")
	combat._resoudre_attaque(h, g, _coup("poussee"))
	assert_eq(g.case, Vector2i(8, 5), "repoussé de 3 m")


func test_eraflure_et_enchainement() -> void:
	var combat := _combat(_partie(), 2)
	var h := combat.heros()[0]
	var g := _gobelins(combat)
	var pv := g[0].pv
	combat._resoudre_attaque(h, g[0], _coup("eraflure", -100))
	assert_eq(pv - g[0].pv, 3, "raté : la Force aux dégâts")
	pv = g[1].pv
	combat._resoudre_attaque(h, g[0], _coup("enchainement"))
	assert_lt(g[1].pv, pv, "Enchaînement : le second gobelin est frappé")
	pv = g[1].pv
	combat._resoudre_attaque(h, g[0], _coup("enchainement"))
	assert_eq(g[1].pv, pv, "une fois par tour")


func test_archerie_du_rodeur_au_niveau_dnd_2() -> void:
	var partie := _partie("classes-rodeur")
	var p: Personnage = partie.groupe[0]
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(c.attaques[0]["nom"], "Arc long")
	var bonus := int(c.attaques[0]["bonus"])
	assert_eq(c.attaques[0]["botte"], "ralentissement")
	p.niveau = 7
	c = Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(int(c.attaques[0]["bonus"]), bonus + 2, "Archerie : +2 à distance au niveau D&D 2")
