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
## Les morts du groupe, gardés pour le bilan de fin et la résurrection.
var morts: Array[Personnage] = []
## Les villes du joueur (ids), la capitale en premier. En J1 : la ville de départ.
## (Un simple id en attendant l'état complet de la ville, fil [05].)
var villes: Array[StringName] = []
## Vrai quand le héros principal est mort et que le joueur doit choisir son successeur.
var succession_en_attente: bool = false
## L'héritier attendu à la capitale, ou {} : numéro, jour d'arrivée, ce qu'il hérite,
## et « arrive » = vrai quand il est là et que le joueur doit le créer.
var heritier_attendu: Dictionary = {}
## {} tant que la partie continue ; sinon {type, jour, cause} (6.4).
var fin: Dictionary = {}
## Tous les ordres joués, dans l'ordre : de quoi rejouer la partie à l'identique.
var journal_ordres: Array[Dictionary] = []
## Les chiffres des règles pas encore Validées. Pas sauvegardés : ils viennent du jeu.
var reglages: Reglages
var _numero_suivant: int = 1
## Nombre de rencontres jouées : le numéro de la suivante choisit son flux de combat.
var rencontres_jouees: int = 0
## Trésor de la capitale, en pièces de cuivre (1 po = 100 pc) pour compter juste.
## (Provisoire : en attendant l'économie de la ville, fil [05].)
var tresor_pc: int = 0
## Les candidats de l'auberge de la capitale : [{personnage (dict), prime_po}].
var candidats_auberge: Array[Dictionary] = []
## Crée le plan d'une rencontre : (partie, numéro) -> GrillePlan. Pas sauvegardé :
## c'est du code du jeu. Par défaut, un plan de pleine nature vide ; les plans tirés
## du biome et les salles de donjon ([02] 2.9) prendront la place.
var fabrique_de_plan: Callable = Partie.plan_par_defaut

const MAX_COMPAGNONS: int = 3
const VILLE_DE_DEPART: StringName = &"ville-depart"


func _init(seed_partie: int = 0, catalogue_du_jeu: Catalogue = null) -> void:
	hasard = EtatHasard.new(seed_partie)
	catalogue = catalogue_du_jeu if catalogue_du_jeu else Catalogue.new()
	reglages = Reglages.charger()
	_relier_horloge()


## Plan de pleine nature de 30 × 30 cases sans décor (Provisoire, [02] 2.2).
static func plan_par_defaut(_partie: Partie, _numero: int) -> GrillePlan:
	return GrilleCarree.new(30, 30)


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
	partie.villes.append(VILLE_DE_DEPART)
	var heros := CreationHeros.creer(depart.heros, depart.seed_partie, catalogue_du_jeu)
	heros.identifiant = partie._nouvel_identifiant()
	partie.groupe.append(heros)
	partie.tresor_pc = int(partie.reglages.valeur("ville.tresor_depart_po", 0)) * 100
	partie.candidats_auberge = Auberge.tirer_candidats(depart.seed_partie, VILLE_DE_DEPART, 1, heros.niveau,
		catalogue_du_jeu, partie.reglages)
	return partie


## Le héros principal, ou null s'il n'y en a pas (partie d'essai, succession en cours,
## ou en attendant un héritier).
func heros_principal() -> Personnage:
	for personnage in groupe:
		if personnage.role == &"heros_principal" and personnage.est_vivant():
			return personnage
	return null


## Le membre vivant du groupe qui a cet identifiant, ou null.
func membre(identifiant: String) -> Personnage:
	for personnage in groupe:
		if personnage.identifiant == identifiant:
			return personnage
	return null


## Vrai quand l'héritier est arrivé et attend que le joueur le crée (écran de création).
func heritier_a_creer() -> bool:
	return bool(heritier_attendu.get("arrive", false))


func est_terminee() -> bool:
	return not fin.is_empty()


