class_name SceneDeCombat
extends RefCounted
## Rejoue à l'écran, un par un, les événements d'un combat déjà calculé : pas, coups, dégâts,
## chutes. Elle garde ce que les pions montrent (place, PV, geste) et le ramène à l'état
## réel du combat à la fin. Elle ne change jamais le combat.

## Un événement commence à se montrer (pour les bruitages) ; « de_loin » et « magie » sont
## ajoutés aux attaques.
signal evenement_joue(e: Dictionary)

## Au-delà, on montre directement le résultat (« Finir avec l'ordinateur »).
const EVENEMENTS_MAX := 60
## Secondes par case d'un déplacement, au plus DEPLACEMENT_MAX en tout.
const PAS := 0.13
const DEPLACEMENT_MAX := 0.8
## Entre le début d'un coup et le moment où il porte, puis avant l'événement suivant.
const AVANT_L_IMPACT := 0.4
const APRES_LES_DEGATS := 0.32
const APRES_UNE_CHUTE := 0.45
const DUREE_TEXTE := 0.9
## Un pion rond n'a pas de geste : il avance vers sa cible d'une part de case, puis revient.
const ELAN := 0.45

## Les dégâts qui montent au-dessus des pions : [{place, texte, temps, part}].
var textes: Array[Dictionary] = []
## Le trait ou le sort en vol, de la case de départ à celle d'arrivée : {de, vers, part, magie}, ou vide.
var tir: Dictionary = {}

var _combat: Combat
var _file: Array[Dictionary] = []
var _en_cours: Dictionary = {}
var _attente: float = 0.0
## id → {place, pv, mort, ligne, geste, temps, elan}
var _montres: Dictionary = {}


func suivre(combat: Combat) -> void:
	if _combat and _combat.evenement.is_connected(_noter):
		_combat.evenement.disconnect(_noter)
	_combat = combat
	_file.clear()
	_montres.clear()
	passer()
	if _combat:
		_combat.evenement.connect(_noter)


func est_animee() -> bool:
	return not _file.is_empty() or not _en_cours.is_empty() or _attente > 0.0 or not textes.is_empty() \
		or _montres.values().any(func(m: Dictionary) -> bool: return m["geste"] != "repos")


## À appeler quand le combat a avancé. Animations réduites (paramètres) ou trop
## d'événements d'un coup : on passe.
func commencer() -> void:
	if ThemeJeu.animations_reduites or _file.size() > EVENEMENTS_MAX:
		_annoncer_le_dernier()
		passer()
	elif not est_animee():
		_recaler()


## Oublie ce qui reste à montrer : les pions prennent l'état réel.
func passer() -> void:
	_file.clear()
	_en_cours = {}
	_attente = 0.0
	textes.clear()
	tir = {}
	for m: Dictionary in _montres.values():
		m["geste"] = "repos"
		m["elan"] = Vector2.ZERO
	_recaler()


func avancer(delta: float) -> void:
	for m: Dictionary in _montres.values():
		if m["geste"] != "repos" and m["geste"] != "marche":
			m["temps"] += delta
			if m["temps"] >= float(Personnage3D.ANIMATIONS[m["geste"]][2]):
				m["geste"] = "repos"
	for t in textes:
		t["temps"] += delta
		t["part"] = t["temps"] / DUREE_TEXTE
	textes = textes.filter(func(t: Dictionary) -> bool: return t["part"] < 1.0)
	if not _en_cours.is_empty():
		_continuer_le_pas(delta)
		return
	_attente -= delta
	if not tir.is_empty():
		tir["part"] = 1.0 - clampf(_attente / (AVANT_L_IMPACT * 0.5), 0.0, 1.0) if _attente < AVANT_L_IMPACT * 0.5 else 0.0
		if _attente <= 0.0:
			tir = {}
	while _attente <= 0.0 and _en_cours.is_empty() and not _file.is_empty():
		_jouer(_file.pop_front())
	if not est_animee():
		_recaler()


# --- Ce que montrent les pions -----------------------------------------------------------

func place(c: Combattant) -> Vector2:
	var m := _montre(c)
	if m["geste"] in ["attaque", "tir"] and Personnage3D.planche_de(c.personnage) == null:
		var part: float = m["temps"] / float(Personnage3D.ANIMATIONS["attaque"][2])
		return m["place"] + m["elan"] * sin(clampf(part, 0.0, 1.0) * PI)
	return m["place"]


func pv(c: Combattant) -> int:
	return _montre(c)["pv"]


func est_mort(c: Combattant) -> bool:
	return _montre(c)["mort"]


func ligne(c: Combattant) -> int:
	return _montre(c)["ligne"]


## La colonne de la planche d'un personnage 3D ; à 0 PV, il reste couché.
func image(c: Combattant) -> int:
	var m := _montre(c)
	if m["geste"] == "repos" and (m["pv"] <= 0 or m["mort"]):
		return Personnage3D.image_a("chute", 99.0)
	return Personnage3D.image_a(m["geste"], m["temps"])


