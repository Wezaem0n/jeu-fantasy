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
## Les personnages à niveau du joueur ; le héros principal en tête quand il vit.
var groupe: Array[Personnage] = []
## Les morts du groupe, gardés pour le bilan de fin et la résurrection.
var morts: Array[Personnage] = []
## Les villes du joueur (ids), la capitale en premier. En J1 : la ville de départ.
## (Un simple id en attendant l'état complet de la ville, fil [05].)
var villes: Array[StringName] = []
## Vrai quand le héros principal vient de mourir et que le joueur doit choisir le compagnon
## vivant qui le remplace (Alexandre, 15 déc., Validé ; OrdreChoisirChef).
var chef_a_choisir: bool = false
## Vrai une fois que le rapport de l'aube a prévenu qu'il ne reste qu'un héros ([04], une
## fois par partie).
var dernier_heros_averti: bool = false
## {} tant que la partie continue ; sinon {type, jour, cause} (6.4).
var fin: Dictionary = {}
## Tous les ordres joués, dans l'ordre : de quoi rejouer la partie à l'identique.
var journal_ordres: Array[Dictionary] = []
## Les chiffres des règles pas encore Validées. Pas sauvegardés : ils viennent du jeu.
var reglages: Reglages
## La ville de départ (Ville), ou null pour une partie d'essai.
var ville: Ville
## Où se trouve le groupe du joueur sur la carte (coordonnées axiales) ; (0, 0) = la ville de départ.
var position: Vector2i = Vector2i.ZERO
## Le groupe de monstres rencontré pendant la dernière marche (id), ou -1.
var rencontre_en_attente: int = -1
## La carte du monde (CarteMonde), calculée à la première demande depuis la seed :
## pas sauvegardée, elle se refait toujours pareil.
var _monde: CarteMonde
## Les monstres du monde (Population), posés à la première demande depuis la seed,
## puis sauvegardés : ils changent (monstres tués, naissances).
var _population: Population
## La sauvegarde continue branchée sur cette partie (SauvegardeContinue), ou null.
## La partie la garde en vie ; elle-même ne tient la partie que par une référence faible.
var sauvegarde_continue: RefCounted
var _numero_suivant: int = 1
## Nombre de rencontres jouées : le numéro de la suivante choisit son flux de combat.
var rencontres_jouees: int = 0
## Trésor de la capitale, en pièces de cuivre (1 po = 100 pc) pour compter juste.
## (Proposé (provisoire) : en attendant l'économie de la ville, fil [05].)
var tresor_pc: int = 0
## Les candidats de l'auberge de la capitale : [{personnage (dict), prime_po}].
var candidats_auberge: Array[Dictionary] = []
## Les PNJ aventuriers des autres lieux de la carte (PoolPnj, Validé le 15 déc.).
var pnj_pool: Array[Dictionary] = []
## Le marchand de la ville de départ (Marchand), ou null pour une partie d'essai.
var marchand: Marchand
## Le coffre de la ville (R11 de [03]) : piles {objet, etat, nombre} et objets uniques,
## sans limite en J1 (l'entrepôt de [05] la fixera). Les achats y arrivent, les ventes en partent.
var coffre: Array[Dictionary] = []
## Le butin laissé au sol : [{case [q, r], jour_depose, objets, or_pc, frais}]. Repris en
## entier par une action sur la case (OrdreRamasser) ; effacé à l'aube du jour_depose + 30.
## « frais » : celui du combat qui vient de finir, qu'on partage sans action jusqu'à la
## fin de la prochaine action (OrdreDeplacerObjet).
var butin_au_sol: Array[Dictionary] = []
## Numéro du prochain objet unique (uid « o1 », « o2 »…).
var _objet_suivant: int = 1
## Les quêtes offertes au joueur (QueteJ1 : dictionnaires sauvegardés tels quels).
var quetes: Array[Dictionary] = []
## La renommée auprès de chaque faction (fil [04]).
var renommee: Dictionary = {}
## L'histoire de la partie (Histoire : un grand méchant et son plan), ou null.
var histoire: Histoire
## Les affinités entre membres du groupe ([03], Proposé).
var affinites := Affinites.new()
## Les grands temples connus (trouvés en explorant ou bâtis), seuls lieux de résurrection.
var grands_temples: Array[String] = []
## La religion du groupe (Religions) : "" = sans religion (par défaut, Validé), un id de
## « religion.religions », ou Religions.CULTE ; le nom que le joueur donne à son culte.
var religion: String = ""
var nom_du_culte: String = ""
## Les morts sans religion : leur mort est définitive (Héritage, Validé) : id -> true.
var morts_definitives: Dictionary = {}
## L'objet à léguer après une mort sans religion : {mort, objets: [uid]}, ou {} (OrdreLeguer).
var heritage_a_choisir: Dictionary = {}
## Les grands temples de la carte (Religions.temples), calculés une fois. Pas sauvegardé.
var _temples_de_la_carte: Variant = null
## Crée le plan d'une rencontre : (partie, numéro) -> GrillePlan. Pas sauvegardé :
## c'est du code du jeu. Par défaut, un plan de pleine nature vide ; les plans tirés
## du biome et les salles de donjon ([02] 2.9) prendront la place.
var fabrique_de_plan: Callable = Partie.plan_par_defaut
## Points de marche non dépensés aujourd'hui : ils restent jusqu'au crépuscule ([01]).
var points_de_marche: int = 0
## Le camp de la nuit : &"cache" ou &"feu" (OrdreChoisirCamp).
var camp: StringName = &"cache"
## Le jour dont la nuit est payée à l'auberge d'un lieu (OrdreDormirALAuberge), sinon 0.
var nuit_a_l_auberge: int = 0
## Vrai pendant le combat du test de rencontre de nuit (lumière faible), pas sauvegardé.
var combat_de_nuit: bool = false
## Le groupe de monstres du combat qu'on prépare (salle de donjon), pas sauvegardé.
var groupe_en_combat: int = -1
## Brouillard (Vision, écart E6 de [01]) : cases déjà vues (case -> true), groupes vus
## ({id: {case, jour}}), lieux cachés trouvés ({id: jour}).
var cases_connues: Dictionary = {}
var groupes_vus: Dictionary = {}
var lieux_trouves: Dictionary = {}
## Les lieux à explorer (LieuxAExplorer) : id du site -> {entre, salles, xp, vide_le,
## repeuple, occupation, type, nom}.
var lieux_etat: Dictionary = {}
## Le raid en cours sur la ville (Raids) : {groupes, points, source, annonce_le, arrivee,
## case, en_ville}, ou {} ; et l'historique des raids : [{jour, issue, source, points, …}].
var raid: Dictionary = {}
var raids_historique: Array = []
## Les sites de repaire de la population posée (LieuxAExplorer.sites), pas sauvegardé.
var _lieux_cache: Dictionary = {}
## Fourrage (une fois par case et par jour) et exploration (une fois par case et par mois),
## écart E9 : « x,y » -> jour ou mois.
## Vrai quand la rencontre en attente vient d'un groupe qui s'est approché (E7) : le
## combat prend alors l'action suivante.
var rencontre_par_approche: bool = false
## Conseil d'anneau (ConseilAnneau) : anneaux déjà annoncés « prêt » à l'aube, et
## anneaux pour lesquels le joueur a coché « Ne plus me prévenir » (anneau -> true).
var anneaux_prets: Dictionary = {}
var anneaux_sans_avertir: Dictionary = {}
var cases_fouillees: Dictionary = {}
var cases_explorees: Dictionary = {}

const MAX_COMPAGNONS: int = 3
const VILLE_DE_DEPART: StringName = &"ville-depart"


func _init(seed_partie: int = 0, catalogue_du_jeu: Catalogue = null) -> void:
	hasard = EtatHasard.new(seed_partie)
	catalogue = catalogue_du_jeu if catalogue_du_jeu else Catalogue.new()
	reglages = Reglages.charger()
	_relier_horloge()


