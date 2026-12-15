class_name RecettesMonstres
extends RefCounted
## Les pouvoirs génériques des monstres de [02] (recettes_v1_monstres.json, Proposé (provisoire)) :
## une capacité générique (Multiattaque, Souffle…) est réglée monstre par monstre avec
## « param:x », lu dans parametres[capacité].x de la fiche du monstre. Un même générique lié
## deux fois prend le suffixe ~2. effets_propres = une capacité propre au monstre.

const PREFIXE := "param:"


## Les capacités du monstre, réglées par ses paramètres.
static func capacites_du_monstre(fiche: FicheData, catalogue: Catalogue) -> Array[FicheData]:
	var resultat: Array[FicheData] = []
	var parametres: Dictionary = fiche.valeur("parametres", {})
	for id_capacite: Variant in fiche.valeur("capacites", []):
		var id := str(id_capacite)
		var base := catalogue.fiche(StringName(id.get_slice("~", 0)))
		if base == null:
			continue
		var reglage: Variant = parametres.get(id, null)
		if reglage is Dictionary or _a_des_parametres(base.fiche):
			resultat.append(reglee(base, reglage if reglage is Dictionary else {}, id))
		else:
			resultat.append(base)
	var propres: Array = fiche.valeur("effets_propres", [])
	if not propres.is_empty():
		var propre := FicheData.new()
		propre.identifiant = StringName("%s@propres" % fiche.identifiant)
		propre.categorie = &"capacites"
		propre.nom = "Pouvoirs propres"
		propre.fiche = {"nom": "Pouvoirs propres", "effets": propres.duplicate(true)}
		resultat.append(propre)
	return resultat


## Une copie de la capacité avec ses « param:x » remplacés.
static func reglee(base: FicheData, parametres: Dictionary, id: String = "") -> FicheData:
	var copie := FicheData.new()
	copie.identifiant = StringName(id) if not id.is_empty() else base.identifiant
	copie.categorie = base.categorie
	copie.nom = base.nom
	copie.sous_categorie = base.sous_categorie
	copie.licence = base.licence
	copie.tri = base.tri
	copie.fiche = remplacer(base.fiche.duplicate(true), parametres)
	copie.reglages_jeu = base.reglages_jeu.duplicate(true)
	return copie


## Remplace les « param:x » d'une valeur : seuls, par la valeur du paramètre (nombre,
## dés, liste…) ; dans un texte, par son écriture (« degats_au_plus_param:seuil »).
static func remplacer(valeur: Variant, parametres: Dictionary) -> Variant:
	if valeur is Dictionary:
		var copie := {}
		for cle: Variant in valeur:
			copie[cle] = remplacer(valeur[cle], parametres)
		return copie
	if valeur is Array:
		var liste: Array = []
		for element: Variant in valeur:
			liste.append(remplacer(element, parametres))
		return liste
	if valeur is String and (valeur as String).contains(PREFIXE):
		var texte := valeur as String
		if texte.begins_with(PREFIXE) and not texte.contains(" "):
			var nom := texte.trim_prefix(PREFIXE)
			if parametres.has(nom) or not RegEx.create_from_string("[^a-z_]").search(nom):
				return parametres.get(nom, null)
		# Dans un texte (« pas_subi_param:sauf_depuis_mon_tour ») : les noms connus, du plus
		# long au plus court, pour ne pas avaler la suite du texte.
		var noms := parametres.keys()
		noms.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).length() > str(b).length())
		for nom: Variant in noms:
			texte = texte.replace(PREFIXE + str(nom), str(parametres[nom]))
		return texte
	return valeur


static func _a_des_parametres(valeur: Variant) -> bool:
	if valeur is Dictionary:
		return (valeur as Dictionary).values().any(func(v: Variant) -> bool: return _a_des_parametres(v))
	if valeur is Array:
		return (valeur as Array).any(func(v: Variant) -> bool: return _a_des_parametres(v))
	return valeur is String and (valeur as String).contains(PREFIXE)


## Le nom d'une attaque, écrit comme dans les conditions des recettes (« Absorption de vie »
## → « absorption_de_vie », « Griffes » → « griffes »).
static func nom_normalise(nom: String) -> String:
	var texte := nom.to_lower().strip_edges()
	for paire: Array in [["é", "e"], ["è", "e"], ["ê", "e"], ["à", "a"], ["â", "a"], ["î", "i"], ["ô", "o"], ["û", "u"], ["ç", "c"], ["'", "_"], [" ", "_"]]:
		texte = texte.replace(paire[0], paire[1])
	return texte
