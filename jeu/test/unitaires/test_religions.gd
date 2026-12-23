extends GutTest
## Religions de la V1 (Alexandre, 14 et 15 déc., Validé ; précisions de [03] et [05],
## Proposé) : grands temples sur la carte, choix de la religion, résurrection selon la
## religion, Héritage et Esprit libre des groupes sans religion.

const SEED := 4242

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(nomade: bool = false) -> Partie:
	var l := Lancement.new(SEED, {
		"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	l.nomade = nomade
	return Partie.lancer(l, catalogue)


func _compagnon(nom: String) -> Personnage:
	var c := Personnage.new()
	c.nom = nom
	c.espece = &"especes-humain"
	c.classe = &"classes-magicien"
	c.pv_max = 6
	c.pv = 6
	return c


func _temple(partie: Partie, religion: String) -> Dictionary:
	for t in Religions.temples(partie):
		if t["religion"] == religion:
			return t
	return {}


func test_grands_temples_sur_la_carte() -> void:
	var partie := _partie()
	var temples := Religions.temples(partie)
	assert_false(_temple(partie, "eglise_de_la_lumiere").is_empty(), "l'Église a au moins un grand temple")
	assert_false(_temple(partie, "cercle_druidique").is_empty(), "le Cercle aussi")
	var cercle := {}
	for t in temples:
		if t["id"] == "cercle-de-pierres":
			cercle = t
	assert_false(cercle.is_empty(), "le cercle de pierres isolé est posé")
	for lieu: Dictionary in partie.monde().etablissements.lieux:
		if lieu["genre"] in ["capitale", "ville"]:
			assert_true(CarteMonde.distance(lieu["case"], cercle["case"]) >= 12, "à 12 cases au moins de toute ville")
	assert_true(CarteMonde.distance(Vector2i.ZERO, cercle["case"]) >= 12)
	assert_eq(partie.religion, "", "sans religion au départ")
	assert_true(Religions.esprit_libre(partie))


func test_un_grand_temple_vu_fait_decouvrir_sa_religion() -> void:
	var partie := _partie()
	var t := _temple(partie, "eglise_de_la_lumiere")
	assert_true(Religions.decouvertes(partie).is_empty())
	partie.position = t["case"]
	partie.voir()
	assert_true(partie.grands_temples.has(str(t["id"])))
	assert_eq(Religions.decouvertes(partie), ["eglise_de_la_lumiere"] as Array[String])
	var relue := Partie.depuis_dict(partie.vers_dict(), catalogue)
	assert_eq(relue.grands_temples, partie.grands_temples)


func test_heritage_sans_religion() -> void:
	var partie := _partie()
	var heros := partie.heros_principal()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	assert_eq(partie.ajouter_compagnon(_compagnon("Cael")), "")
	var brune := partie.groupe[1]
	var cael := partie.groupe[2]
	cael.xp = 1000
	var xp_brune := brune.xp
	var xp_heros := heros.xp
	var epee := Inventaire.nouvel_unique("o99", "armes-epee-longue")
	cael.equipe["main_principale"] = epee
	partie.faire_mourir(cael, "Flèche")
	assert_eq(brune.xp - xp_brune, 200, "40 % de 1 000 XP, partagés entre 2 survivants")
	assert_eq(heros.xp - xp_heros, 200)
	assert_true(partie.morts_definitives.has(cael.identifiant), "sans religion, la mort est définitive")
	assert_eq(partie.heritage_a_choisir.get("objets", []), ["o99"])
	var modele := ModelePartie.depuis_partie(partie)
	assert_eq(str(modele.sections()[0]["id"]), "heritage", "le choix de l'objet passe d'abord")
	assert_eq(partie.executer(OrdreLeguer.new("o99", brune.identifiant)), "")
	assert_true(partie.heritage_a_choisir.is_empty())
	assert_eq(Inventaire.indice_unique(brune.sac, "o99") >= 0, true, "l'épée est dans le sac de Brune")
	assert_false(cael.equipe.has("main_principale"))
	# Même au grand temple, pas de résurrection.
	partie.religion = "eglise_de_la_lumiere"
	partie.position = _temple(partie, "eglise_de_la_lumiere")["case"]
	partie.tresor_pc = 100000000
	assert_string_contains(partie.executer(OrdreRessusciter.new(cael.identifiant)), "définitive")


func test_nomade_choisit_sa_religion_au_grand_temple() -> void:
	var partie := _partie(true)
	assert_ne(Religions.raison_de_choisir(partie), "", "loin d'un grand temple")
	var t := _temple(partie, "cercle_druidique")
	partie.position = t["case"]
	partie.voir()
	var actions := partie.horloge.actions_restantes()
	assert_string_contains(partie.executer(OrdreChoisirReligion.new("eglise_de_la_lumiere")), "découverte")
	assert_eq(partie.executer(OrdreChoisirReligion.new("cercle_druidique")), "")
	assert_eq(partie.religion, "cercle_druidique")
	assert_eq(partie.horloge.actions_restantes(), actions - 1, "1 action")
	assert_false(Religions.esprit_libre(partie), "choisir une religion retire Esprit libre")
	assert_ne(partie.executer(OrdreChoisirReligion.new("cercle_druidique")), "", "le choix ne se reprend pas")
	var relue := Partie.depuis_dict(partie.vers_dict(), catalogue)
	assert_eq(relue.religion, "cercle_druidique")


func test_resurrection_selon_la_religion() -> void:
	var partie := _partie()
	partie.religion = "eglise_de_la_lumiere"
	var heros := partie.heros_principal()
	assert_eq(partie.ajouter_compagnon(_compagnon("Brune")), "")
	var brune := partie.groupe[1]
	brune.xp = Progression.xp_pour_niveau(10)
	Progression.recalculer(brune, partie.hasard.seed_partie, catalogue)
	partie.faire_mourir(brune, "Flèche")
	assert_true(partie.heritage_a_choisir.is_empty(), "pas d'héritage pour un fidèle")
	assert_string_contains(partie.executer(OrdreRessusciter.new(brune.identifiant)), "grand temple")
	var normal := OrdreRessusciter.prix_du_jour(brune, partie.horloge.jour, partie.reglages)
	partie.position = _temple(partie, "eglise_de_la_lumiere")["case"]
	assert_eq(OrdreRessusciter.prix_ici(brune, partie), normal, "son propre temple : prix normal")
	partie.position = _temple(partie, "cercle_druidique")["case"]
	assert_eq(OrdreRessusciter.prix_ici(brune, partie), int(ceil(normal * 1.5)), "Cercle indifférent : +50 %")
	partie.tresor_pc = normal * 150
	assert_eq(partie.executer(OrdreRessusciter.new(brune.identifiant, false)), "")
	assert_false(brune.mort)
	assert_eq(partie.heros_principal(), heros)
	# Le culte du joueur fait perdre un cran : le Cercle devient méfiant et refuse.
	partie.religion = Religions.CULTE
	assert_eq(Religions.attitude(partie, "cercle_druidique"), "mefiant")
	assert_eq(Religions.attitude(partie, "eglise_de_la_lumiere"), "indifferent")
	assert_true(Religions.temple_ici(partie).has("raison"))


func test_esprit_libre_en_combat() -> void:
	var partie := _partie()
	var combat := OrdreCombattre.new([{"fiche": "monstres-pnj-religieux-cultiste-fanatique-acolyte-pretre-dru", "nombre": 1}]).preparer_combat(partie)
	var heros := combat.heros()[0]
	var pretre: Combattant = combat.combattants.filter(func(c: Combattant) -> bool: return not c.est_personnage)[0]
	assert_true(heros.esprit_libre)
	assert_eq(combat._avantage_esprit_libre(heros, null, "etats-charme"), 1)
	assert_eq(combat._avantage_esprit_libre(heros, null, "etats-empoigne"), 0)
	assert_eq(combat._avantage_esprit_libre(heros, pretre, ""), 1, "contre un religieux ennemi")
	partie.religion = "eglise_de_la_lumiere"
	var autre := OrdreCombattre.new([{"fiche": "monstres-pnj-religieux-cultiste-fanatique-acolyte-pretre-dru", "nombre": 1}]).preparer_combat(partie)
	assert_false(autre.heros()[0].esprit_libre)


func test_avec_ville_on_choisit_aussi_au_grand_temple() -> void:
	var partie := _partie()
	assert_ne(Religions.raison_de_choisir(partie), "", "en ville, sans Petit temple")
	assert_false(Religions.choix_possibles(partie).has(Religions.CULTE), "le culte demande un Petit temple")
	partie.position = _temple(partie, "eglise_de_la_lumiere")["case"]
	assert_eq(partie.executer(OrdreChoisirReligion.new("eglise_de_la_lumiere")), "")
	assert_eq(partie.religion, "eglise_de_la_lumiere")