## Le plan du combat : celui de la case où se trouve le groupe ([02], décor selon le type
## de case ; même case, même plan). Une partie d'essai sans lancement se bat sur un plan vide.
static func plan_par_defaut(partie: Partie, _numero: int) -> GrillePlan:
	if partie.lancement == null or not partie.monde().contient(partie.position):
		return GrilleCarree.new(30, 30)
	var id := partie.groupe_en_combat
	if id >= 0 and id < partie.population().groupes.size():
		var plan_lieu := LieuxAExplorer.plan_du_combat(partie, partie.population().groupes[id])
		if plan_lieu:
			return plan_lieu
	if id >= 0 and id < partie.population().groupes.size() and partie.population().groupes[id].has("site"):
		var site: Dictionary = partie.population().groupes[id]
		return GenerateurPlan.salle_de_donjon(partie.hasard.seed_partie, site["case"], int(site.get("salle", 0)), partie.reglages)
	return GenerateurPlan.pour_case(partie.hasard.seed_partie, partie.position,
		str(partie.monde().cases[partie.position]["type"]), partie.reglages, OrdreCombattre.ECART_DE_DEPART)


## La carte du monde de la partie (6.8) : biomes, anneaux et zones de population.
func monde() -> CarteMonde:
	if _monde == null:
		_monde = CarteMonde.generer(hasard.seed_partie, catalogue, reglages)
	return _monde


## Les groupes de monstres et les compteurs par espèce et par zone.
func population() -> Population:
	if _population == null:
		_population = Population.creer(monde(), catalogue, reglages)
		# Les salles des sites de quête rejoignent la population dès qu'elle est posée.
		for q in quetes:
			if not TableauQuetes.est_du_tableau(q):
				QueteJ1.placer_le_site(q, _population, monde())
	return _population


## Gouverner (Validé) : 1 action = 1 ordre, seulement quand le héros principal est dans sa ville.
## "" si c'est possible, sinon la raison.
func peut_gouverner() -> String:
	if ville == null or not villes.has(VILLE_DE_DEPART):
		return "Vous n'avez pas de ville."
	if heros_principal() == null:
		return "Seul le héros principal gouverne."
	if position != ville.case_ville:
		return "Le héros principal doit être dans sa ville pour gouverner."
	if horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	return ""


## Le mode de sauvegarde (D1) : « heroique » par défaut, « recit » en option.
## D2 (Validé) : dès qu'un héros est présent, le combat se joue sur le plan (écran de
## combat, CombatJoue) ; sinon il est calculé. L'écran rend un OrdreCombattre « joué ».
## Proposé (provisoire) : le combat de nuit reste calculé tant que la carte ne s'arrête pas la nuit.
## Lumière d'un combat ([02] 2.3 et decor_j1.json ; Proposé (provisoire), fil [06]), section
## « lumiere » des réglages : obscurité dans un site (donjon) ; la nuit, lumière faible à
## découvert (ténèbres si nuit sans lune) et ténèbres sous le couvert, avec le feu du camp ;
## le jour, vive, sauf sous le couvert dense (faible).
## {moment, ouvert, leger, dense, feu}.
func eclairage_du_combat(id_groupe: int) -> Dictionary:
	var niveaux := {"obscurite": Combat.OBSCURITE, "faible": Combat.FAIBLE, "vive": Combat.VIVE}
	var moment := "jour"
	if id_groupe >= 0 and id_groupe < population().groupes.size() and (population().groupes[id_groupe].has("site")
			or LieuxAExplorer.en_salle(self, population().groupes[id_groupe])):
		moment = "donjon"
	elif combat_de_nuit:
		moment = "nuit"
	var regle: Dictionary = reglages.valeur("lumiere.%s" % moment, {})
	var eclairage := {"moment": moment, "feu": moment == "nuit" and camp == &"feu"}
	for zone in ["ouvert", "leger", "dense"]:
		eclairage[zone] = int(niveaux.get(str(regle.get(zone, "vive")), Combat.VIVE))
	if moment == "nuit" and bool(reglages.valeur("lumiere.nuit_sans_lune", false)):
		eclairage["ouvert"] = Combat.OBSCURITE
	return eclairage


func combat_sur_le_plan(ordre: OrdreCombattre) -> bool:
	return not ordre.joue and ordre.verifier(self).is_empty() \
		and groupe.any(func(p: Personnage) -> bool: return p.pv > 0)


func quete(id: String) -> Dictionary:
	for q in quetes:
		if q["id"] == id:
			return q
	return {}


## La quête dont ce groupe de monstres garde le site, ou {}.
func quete_du_groupe(groupe_monstres: Dictionary) -> Dictionary:
	for q in quetes:
		if str(groupe_monstres.get("site", "")) == str(q["site"]["id"]):
			return q
		if TableauQuetes.est_du_tableau(q) and q["statut"] in ["offerte", "acceptee"] \
				and (q["cibles"] as Array).has(int(groupe_monstres.get("id", -1))):
			return q
	return {}


## Après un combat contre un groupe : une salle de site est faite quand plus aucun monstre
## n'y combat (tués, rendus ou enfuis) ; fuir le site fait échouer la quête (R17).
func noter_combat(id_groupe: int, issue: String) -> void:
	if id_groupe < 0 or id_groupe >= population().groupes.size():
		return
	var cible: Dictionary = population().groupes[id_groupe]
	if cible.has("raid"):
		Raids.apres_combat(self, cible, issue)
		return
	if histoire and cible.has("histoire"):
		histoire.apres_combat(self, cible, issue)
		return
	var q := quete_du_groupe(cible)
	if q.is_empty() or q["statut"] not in ["offerte", "acceptee"]:
		return
	if TableauQuetes.est_du_tableau(q):
		TableauQuetes.apres_combat(self, q, cible, issue)
		return
	var salle := int(cible["salle"])
	if issue == "victoire" or issue == "monstres_fuient":
		if not (q["salles_faites"] as Array).has(salle):
			(q["salles_faites"] as Array).append(salle)
		bus.annoncer(&"groupe_detruit", {"quete": q["id"], "salle": salle})
		if salle == QueteJ1.derniere_salle(q):
			q["chef_enfui"] = Population.effectif(cible) > 0
			_liberer_le_captif(q)
		if QueteJ1.salles_habitees(q).all(func(s: int) -> bool: return (q["salles_faites"] as Array).has(s)):
			bus.annoncer(&"site_nettoye", {"quete": q["id"], "site": q["site"]["id"]})
			if q["statut"] == "acceptee":
				q["statut"] = "objectif_rempli"
	elif issue == "heros_fuient" and q["statut"] == "acceptee":
		echouer_quete(q, "fuite du site")


func _liberer_le_captif(q: Dictionary) -> void:
	var fond: Dictionary = (q["site"]["salles"] as Array).back()
	if not bool(fond.get("captif", false)) or bool(fond.get("libere", false)):
		return
	fond["libere"] = true
	var flux := Hasard.flux(hasard.seed_partie, QueteJ1.DOMAINE, [str(q["id"]), "captif"])
	var captif := Auberge.creer_compagnon(flux, "captif-%s" % q["id"], 1, hasard.seed_partie, catalogue, reglages)
	candidats_auberge.append({"personnage": captif.vers_dict(), "prime_po": 0})
	bus.annoncer(&"captif_libere", {"quete": q["id"], "nom": captif.nom})


func echouer_quete(q: Dictionary, cause: String) -> void:
	q["statut"] = "echouee"
	q["cause_echec"] = cause
	# Une quête du tableau ne pille pas encore (Provisoire : pillage et renfort de [04] à venir).
	q["pillage_a_venir"] = not TableauQuetes.est_du_tableau(q)
	var faction := str(q["donneur"].get("faction", ""))
	renommee[faction] = int(renommee.get(faction, 0)) + int(reglages.valeur("quetes.renommee_echec", -1))
	# Sauver ([04]) : le captif meurt, 1 habitant de moins et −1 de renommée de plus.
	if q.get("type", "") == "sauver" and not bool(q.get("captif_libere", false)):
		renommee[faction] = int(renommee[faction]) - 1
		if ville and villes.has(VILLE_DE_DEPART):
			ville.habitants = maxi(0, ville.habitants - 1)
	TableauQuetes.liberer_l_embuscade(self, q)
	bus.annoncer(&"quete_echouee", {"quete": q["id"], "cause": cause})


