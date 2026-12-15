class_name CreationHeros
extends RefCounted
## La création du héros principal (tâche 3.1 de [03], écran Nouvelle partie de 6.3).
##
## Caractéristiques : la seed tire 3 séries de 6 valeurs en 4d6 (garder les 3 meilleurs) ;
## le joueur garde une série et place ses valeurs où il veut, puis le bonus
## d'espèce s'ajoute. Pas de relance : recommencer avec la même seed redonne
## les mêmes séries (règle R10, Proposé).
##
## Les choix du joueur tiennent dans un dictionnaire, écrit dans le lancement :
##   {"nom": "Aldric", "espece": "especes-nain", "classe": "classes-guerrier",
##    "serie": 0, "placement": [2, 0, 1, 5, 3, 4]}
## placement[i] = la position, dans la série, de la valeur donnée à
## Personnage.CARACTERISTIQUES[i] (force, dextérité, constitution, intelligence,
## sagesse, charisme). C'est forcément un ordre des 6 positions 0 à 5.
##
## Plus tard (avec [03]) : historique, compétences, alignement, langues, équipement.
## L'héritier ([03] R13) se crée de la même façon, avec ses propres séries.

const NOMBRE_DE_SERIES: int = 3
const VALEURS_PAR_SERIE: int = 6
const LONGUEUR_MAX_NOM: int = 24
## Les tirages de la création ont leur propre domaine : ils ne décalent aucun
## autre dé de la partie, et ils ne dépendent que de la seed.
const DOMAINE: String = "creation"

## Espèces et classes proposées par l'écran en J1 (proposition de [03], Proposé (provisoire)).
## La vérification accepte toute espèce jouable et toute classe du catalogue.
const ESPECES_J1: Array[StringName] = [&"especes-humain", &"especes-nain"]
const CLASSES_J1: Array[StringName] = [&"classes-guerrier", &"classes-magicien", &"classes-roublard",
	&"classes-clerc", &"classes-rodeur", &"classes-occultiste-warlock"]


## Les 3 séries de la seed, chacune de 6 valeurs entre 3 et 18, dans l'ordre du tirage.
static func series(seed_partie: int) -> Array:
	return _tirer_series(Hasard.flux(seed_partie, DOMAINE, ["heros_principal"]))


## Les 3 séries de l'héritier numéro « numero » ([03] R13 : même règle que la création).
static func series_heritier(seed_partie: int, numero: int) -> Array:
	return _tirer_series(Hasard.flux(seed_partie, DOMAINE, ["heritier", numero]))


static func _tirer_series(flux: FluxHasard) -> Array:
	var resultat: Array = []
	for s in NOMBRE_DE_SERIES:
		var serie: Array[int] = []
		for v in VALEURS_PAR_SERIE:
			serie.append(flux.caracteristique_4d6())
		resultat.append(serie)
	return resultat


## Les choix sous leur forme exacte : des entiers là où le JSON a pu mettre 2.0.
## Ce qui n'est pas un entier rond est laissé tel quel, et verifier() le refusera.
static func normaliser(choix: Dictionary) -> Dictionary:
	var propre := choix.duplicate(true)
	if _est_entier(propre.get("serie")):
		propre["serie"] = int(propre["serie"])
	if propre.get("placement") is Array:
		propre["placement"] = (propre["placement"] as Array).map(
			func(position: Variant) -> Variant: return int(position) if _est_entier(position) else position)
	return propre


## "" si les choix sont valables, sinon la raison, montrée au joueur.
static func verifier(choix: Dictionary, catalogue: Catalogue) -> String:
	var nom := str(choix.get("nom", "")).strip_edges()
	if nom.is_empty():
		return "Le héros doit avoir un nom."
	if nom.length() > LONGUEUR_MAX_NOM:
		return "Le nom tient en %d caractères au plus." % LONGUEUR_MAX_NOM
	var espece := catalogue.fiche(StringName(str(choix.get("espece", ""))))
	if espece == null or espece.categorie != &"especes" or not bool(espece.valeur("jouable", false)):
		return "Espèce inconnue ou non jouable : %s." % choix.get("espece", "")
	var classe := catalogue.fiche(StringName(str(choix.get("classe", ""))))
	if classe == null or classe.categorie != &"classes":
		return "Classe inconnue : %s." % choix.get("classe", "")
	var serie: Variant = choix.get("serie", -1)
	if not _est_entier(serie) or int(serie) < 0 or int(serie) >= NOMBRE_DE_SERIES:
		return "Il faut garder une des %d séries." % NOMBRE_DE_SERIES
	if not _est_un_ordre_des_positions(choix.get("placement", [])):
		return "Chaque valeur de la série doit aller sur une caractéristique, une seule fois."
	return ""


