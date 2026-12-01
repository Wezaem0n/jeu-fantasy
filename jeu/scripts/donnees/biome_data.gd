@tool
class_name BiomeData
extends Resource
## Un biome (forêt, montagne, désert…), rangé comme la « Fiche Environnement ».
##
## Chaque biome est un fichier .tres dans le dossier donnees/biomes.
## Pour en ajouter un : duplique un fichier existant, change ses valeurs dans
## l'Inspecteur, puis ajoute-le à la liste « Biomes » du nœud Carte.

@export_group("Identité")
## Nom affiché en jeu.
@export var nom: String = ""
## Nom court unique utilisé par le jeu.
@export var identifiant: StringName = &""
## Paysage et ambiance.
@export_multiline var description: String = ""
@export_enum("SRD", "Générique", "Renommé") var statut_licence: String = "Générique"
@export_enum("Version 1", "Patch plus tard", "Écarté") var version: String = "Version 1"
@export_enum("Environnement de base", "Terrain ajouté", "Plan d'existence") var famille: String = "Environnement de base"

@export_group("Génération de la carte")
## Les trois fourchettes ci-dessous vont de 0 (le plus bas) à 1 (le plus haut).
## Une case prend ce biome si sa température, son humidité et son altitude
## tombent toutes dans les fourchettes.
@export_range(0, 1, 0.01) var temperature_min: float = 0.0
@export_range(0, 1, 0.01) var temperature_max: float = 1.0
@export_range(0, 1, 0.01) var humidite_min: float = 0.0
@export_range(0, 1, 0.01) var humidite_max: float = 1.0
@export_range(0, 1, 0.01) var altitude_min: float = 0.0
@export_range(0, 1, 0.01) var altitude_max: float = 1.0
## Pourcentage moyen de cases visé (indicatif, pour équilibrer les fourchettes).
@export_range(0, 100, 1) var part_de_la_carte: float = 10.0
## Identifiants des biomes qui peuvent le border (pas encore utilisé par le générateur).
@export var biomes_voisins: PackedStringArray = PackedStringArray()
## Si deux biomes conviennent à une même case, celui qui a la priorité la plus haute gagne.
@export var priorite: int = 0

@export_group("Types de cases")
## Une ligne par type de case (ex. forêt dense, clairière, ruisseau).
@export var types_cases: Array[TypeCaseData] = []

@export_group("À remplir plus tard")
## Chaque ligne : ressource, cases où elle apparaît, fréquence, rendement, exploitation.
@export var ressources: Array[Dictionary] = []
## Chaque ligne : monstre, fréquence, taille des groupes, niveau, moment, rang.
@export var monstres: Array[Dictionary] = []
## Donjons et lieux magiques possibles, avec leur fréquence.
@export var structures: Array[Dictionary] = []
## Événements (brouillard, tempête de neige), chance par tour et effets.
@export var meteo: Array[Dictionary] = []
## Vision réduite, monstres plus nombreux…
@export var effets_de_nuit: String = ""
## Réservé aux classes (ex. terrain favori du Rôdeur). Vide pour l'instant.
@export var modificateurs_classes: Array[Dictionary] = []


## Vrai si une case avec ces valeurs (entre 0 et 1) peut appartenir à ce biome.
func correspond(temperature: float, humidite: float, altitude: float) -> bool:
	return (
		temperature >= temperature_min and temperature <= temperature_max
		and humidite >= humidite_min and humidite <= humidite_max
		and altitude >= altitude_min and altitude <= altitude_max
	)


## Choisit un type de case selon les proportions.
## « valeur » va de 0 à 1 : 0,25 tombe dans les premiers 25 % de la liste, etc.
func choisir_type_case(valeur: float) -> TypeCaseData:
	if types_cases.is_empty():
		return null
	var total := 0.0
	for type_case in types_cases:
		total += type_case.proportion
	var seuil := valeur * total
	var cumul := 0.0
	for type_case in types_cases:
		cumul += type_case.proportion
		if seuil <= cumul:
			return type_case
	return types_cases.back()
