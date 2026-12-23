extends GutTest
## Tests de la fin d'une partie solo (6.4) et de la mort des héros (Alexandre, 15 déc., Validé) :
## plus de nouveau héros ; défaite quand tous les héros sont morts, avec ou sans ville ; un
## compagnon choisi prend la tête ; résurrection jamais automatique, deux tarifs.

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


## Un groupe fidèle de la religion d'un grand temple, posé dessus.
func _au_temple(partie: Partie) -> void:
	var temples := Religions.temples(partie)
	assert_false(temples.is_empty(), "un grand temple sur la carte")
	partie.religion = str(temples[0]["religion"])
	partie.position = temples[0]["case"]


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


func test_defaite_quand_tous_les_heros_sont_morts_meme_avec_la_ville() -> void:
	var partie := _partie()
	partie.faire_mourir(partie.heros_principal(), "Tué par un ogre")
	assert_eq(partie.fin["type"], "defaite", "la ville ne sauve pas la partie")
	assert_eq(partie.morts[0].cause_de_mort, "Tué par un ogre")


func test_sans_ville_la_partie_continue_tant_qu_un_heros_vit() -> void:
	var partie := _partie()
	partie.perdre_ville(Partie.VILLE_DE_DEPART)
	assert_false(partie.est_terminee(), "le héros vit encore")


func test_une_partie_d_essai_ne_se_termine_jamais_toute_seule() -> void:
	var partie := Partie.new(SEED)
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_false(partie.est_terminee())


func test_un_compagnon_choisi_prend_la_tete() -> void:
	var partie := _partie()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	assert_eq(partie.ajouter_compagnon(_compagnon("Ysolde")), "")
	var ysolde := partie.groupe[2]
	partie.faire_mourir(partie.heros_principal(), "Flèche")
	assert_false(partie.est_terminee())
	assert_true(partie.chef_a_remplacer())
	assert_string_contains(partie.executer(OrdreSeReposer.new(&"court")), "Choisis d'abord")
	assert_ne(partie.executer(OrdreChoisirChef.new("inconnu")), "")
	assert_eq(partie.executer(OrdreChoisirChef.new(ysolde.identifiant)), "")
	assert_eq(partie.heros_principal(), ysolde)
	assert_eq(partie.groupe[0], ysolde, "le nouveau chef passe en tête")
	assert_false(partie.chef_a_remplacer())
	assert_eq(partie.horloge.actions_jouees, 0, "choisir ne coûte pas d'action")
	assert_eq(partie.executer(OrdreSeReposer.new(&"court")), "")
	assert_ne(partie.executer(OrdreChoisirChef.new(ysolde.identifiant)), "", "déjà un chef")


func test_mort_d_un_compagnon_sans_succession() -> void:
	var partie := _partie()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	partie.faire_mourir(partie.groupe[1], "Chute")
	assert_false(partie.chef_a_remplacer())
	assert_not_null(partie.heros_principal())


func test_resurrection_rappel_a_la_vie_puis_grand_temple() -> void:
	var partie := _partie()
	var heros := partie.heros_principal()
	partie.donner_xp(heros, Progression.xp_pour_niveau(40))
	var niveau := heros.niveau
	partie.religion = "eglise_de_la_lumiere"
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	var brune := partie.groupe[1]
	partie.faire_mourir(heros, "Flèche")
	assert_eq(partie.executer(OrdreChoisirChef.new(brune.identifiant)), "")
	assert_eq(OrdreRessusciter.prix_du_jour(heros, partie.horloge.jour, partie.reglages), 500 + 5 * 40 * 40, "Rappel à la vie dans les 10 jours")
	assert_string_contains(partie.executer(OrdreRessusciter.new(heros.identifiant)), "grand temple", "pas au petit temple")
	_au_temple(partie)
	assert_string_contains(partie.executer(OrdreRessusciter.new(heros.identifiant)), "po au temple")
	for jour in 11:
		partie.executer(OrdreFinirJournee.new())
	assert_eq(OrdreRessusciter.prix_du_jour(heros, partie.horloge.jour, partie.reglages), 2000 + 10 * 40 * 40, "après 10 jours : grand temple")
	partie.tresor_pc = (2000 + 10 * 40 * 40) * 100
	assert_eq(partie.executer(OrdreRessusciter.new(heros.identifiant, false)), "")
	assert_false(heros.mort)
	assert_eq(heros.pv, 1)
	assert_eq(heros.role, &"compagnon", "le joueur garde Brune à la tête : il revient en compagnon")
	assert_eq(partie.heros_principal(), brune)
	assert_eq(heros.niveau, 39, "niveau 40 × 0,975 = 39")
	assert_eq(partie.tresor_pc, 0)
	assert_true(partie.morts.is_empty())


