class_name GrilleCarree
extends GrillePlan
## La grille du plan de combat ([02] 2.2 et 2.3) : cases carrées de 1,5 m (Validé).
##
## - Distance : le plus grand écart + la moitié du plus petit, arrondie en dessous
##   (diagonales 1-2-1, Validé). Pas : 1, puis 1 et 2 en alternance en diagonale.
## - Terrain difficile : la case coûte le double (D&D). On ne coupe pas un coin de mur.
## - Vue et abri par les coins (Guide du maître) : 4 lignes d'un coin de la case de
##   l'attaquant vers les 4 coins de la case visée, le coin le plus favorable à
##   l'attaquant. 0 ligne bloquée : rien ; 1 ou 2 : demi-abri (+2) ; 3 : trois quarts
##   (+5) ; 4 : abri total, on ne vise pas. Un muret donne au plus un demi-abri.
## - Zones : une case est touchée si une ligne libre va du point d'origine à son centre.
## Les grandes créatures (2 × 2, 3 × 3…) sont gérées par le combat, case par case.
## Pas encore : hauteur, lumière, se faufiler (Proposés dans [02] 2.3).

const MUR := &"mur"               ## mur, falaise, porte fermée : infranchissable, bloque la vue
const ROCHER := &"rocher"         ## rocher haut, tronc, colonne : idem
const MURET := &"muret"           ## muret, caisse, chariot : difficile, demi-abri
const BROUSSAILLES := &"broussailles" ## difficile, vue légèrement obscurcie
const DIFFICILE := &"difficile"   ## eau peu profonde, boue, gravats, neige
const ARBRE := &"arbre"           ## tronc : comme un rocher haut (infranchissable, bloque la vue)
const HAUTES_HERBES := &"hautes_herbes" ## normal, vue légèrement obscurcie (cachette, pas encore jouée)
const EAU := &"eau"               ## eau peu profonde : difficile
const EAU_PROFONDE := &"eau_profonde" ## nage : difficile en attendant la nage (Proposé, provisoire)
const FOSSE := &"fosse"           ## fosse : difficile ; y entrer fait tomber (1d6, à terre, fin du déplacement)

## Demi-angle d'un cône D&D : largeur au bout = longueur, soit atan(1/2).
const DEMI_ANGLE_CONE := 26.57

## Type de case d'une salle de donjon (type_case).
const SALLE_DE_DONJON := "Salle de donjon"

var largeur: int = 30
var hauteur: int = 30
## Case -> type de décor (constantes ci-dessus). Les cases absentes sont libres.
var decor: Dictionary = {}
## Case -> &"dense" ou &"leger" : sous le couvert des arbres ([02], champ « nuit » de
## decor_j1.json). Dense : faible le jour, ténèbres la nuit ; léger : ténèbres la nuit.
var couvert: Dictionary = {}
## Sources de lumière fixes du plan (torches murales) : [{case, vive, faible}].
var lumieres: Array[Dictionary] = []
## Type de case décrit par [02] d'où vient le plan (« Prairie », « Forêt dense »…), pour
## l'affichage seulement.
var type_case: String = ""
## Écart de départ entre les camps imposé par le plan (salle de donjon), ou -1.
var ecart_de_depart: int = -1
var _cache_abri: Dictionary = {}
## Vector3i(x, y, parité) -> pas permis (pas_depuis) : le décor ne bouge pas pendant un combat.
var _cache_pas: Dictionary = {}


func _init(largeur_plan: int = 30, hauteur_plan: int = 30) -> void:
	largeur = largeur_plan
	hauteur = hauteur_plan


func poser(case: Vector2i, type_decor: StringName) -> void:
	decor[case] = type_decor
	_cache_abri.clear()
	_cache_pas.clear()


func contient(case: Vector2i) -> bool:
	return case.x >= 0 and case.y >= 0 and case.x < largeur and case.y < hauteur


