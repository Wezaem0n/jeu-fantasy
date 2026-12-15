class_name Auberge
extends RefCounted
## L'auberge de la ville de départ : les compagnons à recruter (Proposé (provisoire), détail à
## venir de [03]).
##
## - 1 à 2 candidats dès le jour 1, tirés par la seed (domaine « auberge ») : ils ne
##   dépendent ni du héros ni de ce que fait le joueur.
## - Niveau : au jour 1, 1, 2 ou 3 à 17, 78 et 5 % ([03], Proposé (provisoire)) ; ensuite
##   ([03] R2, Proposé) le plus grand de √(niveau moyen² − 670) et du marché, 0,5 à
##   1,0 × le niveau du joueur normal du jour.
## - Espèce et classe parmi celles de J1 ; une série de 4d6 placée comme pour l'héritier.
## - Prime = le plus grand de 50 × N et 5 × N² po (Proposé) ; salaire 3 × 1,06^N po par
##   jour (Validé), payé à l'aube sur le trésor.
## - Chacun préfère la solde ou la part (tirage à part, 50 %, Proposé (provisoire)) et arrive avec
##   ce statut (Validé) ; à la part : demi-prime, pas de salaire, 10 % de l'or des butins.
## Tous les chiffres Proposé (provisoire)s sont dans regles.json (« auberge »).

const DOMAINE := "auberge"


## Le niveau du joueur normal au jour donné : il atteint le niveau L au jour
## 0,18 × (L² − 1), 1,5 fois moins vite que l'aventurier actif (Proposé).
## La courbe suit le drapeau options.prog.courbe ([03] point 2) : 0,18 × coef / 0,12.
static func niveau_du_joueur_normal(jour: int, reglages: Reglages = null) -> float:
	var coef := 0.18 * OptionsV1.coef_courbe(reglages) / OptionsV1.COEF_COURBE_A
	return sqrt(jour / coef + 1.0)


## Le niveau normal du jour, fixe pour un jour donné (courbe_longue.md de [01], [02] et
## [03], Proposé) : L_norm × r, r = 1 jusqu'au jour 15, puis une baisse en ligne droite
## jusqu'à 0,78 au jour 90, puis 0,78 (15 décembre). Sert au marché de l'auberge (R2) et à l'héritier (R13).
static func niveau_normal(jour: int, reglages: Reglages = null) -> float:
	var debut := float(reglages.valeur("progression.niveau_normal.jour_debut", 15)) if reglages else 15.0
	var fin := float(reglages.valeur("progression.niveau_normal.jour_fin", 90)) if reglages else 90.0
	var r_fin := float(reglages.valeur("progression.niveau_normal.r_fin", 0.78)) if reglages else 0.78
	var r := 1.0 if jour <= debut else (r_fin if jour >= fin else lerpf(1.0, r_fin, (jour - debut) / (fin - debut)))
	return niveau_du_joueur_normal(jour, reglages) * r


## Prime d'un compagnon ([03] 9b, drapeau options.groupe.prime ; A = le plus grand de
## 50 × N et 5 × N² po, à la part max(25 × N, 2,5 × N²)).
static func prime_po(niveau: int, reglages: Reglages = null) -> int:
	return OptionsV1.prime_po(reglages, niveau, false)


static func prime_part_po(niveau: int, reglages: Reglages = null) -> int:
	return OptionsV1.prime_po(reglages, niveau, true)


static func prime_selon_statut(niveau: int, statut: StringName, reglages: Reglages = null, jour_1: bool = false) -> int:
	return OptionsV1.prime_po(reglages, niveau, statut == &"part", jour_1)


## Salaire journalier en pièces de cuivre (1 po = 100 pc), pour compter juste.
static func salaire_pc(niveau: int) -> int:
	return roundi(300.0 * pow(1.06, niveau))


## Règle d'arrivée des compagnons ([03] R2, Proposé) : le plus grand de
## √(niveau moyen² − 670) et du marché (0,5 à 1,0 × le niveau du joueur normal du jour).
static func niveau_d_arrivee(flux: FluxHasard, jour: int, niveau_moyen: float, reglages: Reglages) -> int:
	return niveau_d_arrivee_pour(niveau_moyen, niveau_normal(jour, reglages), flux.reel(), reglages)