## L'échéance se vérifie à l'aube ; la bande d'une quête échouée pille la ferme (fil [04]).
func _quetes_a_l_aube(jour: int) -> void:
	for q in quetes:
		if q["statut"] == "acceptee" and jour > int(q["echeance"]):
			echouer_quete(q, "echeance depassee")
		if bool(q["pillage_a_venir"]):
			q["pillage_a_venir"] = false
			if ville and villes.has(VILLE_DE_DEPART):
				ville.arreter(&"batiments-ferme", int(reglages.valeur("quetes.arret_ferme_pillee_jours", 7)))
				bus.annoncer(&"ferme_pillee", {"quete": q["id"], "jour": jour})


## Commercer (fil [05], Proposé : aucune action) : le héros principal doit être dans sa ville.
func peut_commercer() -> String:
	if marchand == null or ville == null or not villes.has(VILLE_DE_DEPART):
		return "Pas de marchand ici."
	if heros_principal() == null:
		return "Il faut un héros principal pour commercer."
	if position != ville.case_ville:
		return "Le marchand est en ville."
	return ""


## Combien le coffre de la ville contient de cet objet dans cet état.
func dans_le_coffre(objet: String, etat: String) -> int:
	return Inventaire.combien(coffre, objet, etat)


func changer_le_coffre(objet: String, etat: String, nombre: int) -> void:
	Inventaire.changer(coffre, objet, etat, nombre)


# --- Inventaire (R11 de [03]) ----------------------------------------------------

func nouvel_uid() -> String:
	_objet_suivant += 1
	return "o%d" % (_objet_suivant - 1)


## Vrai si le groupe est dans la ville de départ (coffre, marchand).
func en_ville() -> bool:
	return ville != null and villes.has(VILLE_DE_DEPART) and position == ville.case_ville


## L'équipement de départ du paquetage de classe (« equipement_de_depart », Proposé (provisoire)),
## porté par un nouveau venu qui n'a encore rien.
func equiper_au_depart(p: Personnage) -> void:
	if not p.equipe.is_empty() or not p.sac.is_empty():
		return
	var depart: Dictionary = reglages.valeur("paquetage_j1.%s.equipement_de_depart" % p.classe, {})
	for emplacement in Inventaire.EMPLACEMENTS:
		var id := str(depart.get(emplacement, ""))
		if not id.is_empty() and catalogue.a(StringName(id)):
			p.equipe[emplacement] = Inventaire.nouvel_unique(nouvel_uid(), id)
	for pile: Dictionary in depart.get("sac", []):
		Inventaire.changer(p.sac, str(pile["objet"]), "neuf", int(pile.get("nombre", 1)))
	# Sac de départ (Proposé (provisoire), fil [06] : les paquetages de D&D en ont un).
	var sac_de_depart := str(reglages.valeur("inventaire.sac_de_depart", ""))
	if not sac_de_depart.is_empty() and catalogue.a(StringName(sac_de_depart)):
		Inventaire.changer(p.sac, sac_de_depart, "neuf", 1)
	# Rations de départ (Proposé (provisoire), fil [06] : le sac d'explorateur de D&D en a 10).
	var rations := int(reglages.valeur("epuisement.rations_de_depart", 0))
	if rations > 0 and catalogue.a(StringName(Vivres.RATION)):
		Inventaire.changer(p.sac, Vivres.RATION, "neuf", rations)


## Le butin au sol de cette case, ou {}.
func butin_sur(case: Vector2i) -> Dictionary:
	for b in butin_au_sol:
		if Vector2i(int(b["case"][0]), int(b["case"][1])) == case:
			return b
	return {}


## Laisse des objets et de l'or sur une case ; ils rejoignent le butin déjà là (le délai
## de 30 jours repart du jour présent).
func deposer_butin(case: Vector2i, objets: Array, or_pc: int, frais: bool = false) -> void:
	var b := butin_sur(case)
	if b.is_empty():
		b = {"case": [case.x, case.y], "jour_depose": horloge.jour, "objets": [], "or_pc": 0, "frais": frais}
		butin_au_sol.append(b)
	b["jour_depose"] = horloge.jour
	b["or_pc"] = int(b["or_pc"]) + or_pc
	b["frais"] = bool(b["frais"]) or frais
	Inventaire.verser(objets, b["objets"])
	if (b["objets"] as Array).is_empty() and int(b["or_pc"]) == 0:
		butin_au_sol.erase(b)


func _effacer_le_vieux_butin(jour: int) -> void:
	var duree := int(reglages.valeur("inventaire.butin_au_sol_jours", 30))
	for b in butin_au_sol.duplicate():
		if jour >= int(b["jour_depose"]) + duree:
			butin_au_sol.erase(b)
			bus.annoncer(&"butin_perdu", {"case": b["case"], "jour": jour})


func mode_sauvegarde() -> StringName:
	return lancement.mode_sauvegarde if lancement else &"heroique"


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
	var heros := CreationHeros.creer(depart.heros, depart.seed_partie, catalogue_du_jeu)
	heros.identifiant = partie._nouvel_identifiant()
	partie.equiper_au_depart(heros)
	partie.groupe.append(heros)
	partie.tresor_pc = int(partie.reglages.valeur("ville.tresor_depart_po", 0)) * 100
	if not depart.nomade:
		partie.fonder_la_ville(Vector2i.ZERO)
		partie.quetes.append(QueteJ1.generer(depart.seed_partie, partie.monde(), partie.ville.case_ville, partie.reglages))
		partie.candidats_auberge = Auberge.tirer_candidats(depart.seed_partie, VILLE_DE_DEPART, 1, heros.niveau,
			catalogue_du_jeu, partie.reglages)
		PoolPnj.donner_m(partie.candidats_auberge, depart.seed_partie, partie.reglages)
	else:
		# Le nomade a aussi la quête du jour 1, donnée par le marchand ou le prêtre du village
		# PNJ le plus proche ; le site est posé autour de ce village (Validé le 22 déc.).
		var village := QueteJ1.village_le_plus_proche(partie.monde(), Vector2i.ZERO)
		if not village.is_empty():
			var q := QueteJ1.generer(depart.seed_partie, partie.monde(), village["case"], partie.reglages)
			q["case_donneur"] = [village["case"].x, village["case"].y]
			q["lieu_donneur"] = str(village["nom"])
			partie.quetes.append(q)
	partie.pnj_pool = PoolPnj.depart(depart.seed_partie, partie.monde(), catalogue_du_jeu, partie.reglages)
	# La case de départ et ses environs sont connus (Vision, [01]).
	var autour := int(partie.reglages.valeur("vision.connu_autour_de_la_ville", 2))
	for c in partie.monde().cases:
		if CarteMonde.distance(c, Vector2i.ZERO) <= autour:
			partie.cases_connues[c] = true
	if depart.histoire != &"":
		partie.histoire = Histoire.lancer(depart.histoire, partie)
	# Le tableau de la capitale du jour 1 (TableauQuetes, [04]), après l'histoire : il lit
	# la population et ne vise pas ses groupes.
	TableauQuetes.nouvelle_semaine(partie, 1)
	return partie


## Pose la ville du joueur sur cette case : au lancement, ou quand un nomade allume son feu
## de camp (OrdreFonderVille). Elle a ce qu'a la ville de départ ; le marchand ouvre.
func fonder_la_ville(case_axiale: Vector2i) -> void:
	villes.append(VILLE_DE_DEPART)
	ville = Ville.de_depart(reglages, monde(), case_axiale)
	marchand = Marchand.new()
	marchand.nouvelle_semaine(hasard.seed_partie, VILLE_DE_DEPART, Marchand.semaine_du_jour(horloge.jour, reglages) if horloge else 1,
		reglages, ville.habitants)


## Vrai pour une partie nomade qui n'a pas (encore) fondé de ville (Validé le 15 déc.).
func est_nomade() -> bool:
	return lancement != null and lancement.nomade and ville == null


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


## Vrai tant que le joueur n'a pas choisi le compagnon qui remplace le héros principal mort.
func chef_a_remplacer() -> bool:
	return chef_a_choisir


func est_terminee() -> bool:
	return not fin.is_empty()