func test_pas_de_resurrection_automatique() -> void:
	var partie := _partie()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	var heros := partie.heros_principal()
	partie.faire_mourir(heros, "Poison")
	partie.executer(OrdreChoisirChef.new(partie.groupe[0].identifiant))
	for jour in 15:
		partie.executer(OrdreFinirJournee.new())
	assert_true(heros.mort, "toujours mort après 15 jours")
	assert_eq(partie.groupe.size(), 1)


func test_pas_plus_de_trois_compagnons() -> void:
	var partie := _partie()
	for nom in ["A", "B", "C"]:
		assert_eq(partie.ajouter_compagnon(_compagnon(nom)), "")
	assert_string_contains(partie.ajouter_compagnon(_compagnon("D")), "3 compagnons")


func test_le_fichier_de_reglages_se_lit() -> void:
	var reglages := Reglages.charger()
	assert_eq(reglages.valeur("resurrection.delai_rappel_a_la_vie_jours"), 10.0)
	assert_eq(reglages.valeur("resurrection.inconnu", 7), 7)


func test_succession_et_fin_survivent_a_la_sauvegarde() -> void:
	var chemin := DOSSIER_TEST + "partie.sav"
	var partie := _partie()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	partie.faire_mourir(partie.heros_principal(), "Froid")
	assert_eq(Sauvegarde.ecrire(partie, chemin), OK)
	var rechargee := Sauvegarde.lire(chemin, catalogue)
	assert_eq(rechargee.empreinte(), partie.empreinte())
	assert_true(rechargee.chef_a_remplacer(), "le choix du chef attend encore")
	for une_partie: Partie in [rechargee, partie]:
		assert_eq(une_partie.executer(OrdreChoisirChef.new(une_partie.groupe[0].identifiant)), "")
	assert_eq(rechargee.empreinte(), partie.empreinte())

	partie.executer(OrdreAbandonner.new())
	assert_eq(Sauvegarde.ecrire(partie, chemin), OK)
	rechargee = Sauvegarde.lire(chemin, catalogue)
	assert_eq(rechargee.executer(OrdreFinirJournee.new()), "La partie est terminée.")


func test_ecran_de_defaite() -> void:
	var partie := _partie()
	partie.tresor_pc = 12300
	partie.faire_mourir(partie.heros_principal(), "Tué par un dragon rouge")
	var e := BilanDeFin.ecran(partie)
	assert_eq(e["titre"], "Plus personne ne marche sous votre bannière")
	assert_string_contains(e["annonce"], "Aldric")
	assert_string_contains(e["annonce"], "tué par un dragon rouge")
	assert_string_contains(e["ville"], "toujours debout")
	assert_true((e["resume"] as Array).any(func(l: String) -> bool: return l.contains("123 pièces d'or")))
	assert_false((e["resume"] as Array).any(func(l: String) -> bool: return l.contains("Quêtes")), "valeur absente : ligne cachée")
	assert_true((e["resume"] as Array).any(func(l: String) -> bool: return l.begins_with("Graine de la partie : %d" % SEED)))
	assert_eq(e["epitaphe"], "Votre histoire a été courte. Le monde est dur pour les nouveaux venus.")
	assert_eq(BilanDeFin.ecran(partie), e, "même partie, même écran")


func test_l_aube_previent_quand_il_ne_reste_qu_un_heros() -> void:
	var partie := _partie()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	var avis: Array = []
	partie.bus.ecouter(&"dernier_heros", func(d: Dictionary) -> void: avis.append(d))
	partie.executer(OrdreFinirJournee.new())
	assert_eq(avis.size(), 0, "deux héros : pas d'avis")
	partie.faire_mourir(partie.groupe[1], "Chute")
	partie.executer(OrdreFinirJournee.new())
	partie.executer(OrdreFinirJournee.new())
	assert_eq(avis.size(), 1, "une fois par partie")
	assert_eq(avis[0]["nom"], "Aldric")


func test_par_defaut_le_ressuscite_reprend_la_tete() -> void:
	var partie := _partie()
	var heros := partie.heros_principal()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	var brune := partie.groupe[1]
	partie.religion = "eglise_de_la_lumiere"
	partie.faire_mourir(heros, "Flèche")
	partie.executer(OrdreChoisirChef.new(brune.identifiant))
	_au_temple(partie)
	partie.tresor_pc = 100000000
	assert_eq(partie.executer(OrdreRessusciter.new(heros.identifiant)), "")
	assert_eq(partie.heros_principal(), heros)
	assert_eq(brune.role, &"compagnon")
