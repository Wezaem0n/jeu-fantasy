class_name SceneDeCombat
extends RefCounted
## Rejoue à l'écran, un par un, les événements d'un combat déjà calculé : pas, coups, dégâts,
## chutes. Elle garde ce que les pions montrent (place, PV, geste) et le ramène à l'état
## réel du combat à la fin. Elle ne change jamais le combat.

## Un événement commence à se montrer (pour les bruitages) ; « de_loin » et « magie » sont
## ajoutés aux attaques.
signal evenement_joue(e: Dictionary)
## Un effet en particules à montrer (EffetDeCombat.creer) : {geste, place, vers, magie, taille,
## attente, id}. Places en cases.
signal effet(donnees: Dictionary)
## On passe les animations : les effets en cours s'effacent.
signal effets_a_effacer
## À l'écran, c'est maintenant ce combattant qui agit.
signal acteur_change(c: Combattant)

## Au-delà, on montre directement le résultat (« Finir avec l'ordinateur »).
const EVENEMENTS_MAX := 60
## Secondes par case d'un déplacement, au plus DEPLACEMENT_MAX en tout.
const PAS := 0.13
const DEPLACEMENT_MAX := 0.8
## Un personnage 3D marche moins vite qu'un pion ne glisse : on doit voir ses pas.
const PAS_3D := 0.3
const DEPLACEMENT_MAX_3D := 2.0
## Hauteur d'un personnage 3D dans le combat, en cases.
const HAUTEUR_3D := 1.9
## Entre le début d'un coup et le moment où il porte, puis avant l'événement suivant.
const AVANT_L_IMPACT := 0.34
const APRES_LES_DEGATS := 0.45
const APRES_UNE_CHUTE := 0.6
## Un monstre abattu se défait en particules : le temps d'en voir l'essentiel.
const PENDANT_LA_DISPARITION := 0.5
## Dans un geste de contact, l'instant où la lame part ; dans un geste de sort, où il part.
const DEPART_DE_LA_LAME := 0.22
const DUREE_TEXTE := 1.15
## Un mot sans dégâts (« Raté », « +6 ») : le temps de le lire.
const APRES_UN_MOT := 0.3
## Quand un autre combattant prend la main : on voit que c'est à lui.
const ENTRE_DEUX_ACTEURS := 0.35
## Les attaques sans arme d'une bête laissent trois griffures ; les autres, l'arc d'une lame.
const _GRIFFES: Array[String] = ["griffe", "morsure", "crocs", "serre", "bec", "déchir", "défense", "piqûre"]
## Un pion rond n'a pas de geste : il avance vers sa cible d'une part de case, puis revient.
const ELAN := 0.45

## Les dégâts qui montent au-dessus des pions : [{place, texte, temps, part}].
var textes: Array[Dictionary] = []
## La flèche en vol, de la case de départ à celle d'arrivée : {de, vers, part}, ou vide.
var tir: Dictionary = {}
## Celui qui agit à l'écran en ce moment, ou null.
var acteur_montre: Combattant
## Le nombre de lignes du journal déjà jouées à l'écran.
var lignes_montrees: int = 0

var _combat: Combat
var _file: Array[Dictionary] = []
var _en_cours: Dictionary = {}
var _attente: float = 0.0
## D'où est venu le dernier coup, et sa magie : une disparition part dans ce sens et prend cette couleur.
var _dernier_sens := Vector2.RIGHT
var _derniere_magie := "arme"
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
	effets_a_effacer.emit()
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
		if _un_autre_prend_la_main(_file[0]):
			break
		_jouer(_file.pop_front())
	if not est_animee():
		_recaler()


## Le tremblement d'un combattant qu'on vient de toucher, en cases, et la part de l'éclair (0 à 1).
func secousse(c: Combattant) -> Vector2:
	return Vector2(sin(_montre(c)["temps"] * 70.0) * 0.07 * eclair(c), 0.0)


func eclair(c: Combattant) -> float:
	var m := _montre(c)
	return clampf(1.0 - m["temps"] / 0.3, 0.0, 1.0) if m["geste"] in ["touche", "chute"] else 0.0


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


## Un monstre mort a disparu ; un héros tombé reste sur le sol.
func a_disparu(c: Combattant) -> bool:
	return c.camp != Combattant.JOUEUR and not c.est_personnage and est_mort(c)


func ligne(c: Combattant) -> int:
	return _montre(c)["ligne"]


## Fait respirer les personnages 3D au repos ; true si une image a changé.
func respirer(delta: float) -> bool:
	var change := false
	for m: Dictionary in _montres.values():
		if m["geste"] == "repos" and m["pv"] > 0:
			var avant := Personnage3D.image_a("repos", m["temps"])
			m["temps"] += delta
			change = change or Personnage3D.image_a("repos", m["temps"]) != avant
	return change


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
	acteur_montre = null
	lignes_montrees = _combat.journal.size()
	for c in _combat.combattants:
		var m := _montre(c)
		m["place"] = Vector2(c.case)
		m["pv"] = c.pv
		m["mort"] = c.mort


