class_name GenerateurPlan
extends RefCounted
## Le plan de combat d'une case de la carte ([02], table de décor de J1 ; Proposé,
## densités Proposé (provisoire)s). Chaque élément couvre la part donnée des cases du plan, posé en
## amas (bouquets d'arbres, plaques de broussailles). Le plan vient de la seed et de la
## case (flux « plan ») : même case, même plan, sans rien sauvegarder.
## Les zones de déploiement (lignes des deux camps) restent libres d'obstacles qui
## bloquent, et un chemin libre relie toujours les deux camps.

const DOMAINE: String = "plan"
## Les lignes des camps (GrilleCarree.cases_de_depart) : héros en 3, monstres en 3 + écart.
const LIGNES_HEROS := [2, 3, 4]


## Le type de décrit par [02] pour ce type de case (ou son repli).
static func recette(type_case: String, reglages: Reglages) -> Dictionary:
	var types: Dictionary = reglages.valeur("plan.types_de_case", {})
	return types.get(type_decrit(type_case, reglages), {})


## Le nom du type de case décrit par [02] : lui-même, ou son repli.
static func type_decrit(type_case: String, reglages: Reglages) -> String:
	var types: Dictionary = reglages.valeur("plan.types_de_case", {})
	if types.has(type_case):
		return type_case
	var repli: Dictionary = reglages.valeur("plan.repli", {})
	return str(repli.get(type_case, reglages.valeur("plan.par_defaut", "Prairie")))


## Le couvert des arbres (section « lumiere.couvert ») : toute la Forêt dense, la lisière
## de la Clairière, les abords des arbres du Bosquet et du Ruisseau, le fond du Vallon.
static func poser_le_couvert(grille: GrilleCarree, type_case: String, reglages: Reglages) -> void:
	grille.couvert.clear()
	var regle := str((reglages.valeur("lumiere.couvert", {}) as Dictionary).get(type_decrit(type_case, reglages), ""))
	var lisiere := int(reglages.valeur("lumiere.lisiere", 3))
	var fond: Array = reglages.valeur("lumiere.fond_du_vallon", [11, 18])
	for x in grille.largeur:
		for y in grille.hauteur:
			var c := Vector2i(x, y)
			match regle:
				"dense_partout":
					grille.couvert[c] = &"dense"
				"dense_lisiere":
					if mini(mini(x, y), mini(grille.largeur - 1 - x, grille.hauteur - 1 - y)) < lisiere:
						grille.couvert[c] = &"dense"
				"leger_fond":
					if x >= int(fond[0]) and x <= int(fond[1]):
						grille.couvert[c] = &"leger"
				"leger_arbres":
					for dx in range(-1, 2):
						for dy in range(-1, 2):
							if grille.decor.get(c + Vector2i(dx, dy), &"") == GrilleCarree.ARBRE:
								grille.couvert[c] = &"leger"


static func pour_case(seed_partie: int, case_carte: Vector2i, type_case: String, reglages: Reglages,
		ecart: int = 12) -> GrilleCarree:
	var cote := int(reglages.valeur("plan.taille", 30))
	var grille := GrilleCarree.new(cote, cote)
	grille.type_case = type_decrit(type_case, reglages)
	var flux := Hasard.flux(seed_partie, DOMAINE, [case_carte.x, case_carte.y])
	var elements: Dictionary = reglages.valeur("plan.elements", {})
	var amas_min := int(reglages.valeur("plan.amas_min", 2))
	var amas_max := int(reglages.valeur("plan.amas_max", 9))
	var lignes_libres := {}
	for y in LIGNES_HEROS:
		lignes_libres[y] = true
	for y in [2 + ecart, 3 + ecart, 4 + ecart, 5 + ecart]:
		lignes_libres[y] = true
	var parts := recette(type_case, reglages)
	var noms: Array = parts.keys()
	noms.sort()
	for nom: String in noms:
		var type_decor := StringName(str(elements.get(nom, "")))
		if type_decor == &"":
			continue
		var bloque := type_decor in [GrilleCarree.ROCHER, GrilleCarree.ARBRE, GrilleCarree.MUR]
		var voulu := roundi(float(parts[nom]) / 100.0 * cote * cote)
		var poses := 0
		var essais := 0
		while poses < voulu and essais < voulu * 20 + 50:
			essais += 1
			var case_plan := Vector2i(flux.entier(0, cote - 1), flux.entier(0, cote - 1))
			var taille := mini(flux.entier(amas_min, amas_max), voulu - poses)
			for i in taille * 3:
				if poses >= voulu or taille <= 0:
					break
				if grille.contient(case_plan) and not grille.decor.has(case_plan) \
						and not (bloque and lignes_libres.has(case_plan.y)):
					grille.poser(case_plan, type_decor)
					poses += 1
					taille -= 1
				case_plan += Vector2i(flux.entier(-1, 1), flux.entier(-1, 1))
	_garder_un_chemin(grille, Vector2i(cote / 2, 3), Vector2i(cote / 2, 3 + ecart))
	poser_le_couvert(grille, type_case, reglages)
	return grille


