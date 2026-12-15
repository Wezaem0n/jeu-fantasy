extends GutTest
## Tests de la fin d'une partie solo (6.4) et de la mort du héros ([03] R12 Validé, R13 Proposé).
## Défaite = plus aucun héros ni ville (Validé) ; le reste est Proposé.

const SEED := 555666777
const DOSSIER_TEST := "user://tests_fin/"

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func after_each() -> void:
	for nom in ["partie.sav", "partie.sav.bak", "partie.sav.tmp"]:
		if FileAccess.file_exists(DOSSIER_TEST + nom):
			DirAccess.remove_absolute(DOSSIER_TEST + nom)


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(SEED, {
		"nom": "Aldric", "espece": "especes-nain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _compagnon(nom: String) -> Personnage:
	var compagnon := Personnage.new()
	compagnon.nom = nom
	compagnon.espece = &"especes-humain"
	compagnon.classe = &"classes-magicien"
	compagnon.pv_max = 6
	compagnon.pv = 6
	return compagnon


func test_abandonner_termine_la_partie_et_bloque_les_ordres() -> void:
	var partie := _partie()
	var fins: Array = []
	partie.bus.ecouter(&"fin_de_partie", func(d: Dictionary) -> void: fins.append(d))
	assert_eq(partie.executer(OrdreAbandonner.new()), "")
	assert_eq(partie.fin["type"], "abandon")
	assert_eq(fins.size(), 1)
	assert_eq(partie.executer(OrdreFinirJournee.new()), "La partie est terminée.")
	assert_eq(partie.journal_ordres.size(), 1)


func test_defaite_quand_il_ne_reste_ni_heros_ni_ville() -> void:
	var partie := _partie()
	partie.perdre_ville(Partie.VILLE_DE_DEPART)
	assert_false(partie.est_terminee(), "le héros vit encore")
	partie.faire_mourir(partie.heros_principal(), "Tué par un ogre")
	assert_eq(partie.fin["type"], "defaite")
	assert_eq(partie.morts[0].cause_de_mort, "Tué par un ogre")


func test_une_partie_d_essai_ne_se_termine_jamais_toute_seule() -> void:
	var partie := Partie.new(SEED)
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_false(partie.est_terminee())


## Fait mourir le héros puis renonce à le ressusciter : le nouveau héros arrive.
func _jusqu_a_l_heritier(partie: Partie) -> void:
	partie.faire_mourir(partie.heros_principal(), "Noyé")
	assert_eq(partie.executer(OrdreRenoncerResurrection.new()), "")


func test_le_nouveau_heros_arrive_au_plus_tard_apres_10_jours() -> void:
	var partie := _partie()
	partie.heros_principal().xp = 1000
	partie.faire_mourir(partie.heros_principal(), "Noyé")
	assert_false(partie.est_terminee(), "la ville reste : la partie continue")
	assert_null(partie.heros_principal())
	assert_eq(partie.heritier_attendu["jour_arrivee"], 11)
	assert_string_contains(partie.executer(OrdreSeReposer.new(&"court")), "Aucun héros")
	var arrivees: Array = []
	partie.bus.ecouter(&"heritier_arrive", func(d: Dictionary) -> void: arrivees.append(d))
	for jour in range(1, 10):
		assert_eq(partie.executer(OrdreFinirJournee.new()), "", "finir la journée reste possible")
	assert_false(partie.heritier_a_creer(), "jour 10 : Rappel à la vie est encore possible")
	partie.executer(OrdreFinirJournee.new())
	assert_true(partie.heritier_a_creer(), "arrivé à l'aube du jour 11")
	assert_eq(arrivees.size(), 1)
	var defaut: Dictionary = arrivees[0]["choix_par_defaut"]
	assert_eq(defaut["nom"], "Héritier de Aldric")
	assert_eq(defaut["classe"], "classes-guerrier", "classe du mort par défaut")
	assert_string_contains(partie.executer(OrdreFinirJournee.new()), "Crée d'abord le nouveau héros")
	assert_eq(partie.executer(OrdreCreerHeritier.new(defaut)), "")
	var heritier := partie.heros_principal()
	assert_eq(heritier.nom, "Héritier de Aldric")
	assert_gte(heritier.xp, 200, "au moins 20 % de l'XP du mort")
	assert_eq(heritier.niveau, Progression.niveau_pour_xp(heritier.xp))
	assert_eq(heritier.identifiant, "heros-2")
	assert_true(partie.heritier_attendu.is_empty())
	assert_eq(partie.horloge.actions_jouees, 0, "créer le nouveau héros ne coûte pas d'action")


func test_creation_libre_du_nouveau_heros() -> void:
	var partie := _partie()
	_jusqu_a_l_heritier(partie)
	var choix := {"nom": "Brune", "espece": "especes-humain", "classe": "classes-magicien",
		"serie": 2, "placement": [5, 4, 3, 2, 1, 0]}
	assert_eq(partie.executer(OrdreCreerHeritier.new(choix)), "")
	var heritier := partie.heros_principal()
	assert_eq(heritier.nom, "Brune")
	assert_eq(heritier.classe, &"classes-magicien")
	assert_eq(heritier.espece, &"especes-humain", "R13 : l'espèce est libre aussi")
	var serie: Array = CreationHeros.series_heritier(SEED, 2)[2]
	var bonus: Dictionary = catalogue.fiche(&"especes-humain").valeur("bonus", {})
	assert_eq(heritier.caracteristiques["force"], int(serie[5]) + int(bonus.get("force", 0)), "série choisie, puis bonus de la nouvelle espèce")


func test_le_niveau_vient_de_l_xp_du_mort_ou_de_la_regle_d_arrivee() -> void:
	# Sans compagnon vivant : max(20 % de l'XP du mort, 0,5 × joueur normal du jour), sans rattrapage.
	var partie := _partie()
	partie.donner_xp(partie.heros_principal(), Progression.xp_pour_niveau(40))
	var xp_du_mort := partie.heros_principal().xp
	partie.faire_mourir(partie.heros_principal(), "Dragon")
	assert_eq(partie.heritier_attendu["xp"], floori(0.2 * xp_du_mort), "le mort ne compte pas dans le niveau moyen : 20 % de son XP")
	assert_lt(Progression.niveau_pour_xp(partie.heritier_attendu["xp"]), 30, "pas de rattrapage √(40² − 670) sans compagnon")
	var debut := _partie()
	debut.faire_mourir(debut.heros_principal(), "Loup")
	var normal := Auberge.niveau_normal(debut.horloge.jour + 10, debut.reglages)
	assert_eq(debut.heritier_attendu["xp"], Progression.xp_pour_niveau(maxi(1, floori(0.5 * normal))),
		"un mort sans XP et sans compagnon : 0,5 × joueur normal, au début du niveau")


func test_avec_compagnons_le_niveau_moyen_est_celui_des_vivants() -> void:
	var partie := _partie()
	partie.donner_xp(partie.heros_principal(), Progression.xp_pour_niveau(60))
	var compagnon := _compagnon("Ysolde")
	compagnon.xp = Progression.xp_pour_niveau(45)
	compagnon.niveau = 45
	partie.ajouter_compagnon(compagnon)
	partie.faire_mourir(partie.heros_principal(), "Dragon")
	var niveau: int = Progression.niveau_pour_xp(partie.heritier_attendu["xp"])
	assert_gte(niveau, roundi(sqrt(45.0 * 45.0 - 670.0)), "rattrapage sur le niveau 45 du compagnon")
	assert_lt(niveau, roundi(sqrt(60.0 * 60.0 - 670.0)), "pas sur le niveau 60 du mort")


func test_l_heritier_a_ses_propres_series() -> void:
	assert_eq(CreationHeros.series_heritier(SEED, 2), CreationHeros.series_heritier(SEED, 2))
	assert_ne(CreationHeros.series_heritier(SEED, 2), CreationHeros.series(SEED))
	assert_ne(CreationHeros.series_heritier(SEED, 2), CreationHeros.series_heritier(SEED, 3))


func test_un_heritier_mal_cree_est_refuse() -> void:
	var partie := _partie()
	_jusqu_a_l_heritier(partie)
	assert_string_contains(partie.executer(OrdreCreerHeritier.new({"nom": "", "espece": "especes-nain", "classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]})), "nom")
	assert_true(partie.heritier_a_creer())


func test_le_delai_vient_des_reglages() -> void:
	var partie := _partie()
	partie.reglages = Reglages.depuis_dict({"succession": {"delai_rappel_a_la_vie_jours": 2, "part_xp_heritage": 0.5}})
	partie.faire_mourir(partie.heros_principal(), "Chute")
	partie.executer(OrdreFinirJournee.new())
	assert_false(partie.heritier_a_creer(), "pas encore à l'aube du jour 2")
	partie.executer(OrdreFinirJournee.new())
	assert_true(partie.heritier_a_creer())


func test_le_fichier_de_reglages_se_lit() -> void:
	var reglages := Reglages.charger()
	assert_eq(reglages.valeur("succession.delai_rappel_a_la_vie_jours"), 10.0)
	assert_eq(reglages.valeur("succession.inconnu", 7), 7)


func test_par_defaut_l_heritier_met_sa_meilleure_valeur_sur_la_caracteristique_de_sa_classe() -> void:
	var attendu := {"numero": 2, "espece": "especes-humain", "classe": "classes-magicien", "nom_du_mort": "X", "xp": 0}
	var choix := CreationHeros.choix_heritier_par_defaut(attendu, SEED, catalogue)
	assert_eq(CreationHeros.verifier(choix, catalogue), "")
	var a := CreationHeros.creer_heritier(choix, attendu, SEED, catalogue)
	var b := CreationHeros.creer_heritier(choix, attendu, SEED, catalogue)
	assert_eq(a.vers_dict(), b.vers_dict(), "même seed, même héritier")
	for nom_carac in Personnage.CARACTERISTIQUES:
		assert_true(a.caracteristiques["intelligence"] >= a.caracteristiques[nom_carac], nom_carac)
	assert_true(a.caracteristiques["constitution"] >= a.caracteristiques["force"], "la 2e valeur en Constitution")


func test_les_compagnons_restent_sans_devenir_heros_principal() -> void:
	var partie := _partie()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	partie.faire_mourir(partie.heros_principal(), "Flèche")
	assert_null(partie.heros_principal(), "R12 : aucun compagnon ne devient héros principal")
	assert_eq(partie.groupe.size(), 1)
	assert_eq(partie.groupe[0].role, &"compagnon")
	assert_false(partie.heritier_attendu.is_empty(), "un nouveau héros est attendu malgré le compagnon")
	assert_eq(partie.executer(OrdreSeReposer.new(&"court")), "", "les compagnons continuent d'agir")
	assert_ne(partie.executer(OrdreRecruterCompagnon.new(0)), "", "recruter demande un héros principal")
	_jusqu_a_l_heritier_deja_mort(partie)
	assert_eq(partie.executer(OrdreCreerHeritier.new(CreationHeros.choix_heritier_par_defaut(partie.heritier_attendu, SEED, catalogue))), "")
	assert_eq(partie.groupe[0], partie.heros_principal(), "le nouveau héros prend la tête du groupe")
	assert_eq(partie.groupe.size(), 2)


func _jusqu_a_l_heritier_deja_mort(partie: Partie) -> void:
	assert_eq(partie.executer(OrdreRenoncerResurrection.new()), "")


func test_resurrection_payee_au_grand_temple() -> void:
	var partie := _partie()
	var heros := partie.heros_principal()
	partie.donner_xp(heros, Progression.xp_pour_niveau(40))
	var niveau := heros.niveau
	partie.faire_mourir(heros, "Flèche")
	var prix := OrdreRessusciter.prix_po(niveau, partie.reglages)
	assert_eq(prix, 500 + 5 * 40 * 40)
	assert_string_contains(partie.executer(OrdreRessusciter.new()), "grand temple", "pas au petit temple")
	partie.grands_temples.append("grand-temple-essai")
	assert_string_contains(partie.executer(OrdreRessusciter.new()), "po au temple")
	partie.tresor_pc = prix * 100
	assert_eq(partie.executer(OrdreRessusciter.new()), "")
	assert_eq(partie.heros_principal(), heros)
	assert_false(heros.mort)
	assert_eq(heros.pv, 1)
	assert_eq(heros.niveau, 39, "niveau 40 × 0,975 = 39")
	assert_almost_eq(Progression.niveau_fractionnaire(heros.xp), 39.0, 0.01)
	assert_eq(partie.tresor_pc, 0)
	assert_true(partie.heritier_attendu.is_empty())
	assert_true(partie.morts.is_empty())


func test_plus_de_resurrection_une_fois_le_nouveau_heros_arrive() -> void:
	var partie := _partie()
	partie.tresor_pc = 1000000
	_jusqu_a_l_heritier(partie)
	assert_ne(partie.executer(OrdreRessusciter.new()), "")


func test_pas_plus_de_trois_compagnons() -> void:
	var partie := _partie()
	for nom in ["A", "B", "C"]:
		assert_eq(partie.ajouter_compagnon(_compagnon(nom)), "")
	assert_string_contains(partie.ajouter_compagnon(_compagnon("D")), "3 compagnons")


func test_perdre_la_ville_annule_l_heritier_et_perd_la_partie() -> void:
	var partie := _partie()
	partie.faire_mourir(partie.heros_principal(), "Poison")
	assert_false(partie.heritier_attendu.is_empty())
	partie.perdre_ville(Partie.VILLE_DE_DEPART)
	assert_eq(partie.fin["type"], "defaite")


func test_mort_heritier_et_fin_survivent_a_la_sauvegarde() -> void:
	var chemin := DOSSIER_TEST + "partie.sav"
	var seule := _partie()
	seule.heros_principal().xp = 30
	seule.faire_mourir(seule.heros_principal(), "Froid")
	assert_eq(Sauvegarde.ecrire(seule, chemin), OK)
	var rechargee := Sauvegarde.lire(chemin, catalogue)
	assert_eq(rechargee.empreinte(), seule.empreinte())
	for une_partie: Partie in [rechargee, seule]:
		une_partie.executer(OrdreRenoncerResurrection.new())
		une_partie.executer(OrdreCreerHeritier.new(CreationHeros.choix_heritier_par_defaut(une_partie.heritier_attendu, SEED, catalogue)))
	assert_eq(rechargee.empreinte(), seule.empreinte(), "même nouveau héros après rechargement")
	assert_not_null(seule.heros_principal())

	seule.executer(OrdreAbandonner.new())
	assert_eq(Sauvegarde.ecrire(seule, chemin), OK)
	rechargee = Sauvegarde.lire(chemin, catalogue)
	assert_eq(rechargee.executer(OrdreFinirJournee.new()), "La partie est terminée.")