## Ajoute un compagnon au groupe (recrutement à l'auberge, quête). "" ou la raison du refus.
func ajouter_compagnon(compagnon: Personnage) -> String:
	if _compagnons_vivants().size() >= MAX_COMPAGNONS:
		return "Le groupe a déjà %d compagnons." % MAX_COMPAGNONS
	compagnon.role = &"compagnon"
	if compagnon.statut == &"":
		compagnon.statut = &"solde"
		compagnon.preference = &"solde"
	compagnon.identifiant = _nouvel_identifiant()
	compagnon.jour_arrivee = horloge.jour
	equiper_au_depart(compagnon)
	groupe.append(compagnon)
	affinites.accueillir(compagnon, groupe, hasard.seed_partie)
	synchroniser_loyaute()
	bus.annoncer(&"compagnon_arrive", {"identifiant": compagnon.identifiant})
	return ""


# --- Mort, succession et fin de partie (Alexandre, 15 déc., Validé) ---------

## Un personnage du groupe meurt pour de bon (le combat décide quand, [02]). Si c'est le
## héros principal et qu'un compagnon vit, le joueur choisit aussitôt lequel prend la tête
## (OrdreChoisirChef). Plus aucun héros vivant : la partie est perdue, ville ou pas.
## Un mort reste ressuscitable plus tard, jamais automatiquement (OrdreRessusciter).
func faire_mourir(personnage: Personnage, cause: String) -> void:
	if personnage.mort or not groupe.has(personnage):
		return
	personnage.mort = true
	personnage.cause_de_mort = cause
	personnage.jour_de_mort = horloge.jour
	groupe.erase(personnage)
	morts.append(personnage)
	bus.annoncer(&"mort", {"identifiant": personnage.identifiant, "role": String(personnage.role), "cause": cause})
	if Religions.esprit_libre(self):
		_heritage(personnage)
	if personnage.role == &"heros_principal" and not _compagnons_vivants().is_empty():
		chef_a_choisir = true
		bus.annoncer(&"chef_a_choisir", {"mort": personnage.identifiant,
			"candidats": _compagnons_vivants().map(func(p: Personnage) -> String: return p.identifiant)})
	_evaluer_fin()


## Héritage (Alexandre, 15 déc., Validé ; détails de [03], Proposé) : sans religion, la mort
## est définitive ; les héros vivants se partagent 40 % de l'XP du mort, à parts égales,
## arrondi vers le bas, sans rattrapage ; le joueur choisit ensuite 1 objet qu'il portait
## et qui le reçoit (OrdreLeguer).
func _heritage(mort: Personnage) -> void:
	morts_definitives[mort.identifiant] = true
	var vivants := _vivants()
	if vivants.is_empty():
		return
	var part := int(floor(float(mort.xp) * float(reglages.valeur("religion.heritage_part_xp", 0.4)) / vivants.size()))
	for p in vivants:
		donner_xp(p, part)
	var objets: Array[String] = []
	for emplacement: String in Inventaire.EMPLACEMENTS:
		var o := Inventaire.porte(mort, emplacement)
		if o.has("uid"):
			objets.append(str(o["uid"]))
	bus.annoncer(&"heritage", {"mort": mort.identifiant, "xp": part, "objets": objets.size()})
	if not objets.is_empty():
		heritage_a_choisir = {"mort": mort.identifiant, "objets": objets}


func _vivants() -> Array[Personnage]:
	var liste: Array[Personnage] = []
	for p in groupe:
		if p.est_vivant():
			liste.append(p)
	return liste


## Les PNJ aventuriers au changement de mois (PoolPnj) : progression, départs, arrivées.
func _pnj_du_mois(mois: int) -> void:
	if lancement == null:
		return
	var jour := horloge.jour
	PoolPnj.progresser(candidats_auberge, jour, hasard.seed_partie, catalogue, reglages)
	PoolPnj.progresser(pnj_pool, jour, hasard.seed_partie, catalogue, reglages)
	PoolPnj.departs(pnj_pool, jour, hasard.seed_partie, monde(), reglages)
	var moyen := 0.0
	for p in groupe:
		moyen += p.niveau
	moyen /= maxi(1, groupe.size())
	var arrives := PoolPnj.arrivees(pnj_pool, mois, jour, position, moyen, hasard.seed_partie, monde(), catalogue, reglages)
	for e in arrives:
		bus.annoncer(&"pnj_arrive", {"lieu": str(e["lieu"]), "nom": str(e["personnage"].get("nom", ""))})


## Rapport de l'aube ([04], Proposé) : une fois par partie, quand il ne reste qu'un héros.
func _avertir_du_dernier_heros() -> void:
	if dernier_heros_averti or lancement == null or groupe.size() != 1 or morts.is_empty():
		return
	dernier_heros_averti = true
	bus.annoncer(&"dernier_heros", {"identifiant": groupe[0].identifiant, "nom": groupe[0].nom})


## Le compagnon vivant choisi devient héros principal (OrdreChoisirChef).
func choisir_chef(nouveau: Personnage) -> void:
	nouveau.role = &"heros_principal"
	groupe.erase(nouveau)
	groupe.push_front(nouveau)
	chef_a_choisir = false
	synchroniser_loyaute()
	bus.annoncer(&"nouveau_chef", {"identifiant": nouveau.identifiant})


## Donne de l'XP à un personnage du groupe et le fait monter de niveau si la table
## le permet (Progression). Annonce chaque niveau gagné sur le bus.
func donner_xp(personnage: Personnage, montant: int) -> void:
	if montant <= 0 or personnage.mort:
		return
	personnage.xp += montant
	for niveau in Progression.appliquer(personnage, hasard.seed_partie, catalogue):
		bus.annoncer(&"niveau_gagne", {"identifiant": personnage.identifiant, "niveau": niveau,
			"rang": Progression.rang(niveau), "pv_max": personnage.pv_max})


## Le joueur perd une ville (raid, siège). La partie continue tant qu'un héros vit.
func perdre_ville(ville: StringName) -> void:
	if not villes.has(ville):
		return
	villes.erase(ville)
	bus.annoncer(&"ville_perdue", {"ville": String(ville)})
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


## Défaite (Alexandre, 15 déc., Validé) : plus aucun héros vivant, principal et compagnons,
## avec ou sans ville. Une partie d'essai (sans lancement) ne se termine jamais toute seule.
func _evaluer_fin() -> void:
	if lancement == null or est_terminee():
		return
	if groupe.is_empty():
		terminer(&"defaite", "Tous les héros sont morts.")


## Un mort revient (résurrection payée, OrdreRessusciter). « prend_la_tete » (par défaut,
## Provisoire : [03] propose que le joueur choisisse) : il devient héros principal et
## l'actuel redevient compagnon ; sinon il revient en compagnon. Sans héros principal, il
## prend la tête.
func ressusciter(mort: Personnage, prend_la_tete: bool = true) -> void:
	morts.erase(mort)
	mort.mort = false
	mort.cause_de_mort = ""
	mort.jour_de_mort = 0
	mort.pv = 1
	mort.reprise_dans = 0
	var actuel := heros_principal()
	if actuel == null or prend_la_tete:
		if actuel:
			actuel.role = &"compagnon"
			if actuel.statut == &"":
				actuel.statut = &"solde"
		mort.role = &"heros_principal"
		groupe.push_front(mort)
		chef_a_choisir = false
	else:
		if mort.role == &"heros_principal":
			mort.role = &"compagnon"
			if mort.statut == &"":
				mort.statut = &"solde"
		groupe.append(mort)
	# Affinité ([03]) : +15 entre le ressuscité et le héros principal, +5 avec les autres.
	var principal := heros_principal()
	for autre in groupe:
		if autre != mort:
			var pts := Affinites.points("resurrection_payee") if autre == principal else 5
			_noter_affinite(mort, autre, affinites.ajuster(mort.identifiant, autre.identifiant, pts))
	synchroniser_loyaute()
	bus.annoncer(&"resurrection", {"identifiant": mort.identifiant})


func _nouvel_identifiant() -> String:
	_numero_suivant += 1
	return "heros-%d" % (_numero_suivant - 1)