func est_au_bord(case: Vector2i) -> bool:
	return case.x == 0 or case.y == 0 or case.x == largeur - 1 or case.y == hauteur - 1


func est_franchissable(case: Vector2i) -> bool:
	return contient(case) and not _bloque_la_vue(case)


func est_difficile(case: Vector2i) -> bool:
	return decor.get(case, &"") in [MURET, BROUSSAILLES, DIFFICILE, EAU, EAU_PROFONDE, FOSSE]


func _bloque_la_vue(case: Vector2i) -> bool:
	return decor.get(case, &"") in [MUR, ROCHER, ARBRE]


func distance(a: Vector2i, b: Vector2i) -> int:
	var dx := absi(a.x - b.x)
	var dy := absi(a.y - b.y)
	return maxi(dx, dy) + mini(dx, dy) / 2


func voisins(case: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var voisin := case + Vector2i(dx, dy)
			if (dx != 0 or dy != 0) and contient(voisin):
				liste.append(voisin)
	return liste


func est_diagonale(de: Vector2i, vers: Vector2i) -> bool:
	return de.x != vers.x and de.y != vers.y


func cout_du_pas(de: Vector2i, vers: Vector2i, diagonales_faites: int) -> int:
	if not est_franchissable(vers):
		return -1
	var cout := 1
	if est_diagonale(de, vers):
		# On ne coupe pas un coin de mur.
		if not est_franchissable(Vector2i(vers.x, de.y)) or not est_franchissable(Vector2i(de.x, vers.y)):
			return -1
		cout = 1 if diagonales_faites % 2 == 0 else 2
	return cout * 2 if est_difficile(vers) else cout


func pas_depuis(case: Vector2i, parite: int) -> Array:
	var cle := Vector3i(case.x, case.y, parite)
	if not _cache_pas.has(cle):
		_cache_pas[cle] = super(case, parite)
	return _cache_pas[cle]


func ligne_de_vue(a: Vector2i, b: Vector2i) -> bool:
	return abri(a, b) < ABRI_TOTAL


## 0, 2, 5, ou ABRI_TOTAL quand aucune ligne n'est libre.
func abri(a: Vector2i, b: Vector2i) -> int:
	if a == b:
		return 0
	var cle := Vector4i(a.x, a.y, b.x, b.y)
	if _cache_abri.has(cle):
		return _cache_abri[cle]
	# Seul le décor entre les deux cases (et la case juste à côté, pour une ligne qui longe
	# un mur) peut gêner : inutile d'examiner tout le plan à chaque ligne de vue.
	var obstacles: Array[Vector2i] = []
	var murets: Array[Vector2i] = []
	for y in range(mini(a.y, b.y) - 1, maxi(a.y, b.y) + 2):
		for x in range(mini(a.x, b.x) - 1, maxi(a.x, b.x) + 2):
			var case := Vector2i(x, y)
			var type_decor: StringName = decor.get(case, &"")
			if type_decor == &"" or case == a or case == b:
				continue
			if type_decor == MUR or type_decor == ROCHER or type_decor == ARBRE:
				obstacles.append(case)
			elif type_decor == MURET:
				murets.append(case)
	if obstacles.is_empty() and murets.is_empty():
		_cache_abri[cle] = 0
		return 0
	var meilleur := ABRI_TOTAL
	for coin_a in _coins(a):
		var bloquees := 0
		var basses := 0
		for coin_b in _coins(b):
			if _segment_coupe(coin_a, coin_b, obstacles):
				bloquees += 1
			elif _segment_coupe(coin_a, coin_b, murets):
				basses += 1
		var valeur := 0
		if bloquees >= 4:
			valeur = ABRI_TOTAL
		elif bloquees == 3:
			valeur = TROIS_QUARTS
		elif bloquees >= 1 or basses >= 1:
			valeur = DEMI_ABRI
		meilleur = mini(meilleur, valeur)
		if meilleur == 0:
			break
	_cache_abri[cle] = meilleur
	return meilleur


func gene_la_ligne(a: Vector2i, b: Vector2i, case: Vector2i) -> bool:
	if case == a or case == b:
		return false
	return _segment_dans_case(Vector2(a) + Vector2(0.5, 0.5), Vector2(b) + Vector2(0.5, 0.5), case)


static func _coins(case: Vector2i) -> Array[Vector2]:
	var x := float(case.x)
	var y := float(case.y)
	return [Vector2(x, y), Vector2(x + 1, y), Vector2(x, y + 1), Vector2(x + 1, y + 1)]


static func _segment_coupe(p: Vector2, q: Vector2, cases: Array[Vector2i]) -> bool:
	for case in cases:
		if _segment_dans_case(p, q, case):
			return true
	# Une ligne qui longe la jointure de deux cases bloquantes passe dans le mur.
	if is_equal_approx(p.y, q.y) and is_equal_approx(p.y, roundf(p.y)):
		var y := roundi(p.y)
		for case in cases:
			if case.y == y and cases.has(Vector2i(case.x, y - 1)) and _recouvre(p.x, q.x, case.x):
				return true
	if is_equal_approx(p.x, q.x) and is_equal_approx(p.x, roundf(p.x)):
		var x := roundi(p.x)
		for case in cases:
			if case.x == x and cases.has(Vector2i(x - 1, case.y)) and _recouvre(p.y, q.y, case.y):
				return true
	return false


## Vrai si le segment [a, b] recouvre une longueur non nulle de [debut, debut + 1].
static func _recouvre(a: float, b: float, debut: int) -> bool:
	return minf(maxf(a, b), debut + 1.0) - maxf(minf(a, b), float(debut)) > 1e-6


## Vrai si le segment passe à l'intérieur de la case (longer un bord ou toucher un
## coin ne compte pas). Découpage de Liang-Barsky sur la case un peu rétrécie.
static func _segment_dans_case(p: Vector2, q: Vector2, case: Vector2i) -> bool:
	const MARGE := 0.001
	var mini_x := case.x + MARGE
	var maxi_x := case.x + 1 - MARGE
	var mini_y := case.y + MARGE
	var maxi_y := case.y + 1 - MARGE
	var d := q - p
	var t0 := 0.0
	var t1 := 1.0
	for i in 4:
		var pp: float
		var qq: float
		match i:
			0:
				pp = -d.x
				qq = p.x - mini_x
			1:
				pp = d.x
				qq = maxi_x - p.x
			2:
				pp = -d.y
				qq = p.y - mini_y
			_:
				pp = d.y
				qq = maxi_y - p.y
		if absf(pp) < 1e-9:
			if qq < 0:
				return false
		else:
			var t := qq / pp
			if pp < 0:
				t0 = maxf(t0, t)
			else:
				t1 = minf(t1, t)
			if t0 > t1:
				return false
	return t1 - t0 > 1e-6


## Formes de [02] 2.3 : sphere, aura et cylindre (rayon), cube (côté ; direction nulle =
## centré sur l'origine, sinon accolé à l'origine dans cette direction), cone et ligne
## (longueur, depuis l'origine vers la direction), mur (cases en ligne droite), cible.
func cases_de_zone(forme: String, origine: Vector2i, taille: int, direction: Vector2i) -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	match forme:
		"sphere", "aura", "cylindre":
			for y in range(origine.y - taille, origine.y + taille + 1):
				for x in range(origine.x - taille, origine.x + taille + 1):
					var case := Vector2i(x, y)
					if distance(origine, case) <= taille:
						candidates.append(case)
		"cube":
			var debut := origine - Vector2i((taille - 1) / 2, (taille - 1) / 2)
			if direction.x > 0:
				debut.x = origine.x + 1
			elif direction.x < 0:
				debut.x = origine.x - taille
			if direction.y > 0:
				debut.y = origine.y + 1
			elif direction.y < 0:
				debut.y = origine.y - taille
			for y in range(debut.y, debut.y + taille):
				for x in range(debut.x, debut.x + taille):
					candidates.append(Vector2i(x, y))
		"cone":
			if direction == Vector2i.ZERO:
				return []
			var axe := Vector2(direction).normalized()
			for y in range(origine.y - taille, origine.y + taille + 1):
				for x in range(origine.x - taille, origine.x + taille + 1):
					var case := Vector2i(x, y)
					var vers := Vector2(case - origine)
					if case != origine and distance(origine, case) <= taille \
							and rad_to_deg(axe.angle_to(vers.normalized())) <= DEMI_ANGLE_CONE + 0.01 \
							and rad_to_deg(axe.angle_to(vers.normalized())) >= -DEMI_ANGLE_CONE - 0.01:
						candidates.append(case)
		"ligne", "mur":
			if direction == Vector2i.ZERO:
				return []
			var pas := Vector2(direction).normalized() * 0.25
			var point := Vector2(origine) + Vector2(0.5, 0.5)
			var vues := {}
			for i in taille * 4 * 2:
				point += pas
				var case := Vector2i(floori(point.x), floori(point.y))
				if case == origine or vues.has(case):
					continue
				if distance(origine, case) > taille:
					break
				vues[case] = true
				candidates.append(case)
		_:
			candidates.append(origine)
	var liste: Array[Vector2i] = []
	for case in candidates:
		if contient(case) and not _bloque_la_vue(case) and _zone_atteint(origine, case):
			liste.append(case)
	return liste


## Un mur arrête la zone : ligne libre du centre de l'origine au centre de la case.
func _zone_atteint(origine: Vector2i, case: Vector2i) -> bool:
	if origine == case:
		return true
	for autre: Vector2i in decor:
		if autre != origine and autre != case and _bloque_la_vue(autre) \
				and _segment_dans_case(Vector2(origine) + Vector2(0.5, 0.5), Vector2(case) + Vector2(0.5, 0.5), autre):
			return false
	return true


## Plan de pleine nature (Proposé, provisoire) : les héros sur la ligne 3, les monstres « ecart »
## lignes plus bas (les petits en quinconce sur deux lignes), au milieu du plan.
## Une case occupée par le décor ou par une autre créature est sautée.
func cases_de_depart(camp: int, tailles: Array, ecart: int) -> Array[Vector2i]:
	var largeur_totale := 0
	for t: Variant in tailles:
		largeur_totale += int(t)
	var x := maxi(1, largeur / 2 - largeur_totale / 2)
	var prises := {}
	var liste: Array[Vector2i] = []
	for i in tailles.size():
		var t := int(tailles[i])
		var y := 3 if camp == 0 else 3 + ecart + (i % 2 if t == 1 else 0)
		var case := Vector2i(x, y)
		while not _place_libre(case, t, prises) and case.x < largeur - t:
			case.x += 1
		if not _place_libre(case, t, prises):
			case = _place_proche(Vector2i(1, y), t, prises)
		for dy in t:
			for dx in t:
				prises[case + Vector2i(dx, dy)] = true
		liste.append(case)
		x = case.x + t
	return liste


## Plus de place sur le rang (salle étroite) : la première place libre sur les rangs les
## plus proches, de gauche à droite.
func _place_proche(depart: Vector2i, t: int, prises: Dictionary) -> Vector2i:
	for ecart_rang in hauteur:
		for sens in [1, -1]:
			var y: int = depart.y + ecart_rang * sens
			if y < 0 or y > hauteur - t:
				continue
			for x in range(0, largeur - t + 1):
				if _place_libre(Vector2i(x, y), t, prises):
					return Vector2i(x, y)
	return depart


func _place_libre(coin: Vector2i, t: int, prises: Dictionary) -> bool:
	for dy in t:
		for dx in t:
			var case := coin + Vector2i(dx, dy)
			if not est_franchissable(case) or prises.has(case):
				return false
	return true