func _montre(c: Combattant) -> Dictionary:
	if not _montres.has(c.id):
		_montres[c.id] = {"place": Vector2(c.case), "pv": c.pv, "mort": c.mort,
			"ligne": Personnage3D.SUD, "geste": "repos", "temps": 0.0, "elan": Vector2.ZERO}
	return _montres[c.id]


func _recaler() -> void:
	if _combat == null:
		return
	for c in _combat.combattants:
		var m := _montre(c)
		m["place"] = Vector2(c.case)
		m["pv"] = c.pv
		m["mort"] = c.mort


# --- Les événements ----------------------------------------------------------------------

func _noter(nom: StringName, donnees: Dictionary) -> void:
	if nom in [&"deplacement", &"attaque", &"sort", &"degats", &"mort"]:
		var e := donnees.duplicate()
		e["nom"] = nom
		if nom == &"sort":
			_placer_le_sort(e)
		else:
			_file.append(e)


## Le combat annonce un sort après ses effets : on remet le geste avant eux. Un sort qui se
## joue par un jet d'attaque a déjà son geste.
func _placer_le_sort(e: Dictionary) -> void:
	var i := _file.size()
	while i > 0 and _file[i - 1]["nom"] in [&"degats", &"mort"]:
		i -= 1
		if _file[i]["nom"] == &"degats":
			e["cible"] = _file[i]["id"]
	if i > 0 and _file[i - 1]["nom"] == &"attaque" and _file[i - 1]["id"] == e["id"]:
		return
	_file.insert(i, e)


## Sans animation, on entend au moins le dernier coup.
func _annoncer_le_dernier() -> void:
	for i in range(_file.size() - 1, -1, -1):
		if _file[i]["nom"] in [&"attaque", &"sort", &"degats"]:
			evenement_joue.emit(_file[i])
			return


func _combattant(id: String) -> Combattant:
	for c in _combat.combattants:
		if c.id == id:
			return c
	return null


func _jouer(e: Dictionary) -> void:
	var c := _combattant(str(e["id"]))
	if c == null:
		return
	var m := _montre(c)
	match e["nom"]:
		&"deplacement":
			var vers := Vector2(e["case"]) - (m["place"] as Vector2)
			if vers.is_zero_approx():
				return
			m["ligne"] = Personnage3D.direction(vers)
			m["geste"] = "marche"
			m["temps"] = 0.0
			_en_cours = {"id": c.id, "de": m["place"], "vers": Vector2(e["case"]), "temps": 0.0,
				"duree": minf(DEPLACEMENT_MAX, maxf(absf(vers.x), absf(vers.y)) * PAS)}
		&"attaque", &"sort":
			var cible := _combattant(str(e.get("cible", "")))
			tir = {}
			if cible and cible != c:
				var vers: Vector2 = _montre(cible)["place"] - m["place"]
				m["ligne"] = Personnage3D.direction(vers)
				m["elan"] = vers.normalized() * ELAN
				if maxf(absf(vers.x), absf(vers.y)) >= 2.0:
					m["elan"] = Vector2.ZERO
					var milieu := Vector2.ONE * 0.5
					tir = {"de": m["place"] + milieu, "vers": _montre(cible)["place"] + milieu, "part": 0.0,
						"magie": e["nom"] == &"sort" or (c.personnage != null and not e.get("arme", false))}
			else:
				m["elan"] = Vector2.ZERO
			# De loin ou par un sort, le geste de tir ; au contact, le coup.
			m["geste"] = "tir" if not tir.is_empty() or e["nom"] == &"sort" else "attaque"
			m["temps"] = 0.0
			_attente = AVANT_L_IMPACT
			e["de_loin"] = not tir.is_empty()
			e["magie"] = bool(tir.get("magie", false))
		&"degats":
			m["pv"] = int(e["pv"])
			if int(e["degats"]) > 0:
				# Deux dégâts à la suite (coup puis marque) s'affichent côte à côte.
				var memes := textes.filter(func(t: Dictionary) -> bool: return t["id"] == c.id).size()
				textes.append({"id": c.id, "place": m["place"] + Vector2(0.7 * memes, 0), "texte": "-%d" % int(e["degats"]), "temps": 0.0, "part": 0.0})
			m["geste"] = "touche" if m["pv"] > 0 else "chute"
			m["temps"] = 0.0
			_attente = APRES_LES_DEGATS if m["pv"] > 0 else APRES_UNE_CHUTE
		&"mort":
			m["mort"] = true
	evenement_joue.emit(e)


func _continuer_le_pas(delta: float) -> void:
	var m: Dictionary = _montres[_en_cours["id"]]
	_en_cours["temps"] += delta
	m["temps"] += delta
	var part := clampf(_en_cours["temps"] / _en_cours["duree"], 0.0, 1.0)
	m["place"] = (_en_cours["de"] as Vector2).lerp(_en_cours["vers"], part)
	if part >= 1.0:
		m["geste"] = "repos"
		_en_cours = {}