## Vérifie puis applique un ordre. Renvoie "" s'il a été joué, sinon la raison du refus.
func executer(ordre: Ordre) -> String:
	if ordre == null:
		return "Ordre inconnu."
	if est_terminee():
		return "La partie est terminée."
	if chef_a_choisir and not ordre.possible_pendant_la_succession():
		return "Choisis d'abord le compagnon qui prend la tête du groupe."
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
	var donnees := {
		"format": VERSION_FORMAT,
		"hasard": hasard.vers_dict(),
		"lancement": lancement.vers_dict() if lancement else {},
		"horloge": horloge.vers_dict(),
		"groupe": groupe.map(func(p: Personnage) -> Dictionary: return p.vers_dict()),
		"morts": morts.map(func(p: Personnage) -> Dictionary: return p.vers_dict()),
		"villes": villes.map(func(v: StringName) -> String: return String(v)),
		"chef_a_choisir": chef_a_choisir,
		"dernier_heros_averti": dernier_heros_averti,
		"fin": fin.duplicate(),
		"numero_suivant": _numero_suivant,
		"rencontres_jouees": rencontres_jouees,
		"points_de_marche": points_de_marche,
		"camp": String(camp),
		"nuit_a_l_auberge": nuit_a_l_auberge,
		"tresor_pc": tresor_pc,
		"candidats_auberge": candidats_auberge.duplicate(true),
		"pnj_pool": pnj_pool.duplicate(true),
		"journal_ordres": journal_ordres.duplicate(true),
		"ville": ville.vers_dict() if ville else {},
		"position": [position.x, position.y],
		"rencontre_en_attente": rencontre_en_attente,
		"rencontre_par_approche": rencontre_par_approche,
		"marchand": marchand.vers_dict() if marchand else {},
		"coffre": coffre.duplicate(true),
		"butin_au_sol": butin_au_sol.duplicate(true),
		"objet_suivant": _objet_suivant,
		"quetes": quetes.duplicate(true),
		"renommee": renommee.duplicate(),
		"affinites": affinites.vers_dict(),
		"grands_temples": grands_temples.duplicate(),
		"religion": religion,
		"nom_du_culte": nom_du_culte,
		"morts_definitives": morts_definitives.keys(),
		"heritage_a_choisir": heritage_a_choisir.duplicate(true),
		"cases_connues": cases_connues.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y]),
		"groupes_vus": groupes_vus.duplicate(true),
		"lieux_trouves": lieux_trouves.duplicate(),
		"lieux_etat": lieux_etat.duplicate(true),
		"raid": raid.duplicate(true),
		"raids_historique": raids_historique.duplicate(true),
		"cases_fouillees": cases_fouillees.duplicate(),
		"cases_explorees": cases_explorees.duplicate(),
		"anneaux_prets": anneaux_prets.keys(),
		"anneaux_sans_avertir": anneaux_sans_avertir.keys(),
	}
	# La population n'est écrite qu'une fois posée : avant, la seed suffit à la refaire.
	if _population:
		donnees["population"] = _population.vers_dict()
	if histoire:
		donnees["histoire"] = histoire.vers_dict()
	return donnees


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
	partie.chef_a_choisir = bool(donnees.get("chef_a_choisir", false))
	partie.dernier_heros_averti = bool(donnees.get("dernier_heros_averti", false))
	var fin_lue: Dictionary = donnees.get("fin", {})
	if not fin_lue.is_empty():
		partie.fin = {"type": str(fin_lue.get("type", "")), "jour": int(fin_lue.get("jour", 0)), "cause": str(fin_lue.get("cause", ""))}
	partie._numero_suivant = int(donnees.get("numero_suivant", 1))
	partie.rencontres_jouees = int(donnees.get("rencontres_jouees", 0))
	partie.points_de_marche = int(donnees.get("points_de_marche", 0))
	partie.camp = StringName(str(donnees.get("camp", "cache")))
	partie.nuit_a_l_auberge = int(donnees.get("nuit_a_l_auberge", 0))
	partie.tresor_pc = int(donnees.get("tresor_pc", 0))
	for candidat: Dictionary in donnees.get("candidats_auberge", []):
		partie.candidats_auberge.append(_entree_pnj_relue(candidat))
	for entree: Dictionary in donnees.get("pnj_pool", []):
		partie.pnj_pool.append(_entree_pnj_relue(entree))
	for ordre: Dictionary in donnees.get("journal_ordres", []):
		# Repasser par l'ordre remet les nombres du JSON dans leur type (entiers, cases).
		var relu := Ordres.depuis_dict(ordre)
		partie.journal_ordres.append(relu.vers_dict() if relu else ordre)
	var ville_lue: Dictionary = donnees.get("ville", {})
	if not ville_lue.is_empty():
		partie.ville = Ville.depuis_dict(ville_lue)
	var position_lue: Array = donnees.get("position", [0, 0])
	partie.position = Vector2i(int(position_lue[0]), int(position_lue[1]))
	partie.rencontre_en_attente = int(donnees.get("rencontre_en_attente", -1))
	partie.rencontre_par_approche = bool(donnees.get("rencontre_par_approche", false))
	var marchand_lu: Dictionary = donnees.get("marchand", {})
	if not marchand_lu.is_empty():
		partie.marchand = Marchand.depuis_dict(marchand_lu)
	# « sac » : le nom du coffre avant l'inventaire R11.
	for ligne: Dictionary in donnees.get("coffre", donnees.get("sac", [])):
		partie.coffre.append(Inventaire.objet_relu(ligne))
	for b: Dictionary in donnees.get("butin_au_sol", []):
		partie.butin_au_sol.append({"case": [int(b["case"][0]), int(b["case"][1])], "jour_depose": int(b["jour_depose"]),
			"objets": (b.get("objets", []) as Array).map(func(o: Dictionary) -> Dictionary: return Inventaire.objet_relu(o)),
			"or_pc": int(b.get("or_pc", 0)), "frais": bool(b.get("frais", false))})
	partie._objet_suivant = int(donnees.get("objet_suivant", 1))
	for q: Dictionary in donnees.get("quetes", []):
		partie.quetes.append(QueteJ1.depuis_dict(q))
	partie.affinites = Affinites.depuis_dict(donnees.get("affinites", {}))
	for temple: Variant in donnees.get("grands_temples", []):
		partie.grands_temples.append(str(temple))
	partie.religion = str(donnees.get("religion", ""))
	partie.nom_du_culte = str(donnees.get("nom_du_culte", ""))
	for id: Variant in donnees.get("morts_definitives", []):
		partie.morts_definitives[str(id)] = true
	var heritage: Dictionary = donnees.get("heritage_a_choisir", {})
	if not heritage.is_empty():
		partie.heritage_a_choisir = {"mort": str(heritage.get("mort", "")),
			"objets": (heritage.get("objets", []) as Array).map(func(u: Variant) -> String: return str(u))}
	var renommee_lue: Dictionary = donnees.get("renommee", {})
	for faction: String in renommee_lue:
		partie.renommee[faction] = int(renommee_lue[faction])
	if donnees.get("population") is Dictionary:
		partie._population = Population.depuis_dict(donnees["population"])
	partie.histoire = Histoire.depuis_dict(donnees.get("histoire", {}), partie.hasard.seed_partie, partie.reglages)
	for c: Array in donnees.get("cases_connues", []):
		partie.cases_connues[Vector2i(int(c[0]), int(c[1]))] = true
	var vus: Dictionary = donnees.get("groupes_vus", {})
	for id: Variant in vus:
		partie.groupes_vus[int(id)] = {"case": [int(vus[id]["case"][0]), int(vus[id]["case"][1])], "jour": int(vus[id]["jour"])}
	var trouves: Dictionary = donnees.get("lieux_trouves", {})
	for id: Variant in trouves:
		partie.lieux_trouves[str(id)] = int(trouves[id])
	var lu_raid: Dictionary = donnees.get("raid", {})
	if not lu_raid.is_empty():
		partie.raid = {"groupes": (lu_raid.get("groupes", []) as Array).map(func(g: Variant) -> int: return int(g)),
			"points": int(lu_raid.get("points", 0)), "source": str(lu_raid.get("source", "")),
			"annonce_le": int(lu_raid.get("annonce_le", 0)), "arrivee": int(lu_raid.get("arrivee", 0)),
			"case": [int(lu_raid["case"][0]), int(lu_raid["case"][1])], "en_ville": bool(lu_raid.get("en_ville", false))}
	partie.raids_historique = JSON.parse_string(JSON.stringify(donnees.get("raids_historique", [])))
	for h: Dictionary in partie.raids_historique:
		h["jour"] = int(h.get("jour", 0))
		h["points"] = int(h.get("points", 0))
	var etats: Dictionary = donnees.get("lieux_etat", {})
	for id: Variant in etats:
		var e: Dictionary = etats[id]
		partie.lieux_etat[str(id)] = {"entre": bool(e.get("entre", false)),
			"salles": (e.get("salles", []) as Array).map(func(g: Variant) -> int: return int(g)),
			"xp": int(e.get("xp", 0)), "vide_le": int(e.get("vide_le", 0)), "repeuple": bool(e.get("repeuple", false)),
			"occupation": int(e.get("occupation", 0)), "type": str(e.get("type", "")), "nom": str(e.get("nom", ""))}
	for a: Variant in donnees.get("anneaux_prets", []):
		partie.anneaux_prets[int(a)] = true
	for a: Variant in donnees.get("anneaux_sans_avertir", []):
		partie.anneaux_sans_avertir[int(a)] = true
	for cle in ["cases_fouillees", "cases_explorees"]:
		var lues: Dictionary = donnees.get(cle, {})
		for c: Variant in lues:
			(partie.get(cle) as Dictionary)[str(c)] = int(lues[c])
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
func _sur_action_terminee(jour: int, action: int) -> void:
	_faire_avancer_les_reprises(1)
	for b in butin_au_sol:
		b["frais"] = false
	_test_d_approche(jour, action)