## La même règle, pure : tirage du marché donné (0 à 1) et niveau normal du jour donné.
static func niveau_d_arrivee_pour(niveau_moyen: float, normal: float, tirage: float, reglages: Reglages) -> int:
	var marche := lerpf(float(reglages.valeur("auberge.marche_min", 0.5)), float(reglages.valeur("auberge.marche_max", 1.0)), tirage) * normal
	# Drapeau options.groupe.arrivee ([03] point 7) : A le plus grand des deux, B le
	# rattrapage seul, C le marché seul.
	return clampi(roundi(OptionsV1.niveau_d_arrivee(reglages, niveau_moyen, marche)), 1, Progression.NIVEAU_MAX)


## Les candidats d'une ville au jour donné, chacun {personnage (dict), prime_po}.
static func tirer_candidats(seed_partie: int, ville: StringName, jour: int, niveau_moyen: float,
		catalogue: Catalogue, reglages: Reglages) -> Array[Dictionary]:
	var flux := Hasard.flux(seed_partie, DOMAINE, [String(ville), jour])
	var nombre := flux.entier(int(reglages.valeur("auberge.candidats_min", 1)), int(reglages.valeur("auberge.candidats_max", 2)))
	var candidats: Array[Dictionary] = []
	for i in nombre:
		var niveau := 1
		var au_jour_1: Array = reglages.valeur("auberge.niveaux_jour_1", [])
		if jour <= 1 and not au_jour_1.is_empty():
			# Jour 1 : niveau 1, 2 ou 3 selon les poids de [03] (Proposé, provisoire).
			var poids: Array = au_jour_1.map(func(ligne: Array) -> int: return int(ligne[1]))
			niveau = int(au_jour_1[flux.choisir_pondere(poids)][0])
		else:
			niveau = niveau_d_arrivee(flux, jour, niveau_moyen, reglages)
		# Clé propre au candidat : ses tirages de PV par rang ne changent pas quand il
		# reçoit son identifiant dans le groupe.
		var p := creer_compagnon(flux, "candidat-%s-%d-%d" % [ville, jour, i + 1], niveau, seed_partie, catalogue, reglages)
		# La préférence (solde ou part) a son propre tirage : elle ne décale pas les autres.
		var chance := int(reglages.valeur("auberge.chance_preference_part", 50))
		p.preference = &"part" if Hasard.flux(seed_partie, DOMAINE, [String(ville), jour, i + 1, "preference"]).reussite(chance) else &"solde"
		p.statut = p.preference
		candidats.append({"personnage": p.vers_dict(), "prime_po": prime_selon_statut(niveau, p.statut, reglages, jour <= 1)})
	return candidats


## Un compagnon du jour 1 tiré du flux : espèce, classe, caractéristiques, nom.
static func creer_compagnon(flux: FluxHasard, cle: String, niveau: int, seed_partie: int,
		catalogue: Catalogue, reglages: Reglages) -> Personnage:
	var noms: Array = reglages.valeur("auberge.noms", ["Compagnon"])
	var espece := catalogue.fiche(StringName(str(flux.choisir(CreationHeros.ESPECES_J1))))
	var classe := catalogue.fiche(StringName(str(flux.choisir(CreationHeros.CLASSES_J1))))
	var serie: Array = []
	for v in CreationHeros.VALEURS_PAR_SERIE:
		serie.append(flux.caracteristique_4d6())
	var choix := {"nom": str(flux.choisir(noms)), "espece": String(espece.identifiant), "classe": String(classe.identifiant),
		"serie": 0, "placement": CreationHeros.placement_par_defaut(serie, classe)}
	var p := CreationHeros.creer_depuis_series(choix, [serie], catalogue)
	p.role = &"compagnon"
	p.cle_hasard = cle
	p.xp = Progression.xp_pour_niveau(niveau)
	Progression.appliquer(p, seed_partie, catalogue)
	return p
