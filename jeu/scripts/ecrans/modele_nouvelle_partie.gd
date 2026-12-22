class_name ModeleNouvellePartie
extends RefCounted
## Ce que l'écran Nouvelle partie montre et modifie, sans rien afficher (6.3).
##
## L'écran ne fait que lire ce modèle et appeler ses fonctions ; c'est ce qui permet
## de le tester sans fenêtre. Rien n'est joué avant lancer() : changer de seed,
## de série ou de placement ne coûte rien et peut se faire autant de fois qu'on veut.
## Le choix du mode de sauvegarde (Héroïque ou Récit) viendra avec la décision D1.

signal modifie

var catalogue: Catalogue
var seed_partie: int = 0
var nom: String = ""
var espece: StringName = CreationHeros.ESPECES_J1[0]
var classe: StringName = CreationHeros.CLASSES_J1[0]
var serie: int = 0
## placement[i] = position, dans la série, de la valeur de Personnage.CARACTERISTIQUES[i].
var placement: Array = [0, 1, 2, 3, 4, 5]
## Partir sans ville (nomade, Validé le 15 déc.).
var nomade: bool = false
## L'étape affichée (maquettes du 22 déc.) : 0 classe, 1 peuple, 2 dés, 3 départ.
var etape: int = 0
## Les lancers déjà montrés (0 à 3). Les 3 séries sont tirées par la seed dès le
## départ : « lancer » ne fait que les dévoiler une à une, sans nouveau hasard.
var lancers_faits: int = 0

var _series_en_cache: Array = []
var _des_en_cache: Array = []
var _seed_en_cache: int = -1
var _reglages: Reglages


## Sans seed donnée, la partie en reçoit une au hasard (seul usage permis du hasard du moteur).
func _init(catalogue_du_jeu: Catalogue, seed_de_depart: int = -1) -> void:
	catalogue = catalogue_du_jeu
	seed_partie = seed_de_depart if seed_de_depart >= 0 else Hasard.seed_aleatoire()
	_placer_par_defaut()


func code_seed() -> String:
	return Hasard.seed_vers_code(seed_partie)


## Le joueur tape un code, un nombre ou un mot. Un texte vide ne change rien.
func taper_seed(texte: String) -> void:
	if texte.strip_edges().is_empty():
		return
	var nouvelle := Hasard.texte_vers_seed(texte)
	if nouvelle == seed_partie:
		return
	seed_partie = nouvelle
	_apres_changement_de_seed()
	modifie.emit()


func nouvelle_seed() -> void:
	seed_partie = Hasard.seed_aleatoire()
	_apres_changement_de_seed()
	modifie.emit()


## Une autre seed donne d'autres dés : ceux déjà montrés sont à relancer.
func _apres_changement_de_seed() -> void:
	lancers_faits = 0
	serie = 0
	_placer_par_defaut()


func changer_nom(texte: String) -> void:
	nom = texte
	modifie.emit()


func changer_espece(id: StringName) -> void:
	espece = id
	modifie.emit()


func changer_classe(id: StringName) -> void:
	classe = id
	_placer_par_defaut()
	modifie.emit()


func choisir_serie(numero: int) -> void:
	serie = clampi(numero, 0, CreationHeros.NOMBRE_DE_SERIES - 1)
	_placer_par_defaut()
	modifie.emit()


## Montre le lancer suivant (3 au plus) et le garde ; les valeurs sont replacées au
## mieux pour la classe.
func lancer_les_des() -> void:
	if lancers_faits >= CreationHeros.NOMBRE_DE_SERIES:
		return
	lancers_faits += 1
	choisir_serie(lancers_faits - 1)


func aller_a(numero: int) -> void:
	etape = clampi(numero, 0, 3)
	modifie.emit()


## Les meilleures valeurs de la série sur ce qui compte pour la classe (CreationHeros).
func _placer_par_defaut() -> void:
	placement = CreationHeros.placement_par_defaut(series()[serie], catalogue.fiche(classe))


## Les dés de chaque série, pour les montrer : [série][valeur] = 4 dés.
func des() -> Array:
	series()
	if _des_en_cache.is_empty():
		_des_en_cache = CreationHeros.des_des_series(seed_partie)
	return _des_en_cache


## Échange les valeurs placées sur deux caractéristiques.
func echanger(carac_a: String, carac_b: String) -> void:
	var a := Personnage.CARACTERISTIQUES.find(carac_a)
	var b := Personnage.CARACTERISTIQUES.find(carac_b)
	if a < 0 or b < 0 or a == b:
		return
	var temporaire: Variant = placement[a]
	placement[a] = placement[b]
	placement[b] = temporaire
	modifie.emit()


## Les 3 séries de la seed affichée (recalculées seulement quand la seed change).
func series() -> Array:
	if _seed_en_cache != seed_partie:
		_series_en_cache = CreationHeros.series(seed_partie)
		_des_en_cache = []
		_seed_en_cache = seed_partie
	return _series_en_cache


## La valeur tirée placée sur cette caractéristique, avant le bonus d'espèce.
func valeur_tiree(carac: String) -> int:
	return int(series()[serie][int(placement[Personnage.CARACTERISTIQUES.find(carac)])])


func bonus_espece(carac: String) -> int:
	var fiche := catalogue.fiche(espece)
	return int((fiche.valeur("bonus", {}) as Dictionary).get(carac, 0)) if fiche else 0


func choix_heros() -> Dictionary:
	return {"nom": nom.strip_edges(), "espece": String(espece), "classe": String(classe),
		"serie": serie, "placement": placement.duplicate()}


func lancement() -> Lancement:
	var l := Lancement.new(seed_partie, choix_heros())
	l.nomade = nomade
	return l


func changer_nomade(oui: bool) -> void:
	nomade = oui
	modifie.emit()


## "" si la partie peut commencer, sinon ce qui manque (affiché sous le bouton).
func raison() -> String:
	return lancement().verifier(catalogue)


## Le héros tel qu'il sera, pour l'aperçu (caractéristiques, modificateurs, PV),
## même si le nom manque encore. Null si l'espèce ou la classe est inconnue.
func apercu() -> Personnage:
	var choix := choix_heros()
	if str(choix["nom"]).is_empty():
		choix["nom"] = "?"
	if not CreationHeros.verifier(choix, catalogue).is_empty():
		return null
	return CreationHeros.creer(choix, seed_partie, catalogue)


## La défense (CA) du héros de l'aperçu avec son équipement de départ, 0 si inconnue.
func defense() -> int:
	var heros := apercu()
	if heros == null:
		return 0
	if _reglages == null:
		_reglages = Reglages.charger()
	return Combattant.depuis_personnage(heros, catalogue, _reglages).ca()


## Crée la partie. Null (et rien d'autre) si le lancement n'est pas valable.
func lancer() -> Partie:
	if not raison().is_empty():
		return null
	var l := lancement()
	l.histoire = StringName(str(Reglages.charger().valeur("histoire.des_nouvelles_parties", "")))
	return Partie.lancer(l, catalogue)