## Agressifs de jour (écart E7 de [01], Proposé) : à la fin d'une action hors de la ville,
## un groupe errant et agressif à 1 case ou moins vient avec toute sa chance
## d'agressivité ; un seul par action. La rencontre prend l'action suivante. Après la 4e
## action, c'est le test de nuit qui joue.
func _test_d_approche(jour: int, action: int) -> void:
	if not bool(reglages.valeur("approche_de_jour.actif", true)) or action >= Horloge.ACTIONS_PAR_JOUR:
		return
	if lancement == null or _population == null or en_ville() or est_terminee() or chef_a_choisir:
		return
	if rencontre_en_attente >= 0 or not groupe.any(func(p: Personnage) -> bool: return p.pv > 0):
		return
	var portee := int(reglages.valeur("approche_de_jour.distance_max", 1))
	var proches: Array[Dictionary] = []
	for g in _population.groupes:
		if not Population.est_errant(g):
			continue
		if CarteMonde.distance(g["case"], position) <= portee:
			proches.append(g)
	proches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := CarteMonde.distance(a["case"], position)
		var db := CarteMonde.distance(b["case"], position)
		return da < db or (da == db and int(a["id"]) < int(b["id"])))
	var flux := Hasard.flux(hasard.seed_partie, "approche", [jour, action])
	for g in proches:
		var ids: Array = g["membres"].keys()
		ids.sort()
		var chance := roundi(agressivite(Population.fiche_de(ids[0])) * float(reglages.valeur("approche_de_jour.part_de_la_chance", 1.0)))
		if chance <= 0 or not flux.reussite(chance):
			continue
		g["case"] = position
		rencontre_en_attente = int(g["id"])
		rencontre_par_approche = true
		groupes_vus[int(g["id"])] = {"case": [position.x, position.y], "jour": jour}
		bus.annoncer(&"approche", {"groupe": int(g["id"]), "case": [position.x, position.y], "jour": jour, "action": action})
		return


## Les héros qui marchent ensemble (vivants), et le niveau le plus bas parmi eux
## (le premier qui tombe ; conseil d'anneau).
func taille_du_groupe() -> int:
	return groupe.filter(func(p: Personnage) -> bool: return not p.mort).size()


func niveau_du_groupe() -> int:
	var bas := 0
	for p in groupe:
		if not p.mort and (bas == 0 or p.niveau < bas):
			bas = p.niveau
	return bas


## L'anneau pour lequel ce chemin doit afficher le panneau de conseil : le premier anneau
## de niveau 2 ou plus où il entre et dont le conseil n'est pas atteint (sauf « Ne plus me
## prévenir »), ou 0.
func anneau_a_signaler(chemin: Array[Vector2i]) -> int:
	var anneau_actuel := monde().anneau(position)
	for c in chemin:
		var a := monde().anneau(c)
		if a > anneau_actuel and a >= 2 and not anneaux_sans_avertir.has(a) \
				and niveau_du_groupe() < ConseilAnneau.niveau_conseille(a, taille_du_groupe(), reglages):
			return a
		anneau_actuel = maxi(anneau_actuel, a)
	return 0


## À l'aube : « Votre groupe est prêt pour l'anneau p » quand le niveau du groupe atteint
## le conseil d'un anneau, une fois par anneau.
func _annoncer_les_anneaux_prets(jour: int) -> void:
	var taille := taille_du_groupe()
	if taille == 0:
		return
	var niveau := niveau_du_groupe()
	var anneaux := ceili(float(reglages.valeur("carte.rayon", 60)) / float(reglages.valeur("carte.largeur_anneau", 6)))
	for a in range(2, anneaux + 1):
		if anneaux_prets.has(a) or niveau < ConseilAnneau.niveau_conseille(a, taille, reglages):
			continue
		anneaux_prets[a] = true
		bus.annoncer(&"anneau_pret", {"anneau": a, "conseil": ConseilAnneau.niveau_conseille(a, taille, reglages), "jour": jour})


## Les errants à l'aube (écart E7 de [01], Proposé) : chaque groupe errant avance d'une
## case dans sa zone, sur une case franchissable, libre, à 2 cases au moins de la ville et
## hors de la case des héros. Agressif et à 2 cases des héros ou moins : il va vers eux
## avec sa chance d'agressivité ; sinon une case au hasard. Sans case possible, il reste.
func deplacer_errants(jour: int) -> void:
	if not bool(reglages.valeur("errants.actif", true)) or (ville == null and not est_nomade()):
		return
	var infranchissables: Array = reglages.valeur("marche.types_infranchissables", [])
	var distance_ville := int(reglages.valeur("errants.distance_ville_min", 2))
	var voit_a := int(reglages.valeur("errants.voit_les_heros_a", 2))
	var occupees := {}
	for g in population().groupes:
		if Population.effectif(g) > 0:
			occupees[g["case"]] = true
	for g in population().groupes:
		if not Population.est_errant(g):
			continue
		var ici: Vector2i = g["case"]
		# Un groupe au contact des héros (rencontre en attente) ne s'en va pas.
		if ici == position or int(g["id"]) == rencontre_en_attente:
			continue
		var zone := monde().zone_de(ici)
		var possibles: Array[Vector2i] = []
		for v in CarteMonde.voisines(ici):
			if not monde().contient(v) or monde().zone_de(v) != zone or occupees.has(v) or v == position:
				continue
			if infranchissables.has(str(monde().cases[v].get("type", ""))):
				continue
			if ville != null and CarteMonde.distance(v, ville.case_ville) < distance_ville:
				continue
			possibles.append(v)
		if possibles.is_empty():
			continue
		var flux := Hasard.flux(hasard.seed_partie, "errants", [jour, int(g["id"])])
		var ids: Array = g["membres"].keys()
		ids.sort()
		var choix := possibles[0]
		var chance := agressivite(Population.fiche_de(ids[0]))
		if chance > 0 and CarteMonde.distance(ici, position) <= voit_a and flux.reussite(chance):
			for v in possibles:
				if CarteMonde.distance(v, position) < CarteMonde.distance(choix, position):
					choix = v
		else:
			choix = possibles[flux.entier(0, possibles.size() - 1)]
		occupees.erase(ici)
		occupees[choix] = true
		g["case"] = choix


