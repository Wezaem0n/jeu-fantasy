class_name Vision
extends RefCounted
## La vision et le brouillard (écart E6 de [01], ecarts_moyens_spec.md ; Règles du jeu :
## « Vision : 2 cases, modifiée par le terrain ; brouillard en 3 états »).
##
## Portée = 2 + bonus de vision de la case du groupe, entre 1 et 5 (Proposé). Une case
## sous couvert (bonus de vision négatif : forêts, ruines…) ne se voit qu'à 1 case. États
## d'une case : inconnue, connue (vue une fois), visible (dans la portée). Un lieu caché a
## un DD (« dd_cache ») contre la meilleure Perception passive, à sa case ou à côté, ou se
## trouve avec l'ordre Explorer.

const INCONNUE := &"inconnue"
const CONNUE := &"connue"
const VISIBLE := &"visible"


static func _r(partie: Partie, cle: String, defaut: Variant) -> Variant:
	return partie.reglages.valeur("vision.%s" % cle, defaut)


static func portee(partie: Partie) -> int:
	return clampi(int(_r(partie, "base", 2)) + partie.monde().vision(partie.position),
		int(_r(partie, "min", 1)), int(_r(partie, "max", 5)))


## Vrai si la case est visible depuis la position du groupe.
static func est_visible(partie: Partie, case_axiale: Vector2i) -> bool:
	if not partie.monde().contient(case_axiale):
		return false
	var d := CarteMonde.distance(partie.position, case_axiale)
	if d > portee(partie):
		return false
	return partie.monde().vision(case_axiale) >= 0 or d <= int(_r(partie, "couvert_vu_a", 1))


static func cases_visibles(partie: Partie) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	var p := portee(partie)
	for dq in range(-p, p + 1):
		for dr in range(maxi(-p, -dq - p), mini(p, -dq + p) + 1):
			var c := partie.position + Vector2i(dq, dr)
			if est_visible(partie, c):
				liste.append(c)
	return liste


static func etat(partie: Partie, case_axiale: Vector2i) -> StringName:
	if est_visible(partie, case_axiale):
		return VISIBLE
	return CONNUE if partie.cases_connues.has(case_axiale) else INCONNUE


## La Perception passive d'un héros : 10 + Sagesse (+2 avec le don Œil exercé).
static func perception_passive(p: Personnage) -> int:
	return 10 + p.modificateur("sagesse") + (2 if p.a_le_don("oeil-exerce") else 0)


static func meilleure_perception_passive(partie: Partie) -> int:
	var meilleure := 0
	for p in partie.groupe:
		if p.pv > 0:
			meilleure = maxi(meilleure, perception_passive(p))
	return meilleure


## Les lieux cachés connus du jeu : [{id, case, dd}] (en V1, le site de la quête J1).
static func lieux_caches(partie: Partie) -> Array[Dictionary]:
	var lieux: Array[Dictionary] = []
	if not bool(_r(partie, "lieux_caches_actifs", true)):
		return lieux
	for q in partie.quetes:
		var site: Dictionary = q.get("site", {})
		if site.is_empty():
			continue
		var dd := int(site.get("dd_cache", _r(partie, "dd_cache_quete_j1", 12)))
		if dd > 0:
			lieux.append({"id": str(site["id"]), "case": Vector2i(int(site["case"][0]), int(site["case"][1])), "dd": dd})
	return lieux


## Vrai si ce site n'est pas encore trouvé (le groupe peut passer à côté sans le voir).
static func site_cache(partie: Partie, id_site: String) -> bool:
	if partie.lieux_trouves.has(id_site):
		return false
	return lieux_caches(partie).any(func(l: Dictionary) -> bool: return l["id"] == id_site)


## Vrai si un groupe de monstres est caché dans un site pas encore trouvé.
static func groupe_cache(partie: Partie, g: Dictionary) -> bool:
	return g.has("site") and site_cache(partie, str(g["site"]))


## L'XP d'un lieu trouvé (Règles du jeu, « un lieu = 5 % » ; lecture Proposé (provisoire) : 5 % de
## l'XP qu'il faut pour passer le niveau du héros principal, à chaque héros).
static func xp_d_un_lieu(partie: Partie) -> int:
	var h := partie.heros_principal()
	var niveau := h.niveau if h else 1
	var ecart := Progression.xp_pour_niveau(niveau + 1) - Progression.xp_pour_niveau(niveau)
	return roundi(maxi(0, ecart) * float(_r(partie, "part_xp_lieu", 0.05)) * OptionsV1.mult_xp_source(partie.reglages, "exploration"))
