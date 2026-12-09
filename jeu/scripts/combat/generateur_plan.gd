class_name GenerateurPlan
extends RefCounted
## Le plan de combat d'une case de la carte ([02], table de décor de J1 ; Proposé,
## densités Provisoires). Chaque élément couvre la part donnée des cases du plan, posé en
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
	if types.has(type_case):
		return types[type_case]
	var repli: Dictionary = reglages.valeur("plan.repli", {})
	var nom := str(repli.get(type_case, reglages.valeur("plan.par_defaut", "Prairie")))
	return types.get(nom, {})


static func pour_case(seed_partie: int, case_carte: Vector2i, type_case: String, reglages: Reglages,
		ecart: int = 12) -> GrilleCarree:
	var cote := int(reglages.valeur("plan.taille", 30))
	var grille := GrilleCarree.new(cote, cote)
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
	return grille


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
