class_name Affinites
extends RefCounted
## L'affinité entre les membres du groupe ([03], affinite_compagnons.json du 10 décembre,
## Proposé ; reprend la fiche « Cohésion du groupe » de l'app). Une valeur de −100 à +100
## par paire, clé = les deux identifiants triés. La loyauté d'un compagnon est son
## affinité avec le héros principal (copiée dans Personnage.affinite).
##
## Codé ici : valeur de départ (peuples, Charisme du héros principal, famille du mort,
## tirage ± 5), événements de la partie (combat gagné, veillée, résurrection, salaire
## impayé, cadeau), cohésion et ses paliers, XP selon la cohésion, Mentor et élève,
## départ à −100. Les effets en combat (réussite, initiative, liens de paire) et les
## ordres risqués viendront avec le combat.
## Le peuple, la faction servie et l'alignement n'existent pas encore sur les personnages
## hors espèce : leurs termes valent 0 en attendant.

const CHEMIN := "res://donnees/reglages/affinite_compagnons.json"
const DOMAINE := "affinite"
const MIN := -100
const MAX := 100
## Espèce du jeu → peuple de la table de [03].
const PEUPLES := {
	&"especes-humain": "Humain", &"especes-nain": "Nain", &"especes-elfe": "Elfe",
	&"especes-halfelin": "Halfelin", &"especes-orc": "Orc", &"especes-drakeide-dragonborn": "Drakéide",
}
## Plafonds par jour des événements répétés.
const PAR_JOUR := {"combat_gagne": 3, "veillee": 1}

static var _donnees: Dictionary = {}

var paires: Dictionary = {}
## « événement|paire » → {jour, n} pour les plafonds journaliers ; « événement|id » → mois.
var compteurs: Dictionary = {}


static func donnees() -> Dictionary:
	if _donnees.is_empty():
		var lecteur := JSON.new()
		if lecteur.parse(FileAccess.get_file_as_string(CHEMIN)) == OK and lecteur.data is Dictionary:
			_donnees = lecteur.data
		else:
			push_error("Affinités illisibles : %s" % CHEMIN)
	return _donnees


static func cle(a: String, b: String) -> String:
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]


func valeur(a: String, b: String) -> int:
	return int(paires.get(cle(a, b), 0))


## Ajoute delta à la paire (bornée). Renvoie le changement réel.
func ajuster(a: String, b: String, delta: int) -> int:
	if a == b or a.is_empty() or b.is_empty():
		return 0
	var avant := valeur(a, b)
	var apres := clampi(avant + delta, MIN, MAX)
	paires[cle(a, b)] = apres
	return apres - avant


## Les points d'un événement de la liste de [03].
static func points(evenement: String) -> int:
	for e: Dictionary in donnees().get("evenements", []):
		if str(e["id"]) == evenement:
			return int(e["points"])
	return 0


## La relation entre deux peuples (« memes », « allies »…) lue dans un sens ou dans l'autre.
static func relation(peuple_a: String, peuple_b: String) -> String:
	var table: Dictionary = donnees().get("depart", {}).get("relations_peuples_v1", {})
	var r: Variant = table.get(peuple_a, {}).get(peuple_b, table.get(peuple_b, {}).get(peuple_a, "neutres"))
	return str(r)


## La valeur de départ d'une nouvelle paire ([03] « depart ») : peuples, Charisme du
## héros principal (+5 × modificateur, paires avec lui seulement), famille du mort,
## tirage ± 5 par la seed.
static func depart(a: Personnage, b: Personnage, seed_partie: int, famille: int = 0) -> int:
	var d: Dictionary = donnees().get("depart", {})
	var total := 0
	var pa := str(PEUPLES.get(a.espece, ""))
	var pb := str(PEUPLES.get(b.espece, ""))
	if not pa.is_empty() and not pb.is_empty():
		total += int(d.get("peuples", {}).get(relation(pa, pb), 0))
	for duo in [[a, b], [b, a]]:
		var h: Personnage = duo[0]
		if h.role == &"heros_principal":
			total += 5 * h.modificateur("charisme")
	total += famille
	total += Hasard.flux(seed_partie, DOMAINE, [cle(a.identifiant, b.identifiant)]).entier(-5, 5)
	return clampi(total, MIN, MAX)


