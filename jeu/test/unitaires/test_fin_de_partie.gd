extends GutTest
## Tests de la fin d'une partie solo (6.4) et de la succession ([03] R12, R13).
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


## Fait mourir le héros d'une partie sans compagnon, puis passe à l'aube où l'héritier arrive.
func _jusqu_a_l_heritier(partie: Partie) -> void:
	partie.faire_mourir(partie.heros_principal(), "Noyé")
	while not partie.heritier_a_creer():
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")


func test_sans_compagnon_un_heritier_arrive_le_lendemain_a_la_capitale() -> void:
	var partie := _partie()
	partie.heros_principal().xp = 1000
	partie.faire_mourir(partie.heros_principal(), "Noyé")
	assert_false(partie.est_terminee(), "la ville reste : la partie continue")
	assert_null(partie.heros_principal())
	assert_eq(partie.heritier_attendu["jour_arrivee"], 2)
	assert_string_contains(partie.executer(OrdreSeReposer.new(&"court")), "héritier")
	var arrivees: Array = []
	partie.bus.ecouter(&"heritier_arrive", func(d: Dictionary) -> void: arrivees.append(d))
	assert_eq(partie.executer(OrdreFinirJournee.new()), "", "finir la journée reste possible")
	assert_true(partie.heritier_a_creer(), "arrivé à l'aube du jour 2")
	assert_eq(arrivees.size(), 1)
	var defaut: Dictionary = arrivees[0]["choix_par_defaut"]
	assert_eq(defaut["nom"], "Héritier de Aldric")
	assert_eq(defaut["classe"], "classes-guerrier", "classe du mort par défaut")
	assert_string_contains(partie.executer(OrdreFinirJournee.new()), "Crée d'abord l'héritier")
	assert_eq(partie.executer(OrdreCreerHeritier.new(defaut)), "")
	var heritier := partie.heros_principal()
	assert_eq(heritier.nom, "Héritier de Aldric")
	assert_eq(heritier.xp, 200, "20 % de l'XP du mort")
	assert_eq(heritier.espece, &"especes-nain")
	assert_eq(heritier.identifiant, "heros-2")
	assert_true(partie.heritier_attendu.is_empty())
	assert_eq(partie.horloge.actions_jouees, 0, "créer l'héritier ne coûte pas d'action")


func test_le_joueur_faconne_l_heritier_mais_pas_son_espece() -> void:
	var partie := _partie()
	_jusqu_a_l_heritier(partie)
	var choix := {"nom": "Brune", "espece": "especes-humain", "classe": "classes-magicien",
		"serie": 2, "placement": [5, 4, 3, 2, 1, 0]}
	assert_eq(partie.executer(OrdreCreerHeritier.new(choix)), "")
	var heritier := partie.heros_principal()
	assert_eq(heritier.nom, "Brune")
	assert_eq(heritier.classe, &"classes-magicien")
	assert_eq(heritier.espece, &"especes-nain", "l'espèce reste celle du mort")
	var serie: Array = CreationHeros.series_heritier(SEED, 2)[2]
	assert_eq(heritier.caracteristiques["force"], serie[5])


func test_l_heritier_a_ses_propres_series() -> void:
	assert_eq(CreationHeros.series_heritier(SEED, 2), CreationHeros.series_heritier(SEED, 2))
	assert_ne(CreationHeros.series_heritier(SEED, 2), CreationHeros.series(SEED))
	assert_ne(CreationHeros.series_heritier(SEED, 2), CreationHeros.series_heritier(SEED, 3))