## Ajoute un compagnon au groupe (recrutement à l'auberge, quête). "" ou la raison du refus.
func ajouter_compagnon(compagnon: Personnage) -> String:
	if _compagnons_vivants().size() >= MAX_COMPAGNONS:
		return "Le groupe a déjà %d compagnons." % MAX_COMPAGNONS
	compagnon.role = &"compagnon"
	compagnon.identifiant = _nouvel_identifiant()
	groupe.append(compagnon)
	bus.annoncer(&"compagnon_arrive", {"identifiant": compagnon.identifiant})
	return ""


# --- Mort, succession et fin de partie (6.4 ; [03] R12 et R13) ---------------

## Un personnage du groupe meurt pour de bon (le combat décide quand, [02]).
## Si c'est le héros principal : un compagnon lui succède, sinon un héritier
## est attendu à la capitale, sinon la partie est perdue.
func faire_mourir(personnage: Personnage, cause: String) -> void:
	if personnage.mort or not groupe.has(personnage):
		return
	personnage.mort = true
	personnage.cause_de_mort = cause
	personnage.jour_de_mort = horloge.jour
	groupe.erase(personnage)
	morts.append(personnage)
	bus.annoncer(&"mort", {"identifiant": personnage.identifiant, "role": String(personnage.role), "cause": cause})
	if personnage.role == &"heros_principal":
		if not _compagnons_vivants().is_empty():
			succession_en_attente = true
			bus.annoncer(&"succession_demandee", {"candidats": _compagnons_vivants().map(
				func(c: Personnage) -> String: return c.identifiant)})
		else:
			_prevoir_heritier()
	elif succession_en_attente and _compagnons_vivants().is_empty():
		# Le dernier candidat à la succession est mort avant d'être choisi.
		succession_en_attente = false
		_prevoir_heritier()
	_evaluer_fin()


## Donne de l'XP à un personnage du groupe et le fait monter de niveau si la table
## le permet (Progression). Annonce chaque niveau gagné sur le bus.
func donner_xp(personnage: Personnage, montant: int) -> void:
	if montant <= 0 or personnage.mort:
		return
	personnage.xp += montant
	for niveau in Progression.appliquer(personnage, hasard.seed_partie, catalogue):
		bus.annoncer(&"niveau_gagne", {"identifiant": personnage.identifiant, "niveau": niveau,
			"rang": Progression.rang(niveau), "pv_max": personnage.pv_max})


## Le compagnon choisi devient héros principal ([03] R12). Il garde ses paires de
## cohésion ; celles avec le mort seront retirées quand la cohésion sera codée.
func nommer_heros_principal(compagnon: Personnage) -> void:
	compagnon.role = &"heros_principal"
	succession_en_attente = false
	bus.annoncer(&"successeur_choisi", {"identifiant": compagnon.identifiant})


## Le joueur perd une ville (raid, siège). Sans ville, plus d'héritier possible.
func perdre_ville(ville: StringName) -> void:
	if not villes.has(ville):
		return
	villes.erase(ville)
	bus.annoncer(&"ville_perdue", {"ville": String(ville)})
	if villes.is_empty() and not heritier_attendu.is_empty():
		heritier_attendu = {}
	_evaluer_fin()


## Termine la partie (défaite, abandon ; la victoire viendra avec la finale, [04]).
## Une partie terminée n'accepte plus aucun ordre.
func terminer(type_de_fin: StringName, cause: String) -> void:
	if est_terminee():
		return
	fin = {"type": String(type_de_fin), "jour": horloge.jour, "cause": cause}
	bus.annoncer(&"fin_de_partie", fin.duplicate())


func _compagnons_vivants() -> Array[Personnage]:
	var vivants: Array[Personnage] = []
	for personnage in groupe:
		if personnage.role == &"compagnon" and personnage.est_vivant():
			vivants.append(personnage)
	return vivants


## Défaite (Validé) : plus aucun héros ni ville. Une partie d'essai (sans lancement)
## ne se termine jamais toute seule.
func _evaluer_fin() -> void:
	if lancement == null or est_terminee():
		return
	if groupe.is_empty() and villes.is_empty():
		terminer(&"defaite", "Plus aucun héros ni ville.")


