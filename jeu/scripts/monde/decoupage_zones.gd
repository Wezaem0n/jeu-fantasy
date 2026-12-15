class_name DecoupageZones
extends RefCounted
## Le découpage de la carte en zones de population (Règles du jeu, « Le temps et la
## carte » ; modèle à 5 niveaux de [05]) :
## 1. les cases voisines de même biome et de même anneau forment une région ;
## 2. une région de plus de 40 cases est coupée en k = ⌈n / 40⌉ morceaux d'environ n / k
##    cases, chacun d'un seul tenant (parcours en largeur depuis la première case libre) ;
## 3. un morceau resté sous 15 cases rejoint le plus petit morceau voisin de la même région,
##    s'il ne dépasse pas alors 40 cases.
## Une région entière de moins de 15 cases reste une petite zone : elle ne peut pas
## grandir sans changer de biome ou d'anneau. Un reste qui ferait dépasser 40 cases
## à son voisin reste aussi une petite zone (Proposé (provisoire), à voir avec [05]).
## Tout est fait dans un ordre fixe, sans tirage : la carte suffit à redonner les zones.


static func decouper(carte: CarteMonde, taille_min: int, taille_max: int) -> Array[Dictionary]:
	var zones: Array[Dictionary] = []
	var vue: Dictionary = {}
	for depart in CarteMonde.cases_de_l_hexagone(carte.rayon):
		if vue.has(depart) or carte.anneau(depart) == 0:
			continue
		var region := _region(carte, depart, vue)
		for morceau in _couper(carte, region, taille_min, taille_max):
			var numero := zones.size()
			for case_axiale in morceau:
				carte.cases[case_axiale]["zone"] = numero
			zones.append({
				"numero": numero,
				"biome": carte.biome(depart),
				"anneau": carte.anneau(depart),
				"cases": morceau,
			})
	return zones


## Les cases reliées à « depart » par des voisines de même biome et de même anneau.
static func _region(carte: CarteMonde, depart: Vector2i, vue: Dictionary) -> Array[Vector2i]:
	var biome := carte.biome(depart)
	var anneau := carte.anneau(depart)
	var region: Array[Vector2i] = [depart]
	vue[depart] = true
	var i := 0
	while i < region.size():
		for voisine in CarteMonde.voisines(region[i]):
			if not vue.has(voisine) and carte.contient(voisine) \
					and carte.biome(voisine) == biome and carte.anneau(voisine) == anneau:
				vue[voisine] = true
				region.append(voisine)
		i += 1
	return region


static func _couper(_carte: CarteMonde, region: Array[Vector2i], taille_min: int, taille_max: int) -> Array:
	if region.size() <= taille_max:
		return [region]
	var nombre := ceili(float(region.size()) / taille_max)
	var cible := ceili(float(region.size()) / nombre)
	var libres: Dictionary = {}
	for case_axiale in region:
		libres[case_axiale] = true
	var morceaux: Array = []
	for depart in region:
		if not libres.has(depart):
			continue
		var morceau: Array[Vector2i] = [depart]
		libres.erase(depart)
		var i := 0
		while i < morceau.size() and morceau.size() < cible:
			for voisine in CarteMonde.voisines(morceau[i]):
				if libres.has(voisine) and morceau.size() < cible:
					libres.erase(voisine)
					morceau.append(voisine)
			i += 1
		morceaux.append(morceau)
	# Les morceaux trop petits rejoignent leur plus petit voisin (dans la même région).
	var change := true
	while change:
		change = false
		for petit: Array in morceaux:
			if petit.size() >= taille_min or morceaux.size() == 1:
				continue
			var hote: Array = _plus_petit_voisin(petit, morceaux)
			if hote.is_empty() or hote.size() + petit.size() > taille_max:
				continue
			hote.append_array(petit)
			morceaux.erase(petit)
			change = true
			break
	return morceaux


static func _plus_petit_voisin(morceau: Array, morceaux: Array) -> Array:
	var siennes: Dictionary = {}
	for case_axiale: Vector2i in morceau:
		siennes[case_axiale] = true
	var meilleur: Array = []
	for autre: Array in morceaux:
		if autre == morceau or (not meilleur.is_empty() and autre.size() >= meilleur.size()):
			continue
		for case_axiale: Vector2i in autre:
			var touche := false
			for voisine in CarteMonde.voisines(case_axiale):
				if siennes.has(voisine):
					touche = true
					break
			if touche:
				meilleur = autre
				break
	return meilleur