func test_un_heritier_mal_cree_est_refuse() -> void:
	var partie := _partie()
	_jusqu_a_l_heritier(partie)
	assert_string_contains(partie.executer(OrdreCreerHeritier.new({"nom": "", "classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]})), "nom")
	assert_true(partie.heritier_a_creer())


func test_le_delai_de_l_heritier_vient_des_reglages() -> void:
	var partie := _partie()
	partie.reglages = Reglages.depuis_dict({"succession": {"delai_heritier_jours": 2, "part_xp_heritage": 0.5}})
	partie.heros_principal().xp = 100
	partie.faire_mourir(partie.heros_principal(), "Chute")
	partie.executer(OrdreFinirJournee.new())
	assert_false(partie.heritier_a_creer(), "pas encore à l'aube du jour 2")
	partie.executer(OrdreFinirJournee.new())
	assert_true(partie.heritier_a_creer())
	assert_eq(partie.heritier_attendu["xp"], 50)


func test_le_fichier_de_reglages_se_lit() -> void:
	var reglages := Reglages.charger()
	assert_eq(reglages.valeur("succession.delai_heritier_jours"), 1.0)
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


func test_un_compagnon_choisi_succede_au_heros_principal() -> void:
	var partie := _partie()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	assert_eq(partie.ajouter_compagnon(_compagnon("Corin")), "")
	partie.faire_mourir(partie.heros_principal(), "Flèche")
	assert_true(partie.succession_en_attente)
	assert_true(partie.heritier_attendu.is_empty(), "pas d'héritier tant qu'un compagnon vit")
	assert_string_contains(partie.executer(OrdreFinirJournee.new()), "succède")
	assert_ne(partie.executer(OrdreChoisirSuccesseur.new("heros-1")), "", "le mort ne peut pas être choisi")
	assert_eq(partie.executer(OrdreChoisirSuccesseur.new("heros-3")), "")
	assert_eq(partie.heros_principal().nom, "Corin")
	assert_false(partie.succession_en_attente)
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")


func test_si_le_dernier_candidat_meurt_avant_le_choix_l_heritier_est_attendu() -> void:
	var partie := _partie()
	partie.ajouter_compagnon(_compagnon("Brune"))
	partie.faire_mourir(partie.heros_principal(), "Flèche")
	partie.faire_mourir(partie.membre("heros-2"), "Flèche")
	assert_false(partie.succession_en_attente)
	assert_eq(partie.heritier_attendu["nom_du_mort"], "Aldric")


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


func test_succession_heritier_et_fin_survivent_a_la_sauvegarde() -> void:
	var chemin := DOSSIER_TEST + "partie.sav"
	var partie := _partie()
	partie.ajouter_compagnon(_compagnon("Brune"))
	partie.faire_mourir(partie.heros_principal(), "Flèche")
	assert_eq(Sauvegarde.ecrire(partie, chemin), OK)
	var rechargee := Sauvegarde.lire(chemin, catalogue)
	assert_eq(rechargee.empreinte(), partie.empreinte())
	assert_true(rechargee.succession_en_attente)
	assert_eq(rechargee.executer(OrdreChoisirSuccesseur.new("heros-2")), "")

	var seule := _partie()
	seule.heros_principal().xp = 30
	seule.faire_mourir(seule.heros_principal(), "Froid")
	assert_eq(Sauvegarde.ecrire(seule, chemin), OK)
	rechargee = Sauvegarde.lire(chemin, catalogue)
	assert_eq(rechargee.empreinte(), seule.empreinte())
	for une_partie: Partie in [rechargee, seule]:
		une_partie.executer(OrdreFinirJournee.new())
		une_partie.executer(OrdreCreerHeritier.new(CreationHeros.choix_heritier_par_defaut(une_partie.heritier_attendu, SEED, catalogue)))
	assert_eq(rechargee.empreinte(), seule.empreinte(), "même héritier après rechargement")
	assert_not_null(seule.heros_principal())

	seule.executer(OrdreAbandonner.new())
	assert_eq(Sauvegarde.ecrire(seule, chemin), OK)
	rechargee = Sauvegarde.lire(chemin, catalogue)
	assert_eq(rechargee.executer(OrdreFinirJournee.new()), "La partie est terminée.")
