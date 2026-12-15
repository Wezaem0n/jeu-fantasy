class_name BilanDeFin
extends RefCounted
## Les textes de l'écran de défaite (fil [04], narration/textes/fin_de_partie_textes.json,
## Proposé), quand tous les héros sont morts (Alexandre, 15 déc., Validé) : titre, annonce,
## état de la ville, résumé chiffré, épitaphe et boutons. Une ligne du résumé dont une valeur
## manque (quêtes, histoires, finale, factions pas encore suivies) n'est pas affichée.
## L'annonce est tirée par le flux « textes », « fin_de_partie ».

const CHEMIN := "res://donnees/textes/fin_de_partie_textes.json"
const JOURS_PAR_AN := 360
## Sous ce nombre de jours, l'épitaphe « partie courte ».
const PARTIE_COURTE_JOURS := 30


static func textes() -> Dictionary:
	var fichier := FileAccess.open(CHEMIN, FileAccess.READ)
	if fichier == null:
		return {}
	var lu: Variant = JSON.parse_string(fichier.get_as_text())
	return lu if lu is Dictionary else {}


## Les valeurs des marqueurs connues du moteur ; les autres restent absentes.
static func marqueurs(partie: Partie) -> Dictionary:
	var dernier: Personnage = partie.morts.back() if not partie.morts.is_empty() else null
	var niveau := 0
	for p in partie.groupe + partie.morts:
		niveau = maxi(niveau, p.niveau)
	var jour := dernier.jour_de_mort if dernier else partie.horloge.jour
	var valeurs := {
		"dernier": dernier.nom if dernier else "",
		"heros": partie.morts[0].nom if not partie.morts.is_empty() else "",
		"jour": jour,
		"annee": jour / JOURS_PAR_AN + 1,
		"cause": (dernier.cause_de_mort if dernier else "").to_lower(),
		"lieu": _lieu(partie),
		"or": partie.tresor_pc / 100,
		"niveau": niveau,
		"seed": partie.hasard.seed_partie if partie.hasard else 0,
	}
	if partie.ville and partie.villes.has(Partie.VILLE_DE_DEPART):
		valeurs["ville"] = "La ville"
		valeurs["niveau_ville"] = String(partie.ville.niveau).capitalize()
		valeurs["habitants"] = partie.ville.habitants
	return valeurs


static func _lieu(partie: Partie) -> String:
	if partie.monde() == null or not partie.monde().contient(partie.position):
		return "la route"
	var biome := partie.monde().biome(partie.position)
	var fiche := partie.catalogue.fiche(biome) if partie.catalogue and partie.catalogue.a(biome) else null
	return fiche.nom.to_lower() if fiche else "la route"


## L'écran entier : {titre, annonce, ville, resume (lignes), epitaphe, boutons}.
static func ecran(partie: Partie) -> Dictionary:
	var t := textes()
	if t.is_empty():
		return {}
	var m := marqueurs(partie)
	var flux := Hasard.flux(m["seed"], "textes", ["fin_de_partie"])
	var annonce := str(flux.choisir(t.get("annonce", [""])))
	var ville: Dictionary = t.get("ville", {})
	var etat := "debout" if m.has("ville") else ("detruite" if partie.ville != null else "sans_ville")
	var resume: Array[String] = []
	for ligne: Variant in (t.get("resume", {}) as Dictionary).get("lignes", []):
		var texte := _remplir(str(ligne), m)
		if not texte.is_empty():
			resume.append(texte)
	var epitaphes: Dictionary = t.get("epitaphe", {})
	var epitaphe := str(epitaphes.get("partie_courte" if int(m["jour"]) < PARTIE_COURTE_JOURS else "defaut", ""))
	return {
		"titre": str(t.get("titre", "")),
		"annonce": _remplir(annonce, m, true),
		"ville": _remplir(str(ville.get(etat, "")), m, true),
		"resume": resume,
		"epitaphe": epitaphe,
		"boutons": (t.get("boutons", {}) as Dictionary).duplicate(),
	}


## Remplace les {marqueurs}. Une valeur absente, vide ou nulle vide la ligne, sauf
## « garder » (annonce, ville) où elle devient un blanc.
static func _remplir(texte: String, m: Dictionary, garder: bool = false) -> String:
	var re := RegEx.create_from_string("\\{([a-z_]+)\\}")
	var resultat := texte
	for trouve in re.search_all(texte):
		var cle := trouve.get_string(1)
		var valeur: Variant = m.get(cle, null)
		if valeur == null or str(valeur).is_empty() or (valeur is int and valeur == 0 and cle != "seed"):
			if not garder:
				return ""
			valeur = ""
		resultat = resultat.replace("{%s}" % cle, str(valeur))
	return resultat
