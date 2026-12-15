class_name Catalogue
extends RefCounted
## Toutes les fiches du jeu, retrouvées par leur id de l'app (ex. « monstres-loup »).

var _fiches: Dictionary = {}
var _par_categorie: Dictionary = {}


## Charge tous les FicheData d'un dossier (et de ses sous-dossiers).
static func depuis_dossier(dossier: String = ImporteurFiches.DOSSIER_PAR_DEFAUT) -> Catalogue:
	var catalogue := Catalogue.new()
	for chemin in ImporteurFiches._fichiers_tres(dossier):
		var fiche := load(chemin) as FicheData
		if fiche:
			catalogue.ajouter(fiche)
	catalogue.appliquer_correctifs(DOSSIER_CORRECTIFS)
	return catalogue


## Correctifs de [02] en attente dans l'app (donnees/correctifs/*.json, Proposé (provisoire)) : chaque
## champ remplace celui de la fiche, sauf les effets encore « A_ECRIRE ». Quand l'app sera
## réexportée avec ces corrections, ils ne changeront plus rien.
const DOSSIER_CORRECTIFS: String = "res://donnees/correctifs"


func appliquer_correctifs(dossier: String) -> void:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return
	var noms := Array(acces.get_files())
	noms.sort()
	for nom: String in noms:
		if not nom.ends_with(".json"):
			continue
		var contenu: Variant = JSON.parse_string(FileAccess.get_file_as_string(dossier.path_join(nom)))
		if not contenu is Dictionary:
			continue
		for variante: Dictionary in (contenu as Dictionary).get("variantes", []):
			_ajouter_variante(variante)
		# « correctifs » (sorts de [02]), « fiches » (recettes des capacités de [02]),
		# « pouvoirs_generiques » et « correctifs_monstres » (recettes des monstres de [02]).
		var liste: Array = []
		for cle in ["correctifs", "fiches", "pouvoirs_generiques", "correctifs_monstres", "correctifs_j1_2024"]:
			liste.append_array((contenu as Dictionary).get(cle, []))
		for correctif: Dictionary in liste:
			var id := StringName(str(correctif.get("from", "")))
			var donnees: Dictionary = correctif.get("data", {})
			# Capacité 2024 sans fiche dans l'app (« fiche_a_creer » des recettes de [02]) :
			# on la crée, en attendant l'app (Proposé (provisoire), fil [06]).
			# (Seulement dans un catalogue qui a déjà des capacités : pas dans un export d'essai.)
			if not _fiches.has(id) and bool(donnees.get("fiche_a_creer", false)) and _par_categorie.has(&"capacites"):
				_creer_fiche_de_capacite(id, donnees)
			if not _fiches.has(id):
				continue
			var fiche: FicheData = _fiches[id]
			if donnees.has("nom"):
				fiche.nom = str(donnees["nom"])
			for champ: String in donnees:
				var valeur: Variant = donnees[champ]
				if valeur is String and (valeur as String).begins_with("A_ECRIRE"):
					continue
				# Un état qui n'a pas encore de fiche dans l'app reste en attente.
				if champ == "etat_inflige" and not str(valeur).is_empty() and not _fiches.has(StringName(str(valeur))):
					continue
				fiche.fiche[champ] = valeur


func _creer_fiche_de_capacite(id: StringName, donnees: Dictionary) -> void:
	var cree := FicheData.new()
	cree.identifiant = id
	cree.categorie = &"capacites"
	cree.nom = str(donnees.get("nom", String(id).trim_prefix("capacites-").replace("-", " ").capitalize()))
	cree.sous_categorie = str(donnees.get("sous_classe", ""))
	cree.licence = "srd"
	cree.tri = "v1"
	cree.fiche = {"nom": cree.nom, "niveau_obtention": int(donnees.get("niveau_dnd", 1)), "version": "2024"}
	ajouter(cree)


## Une variante d'une fiche de l'app (Proposé (provisoire), fil [06]) : les objets du marchand qui
## n'ont pas de fiche propre (chemise de mailles, armure de cuir…) copient la fiche de leur
## famille et en changent quelques champs (CA, poids, prix).
func _ajouter_variante(variante: Dictionary) -> void:
	var base := fiche(StringName(str(variante.get("from", ""))))
	var id := StringName(str(variante.get("id", "")))
	if base == null or id == &"" or _fiches.has(id):
		return
	var copie := FicheData.new()
	copie.identifiant = id
	copie.categorie = base.categorie
	copie.nom = str(variante.get("nom", base.nom))
	copie.sous_categorie = base.sous_categorie
	copie.licence = base.licence
	copie.tri = base.tri
	copie.catalogue = base.catalogue.duplicate(true)
	copie.fiche = base.fiche.duplicate(true)
	copie.fiche.merge(variante.get("data", {}), true)
	copie.fiche["nom"] = copie.nom
	ajouter(copie)


func ajouter(fiche: FicheData) -> void:
	_fiches[fiche.identifiant] = fiche
	if not _par_categorie.has(fiche.categorie):
		_par_categorie[fiche.categorie] = [] as Array[FicheData]
	(_par_categorie[fiche.categorie] as Array[FicheData]).append(fiche)


## La fiche de cet id, ou null.
func fiche(identifiant: StringName) -> FicheData:
	return _fiches.get(identifiant)


func a(identifiant: StringName) -> bool:
	return _fiches.has(identifiant)


## Les fiches d'une catégorie, triées par id pour que l'ordre soit toujours le même
## (important pour tirer au hasard dans une liste).
func categorie(nom_categorie: StringName) -> Array[FicheData]:
	var liste: Array[FicheData] = _par_categorie.get(nom_categorie, [] as Array[FicheData]).duplicate()
	liste.sort_custom(func(a: FicheData, b: FicheData) -> bool: return String(a.identifiant) < String(b.identifiant))
	return liste


func nombre() -> int:
	return _fiches.size()
