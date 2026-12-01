class_name Partie
extends RefCounted
## L'état complet d'une partie, sans rien afficher.
##
## Tout ce qui doit survivre à un rechargement vit ici (ou dans un objet rangé ici) ;
## la sauvegarde lit vers_dict() et recrée la partie avec depuis_dict().
## Les écrans ne la modifient que par executer(ordre).
##
## Les systèmes à venir (carte, groupe, ville, quêtes, populations) s'ajouteront
## comme champs de la partie, chacun avec son vers_dict / charger_dict.

## À augmenter quand la forme de vers_dict() change sans rester compatible.
const VERSION_FORMAT: int = 1

var hasard: EtatHasard
var horloge := Horloge.new()
var bus := Bus.new()
## Les fiches du jeu. Pas sauvegardé : elles viennent des fichiers du jeu.
var catalogue: Catalogue
## Tous les ordres joués, dans l'ordre : de quoi rejouer la partie à l'identique.
var journal_ordres: Array[Dictionary] = []


func _init(seed_partie: int = 0, catalogue_du_jeu: Catalogue = null) -> void:
	hasard = EtatHasard.new(seed_partie)
	catalogue = catalogue_du_jeu if catalogue_du_jeu else Catalogue.new()
	_relier_horloge()


## Vérifie puis applique un ordre. Renvoie "" s'il a été joué, sinon la raison du refus.
func executer(ordre: Ordre) -> String:
	if ordre == null:
		return "Ordre inconnu."
	var raison := ordre.verifier(self)
	if not raison.is_empty():
		return raison
	journal_ordres.append(ordre.vers_dict())
	ordre.appliquer(self)
	return ""


## Une empreinte de tout l'état : deux parties identiques ont la même.
func empreinte() -> String:
	return JSON.stringify(vers_dict(), "", true).sha256_text()


func vers_dict() -> Dictionary:
	return {
		"format": VERSION_FORMAT,
		"hasard": hasard.vers_dict(),
		"horloge": horloge.vers_dict(),
		"journal_ordres": journal_ordres.duplicate(true),
	}


## Recrée une partie sauvegardée, ou null si la sauvegarde est incompatible.
static func depuis_dict(donnees: Dictionary, catalogue_du_jeu: Catalogue = null) -> Partie:
	if int(donnees.get("format", -1)) != VERSION_FORMAT:
		push_error("Sauvegarde au format %s, le jeu lit le format %d." % [donnees.get("format"), VERSION_FORMAT])
		return null
	var etat_hasard := EtatHasard.depuis_dict(donnees.get("hasard", {}))
	if etat_hasard == null:
		return null
	var partie := Partie.new(etat_hasard.seed_partie, catalogue_du_jeu)
	partie.hasard = etat_hasard
	partie.horloge.charger_dict(donnees.get("horloge", {}))
	for ordre: Dictionary in donnees.get("journal_ordres", []):
		partie.journal_ordres.append(ordre)
	return partie


## Rejoue une liste d'ordres depuis le début, avec la même seed.
## Sert aux tests (même seed + mêmes ordres = même partie) et aux rapports de bug.
static func rejouer(seed_partie: int, ordres: Array, catalogue_du_jeu: Catalogue = null) -> Partie:
	var partie := Partie.new(seed_partie, catalogue_du_jeu)
	for donnees: Dictionary in ordres:
		var raison := partie.executer(Ordres.depuis_dict(donnees))
		if not raison.is_empty():
			push_error("Rejeu interrompu : %s" % raison)
			break
	return partie


## Les temps forts de l'horloge passent aussi sur le bus, pour les écrans et le journal.
## (Des méthodes plutôt que des fonctions anonymes : une fonction anonyme garderait
## la partie en vie pour toujours, car l'horloge la tiendrait.)
func _relier_horloge() -> void:
	horloge.crepuscule.connect(_sur_crepuscule)
	horloge.nuit.connect(_sur_nuit)
	horloge.aube.connect(_sur_aube)
	horloge.fin_de_mois.connect(_sur_fin_de_mois)


func _sur_crepuscule(jour: int, non_jouees: int) -> void:
	bus.annoncer(&"crepuscule", {"jour": jour, "actions_non_jouees": non_jouees})


func _sur_nuit(jour: int) -> void:
	bus.annoncer(&"nuit", {"jour": jour})


func _sur_aube(jour: int) -> void:
	bus.annoncer(&"aube", {"jour": jour})


func _sur_fin_de_mois(mois: int) -> void:
	bus.annoncer(&"fin_de_mois", {"mois": mois})
