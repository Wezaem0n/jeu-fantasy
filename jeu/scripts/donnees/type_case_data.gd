@tool
class_name TypeCaseData
extends Resource
## Un type de case à l'intérieur d'un biome (ex. « forêt dense », « clairière »).
##
## Chaque champ suit la section « Types de cases » de la fiche Environnement.
## Dans Godot, ouvre un fichier de biome (dossier donnees/biomes) : tu peux
## modifier ces valeurs directement dans l'Inspecteur, sans toucher au code.

@export var nom: String = ""
## Nom court unique utilisé par le code (sans espace ni accent).
@export var identifiant: StringName = &""
## Part de ce type dans le biome, en pourcentage.
@export_range(0, 100, 1) var proportion: float = 100.0
## Points de mouvement dépensés pour entrer sur la case : 1 normal, 2 difficile, 3 très difficile.
@export_range(1, 10, 1) var cout_deplacement: int = 1
## Façons de se déplacer qui permettent d'entrer : "marche", "vol", "nage", "creusement".
## Une case sans "marche" est infranchissable à pied (eau profonde, pic…).
@export var franchissable_par: PackedStringArray = PackedStringArray(["marche", "vol"])
## Esquive ou armure gagnée par une unité sur la case (servira pour le combat).
@export var bonus_defense: int = 0
## Cases de vue gagnées (positif) ou perdues (négatif).
@export var bonus_vision: int = 0
## Si vrai, on ne voit pas au travers (forêt dense, montagne).
@export var bloque_vue: bool = false
## Dégâts ou état subi en entrant (lave, boue, glace). Vide pour l'instant.
@export var effet_en_entrant: String = ""

@export_group("Production par tour")
@export var nourriture: int = 0
@export var production: int = 0
@export var monnaie_or: int = 0
@export var mana: int = 0
## Ferme, mine, scierie, village…
@export var amenagements_possibles: PackedStringArray = PackedStringArray()

@export_group("Visuel")
## Couleur de la case sur la carte du prototype.
@export var couleur: Color = Color.GRAY
## Petit dessin posé sur la case.
@export_enum("aucun", "herbes", "arbres", "montagne", "pic", "vagues", "dunes", "roseaux", "rochers", "neige")
var symbole: String = "aucun"


## Vrai si une unité qui se déplace de cette façon (ex. "marche") peut entrer sur la case.
func est_franchissable(mode: String) -> bool:
	return franchissable_par.has(mode)
