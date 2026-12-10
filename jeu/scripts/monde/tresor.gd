class_name Tresor
extends RefCounted
## Le trésor des groupes vaincus (fil [05], 10 décembre, Proposé ; drapeau « actif » de
## donnees/reglages/tresor_v1.json).
##
## - Valeur d'un groupe V = po_par_xp(anneau) × XP bruts (XP D&D sans multiplicateur).
## - Trésor individuel : 25 % de V en pièces, porté par les créatures tuées ou rendues ;
##   rien pour les bêtes ni les sources (morts-vivants, élémentaires, artificiels, fiélons,
##   célestes : les types qui ne se reproduisent pas, modèle 5.6 de [05]).
## - Amas, quand le dernier membre d'un groupe en repaire tombe : 112,5 % de V (150 % pour
##   des bêtes) ; 70 % en pièces et 30 % en gemmes et objets d'art aux paliers 1-2, 50/50
##   ensuite ; un objet magique en plus selon le palier (25/40/50/60 %).
## - Chaque part vaut sa moyenne × 2d6 / 7. Individus nommés (rangs rare et boss) : V × 2
##   et un objet magique assuré.
## Les tirages viennent du flux « butin » de la rencontre.

const CHEMIN := "res://donnees/reglages/tresor_v1.json"
const GEMMES := "tresor-gemmes-et-objets-d-art"
const OBJET_MAGIQUE := "equipement-objets-magiques-classiques"

static var _donnees: Dictionary = {}


static func donnees() -> Dictionary:
	if _donnees.is_empty():
		var lu: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHEMIN))
		if lu is Dictionary:
			_donnees = lu
	return _donnees


static func actif() -> bool:
	return bool(donnees().get("actif", false))


static func ligne_anneau(anneau: int) -> Dictionary:
	var lignes: Array = donnees().get("par_anneau", [])
	for l: Dictionary in lignes:
		if int(l["anneau"]) == anneau:
			return l
	return lignes[clampi(anneau - 1, 0, lignes.size() - 1)] if not lignes.is_empty() else {}


static func palier_de(anneau: int) -> int:
	return int(ligne_anneau(anneau).get("palier", 1))


static func po_par_xp(anneau: int) -> float:
	return float(ligne_anneau(anneau).get("po_par_xp", 0.0))


## Une part tirée : moyenne × 2d6 / 7, en pc.
static func _part(flux: FluxHasard, moyenne_po: float) -> int:
	return floori(moyenne_po * 100.0 * flux.des(2, 6) / 7.0)


## Ce que rapporte un combat : {or_pc, objets}. monstres : [{xp, type, rang, tombe}]
## (tombe = tué ou rendu) ; amas : le groupe en repaire vient d'être anéanti ;
## xp_groupe : les XP bruts de tout le groupe (pour l'amas).
static func tirer(flux: FluxHasard, monstres: Array, anneau: int, amas: bool, xp_groupe: int) -> Dictionary:
	var d := donnees()
	var taux := po_par_xp(anneau)
	var xp_individuel := 0
	var nomme := false
	var tous_betes := not monstres.is_empty()
	for m: Dictionary in monstres:
		var type := str(m.get("type", ""))
		if not (d.get("types_betes", []) as Array).has(type):
			tous_betes = false
		if not bool(m.get("tombe", false)):
			continue
		if (d.get("rangs_nommes", []) as Array).has(str(m.get("rang", ""))):
			nomme = true
		if not (d.get("types_betes", []) as Array).has(type) and not (d.get("types_sources", []) as Array).has(type):
			xp_individuel += int(m.get("xp", 0))
	var multiplicateur := 2.0 if nomme else 1.0
	var or_pc := 0
	var objets: Array = []
	if xp_individuel > 0:
		or_pc += _part(flux, 0.25 * taux * xp_individuel * multiplicateur)
	var palier := palier_de(anneau)
	if amas:
		var valeur := (1.5 if tous_betes else 1.125) * taux * xp_groupe * multiplicateur
		var part_pieces := 0.7 if palier <= 2 else 0.5
		or_pc += _part(flux, valeur * part_pieces)
		var gemmes := _part(flux, valeur * (1.0 - part_pieces))
		if gemmes > 0:
			objets.append({"uid": "", "objet": GEMMES, "etat": "neuf", "nom": "Gemmes et objets d'art", "valeur_pc": gemmes,
				"charges": null, "harmonisation": false, "identifie": true, "note": ""})
	var magique: Dictionary = (d.get("objets_magiques", {}) as Dictionary).get(str(palier), {})
	if (amas and flux.reussite(roundi(float(magique.get("chance", 0.0)) * 100.0))) or nomme:
		objets.append(objet_magique(flux, str(magique.get("rarete", "commun"))))
	return {"or_pc": or_pc, "objets": objets}


## Un objet magique non identifié de la rareté du palier (« commun ou peu commun » : l'une
## ou l'autre à pile ou face).
static func objet_magique(flux: FluxHasard, raretes: String) -> Dictionary:
	var choix := raretes.split(" ou ")
	var rarete := choix[flux.entier(0, choix.size() - 1)]
	var valeur := int((donnees().get("valeur_rarete_po", {}) as Dictionary).get(rarete, 100))
	return {"uid": "", "objet": OBJET_MAGIQUE, "etat": "neuf", "nom": "Objet magique %s (non identifié)" % rarete,
		"rarete": rarete, "valeur_pc": valeur * 100, "charges": null, "harmonisation": false, "identifie": false, "note": ""}