## Un héritier par mort, s'il reste une ville ([03] R13). Délai et part d'XP en réglages.
func _prevoir_heritier() -> void:
	if villes.is_empty() or not heritier_attendu.is_empty():
		return
	var dernier: Personnage = null
	for personnage in morts:
		if personnage.role == &"heros_principal":
			dernier = personnage
	if dernier == null:
		return
	var delai := int(reglages.valeur("succession.delai_heritier_jours", 1))
	var part := float(reglages.valeur("succession.part_xp_heritage", 0.2))
	heritier_attendu = {
		"numero": _numero_suivant,
		"arrive": false,
		"jour_arrivee": horloge.jour + delai,
		"xp": floori(part * dernier.xp),
		"espece": String(dernier.espece),
		"classe": String(dernier.classe),
		"nom_du_mort": dernier.nom,
	}
	bus.annoncer(&"heritier_attendu", heritier_attendu.duplicate())


## L'héritier créé par le joueur (OrdreCreerHeritier) rejoint le groupe.
func accueillir_heritier(heritier: Personnage) -> void:
	heritier.role = &"heros_principal"
	heritier.identifiant = _nouvel_identifiant()
	groupe.append(heritier)
	heritier_attendu = {}
	bus.annoncer(&"heritier_cree", {"identifiant": heritier.identifiant})


func _nouvel_identifiant() -> String:
	_numero_suivant += 1
	return "heros-%d" % (_numero_suivant - 1)


## Vérifie puis applique un ordre. Renvoie "" s'il a été joué, sinon la raison du refus.
func executer(ordre: Ordre) -> String:
	if ordre == null:
		return "Ordre inconnu."
	if est_terminee():
		return "La partie est terminée."
	if succession_en_attente and not ordre.possible_pendant_la_succession():
		return "Choisis d'abord le compagnon qui succède au héros principal."
	if heritier_a_creer() and not ordre.possible_pendant_la_succession():
		return "Crée d'abord l'héritier arrivé à la capitale."
	if lancement and groupe.is_empty() and not ordre.possible_sans_heros():
		return "Aucun héros : l'héritier arrive à la capitale."
	var raison := ordre.verifier(self)
	if not raison.is_empty():
		return raison
	journal_ordres.append(ordre.vers_dict())
	ordre.appliquer(self)
	_evaluer_fin()
	bus.annoncer(&"ordre_joue", {"type": String(ordre.type()), "jour": horloge.jour})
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
		"morts": morts.map(func(p: Personnage) -> Dictionary: return p.vers_dict()),
		"villes": villes.map(func(v: StringName) -> String: return String(v)),
		"succession_en_attente": succession_en_attente,
		"heritier_attendu": heritier_attendu.duplicate(),
		"fin": fin.duplicate(),
		"numero_suivant": _numero_suivant,
		"rencontres_jouees": rencontres_jouees,
		"tresor_pc": tresor_pc,
		"candidats_auberge": candidats_auberge.duplicate(true),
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
	for personnage: Dictionary in donnees.get("morts", []):
		partie.morts.append(Personnage.depuis_dict(personnage))
	for ville: Variant in donnees.get("villes", []):
		partie.villes.append(StringName(str(ville)))
	partie.succession_en_attente = bool(donnees.get("succession_en_attente", false))
	var heritier: Dictionary = donnees.get("heritier_attendu", {})
	if not heritier.is_empty():
		partie.heritier_attendu = heritier.duplicate()
		for cle in ["numero", "jour_arrivee", "xp"]:
			partie.heritier_attendu[cle] = int(heritier.get(cle, 0))
	var fin_lue: Dictionary = donnees.get("fin", {})
	if not fin_lue.is_empty():
		partie.fin = {"type": str(fin_lue.get("type", "")), "jour": int(fin_lue.get("jour", 0)), "cause": str(fin_lue.get("cause", ""))}
	partie._numero_suivant = int(donnees.get("numero_suivant", 1))
	partie.rencontres_jouees = int(donnees.get("rencontres_jouees", 0))
	partie.tresor_pc = int(donnees.get("tresor_pc", 0))
	for candidat: Dictionary in donnees.get("candidats_auberge", []):
		# Repasser par Personnage remet les nombres du JSON en entiers.
		partie.candidats_auberge.append({"personnage": Personnage.depuis_dict(candidat.get("personnage", {})).vers_dict(),
			"prime_po": int(candidat.get("prime_po", 0))})
	for ordre: Dictionary in donnees.get("journal_ordres", []):
		partie.journal_ordres.append(ordre)
	return partie


