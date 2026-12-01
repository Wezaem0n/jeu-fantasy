class_name Partie
extends RefCounted
## L'état complet d'une partie, sans rien afficher.
##
## Tout ce qui doit survivre à un rechargement vit ici (ou dans un objet rangé ici) ;
## la sauvegarde lit vers_dict() et recrée la partie avec depuis_dict().
## Les écrans ne la modifient que par executer(ordre).
##
## Les systèmes à venir (carte, ville, quêtes, populations) s'ajouteront
## comme champs de la partie, chacun avec son vers_dict / charger_dict.

## À augmenter quand la forme de vers_dict() change sans rester compatible.
const VERSION_FORMAT: int = 2

var hasard: EtatHasard
var horloge := Horloge.new()
var bus := Bus.new()
## Les fiches du jeu. Pas sauvegardé : elles viennent des fichiers du jeu.
var catalogue: Catalogue
## Ce que le joueur a fixé à l'écran Nouvelle partie (null pour une partie d'essai
## créée par Partie.new() dans les tests).
var lancement: Lancement
## Les personnages à niveau du joueur ; le premier est le héros principal.
var groupe: Array[Personnage] = []
## Tous les ordres joués, dans l'ordre : de quoi rejouer la partie à l'identique.
var journal_ordres: Array[Dictionary] = []


func _init(seed_partie: int = 0, catalogue_du_jeu: Catalogue = null) -> void:
	hasard = EtatHasard.new(seed_partie)
	catalogue = catalogue_du_jeu if catalogue_du_jeu else Catalogue.new()
	_relier_horloge()


## Lance une nouvelle partie depuis l'écran Nouvelle partie, ou null si le lancement
## est refusé (la raison vient de Lancement.verifier(), que l'écran appelle avant).
## Le lancement ne tire aucun dé de la partie : seule la création du héros tire,
## dans son propre domaine.
static func lancer(depart: Lancement, catalogue_du_jeu: Catalogue) -> Partie:
	var raison := depart.verifier(catalogue_du_jeu)
	if not raison.is_empty():
		push_error("Lancement refusé : %s" % raison)
		return null
	var partie := Partie.new(depart.seed_partie, catalogue_du_jeu)
	partie.lancement = depart
	partie.groupe.append(CreationHeros.creer(depart.heros, depart.seed_partie, catalogue_du_jeu))
	return partie


## Le héros principal, ou null s'il n'y en a pas (partie d'essai, ou en attendant un héritier).
func heros_principal() -> Personnage:
	for personnage in groupe:
		if personnage.role == &"heros_principal":
			return personnage
	return null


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
		"lancement": lancement.vers_dict() if lancement else {},
		"horloge": horloge.vers_dict(),
		"groupe": groupe.map(func(p: Personnage) -> Dictionary: return p.vers_dict()),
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
	var lancement_lu: Dictionary = donnees.get("lancement", {})
	if not lancement_lu.is_empty():
		partie.lancement = Lancement.depuis_dict(lancement_lu)
	partie.horloge.charger_dict(donnees.get("horloge", {}))
	for personnage: Dictionary in donnees.get("groupe", []):
		partie.groupe.append(Personnage.depuis_dict(personnage))
	for ordre: Dictionary in donnees.get("journal_ordres", []):
		partie.journal_ordres.append(ordre)
	return partie


## Rejoue une liste d'ordres depuis le début : même lancement + mêmes ordres = même partie.
## « depart » est un Lancement, ou une seed seule pour une partie d'essai sans héros.
## Sert aux tests et aux rapports de bug.
static func rejouer(depart: Variant, ordres: Array, catalogue_du_jeu: Catalogue = null) -> Partie:
	var partie: Partie
	if depart is Lancement:
		partie = Partie.lancer(Lancement.depuis_dict((depart as Lancement).vers_dict()), catalogue_du_jeu)
	else:
		partie = Partie.new(int(depart), catalogue_du_jeu)
	if partie == null:
		return null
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
