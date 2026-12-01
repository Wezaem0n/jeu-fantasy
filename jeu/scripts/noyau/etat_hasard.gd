class_name EtatHasard
extends RefCounted
## Le hasard d'une partie : sa seed et les flux encore ouverts.
##
## Un flux est « ouvert » tant que son contexte dure : le combat en cours,
## le butin du jour, les prix du mois… On le ferme quand le contexte est fini,
## pour que la sauvegarde reste petite.
## La sauvegarde garde vers_dict(), et depuis_dict() remet tout en place.

var seed_partie: int = 0
## Version du hasard qui a créé la partie (voir Hasard.VERSION).
var version: int = Hasard.VERSION

## Clé texte du flux -> FluxHasard.
var _flux_ouverts: Dictionary = {}


func _init(seed_de_partie: int = 0) -> void:
	seed_partie = seed_de_partie


## Le flux de ce domaine et de ce contexte. S'il est déjà ouvert, on reprend
## où il en était ; sinon il démarre au début de sa suite.
func flux(domaine: String, contexte: Array = []) -> FluxHasard:
	var cle := Hasard._cle_texte(domaine, contexte)
	if not _flux_ouverts.has(cle):
		_flux_ouverts[cle] = Hasard.flux(seed_partie, domaine, contexte)
	return _flux_ouverts[cle]


## Un tirage sans mémoire, pour la génération (voir Hasard.valeur).
func valeur(domaine: String, contexte: Array = []) -> float:
	return Hasard.valeur(seed_partie, domaine, contexte)


## À appeler quand le contexte est fini (combat terminé, jour passé…).
func fermer(domaine: String, contexte: Array = []) -> void:
	_flux_ouverts.erase(Hasard._cle_texte(domaine, contexte))


func nombre_de_flux_ouverts() -> int:
	return _flux_ouverts.size()


func vers_dict() -> Dictionary:
	var flux_sauves := {}
	for cle: String in _flux_ouverts:
		flux_sauves[cle] = (_flux_ouverts[cle] as FluxHasard).etat()
	return {
		"seed": str(seed_partie),
		"code": Hasard.seed_vers_code(seed_partie),
		"version": version,
		"flux": flux_sauves,
	}


## Renvoie null si la sauvegarde vient d'une autre version du hasard :
## elle ne redonnerait pas le même monde.
static func depuis_dict(donnees: Dictionary) -> EtatHasard:
	if int(donnees.get("version", -1)) != Hasard.VERSION:
		push_error("Sauvegarde créée avec une autre version du hasard (%s), le jeu est en version %d." % [donnees.get("version"), Hasard.VERSION])
		return null
	var etat := EtatHasard.new(str(donnees.get("seed", "0")).to_int())
	var flux_sauves: Dictionary = donnees.get("flux", {})
	for cle: String in flux_sauves:
		etat._flux_ouverts[cle] = FluxHasard.depuis_etat(flux_sauves[cle])
	return etat