## Rejoue une liste d'ordres depuis le début : même lancement + mêmes ordres = même partie.
## « depart » est un Lancement, ou une seed seule pour une partie d'essai sans héros.
## Sert aux tests et aux rapports de bug.
static func rejouer(depart: Variant, ordres: Array, catalogue_du_jeu: Catalogue = null,
		fabrique: Callable = Callable()) -> Partie:
	var partie: Partie
	if depart is Lancement:
		partie = Partie.lancer(Lancement.depuis_dict((depart as Lancement).vers_dict()), catalogue_du_jeu)
	else:
		partie = Partie.new(int(depart), catalogue_du_jeu)
	if partie == null:
		return null
	if fabrique.is_valid():
		partie.fabrique_de_plan = fabrique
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
	horloge.action_terminee.connect(_sur_action_terminee)
	horloge.crepuscule.connect(_sur_crepuscule)
	horloge.nuit.connect(_sur_nuit)
	horloge.aube.connect(_sur_aube)
	horloge.fin_de_mois.connect(_sur_fin_de_mois)


## Un héros stabilisé reprend 1 PV à la fin de l'action qui suit son combat.
func _sur_action_terminee(_jour: int, _action: int) -> void:
	_faire_avancer_les_reprises(1)


func _faire_avancer_les_reprises(actions: int) -> void:
	for p in groupe:
		if p.reprise_dans <= 0:
			continue
		p.reprise_dans = maxi(0, p.reprise_dans - actions)
		if p.reprise_dans == 0 and p.pv <= 0:
			p.pv = 1
			bus.annoncer(&"reprise", {"identifiant": p.identifiant, "pv": p.pv})


func _sur_crepuscule(jour: int, non_jouees: int) -> void:
	# Les actions non jouées passent aussi le temps (repos de [01]).
	if non_jouees > 0:
		_faire_avancer_les_reprises(non_jouees)
	bus.annoncer(&"crepuscule", {"jour": jour, "actions_non_jouees": non_jouees})


func _sur_nuit(jour: int) -> void:
	bus.annoncer(&"nuit", {"jour": jour})


func _sur_aube(jour: int) -> void:
	_payer_les_salaires()
	if not heritier_attendu.is_empty() and not heritier_a_creer() \
			and jour >= int(heritier_attendu["jour_arrivee"]) and not villes.is_empty():
		heritier_attendu["arrive"] = true
		bus.annoncer(&"heritier_arrive", {"ville": String(villes[0]),
			"choix_par_defaut": CreationHeros.choix_heritier_par_defaut(heritier_attendu, hasard.seed_partie, catalogue)})
	bus.annoncer(&"aube", {"jour": jour})


## Les salaires des compagnons, à l'aube (3 × 1,06^N po par jour, Validé). Impayé,
## le compagnon s'en va (Provisoire, en attendant [03] et [05]).
func _payer_les_salaires() -> void:
	for p in groupe.duplicate():
		if p.role != &"compagnon" or p.mort:
			continue
		var salaire := Auberge.salaire_pc(p.niveau)
		if tresor_pc >= salaire:
			tresor_pc -= salaire
		else:
			groupe.erase(p)
			bus.annoncer(&"compagnon_parti", {"identifiant": p.identifiant, "raison": "salaire impayé"})


func _sur_fin_de_mois(mois: int) -> void:
	bus.annoncer(&"fin_de_mois", {"mois": mois})