# --- Les événements ----------------------------------------------------------------------

func _noter(nom: StringName, donnees: Dictionary) -> void:
	if nom in [&"deplacement", &"attaque", &"sort", &"degats", &"mort", &"mot"]:
		var e := donnees.duplicate()
		e["nom"] = nom
		e["lignes"] = _combat.journal.size()
		if nom == &"sort":
			_placer_le_sort(e)
		else:
			_file.append(e)


## Le combat annonce un sort après ses effets : on remet le geste avant eux. Un sort qui se
## joue par un jet d'attaque a déjà son geste.
func _placer_le_sort(e: Dictionary) -> void:
	var i := _file.size()
	while i > 0 and _file[i - 1]["nom"] in [&"degats", &"mort", &"mot"]:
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


## Une courte pause quand celui qui agit change ; son nom s'affiche pendant ce temps.
func _un_autre_prend_la_main(e: Dictionary) -> bool:
	if not e["nom"] in [&"deplacement", &"attaque", &"sort"]:
		return false
	var c := _combattant(str(e["id"]))
	if c == null or c == acteur_montre:
		return false
	var premier := acteur_montre == null
	acteur_montre = c
	acteur_change.emit(c)
	if premier and c.camp == Combattant.JOUEUR:
		return false
	_attente = ENTRE_DEUX_ACTEURS
	return true


func _jouer(e: Dictionary) -> void:
	# Le journal suit l'image : les lignes d'après attendent leur tour.
	lignes_montrees = int(_file[0]["lignes"]) if not _file.is_empty() else _combat.journal.size()
	var c := _combattant(str(e["id"]))
	if c == null:
		return
	var m := _montre(c)
	match e["nom"]:
		&"deplacement":
			_commencer_la_marche(c, m, e)
		&"attaque", &"sort":
			var cible := _combattant(str(e.get("cible", "")))
			var vers := Vector2.ZERO
			if cible and cible != c:
				vers = _milieu(cible) - _milieu(c)
				m["ligne"] = Personnage3D.direction(vers)
			var de_loin := maxf(absf(vers.x), absf(vers.y)) >= 2.0 + (c.taille - 1) / 2.0
			m["elan"] = Vector2.ZERO if de_loin else vers.normalized() * ELAN
			# De loin ou par un sort, le geste de tir ; au contact, le coup.
			m["geste"] = "tir" if de_loin or e["nom"] == &"sort" else "attaque"
			m["temps"] = 0.0
			_attente = AVANT_L_IMPACT
			tir = {}
			_montrer_le_coup(e, c, cible, vers, de_loin)
			e["de_loin"] = de_loin
			e["magie"] = de_loin and tir.is_empty()
		&"degats":
			m["pv"] = int(e["pv"])
			if int(e["degats"]) > 0:
				# Deux dégâts à la suite (coup puis marque) s'affichent côte à côte.
				var memes := textes.filter(func(t: Dictionary) -> bool: return t["id"] == c.id).size()
				textes.append({"id": c.id, "place": m["place"] + Vector2(0.7 * memes, 0), "texte": "-%d" % int(e["degats"]), "temps": 0.0, "part": 0.0})
				effet.emit({"geste": &"impact", "place": _milieu(c), "vers": _dernier_sens, "taille": 1.15 * c.taille, "magie": _magie_de(e)})
			m["geste"] = "touche" if m["pv"] > 0 else "chute"
			m["temps"] = 0.0
			_derniere_magie = _magie_de(e)
			_attente = APRES_LES_DEGATS if m["pv"] > 0 else APRES_UNE_CHUTE
			# Un monstre tué se défait aussitôt, sans tomber d'abord.
			if m["pv"] <= 0 and c.camp != Combattant.JOUEUR and _meurt_ensuite(c):
				_attente = 0.0
		&"mot":
			if e.has("pv"):
				m["pv"] = int(e["pv"])
			var ici := textes.filter(func(t: Dictionary) -> bool: return t["id"] == c.id).size()
			textes.append({"id": c.id, "place": m["place"] + Vector2(-0.4, -0.45 * ici), "texte": str(e["texte"]), "ton": str(e["ton"]),
				"temps": 0.0, "part": 0.0})
			_attente = maxf(_attente, APRES_UN_MOT)
		&"mort":
			m["mort"] = true
			if a_disparu(c):
				effet.emit({"geste": &"disparition", "place": _milieu(c), "vers": _dernier_sens, "taille": 0.98 * c.taille,
					"magie": _derniere_magie, "id": c.id})
				_attente = PENDANT_LA_DISPARITION
	evenement_joue.emit(e)


