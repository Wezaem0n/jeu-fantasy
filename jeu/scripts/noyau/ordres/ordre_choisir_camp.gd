class_name OrdreChoisirCamp
extends Ordre
## Choisir le camp de la nuit ([01], Proposé ; Proposé (provisoire), fil [06]) : caché (pas de feu ;
## un monstre doit réussir sa Perception contre la Discrétion du camp) ou avec feu (repéré
## sans test par les groupes à 2 cases au plus qui sortent, mais le feu éclaire le combat).
## Une garde veille toujours (automatique) : le camp n'est jamais surpris. Gratuit, valable
## jusqu'à ce qu'on change d'avis.

const MODES: Array[StringName] = [&"cache", &"feu"]

var mode: StringName = &"cache"


func _init(mode_du_camp: StringName = &"cache") -> void:
	mode = mode_du_camp


func type() -> StringName:
	return &"choisir_camp"


func parametres() -> Dictionary:
	return {"mode": String(mode)}


func charger_parametres(donnees: Dictionary) -> void:
	mode = StringName(str(donnees.get("mode", "cache")))


func possible_sans_heros() -> bool:
	return true


func verifier(_partie: Partie) -> String:
	if not MODES.has(mode):
		return "Camp inconnu : %s." % mode
	return ""


func appliquer(partie: Partie) -> void:
	partie.camp = mode
	partie.bus.annoncer(&"camp_choisi", {"mode": String(mode)})
