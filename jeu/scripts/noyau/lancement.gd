class_name Lancement
extends RefCounted
## Ce que le joueur fixe à l'écran Nouvelle partie, une fois pour toutes (tâche 6.3).
##
## Écrit dans la sauvegarde ; avec la liste des ordres, il suffit à rejouer la partie.
## Le monde ne dépend que de la seed et du mode de jeu, jamais du héros.
## Le mode de sauvegarde (Héroïque ou Récit) s'ajoutera ici quand Alexandre aura
## tranché la décision D1.

## Monde ouvert seul en V1 ; Survie entre amis et 1 contre 1 viendront ensuite.
const MODES_DE_JEU: Array[StringName] = [&"monde_ouvert"]
## Une seule difficulté en J1 et en V1 : le champ existe pour ne pas changer le format plus tard.
const DIFFICULTES: Array[StringName] = [&"normale"]

var seed_partie: int = 0
var mode_jeu: StringName = &"monde_ouvert"
var difficulte: StringName = &"normale"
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
	return CreationHeros.verifier(heros, catalogue)


func vers_dict() -> Dictionary:
	return {
		# Écrite en texte, comme les autres grands entiers de la sauvegarde.
		"seed": str(seed_partie),
		"mode_jeu": String(mode_jeu),
		"difficulte": String(difficulte),
		"heros": heros.duplicate(true),
	}


static func depuis_dict(donnees: Dictionary) -> Lancement:
	var lancement := Lancement.new(int(str(donnees.get("seed", "0"))), donnees.get("heros", {}))
	lancement.mode_jeu = StringName(str(donnees.get("mode_jeu", "monde_ouvert")))
	lancement.difficulte = StringName(str(donnees.get("difficulte", "normale")))
	return lancement