## Le héros principal tel que la création le donne. Les choix doivent avoir été vérifiés.
static func creer(choix: Dictionary, seed_partie: int, catalogue: Catalogue) -> Personnage:
	return creer_depuis_series(choix, series(seed_partie), catalogue)


## Comme creer(), avec des séries déjà tirées (celles de l'héritier, par exemple).
static func creer_depuis_series(choix: Dictionary, series_tirees: Array, catalogue: Catalogue) -> Personnage:
	var espece := catalogue.fiche(StringName(str(choix["espece"])))
	var classe := catalogue.fiche(StringName(str(choix["classe"])))
	var serie: Array = series_tirees[int(choix["serie"])]
	var placement: Array = choix["placement"]
	var bonus: Dictionary = espece.valeur("bonus", {})
	var heros := Personnage.new()
	heros.nom = str(choix["nom"]).strip_edges()
	heros.espece = espece.identifiant
	heros.classe = classe.identifiant
	heros.role = &"heros_principal"
	for i in Personnage.CARACTERISTIQUES.size():
		var nom_carac := Personnage.CARACTERISTIQUES[i]
		heros.caracteristiques[nom_carac] = int(serie[int(placement[i])]) + int(bonus.get(nom_carac, 0))
	# PV au niveau 1 : dé de vie au maximum + Constitution (Validé), jamais moins de 1.
	heros.pv_max = maxi(1, int(classe.valeur("pv_depart", 1)) + heros.modificateur("constitution"))
	heros.pv = heros.pv_max
	return heros


## Les choix proposés par défaut à l'arrivée de l'héritier ([03] R13) : espèce et
## classe du mort, nom « Héritier de … », première série, la plus haute valeur sur
## la caractéristique principale de la classe, la suivante en Constitution, les
## autres dans l'ordre de la fiche. Le joueur peut tout changer sauf l'espèce.
static func choix_heritier_par_defaut(attendu: Dictionary, seed_partie: int, catalogue: Catalogue) -> Dictionary:
	var classe := catalogue.fiche(StringName(str(attendu.get("classe", ""))))
	var serie: Array = series_heritier(seed_partie, int(attendu.get("numero", 0)))[0]
	var placement := placement_par_defaut(serie, classe)
	return {
		"nom": "Héritier de %s" % attendu.get("nom_du_mort", ""),
		"espece": str(attendu.get("espece", "")),
		"classe": str(attendu.get("classe", "")),
		"serie": 0,
		"placement": placement,
	}


## Le placement proposé par défaut : la plus haute valeur sur la caractéristique
## principale de la classe, la suivante en Constitution, les autres dans l'ordre de
## la fiche. placement[i] = position dans la série de la valeur de la i-ème caractéristique.
static func placement_par_defaut(serie: Array, classe: FicheData) -> Array:
	var principale := str(classe.valeur("stat_principale", "force")) if classe else "force"
	var ordre_des_caracs: Array[String] = [principale]
	if principale != "constitution":
		ordre_des_caracs.append("constitution")
	for nom_carac in Personnage.CARACTERISTIQUES:
		if not ordre_des_caracs.has(nom_carac):
			ordre_des_caracs.append(nom_carac)
	var positions := range(serie.size())
	# Positions de la série triées de la plus haute valeur à la plus basse (ordre stable).
	positions.sort_custom(func(a: int, b: int) -> bool: return serie[a] > serie[b] or (serie[a] == serie[b] and a < b))
	var placement: Array = []
	placement.resize(serie.size())
	for rang in ordre_des_caracs.size():
		placement[Personnage.CARACTERISTIQUES.find(ordre_des_caracs[rang])] = positions[rang]
	return placement


## Le nouveau héros tel que le joueur l'a créé (R13 : création libre), avec l'XP prévue.
static func creer_heritier(choix: Dictionary, attendu: Dictionary, seed_partie: int, catalogue: Catalogue) -> Personnage:
	var propre := normaliser(choix)
	var heritier := creer_depuis_series(propre, series_heritier(seed_partie, int(attendu.get("numero", 0))), catalogue)
	heritier.xp = int(attendu.get("xp", 0))
	return heritier


static func _est_entier(valeur: Variant) -> bool:
	# Relu depuis du JSON, un entier peut arriver en flottant rond (2.0).
	return valeur is int or (valeur is float and float(valeur) == floorf(valeur))


static func _est_un_ordre_des_positions(placement: Variant) -> bool:
	if not placement is Array or (placement as Array).size() != VALEURS_PAR_SERIE:
		return false
	var vues := {}
	for position: Variant in placement:
		if not _est_entier(position) or int(position) < 0 or int(position) >= VALEURS_PAR_SERIE:
			return false
		vues[int(position)] = true
	return vues.size() == VALEURS_PAR_SERIE