func _faire_avancer_les_reprises(actions: int) -> void:
	for p in groupe:
		if p.reprise_dans <= 0:
			continue
		p.reprise_dans = maxi(0, p.reprise_dans - actions)
		if p.reprise_dans == 0 and p.pv <= 0:
			p.pv = 1
			bus.annoncer(&"reprise", {"identifiant": p.identifiant, "pv": p.pv})


func _sur_crepuscule(jour: int, non_jouees: int) -> void:
	# Les actions non jouées passent aussi le temps, et reposent le groupe (écart E3 de
	# [01] : 1 = repos court, 2 ou 3 = moyen, 4 = long).
	if non_jouees > 0:
		_faire_avancer_les_reprises(non_jouees)
	# Les rations d'abord : le repos long ne retire l'épuisement qu'à qui a mangé (E4, E5).
	_manger_au_crepuscule(jour)
	if non_jouees > 0:
		_reposer_au_crepuscule(jour, non_jouees)
	points_de_marche = 0
	# Les sorts « jusqu'au crépuscule » (Armure de mage) cessent.
	for p in groupe:
		p.armure_de_mage = false
	bus.annoncer(&"crepuscule", {"jour": jour, "actions_non_jouees": non_jouees})


## Chaque héros vivant mange 1 ration au crépuscule ; en ville, l'auberge le nourrit
## (Proposé, provisoire). Sans ration : Constitution DD 10 ou épuisement, et le jeûne long épuise
## sans jet (Vivres).
func _manger_au_crepuscule(jour: int) -> void:
	if not bool(reglages.valeur("epuisement.rations_au_crepuscule", true)):
		return
	var nourris := en_ville()
	var mangees := 0
	for p in groupe.duplicate():
		if p.mort:
			continue
		if nourris or Vivres.prendre_une_ration(p, groupe):
			p.jours_sans_manger = 0
			mangees += 0 if nourris else 1
			continue
		p.jours_sans_manger += 1
		var flux := Hasard.flux(hasard.seed_partie, Vivres.DOMAINE, [jour, p.identifiant])
		var dd := int(reglages.valeur("epuisement.dd_faim", 10))
		bus.annoncer(&"faim", {"identifiant": p.identifiant, "jours": p.jours_sans_manger})
		if not Vivres.sauvegarde_de_constitution(p, flux, dd, reglages):
			ajouter_epuisement(p, 1, "faim")
		if p.jours_sans_manger > Vivres.jours_de_jeune_toleres(p, reglages):
			ajouter_epuisement(p, 1, "jeûne")
	if not nourris and not groupe.is_empty():
		bus.annoncer(&"rations", {"jour": jour, "mangees": mangees, "reste": Vivres.rations(groupe)})


## Ajoute des niveaux d'épuisement à un héros ; au niveau 6, il meurt (D&D 2024).
func ajouter_epuisement(p: Personnage, niveaux: int, cause: String) -> void:
	if p.mort or niveaux <= 0:
		return
	p.epuisement = mini(Vivres.niveau_mortel(reglages), p.epuisement + niveaux)
	bus.annoncer(&"epuisement_change", {"identifiant": p.identifiant, "niveau": p.epuisement, "cause": cause})
	if p.epuisement >= Vivres.niveau_mortel(reglages):
		faire_mourir(p, "épuisement")


func _reposer_au_crepuscule(jour: int, non_jouees: int) -> void:
	var duree := Repos.duree_des_actions_libres(non_jouees)
	if duree == &"" or not bool(reglages.valeur("repos.actions_libres_reposent", true)):
		return
	var effets := {}
	for p in groupe:
		var flux := Hasard.flux(hasard.seed_partie, Repos.DOMAINE, [jour, "crepuscule", p.identifiant])
		effets[p.identifiant] = Repos.appliquer(p, duree, flux, catalogue, reglages)
	bus.annoncer(&"repos", {"duree": String(duree), "jour": jour, "effets": effets, "actions_libres": non_jouees})


func _sur_nuit(jour: int) -> void:
	bus.annoncer(&"nuit", {"jour": jour})
	_test_de_rencontre_de_nuit(jour)


## L'agressivité d'un monstre (%) : le champ « Agressivité (%) » de sa fiche ([01],
## Proposé), sinon la valeur de son type en repli.
func agressivite(fiche_monstre: StringName) -> int:
	if not catalogue.a(fiche_monstre):
		return 0
	var fiche := catalogue.fiche(fiche_monstre)
	if fiche.catalogue.has("Agressivité (%)"):
		return int(fiche.catalogue["Agressivité (%)"])
	var par_type: Dictionary = reglages.valeur("nuit.agressivite_par_type", {})
	return int(fiche.valeur("agressivite", par_type.get(fiche.sous_categorie, 0)))


## Le test de rencontre de nuit ([01] 1.4, cas 4) : un groupe errant agressif proche peut
## venir ; s'il repère le camp caché, le combat se joue sans coûter d'action.
func _test_de_rencontre_de_nuit(jour: int) -> void:
	if lancement == null or (ville == null and not est_nomade()) or (ville != null and position == ville.case_ville) \
			or est_terminee() or chef_a_choisir:
		return
	# Une nuit payée à l'auberge d'un lieu est sûre (Validé le 15 déc.).
	if nuit_a_l_auberge == jour:
		return
	if not groupe.any(func(p: Personnage) -> bool: return p.pv > 0):
		return
	var portee := int(reglages.valeur("nuit.distance_max", 2))
	var proches: Array[Dictionary] = []
	for g in population().groupes:
		if not Population.est_errant(g):
			continue
		if CarteMonde.distance(g["case"], position) <= portee:
			proches.append(g)
	proches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := CarteMonde.distance(a["case"], position)
		var db := CarteMonde.distance(b["case"], position)
		return da < db or (da == db and int(a["id"]) < int(b["id"])))
	var flux := Hasard.flux(hasard.seed_partie, "nuit", [jour])
	var discretion := int(reglages.valeur("nuit.discretion_du_camp_base", 10))
	var meilleur := -99
	for p in groupe:
		if p.pv > 0:
			meilleur = maxi(meilleur, p.modificateur("dexterite"))
	discretion += meilleur
	for g in proches:
		var ids: Array = g["membres"].keys()
		ids.sort()
		var fiche_id := Population.fiche_de(ids[0])
		var chance := roundi(agressivite(fiche_id) * float(reglages.valeur("nuit.part_de_la_chance", 0.5)))
		if chance <= 0 or not flux.reussite(chance):
			continue
		# Camp avec feu : repéré sans test à 2 cases ([01]). Camp caché : la Perception du
		# monstre contre la Discrétion du camp, avantage au camp.
		var repere := true
		if camp != &"feu" or CarteMonde.distance(g["case"], position) > int(reglages.valeur("nuit.feu_vu_a", 2)):
			var sagesse := 10
			if catalogue.a(fiche_id):
				sagesse = int((catalogue.fiche(fiche_id).valeur("caracteristiques", {}) as Dictionary).get("sagesse", 10))
			repere = flux.reussite(RegleReussite.chance(Personnage.modificateur_de(sagesse), discretion, -1))
		bus.annoncer(&"rencontre_de_nuit", {"jour": jour, "groupe": g["id"], "repere": repere})
		if not repere:
			# Ce groupe n'a pas trouvé le camp : les suivants tentent leur chance ([01]).
			continue
		g["case"] = position
		rencontre_en_attente = int(g["id"])
		var combat := OrdreCombattre.contre_groupe(int(g["id"]))
		combat_de_nuit = true
		if combat.verifier(self).is_empty():
			combat.appliquer(self)
		combat_de_nuit = false
		rencontre_en_attente = -1
		return