## Les particules d'un coup ou d'un sort. Une flèche garde son trait.
func _montrer_le_coup(e: Dictionary, c: Combattant, cible: Combattant, vers: Vector2, de_loin: bool) -> void:
	var magie := _magie_de(e)
	var d_arme := magie == "arme"
	if not vers.is_zero_approx():
		_dernier_sens = vers.normalized()
	if e["nom"] == &"sort":
		effet.emit({"geste": &"charge", "place": _main(c), "magie": magie, "taille": c.taille})
		if cible == null:
			# Rien n'est blessé (soin, protection, peur) : la magie entoure ceux qu'elle touche.
			var touches: Array = e.get("cibles", [])
			for id in (touches if not touches.is_empty() else [c.id]):
				var touche := _combattant(str(id))
				if touche:
					effet.emit({"geste": &"aura", "place": _milieu(touche), "taille": touche.taille, "attente": DEPART_DE_LA_LAME,
						"magie": magie if touche.camp != c.camp else "soin"})
			return
	if vers.is_zero_approx():
		return
	if de_loin and d_arme and (e.get("arme", false) or c.personnage == null):
		tir = {"de": _milieu(c), "vers": _milieu(cible), "part": 0.0}
	elif de_loin or e["nom"] == &"sort":
		if e["nom"] != &"sort":
			effet.emit({"geste": &"charge", "place": _main(c), "magie": magie, "taille": c.taille})
		effet.emit({"geste": &"vol", "place": _main(c), "vers": _milieu(cible) - _main(c), "magie": magie, "attente": DEPART_DE_LA_LAME})
	elif _GRIFFES.any(func(mot: String) -> bool: return str(e.get("avec", "")).to_lower().contains(mot)):
		effet.emit({"geste": &"griffes", "place": _milieu(cible), "vers": vers, "taille": cible.taille,
			"magie": "griffes" if d_arme else magie, "attente": DEPART_DE_LA_LAME})
	else:
		effet.emit({"geste": &"taillade", "place": _main(c), "vers": vers, "taille": 1.15 * c.taille, "magie": magie,
			"attente": DEPART_DE_LA_LAME, "teinte": Personnage3D.LUMIERES.get(Personnage3D.nom_de_planche(c.personnage))})


static func _magie_de(e: Dictionary) -> String:
	return EffetDeCombat.famille(str(e.get("type", "force")))


func _milieu(c: Combattant) -> Vector2:
	return _montre(c)["place"] + Vector2.ONE * c.taille * 0.5


## À hauteur de poitrine pour un personnage debout ; au milieu d'un pion rond.
func _main(c: Combattant) -> Vector2:
	return _milieu(c) + (Vector2(0, -0.3) if Personnage3D.planche_de(c.personnage) else Vector2.ZERO)


func _meurt_ensuite(c: Combattant) -> bool:
	return _file.any(func(e: Dictionary) -> bool: return e["nom"] == &"mort" and str(e["id"]) == c.id)


## Le combattant suit son chemin case par case, à vitesse constante.
func _commencer_la_marche(c: Combattant, m: Dictionary, e: Dictionary) -> void:
	var points := PackedVector2Array([m["place"]])
	for case_du_chemin: Vector2i in e.get("chemin", [e["case"]]):
		points.append(Vector2(case_du_chemin))
	var longueur := 0.0
	for i in range(1, points.size()):
		longueur += points[i - 1].distance_to(points[i])
	if is_zero_approx(longueur):
		return
	var planche := Personnage3D.planche_de(c.personnage)
	m["geste"] = "marche"
	m["temps"] = 0.0
	_en_cours = {"id": c.id, "points": points, "longueur": longueur, "temps": 0.0, "planche": planche,
		"duree": minf(DEPLACEMENT_MAX_3D, longueur * PAS_3D) if planche else minf(DEPLACEMENT_MAX, longueur * PAS)}


func _continuer_le_pas(delta: float) -> void:
	var m: Dictionary = _montres[_en_cours["id"]]
	_en_cours["temps"] += delta
	m["temps"] += Personnage3D.temps_de_marche(_en_cours["planche"], _en_cours["longueur"] * delta / _en_cours["duree"], HAUTEUR_3D)
	var points: PackedVector2Array = _en_cours["points"]
	var part := clampf(_en_cours["temps"] / _en_cours["duree"], 0.0, 1.0)
	if part >= 1.0:
		m["place"] = points[-1]
		m["geste"] = "repos"
		_en_cours = {}
		return
	var reste: float = part * _en_cours["longueur"]
	for i in range(1, points.size()):
		var troncon := points[i - 1].distance_to(points[i])
		if reste <= troncon and troncon > 0.0:
			m["place"] = points[i - 1].lerp(points[i], reste / troncon)
			m["ligne"] = Personnage3D.direction(points[i] - points[i - 1])
			return
		reste -= troncon
