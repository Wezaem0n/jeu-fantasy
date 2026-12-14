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
## - Chaque part vaut sa moyenne × 2d6 / 7 (un seul jet pour l'amas, partagé ensuite entre
##   pièces et gemmes). Individus nommés (rangs rare et boss) : V × 2 et un objet magique de
##   la rareté assurée du palier, en plus de la chance de l'amas.
## - Objet magique : rareté tirée selon la répartition du palier (tirage_objets), puis un
##   objet de cette rareté parmi les 56 de [05] (objets_magiques_v1.json), poids 2 pour un
##   consommable. Valeur = prix D&D de la fiche (consommable : moitié, déjà dans le prix).
## - Options en attente d'Alexandre (désactivées) : puits d'or (paliers 3-4, la moitié des
##   pièces de l'amas devient un objet magique de même valeur).
## Les tirages viennent du flux « butin » de la rencontre. Les fonctions « valeur_* »
## sont pures (2d6 donné), pour les cas de test de [05].

const CHEMIN := "res://donnees/reglages/tresor_v1.json"
const GEMMES := "tresor-gemmes-et-objets-d-art"
const OBJET_MAGIQUE := "equipement-objets-magiques-classiques"
const CHEMIN_OBJETS := "res://donnees/reglages/objets_magiques_v1.json"

static var _donnees: Dictionary = {}
static var _objets: Array = []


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


## Les 56 objets magiques de [05] : [{id, nom, rarete, consommable, harmonisation, prix}].
static func objets() -> Array:
	if _objets.is_empty():
		var lu: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHEMIN_OBJETS))
		if lu is Dictionary:
			for o: Dictionary in (lu as Dictionary).get("objets", []):
				var f: Dictionary = o.get("fiche", {})
				_objets.append({"id": str(o["id"]), "nom": str(o["nom"]), "rarete": str(f.get("rarete", "commun")),
					"consommable": bool(f.get("consommable", false)), "harmonisation": bool(f.get("harmonisation", false)),
					"prix": int(f.get("prix", 0))})
	return _objets


## V = po_par_xp(anneau) × XP bruts, × 2 pour un nommé.
static func valeur_groupe(anneau: int, xp_bruts: int, nomme: bool = false) -> float:
	return po_par_xp(anneau) * xp_bruts * (2.0 if nomme else 1.0)


## Le trésor individuel en po pour un 2d6 donné : 25 % de V × 2d6 / 7 ; rien pour les
## bêtes et les sources.
static func valeur_individuelle(v: float, type: String, deux_d6: int) -> float:
	var d := donnees()
	if (d.get("types_betes", []) as Array).has(type) or (d.get("types_sources", []) as Array).has(type):
		return 0.0
	return 0.25 * v * deux_d6 / 7.0


## L'amas en po pour un 2d6 donné : {amas, pieces, gemmes} ; 112,5 % de V (150 % pour des
## bêtes), 70/30 aux paliers 1-2, 50/50 ensuite.
static func valeur_amas(v: float, betes: bool, palier: int, deux_d6: int) -> Dictionary:
	var amas := (1.5 if betes else 1.125) * v * deux_d6 / 7.0
	var part_pieces := 0.7 if palier <= 2 else 0.5
	return {"amas": amas, "pieces": amas * part_pieces, "gemmes": amas * (1.0 - part_pieces)}


static func rarete_assuree(palier: int) -> String:
	return str(((donnees().get("tirage_objets", {}) as Dictionary).get("nomme_rarete_assuree", {}) as Dictionary).get(str(palier), "peu commun"))


## Ce que rapporte un combat : {or_pc, objets}. monstres : [{xp, type, rang, tombe}]
## (tombe = tué ou rendu) ; amas : le groupe en repaire vient d'être anéanti ;
## xp_groupe : les XP bruts de tout le groupe (pour l'amas).
static func tirer(flux: FluxHasard, monstres: Array, anneau: int, amas: bool, xp_groupe: int) -> Dictionary:
	var d := donnees()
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
	var or_pc := 0
	var objets: Array = []
	if xp_individuel > 0:
		or_pc += floori(valeur_individuelle(valeur_groupe(anneau, xp_individuel, nomme), "", flux.des(2, 6)) * 100.0)
	var palier := palier_de(anneau)
	if amas:
		var parts := valeur_amas(valeur_groupe(anneau, xp_groupe, nomme), tous_betes, palier, flux.des(2, 6))
		var pieces_pc := floori(float(parts["pieces"]) * 100.0)
		if bool(d.get("option_puits_or_active", false)) and palier >= 3 and pieces_pc > 0:
			var objet := objet_magique(flux, rarete_assuree(palier))
			objet["valeur_pc"] = pieces_pc / 2
			objets.append(objet)
			pieces_pc -= pieces_pc / 2
		or_pc += pieces_pc
		var gemmes := floori(float(parts["gemmes"]) * 100.0)
		if gemmes > 0:
			objets.append({"uid": "", "objet": GEMMES, "etat": "neuf", "nom": "Gemmes et objets d'art", "valeur_pc": gemmes,
				"charges": null, "harmonisation": false, "identifie": true, "note": ""})
		var tirage: Dictionary = ((d.get("tirage_objets", {}) as Dictionary).get("par_palier", {}) as Dictionary).get(str(palier), {})
		if flux.reussite(roundi(float(tirage.get("chance", 0.0)) * 100.0)):
			objets.append(objet_magique(flux, rarete_tiree(flux, tirage.get("raretes", {"commun": 1.0}))))
	if nomme:
		objets.append(objet_magique(flux, rarete_assuree(palier)))
	return {"or_pc": or_pc, "objets": objets}


## Une rareté tirée selon une répartition {rareté: part}.
static func rarete_tiree(flux: FluxHasard, raretes: Dictionary) -> String:
	var u := flux.reel()
	var cumul := 0.0
	var derniere := "commun"
	for r: String in raretes:
		cumul += float(raretes[r])
		derniere = r
		if u < cumul:
			return r
	return derniere


## Un objet magique non identifié de cette rareté, tiré parmi les objets de [05] (poids 2
## pour un consommable). Sans liste, l'objet générique de la famille.
static func objet_magique(flux: FluxHasard, rarete: String) -> Dictionary:
	var candidats := objets().filter(func(o: Dictionary) -> bool: return o["rarete"] == rarete)
	var total := 0
	for o: Dictionary in candidats:
		total += 2 if o["consommable"] else 1
	var choisi: Dictionary = {}
	if total > 0:
		var tir := flux.entier(1, total)
		for o: Dictionary in candidats:
			tir -= 2 if o["consommable"] else 1
			if tir <= 0:
				choisi = o
				break
	var valeur_po := int(choisi.get("prix", (donnees().get("valeur_rarete_po", {}) as Dictionary).get(rarete, 100)))
	return {"uid": "", "objet": str(choisi.get("id", OBJET_MAGIQUE)), "etat": "neuf",
		"nom": "Objet magique %s (non identifié)" % rarete, "nom_identifie": str(choisi.get("nom", "")),
		"rarete": rarete, "valeur_pc": valeur_po * 100, "charges": null,
		"harmonisation": bool(choisi.get("harmonisation", false)), "identifie": false, "note": ""}