## Ce que le groupe voit d'où il est (Vision) : les cases deviennent connues, les groupes
## visibles sont notés (annonce « groupe_vu » au premier regard), et un lieu caché à sa
## case ou à côté est trouvé si la Perception passive atteint son DD.
func voir() -> void:
	if lancement == null:
		return
	var visibles := {}
	for c in Vision.cases_visibles(self):
		cases_connues[c] = true
		visibles[c] = true
	# Les cases visibles d'abord : c'est le test le moins cher, et il écarte presque tous
	# les groupes de la carte (même résultat que Vision.est_visible, case par case).
	for g in population().groupes:
		if not visibles.has(g["case"]) or Population.effectif(g) == 0 or Vision.groupe_cache(self, g):
			continue
		var id := int(g["id"])
		var nouveau := not groupes_vus.has(id)
		groupes_vus[id] = {"case": [g["case"].x, g["case"].y], "jour": horloge.jour}
		if nouveau:
			bus.annoncer(&"groupe_vu", {"groupe": id, "case": [g["case"].x, g["case"].y]})
	# Un grand temple vu fait découvrir sa religion (religions_v1 de [05] : dd_cache 0).
	for t in Religions.temples(self):
		if visibles.has(t["case"]) and not grands_temples.has(str(t["id"])):
			grands_temples.append(str(t["id"]))
			bus.annoncer(&"grand_temple_vu", {"id": str(t["id"]), "religion": str(t["religion"]),
				"case": [t["case"].x, t["case"].y]})
	TableauQuetes.apres_deplacement(self)
	LieuxAExplorer.apres_deplacement(self)
	var perception := Vision.meilleure_perception_passive(self)
	for lieu in Vision.lieux_caches(self):
		if not lieux_trouves.has(lieu["id"]) and CarteMonde.distance(lieu["case"], position) <= 1 and perception >= int(lieu["dd"]):
			trouver_lieu(lieu["id"], lieu["case"])


## Un lieu caché est trouvé : annonce « lieu_decouvert » et XP d'exploration à chaque héros.
func trouver_lieu(id: String, case_lieu: Vector2i) -> void:
	if lieux_trouves.has(id):
		return
	lieux_trouves[id] = horloge.jour
	var xp := Vision.xp_d_un_lieu(self)
	bus.annoncer(&"lieu_decouvert", {"id": id, "case": [case_lieu.x, case_lieu.y], "xp": xp})
	for p in groupe.duplicate():
		if p.pv > 0:
			donner_xp(p, xp)


func _sur_aube(jour: int) -> void:
	# Pas de population posée : rien ne bouge encore (elle se pose au premier besoin).
	if _population:
		deplacer_errants(jour)
	_quetes_a_l_aube(jour)
	if _population:
		TableauQuetes.suivre_les_cibles(self)
	TableauQuetes.nouvelle_semaine(self, jour)
	if histoire:
		histoire.aube(self, jour)
	_effacer_le_vieux_butin(jour)
	Raids.garnison_a_l_aube(self, jour)
	Raids.aube(self, jour)
	# La ville n'avance qu'à l'aube ([01]) ; elle a disparu si elle est perdue.
	if ville and villes.has(VILLE_DE_DEPART):
		tresor_pc = ville.aube(tresor_pc, reglages, monde(), catalogue)
		bus.annoncer(&"aube_ville", ville.dernier_bilan.duplicate(true).merged({"jour": jour}))
		# Le marchand change de semaine aux jours 1, 8, 15… (fil [05], 5.8).
		var semaine := Marchand.semaine_du_jour(jour, reglages)
		if marchand and semaine != marchand.semaine:
			marchand.nouvelle_semaine(hasard.seed_partie, VILLE_DE_DEPART, semaine, reglages, ville.habitants)
			bus.annoncer(&"marchand_nouvelle_semaine", {"semaine": semaine, "jour": jour})
			# L'auberge de la ville attire 1 PNJ du pool par semaine ; sans auberge, rien.
			if ville.nombre(&"batiments-auberge") > 0:
				var venu := PoolPnj.attirer_a_l_auberge(pnj_pool, candidats_auberge, ville.case_ville, jour, monde(), reglages)
				if not venu.is_empty():
					bus.annoncer(&"pnj_a_l_auberge", {"nom": str(venu["personnage"].get("nom", ""))})
	_payer_les_salaires()
	_annoncer_les_anneaux_prets(jour)
	_avertir_du_dernier_heros()
	if _population:
		voir()
	bus.annoncer(&"aube", {"jour": jour})


## Les salaires des compagnons, à l'aube (3 × 1,06^N po par jour, Validé). Impayé
## ([03] affinité, Proposé) : −3 d'affinité avec le héros principal par jour, et le
## compagnon part au 7e jour d'affilée.
func _payer_les_salaires() -> void:
	var principal := heros_principal()
	var jours_max := int(reglages.valeur("auberge.jours_impayes_depart", 7))
	for p in groupe.duplicate():
		if p.role != &"compagnon" or p.mort or p.statut == &"part":
			continue
		var salaire := Auberge.salaire_pc(p.niveau)
		if tresor_pc >= salaire:
			tresor_pc -= salaire
			p.jours_impayes = 0
			continue
		p.jours_impayes += 1
		if principal:
			_noter_affinite(p, principal, affinites.ajuster(p.identifiant, principal.identifiant, Affinites.points("salaire_impaye_jour")))
		bus.annoncer(&"salaire_impaye", {"identifiant": p.identifiant, "jours": p.jours_impayes})
		if p.jours_impayes >= jours_max:
			partir(p, "salaire impayé")
	synchroniser_loyaute()
	# Loyauté à −100 : il part aussitôt ([03]).
	for p in groupe.duplicate():
		if p.role == &"compagnon" and principal and affinites.valeur(p.identifiant, principal.identifiant) <= Affinites.MIN:
			partir(p, "loyauté perdue")


## Un compagnon quitte le groupe ([03]) : ses paires sont effacées, ses objets du sac
## restent au groupe (au coffre), son équipement porté part avec lui.
func partir(p: Personnage, raison: String) -> void:
	if not groupe.has(p):
		return
	groupe.erase(p)
	affinites.oublier(p.identifiant)
	for o: Dictionary in p.sac:
		coffre.append(o)
	p.sac.clear()
	bus.annoncer(&"compagnon_parti", {"identifiant": p.identifiant, "raison": raison})


## La loyauté d'un compagnon est son affinité avec le héros principal (copie dans
## Personnage.affinite, lue par le changement de statut).
func synchroniser_loyaute() -> void:
	var principal := heros_principal()
	if principal == null:
		return
	for p in groupe:
		if p != principal:
			p.affinite = affinites.valeur(p.identifiant, principal.identifiant)


## Un événement d'affinité sur les membres présents (vivants) ; annonce les paires qui
## changent d'au moins 5 points en tout.
func evenement_affinite(evenement: String, presents: Array[Personnage]) -> void:
	var ids: Array[String] = []
	for p in presents:
		if not p.mort and groupe.has(p):
			ids.append(p.identifiant)
	var changes := affinites.evenement_groupe(evenement, ids, horloge.jour)
	for k: String in changes:
		var duo := k.split("|")
		_noter_affinite(membre(duo[0]), membre(duo[1]), int(changes[k]))
	synchroniser_loyaute()


func _noter_affinite(a: Personnage, b: Personnage, delta: int) -> void:
	if a == null or b == null or delta == 0:
		return
	var v := affinites.valeur(a.identifiant, b.identifiant)
	# Un message à chaque changement d'au moins 5 points ([03] affichage).
	if absi(delta) >= 5:
		bus.annoncer(&"affinite_changee", {"paire": [a.identifiant, b.identifiant], "changement": delta, "valeur": v})


func _sur_fin_de_mois(mois: int) -> void:
	# La population est posée au plus tard à la première fin de mois, pour que ses
	# mises à jour soient toujours les mêmes, quel que soit le moment où on la regarde.
	var bilan := population().mise_a_jour_du_mois(monde(), catalogue, reglages, mois, LieuxAExplorer.sites_fermes(self))
	bus.annoncer(&"population_mise_a_jour", bilan.merged({"mois": mois}))
	Raids.fin_de_mois(self, mois)
	_pnj_du_mois(mois)
	bus.annoncer(&"fin_de_mois", {"mois": mois})


## Une entrée de PNJ relue du JSON : repasser par Personnage remet les nombres en entiers.
static func _entree_pnj_relue(d: Dictionary) -> Dictionary:
	var e := {"personnage": Personnage.depuis_dict(d.get("personnage", {})).vers_dict(), "prime_po": int(d.get("prime_po", 0))}
	if d.has("m"):
		e["m"] = float(d["m"])
		e["lieu"] = str(d.get("lieu", ""))
		e["jour"] = int(d.get("jour", 1))
	return e
