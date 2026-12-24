class_name Lancement
extends RefCounted
## Ce que le joueur fixe à l'écran Nouvelle partie, une fois pour toutes (tâche 6.3).
##
## Écrit dans la sauvegarde ; avec la liste des ordres, il suffit à rejouer la partie.
## Le monde ne dépend que de la seed et du mode de jeu, jamais du héros.
## Le mode de sauvegarde (D1, Alexandre, 1er décembre) se choisit ici aussi :
## Héroïque par défaut (sauvegarde continue, pas de retour en arrière),
## Récit en option (retour à l'aube d'un des 3 derniers jours).

## Monde ouvert seul en V1 ; Survie entre amis et 1 contre 1 viendront ensuite.
const MODES_DE_JEU: Array[StringName] = [&"monde_ouvert"]
## Une seule difficulté en J1 et en V1 : le champ existe pour ne pas changer le format plus tard.
const DIFFICULTES: Array[StringName] = [&"normale"]
const MODES_DE_SAUVEGARDE: Array[StringName] = [&"heroique", &"recit"]

var seed_partie: int = 0
var mode_jeu: StringName = &"monde_ouvert"
var difficulte: StringName = &"normale"
var mode_sauvegarde: StringName = &"heroique"
## Partir sans ville (nomade, Alexandre, 15 déc., Validé) : pas de ville du joueur au départ ;
## un feu de camp en fonde une plus tard (OrdreFonderVille).
var nomade: bool = false
## L'histoire de la partie (Histoire.CHEMINS), ou "" pour une partie sans histoire. Fixée au
## lancement : une partie déjà commencée garde son histoire, ou son absence d'histoire.
var histoire: StringName = &""
## Les choix de création du héros principal (voir CreationHeros).
var heros: Dictionary = {}


func _init(seed_de_partie: int = 0, choix_heros: Dictionary = {}) -> void:
	seed_partie = seed_de_partie
	heros = CreationHeros.normaliser(choix_heros)


## "" si la partie peut être lancée, sinon la raison, montrée au joueur.
func verifier(catalogue: Catalogue) -> String:
	if seed_partie < 0 or seed_partie > Hasard.MAX_SEED:
		return "Seed hors limites."
	if not MODES_DE_JEU.has(mode_jeu):
		return "Mode de jeu indisponible : %s." % mode_jeu
	if not DIFFICULTES.has(difficulte):
		return "Difficulté inconnue : %s." % difficulte
	if not MODES_DE_SAUVEGARDE.has(mode_sauvegarde):
		return "Mode de sauvegarde inconnu : %s." % mode_sauvegarde
	if histoire != &"" and not Histoire.existe(histoire) and histoire != Histoire.AU_HASARD:
		return "Histoire inconnue : %s." % histoire
	return CreationHeros.verifier(heros, catalogue)


func vers_dict() -> Dictionary:
	return {
		# Écrite en texte, comme les autres grands entiers de la sauvegarde.
		"seed": str(seed_partie),
		"mode_jeu": String(mode_jeu),
		"difficulte": String(difficulte),
		"mode_sauvegarde": String(mode_sauvegarde),
		"nomade": nomade,
		"histoire": String(histoire),
		"heros": heros.duplicate(true),
	}


static func depuis_dict(donnees: Dictionary) -> Lancement:
	var lancement := Lancement.new(int(str(donnees.get("seed", "0"))), donnees.get("heros", {}))
	lancement.mode_jeu = StringName(str(donnees.get("mode_jeu", "monde_ouvert")))
	lancement.difficulte = StringName(str(donnees.get("difficulte", "normale")))
	lancement.mode_sauvegarde = StringName(str(donnees.get("mode_sauvegarde", "heroique")))
	lancement.nomade = bool(donnees.get("nomade", false))
	lancement.histoire = StringName(str(donnees.get("histoire", "")))
	return lancement