## Un membre arrive : une paire avec chaque autre membre vivant. « mort » est le héros
## mort quand le nouveau héros est de sa famille (R13) : +10 avec chaque compagnon qui
## avait une paire positive avec lui.
func accueillir(nouveau: Personnage, groupe: Array[Personnage], seed_partie: int, mort: Personnage = null) -> void:
	for autre in groupe:
		if autre == nouveau or autre.mort:
			continue
		var famille := 0
		if mort and valeur(mort.identifiant, autre.identifiant) > 0:
			famille = 10
		paires[cle(nouveau.identifiant, autre.identifiant)] = depart(nouveau, autre, seed_partie, famille)


## Un membre quitte le groupe pour de bon : ses paires sont effacées.
func oublier(identifiant: String) -> void:
	for k: String in paires.keys():
		if identifiant in k.split("|"):
			paires.erase(k)


## Un événement sur toutes les paires entre ces identifiants, avec le plafond par jour.
## Renvoie les paires changées {cle: changement}.
func evenement_groupe(evenement: String, ids: Array[String], jour: int) -> Dictionary:
	var changes := {}
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var delta := evenement_paire(evenement, ids[i], ids[j], jour)
			if delta != 0:
				changes[cle(ids[i], ids[j])] = delta
	return changes


## Un événement sur une paire, avec le plafond par jour s'il y en a un.
func evenement_paire(evenement: String, a: String, b: String, jour: int, pts: int = 0) -> int:
	if a == b:
		return 0
	if PAR_JOUR.has(evenement):
		var k := "%s|%s" % [evenement, cle(a, b)]
		var c: Dictionary = compteurs.get(k, {"jour": jour, "n": 0})
		if int(c["jour"]) != jour:
			c = {"jour": jour, "n": 0}
		if int(c["n"]) >= int(PAR_JOUR[evenement]):
			return 0
		c["n"] = int(c["n"]) + 1
		compteurs[k] = c
	return ajuster(a, b, pts if pts != 0 else points(evenement))


## Vrai (et noté) si l'événement mensuel n'a pas encore eu lieu ce mois pour cet identifiant.
func une_fois_par_mois(evenement: String, identifiant: String, mois: int) -> bool:
	var k := "%s|%s" % [evenement, identifiant]
	if int(compteurs.get(k, 0)) == mois:
		return false
	compteurs[k] = mois
	return true


## La cohésion : moyenne des paires entre les identifiants présents (0 à moins de 2).
func cohesion(ids: Array[String]) -> float:
	var somme := 0.0
	var n := 0
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			somme += valeur(ids[i], ids[j])
			n += 1
	return somme / n if n > 0 else 0.0


## Le palier de cohésion (Soudé, Uni, Neutre, Tendu, Brisé) de [03].
static func palier(coh: float) -> Dictionary:
	for p: Dictionary in donnees().get("effets", {}).get("cohesion_du_groupe", {}).get("paliers", []):
		if coh >= float(p["min"]):
			return p
	return {"nom": "Brisé", "min": MIN}


## L'XP du combat selon la cohésion : de −10 % à +10 % (cohésion ÷ 10 en %).
static func mult_xp(coh: float) -> float:
	return 1.0 + clampf(coh / 10.0, -10.0, 10.0) / 100.0


## Mentor et élève : +10 % d'XP pour l'élève quand une paire d'au moins 40 a 3 niveaux
## d'écart ou plus avec un membre présent plus haut que lui.
func est_eleve(p: Personnage, presents: Array[Personnage]) -> bool:
	var lien: Dictionary = {}
	for l: Dictionary in donnees().get("effets", {}).get("liens_de_paire", []):
		if str(l["nom"]) == "Mentor et élève":
			lien = l
	var seuil := int(lien.get("min", 40))
	for m in presents:
		if m != p and m.niveau - p.niveau >= 3 and valeur(m.identifiant, p.identifiant) >= seuil:
			return true
	return false


func vers_dict() -> Dictionary:
	return {"paires": paires.duplicate(), "compteurs": compteurs.duplicate(true)}


static func depuis_dict(d: Dictionary) -> Affinites:
	var a := Affinites.new()
	for k: String in d.get("paires", {}):
		a.paires[k] = int(d["paires"][k])
	for k: String in d.get("compteurs", {}):
		var v: Variant = d["compteurs"][k]
		a.compteurs[k] = {"jour": int(v["jour"]), "n": int(v["n"])} if v is Dictionary else int(v)
	return a