## Une salle de donjon ([02], decor_j1.json, « Salle de donjon » ; Proposé (provisoire), fil [06]) :
## une pièce de 8 × 8 à 14 × 14 cases murée au milieu du plan, les héros entrent par une
## porte en haut ; 0 à 2 autres portes ; chaque porte ouvre sur un couloir de 2 cases de
## large qui mène au bord du plan (on peut fuir par là) ; colonnes, caisses, gravats et
## fosses ; ténèbres, sauf 1 salle habitée sur 2 éclairée par deux torches murales.
## Même site, même salle, même plan (flux « plan »).
## bornes : côtés min et max (lieux à explorer, selon l'anneau) ; zéro = ceux des réglages.
static func salle_de_donjon(seed_partie: int, case_site: Vector2i, salle: int, reglages: Reglages,
		bornes: Vector2i = Vector2i.ZERO) -> GrilleCarree:
	var regle: Dictionary = (reglages.valeur("plan.salle_de_donjon", {}) as Dictionary).duplicate()
	if bornes != Vector2i.ZERO:
		regle["cote_min"] = bornes.x
		regle["cote_max"] = bornes.y
	var cote := int(reglages.valeur("plan.taille", 30))
	var grille := GrilleCarree.new(cote, cote)
	grille.type_case = GrilleCarree.SALLE_DE_DONJON
	var flux := Hasard.flux(seed_partie, DOMAINE, ["salle", case_site.x, case_site.y, salle])
	var largeur := flux.entier(int(regle.get("cote_min", 8)), int(regle.get("cote_max", 14)))
	var hauteur := flux.entier(int(regle.get("cote_min", 8)), int(regle.get("cote_max", 14)))
	var x0 := cote / 2 - largeur / 2
	var y0 := 2
	var dedans := Rect2i(x0, y0, largeur, hauteur)
	for x in cote:
		for y in cote:
			if not dedans.has_point(Vector2i(x, y)):
				grille.poser(Vector2i(x, y), GrilleCarree.MUR)
	grille.ecart_de_depart = maxi(2, hauteur - 4)
	# Porte d'entrée en haut et son couloir, puis les autres portes (gauche, droite, bas).
	_couloir(grille, Vector2i(cote / 2 - 1, 0), Vector2i(cote / 2, y0 - 1))
	var portes_max := int(regle.get("portes_en_plus_max", 2))
	var cotes := ["gauche", "droite", "bas"]
	for i in flux.entier(0, portes_max):
		var cote_porte: String = cotes.pop_at(flux.entier(0, cotes.size() - 1))
		match cote_porte:
			"gauche", "droite":
				var y := flux.entier(y0 + 2, y0 + hauteur - 3)
				if cote_porte == "gauche":
					_couloir(grille, Vector2i(0, y), Vector2i(x0 - 1, y + 1))
				else:
					_couloir(grille, Vector2i(x0 + largeur, y), Vector2i(cote - 1, y + 1))
			"bas":
				var x := flux.entier(x0 + 1, x0 + largeur - 3)
				_couloir(grille, Vector2i(x, y0 + hauteur), Vector2i(x + 1, cote - 1))
	var elements: Dictionary = reglages.valeur("plan.elements", {})
	var parts: Dictionary = regle.get("elements", {})
	var noms: Array = parts.keys()
	noms.sort()
	for nom: String in noms:
		var type_decor := StringName(str(elements.get(nom, "")))
		var voulu := roundi(float(parts[nom]) / 100.0 * largeur * hauteur)
		var essais := 0
		while voulu > 0 and essais < 200:
			essais += 1
			var c := Vector2i(flux.entier(x0, x0 + largeur - 1), flux.entier(y0 + 3, y0 + hauteur - 1))
			# Rien sur les rangs de départ des deux camps.
			if grille.decor.has(c) or c.y == 3 or abs(c.y - 3 - grille.ecart_de_depart) <= 1:
				continue
			grille.poser(c, type_decor)
			voulu -= 1
	if flux.reussite(int(regle.get("salles_eclairees_pct", 50))):
		var milieu := y0 + hauteur / 2
		for x in [x0, x0 + largeur - 1]:
			grille.lumieres.append({"case": Vector2i(x, milieu), "vive": int(reglages.valeur("lumiere.torche_vive", 4)),
				"faible": int(reglages.valeur("lumiere.torche_faible", 4))})
	_garder_un_chemin(grille, Vector2i(cote / 2, 3), Vector2i(cote / 2, 3 + grille.ecart_de_depart))
	return grille


## Ouvre un couloir (rectangle de coin a à coin b, bornes comprises) dans les murs.
static func _couloir(grille: GrilleCarree, a: Vector2i, b: Vector2i) -> void:
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			grille.decor.erase(Vector2i(x, y))
	grille._cache_abri.clear()


## Un chemin libre relie les deux camps ; sinon on ouvre une colonne au milieu du plan.
static func _garder_un_chemin(grille: GrilleCarree, a: Vector2i, b: Vector2i) -> void:
	if chemin_libre(grille, a, b):
		return
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		var c := Vector2i(a.x, y)
		if not grille.est_franchissable(c):
			grille.decor.erase(c)
	grille._cache_abri.clear()


static func chemin_libre(grille: GrilleCarree, a: Vector2i, b: Vector2i) -> bool:
	var vus := {a: true}
	var file: Array[Vector2i] = [a]
	while not file.is_empty():
		var c: Vector2i = file.pop_front()
		if c == b:
			return true
		for v in grille.voisins(c):
			if not vus.has(v) and grille.cout_du_pas(c, v, 0) > 0:
				vus[v] = true
				file.append(v)
	return false
