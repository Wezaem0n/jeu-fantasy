extends GutTest
## Le mode histoire : « La horde en 30 jours » (Alexandre, 22 déc., Validé ; chiffres Proposés).

const HORDE := &"la_horde_30j"
const SEED := 4242

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _lancement(seed_partie: int = SEED, nomade: bool = false, histoire: StringName = HORDE) -> Lancement:
	var l := Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	l.nomade = nomade
	l.histoire = histoire
	return l


func _partie(seed_partie: int = SEED) -> Partie:
	return Partie.lancer(_lancement(seed_partie), catalogue)


func _relue(partie: Partie) -> Partie:
	return Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)


## Passe à l'aube de ce jour sans jouer les nuits (l'histoire seule).
func _aube(partie: Partie, jour: int) -> void:
	partie.horloge.jour = jour
	partie.histoire.aube(partie, jour)


## Ouvre une quête sans attendre son jour.
func _ouvrir(partie: Partie, id: String, faits: Array = ["chef_connu", "camp_connu", "allie_connu", "allie_ami", "ressource_dejouee"]) -> Dictionary:
	partie.histoire.evenements.clear()
	partie.histoire.quetes.clear()
	partie.histoire.faits.assign(faits)
	var e := partie.histoire.evenement(id)
	partie.horloge.jour = int(e["jours"][0])
	partie.histoire._declencher(partie, e, partie.horloge.jour)
	return QuetesHistoire.de(partie.histoire, id)


func _ajouter_un_compagnon(partie: Partie) -> void:
	var compagnon := CreationHeros.creer({"nom": "Brune", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]}, 77, catalogue)
	compagnon.identifiant = "brune"
	compagnon.role = &"compagnon"
	partie.groupe.append(compagnon)


## Le groupe tombe comme si le combat avait cette issue (le moteur de combat est testé ailleurs).
func _combat(partie: Partie, numero: int, issue: String) -> void:
	partie.noter_combat(numero, issue)


## Joue l'histoire sans carte ; « gagne » dit l'issue de chaque quête et de chaque choix.
func _jouer(seed_partie: int, gagne: Callable) -> Histoire:
	var h := Histoire.new(HORDE, seed_partie)
	h.roles = RolesHistoire.noms(seed_partie, h.contenu, h.cles(), "pnj-marchand", "collines")
	h.roles.merge(RolesHistoire.textes_des_lieux("la capitale", "le bourg-carrefour"))
	for jour in range(1, 32):
		h.aube(null, jour)
		for q in h.quetes:
			if q["statut"] == "en_cours":
				QuetesHistoire.finir(h, null, q, "gagne" if gagne.call(str(q["id"])) else "perd", jour)
		for c in h.choix_en_attente():
			h.resoudre(null, c["id"], "gagne" if gagne.call(str(c["id"])) else "perd", jour)
	return h


# --- Le contenu et les textes -------------------------------------------------------------

func test_le_contenu_se_tient() -> void:
	var contenu := Histoire.charger_contenu(HORDE)
	var poses := {}
	var utilises := {}
	for e: Dictionary in contenu["evenements"]:
		assert_lt(int(e["jours"][1]), int(contenu["finale"]["jour"]), "%s avant la finale" % e["id"])
		if e["quete"] != null:
			assert_true(QuetesHistoire.ETAPES.has(e["id"]), "le moteur sait jouer la quête %s" % e["id"])
		for issue: String in e["issues"]:
			for f: String in e["issues"][issue]["faits"]:
				poses[f] = true
		for f: String in e["requiert"] + e["interdit"]:
			utilises[f] = true
	for pnj: String in contenu["dialogues"]:
		if contenu["dialogues"][pnj] is Array:
			for ligne: Array in contenu["dialogues"][pnj]:
				for f: String in ligne[0]:
					utilises[f] = true
	for f: String in contenu["finale"]["raisons"]:
		utilises[f] = true
	for f: String in utilises:
		assert_true(poses.has(f), "le fait « %s » est posé quelque part" % f)


func test_les_textes_sont_en_bon_francais() -> void:
	var roles := {"C": "Uzgar", "G": "Grosh", "S": "le tertre", "T": "la tour", "V": "l'avant-poste", "M": "les mines", "E": ""}
	for cas: Array in [["le plan de {C}", "le plan d'Uzgar"], ["le plan de {G}", "le plan de Grosh"],
			["près de {S}", "près du tertre"], ["près de {T}", "près de la tour"], ["près de {V}", "près de l'avant-poste"],
			["près de {M}", "près des mines"], ["va à {S}", "va au tertre"], ["ce que {C} veut", "ce qu'Uzgar veut"],
			["{T} tombe. {S} aussi", "La tour tombe. Le tertre aussi"], ["mort{E}.", "mort."], ["grande {C}", "grande Uzgar"]]:
		assert_eq(TexteHistoire.remplir(cas[0], roles), cas[1])
	assert_eq(RolesHistoire.avec_article("Bourg-carrefour"), "le bourg-carrefour")
	assert_eq(RolesHistoire.avec_article("Avant-poste de la lisière"), "l'avant-poste de la lisière")


# --- L'enchaînement -----------------------------------------------------------------------

func test_300_histoires_gardent_un_sens() -> void:
	var sequences := {}
	for s in range(300):
		var flux := Hasard.flux(s, "essai")
		var h := _jouer(s, func(_id: String) -> bool: return flux.reussite(60))
		assert_true(h.est_finie(), "la finale a lieu")
		assert_between(h.force(), 0.6, 1.6)
		assert_between(h.evenements.size(), 6, 10)
		var vus: Array[String] = []
		for entree in h.journal:
			assert_false(str(entree["texte"]).contains("{") or str(entree["cause"]).contains("{"), str(entree["texte"]))
			if entree["genre"] == "annonce":
				var e := h.evenement(entree["id"])
				for f: String in e["requiert"]:
					assert_true(vus.has(f), "%s arrive après sa cause %s" % [entree["id"], f])
				if not (e["requiert"] as Array).is_empty():
					assert_ne(entree["cause"], "", "%s dit sa cause" % entree["id"])
			elif entree["genre"] == "issue":
				vus.append_array(h.evenement(entree["id"])["issues"][h.evenements[entree["id"]]["issue"]]["faits"])
		sequences[",".join(h.faits)] = true
	assert_gt(sequences.size(), 50, "les histoires diffèrent")


func test_la_force_fait_les_comptes() -> void:
	var tout_gagne := _jouer(1, func(_id: String) -> bool: return true)
	var tout_perdu := _jouer(1, func(_id: String) -> bool: return false)
	assert_eq(tout_gagne.force(), 0.6, "au plus bas quand tout réussit")
	assert_eq(tout_perdu.force(), 1.55, "3 ressources et les plans de la ville")
	assert_true(tout_perdu.raisons().has("les orcs ont des armes neuves"))
	assert_false(tout_gagne.evenements.has("refugies"), "pas de réfugiés si le méchant n'a rien gagné")
	assert_false(tout_perdu.evenements.has("traque"), "pas de vengeance si on n'a rien déjoué")
	assert_eq(tout_perdu.intrigue(29)["ressources"], {"armes": "obtenue", "allies": "obtenue", "unite": "obtenue"})


func test_les_pnj_se_souviennent() -> void:
	var h := _jouer(1, func(_id: String) -> bool: return true)
	h.faits.assign([])
	assert_eq(h.replique("allie", 5), "", "on ne le connaît pas encore")
	h.faits.assign(["allie_connu", "allie_vexe"])
	var vexe := h.replique("allie", 9)
	assert_ne(vexe, "")
	h.faits.assign(["allie_connu", "allie_ami", "allie_sauve"])
	assert_ne(h.replique("allie", 9), vexe)
	assert_eq(h.replique("allie", 9), h.replique("allie", 9), "même jour, même phrase")
	h.faits.append("allie_mort")
	assert_eq(h.replique("allie", 9), "", "un mort ne parle plus")


# --- Sur la carte -------------------------------------------------------------------------

func test_la_distribution_sur_la_vraie_carte() -> void:
	var chefs := {}
	for s in range(1, 9):
		var partie := _partie(s)
		var h := partie.histoire
		assert_not_null(h, "seed %d" % s)
		if h == null:
			continue
		chefs[h.roles["CHEF"]] = true
		assert_ne(h.roles["ALLIE_NOM"], h.roles["TRAITRE_NOM"])
		assert_between(CarteMonde.distance(h.lieux["camp"], Vector2i.ZERO), 10, 16)
		assert_between(CarteMonde.distance(h.lieux["site"], h.lieux["camp"]), 6, 12)
		assert_between(CarteMonde.distance(h.lieux["clan"], h.lieux["camp"]), 2, 3)
		for nom: String in h.lieux:
			assert_true(OrdreMarcher.case_franchissable(partie, h.lieux[nom]), nom)
		assert_eq(_partie(s).histoire.vers_dict(), h.vers_dict(), "même seed, même distribution")
	assert_gt(chefs.size(), 2)


func test_sans_histoire_rien_ne_change() -> void:
	var partie := Partie.lancer(_lancement(SEED, false, &""), catalogue)
	assert_null(partie.histoire)
	assert_false(partie.vers_dict().has("histoire"))
	assert_null(_relue(partie).histoire)
	assert_ne(partie.executer(OrdreChoixHistoire.new("alliance")), "")
	assert_ne(partie.executer(OrdreParlerHistoire.new("accuser", "espion")), "")
	assert_ne(_lancement(SEED, false, &"inconnue").verifier(catalogue), "")


func test_le_nomade_defend_le_village_de_sa_quete() -> void:
	var partie := Partie.lancer(_lancement(SEED, true), catalogue)
	assert_not_null(partie.histoire)
	assert_eq(partie.histoire.lieux["base"], QueteJ1.case_du_donneur(partie.quetes[0], null))
	assert_ne(partie.histoire.lieux["village"], partie.histoire.lieux["base"])
	_aube(partie, 30)
	_aube(partie, 31)
	assert_eq(partie.histoire.finale["etat"], "defaite")
	assert_eq(partie.histoire.intrigue(31)["pertes"], {}, "ce village n'est pas à lui")
	var textes: Array = partie.histoire.contenu["finale"]["fins"]["defaite"]["epilogue_nomade"].map(partie.histoire.remplir)
	assert_true(textes.has(FinaleHistoire.epilogue(partie.histoire)), "les textes d'un héros sans ville")
	assert_eq(FinaleHistoire.epilogue(_relue(partie).histoire), FinaleHistoire.epilogue(partie.histoire))
	assert_false(partie.est_terminee())


func test_30_jours_sans_rien_faire_puis_rejeu() -> void:
	var partie := _partie()
	var annonces: Array[String] = []
	partie.bus.evenement.connect(func(nom: StringName, _d: Dictionary) -> void:
		if String(nom).begins_with("histoire_"):
			annonces.append(String(nom)))
	for jour in range(1, 31):
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")
		if jour in [4, 15, 23, 29]:
			assert_eq(_relue(partie).empreinte(), partie.empreinte(), "sauvegarde du jour %d" % partie.horloge.jour)
	assert_eq(partie.histoire.finale["etat"], "defaite")
	assert_true(partie.histoire.faits.has("allie_vexe"), "un choix sans réponse vaut non")
	assert_true(partie.villes.has(Partie.VILLE_DE_DEPART), "la ville est pillée, mais gardée")
	assert_false((partie.histoire.finale["pertes"] as Dictionary).is_empty())
	assert_false(partie.est_terminee(), "un héros vit encore")
	assert_ne(FinaleHistoire.epilogue(partie.histoire), "")
	for nom in ["histoire_annonce", "histoire_issue", "histoire_finale", "histoire_veille", "histoire_raid", "histoire_fin"]:
		assert_true(annonces.has(nom), nom)
	assert_true(partie.population().groupes.filter(func(g: Dictionary) -> bool: return g.has("histoire")).all(
		func(g: Dictionary) -> bool: return Population.effectif(g) == 0), "aucun groupe de l'histoire ne reste")
	var rejouee := Partie.rejouer(partie.lancement, partie.journal_ordres, catalogue)
	assert_eq(rejouee.empreinte(), partie.empreinte(), "mêmes ordres, même histoire")
	# La suite coupée en deux par une sauvegarde donne la même fin.
	var coupee := Partie.lancer(_lancement(), catalogue)
	for jour in range(1, 31):
		if jour == 14:
			coupee = _relue(coupee)
		coupee.executer(OrdreFinirJournee.new())
	assert_eq(coupee.empreinte(), partie.empreinte(), "recharger ne change pas la suite")


# --- Les quêtes ---------------------------------------------------------------------------

func test_le_convoi() -> void:
	var partie := _partie()
	var q := _ouvrir(partie, "convoi")
	var h := partie.histoire
	assert_eq(q["statut"], "en_cours")
	assert_gte(int(q["echeance"]), 6)
	var groupe: Dictionary = partie.population().groupes[q["groupe"]]
	assert_eq(groupe["case"], QuetesHistoire.case_de(q))
	assert_false(Population.est_errant(groupe), "l'embuscade attend")
	_combat(partie, q["groupe"], "heros_fuient")
	assert_eq(q["statut"], "en_cours", "on peut revenir tant qu'il reste du temps")
	_combat(partie, q["groupe"], "victoire")
	assert_eq(q["etape"], "arriver", "il reste à mener le convoi au village")
	var or_avant := partie.tresor_pc
	# Le dernier pas se fait vraiment à pied.
	var voisine: Vector2i = CarteMonde.voisines(h.lieux["village"]).filter(
		func(c: Vector2i) -> bool: return OrdreMarcher.case_franchissable(partie, c))[0]
	partie.position = voisine
	partie.points_de_marche = 4
	assert_eq(partie.executer(OrdreMarcher.new([h.lieux["village"]])), "")
	assert_eq(q["statut"], "reussie")
	assert_true(h.faits.has("armes_dejouees"))
	assert_gt(partie.tresor_pc, or_avant, "récompense")


func test_l_emissaire_avance_jusqu_au_site() -> void:
	var partie := _partie()
	var q := _ouvrir(partie, "emissaire")
	var h := partie.histoire
	var depart: int = CarteMonde.distance(QuetesHistoire.case_de(q), h.lieux["site"])
	_aube(partie, 11)
	assert_lt(CarteMonde.distance(QuetesHistoire.case_de(q), h.lieux["site"]), depart)
	assert_eq(partie.population().groupes[q["groupe"]]["case"], QuetesHistoire.case_de(q))
	_aube(partie, int(q["echeance"]) + 1)
	assert_eq(q["statut"], "echouee")
	assert_true(h.faits.has("allies_obtenus"))
	assert_eq(Population.effectif(partie.population().groupes[q["groupe"]]), 0)


func test_l_emissaire_croise_les_heros() -> void:
	var partie := _partie()
	var q := _ouvrir(partie, "emissaire")
	var chemin: Array = q["chemin"]
	var i := chemin.size() / (int(q["echeance"]) - int(q["depart"]) + 1) - 1
	partie.position = Vector2i(chemin[i][0], chemin[i][1])
	_aube(partie, 11)
	assert_eq(partie.rencontre_en_attente, q["groupe"])
	_combat(partie, q["groupe"], "monstres_fuient")
	assert_eq(q["statut"], "reussie")
	assert_eq(partie.rencontre_en_attente, -1)


func test_le_clan_rebelle_par_les_mots_ou_par_les_armes() -> void:
	var issues := {}
	var partie := _partie()
	for s in range(1, 9):
		# Une autre graine de l'histoire sur la même carte : d'autres tirages.
		partie.histoire.seed_partie = s
		partie.position = Vector2i.ZERO
		var q := _ouvrir(partie, "clans")
		var ordre := OrdreParlerHistoire.new("convaincre", "clans")
		assert_ne(partie.executer(ordre), "", "il faut aller voir le clan")
		partie.position = partie.histoire.lieux["clan"]
		assert_between(ordre.chance(partie), 1, 99)
		assert_eq(partie.executer(ordre), "")
		issues[q["statut"]] = true
		if q["statut"] == "en_cours":
			assert_eq(q["etape"], "vaincre")
			assert_ne(partie.executer(OrdreParlerHistoire.new("convaincre", "clans")), "", "un test ne se retente pas")
			_combat(partie, q["groupe"], "victoire")
		assert_true(partie.histoire.faits.has("unite_dejouee"))
	assert_eq(issues.size(), 2, "on convainc parfois, pas toujours")


func test_une_seule_variante_par_ressource() -> void:
	var vus := {}
	for s in range(60):
		var h := _jouer(s, func(_id: String) -> bool: return true)
		for paire: Array in [["convoi", "mine"], ["emissaire", "festin"], ["clans", "duel"]]:
			assert_eq(paire.filter(func(id: String) -> bool: return h.evenements.has(id)).size(), 1, str(paire))
		for id: String in h.evenements:
			vus[id] = true
	for id in ["convoi", "mine", "emissaire", "festin", "clans", "duel"]:
		assert_true(vus.has(id), "%s sort parfois" % id)


func test_la_mine_et_le_duel_se_gagnent_au_combat() -> void:
	var partie := _partie()
	for cas: Array in [["mine", "armes_dejouees"], ["duel", "unite_dejouee"]]:
		var q := _ouvrir(partie, cas[0])
		var c := QuetesHistoire.case_de(q)
		assert_true(OrdreMarcher.case_franchissable(partie, c))
		assert_eq(partie.population().groupes[q["groupe"]]["case"], c)
		if cas[0] == "mine":
			assert_between(CarteMonde.distance(c, partie.histoire.lieux["village"]), 1, 3)
		_combat(partie, q["groupe"], "victoire")
		assert_true(partie.histoire.faits.has(cas[1]))


func test_le_festin_a_la_meilleure_des_deux_ruses() -> void:
	var partie := _partie()
	var q := _ouvrir(partie, "festin")
	partie.position = partie.histoire.lieux["clan"]
	var heros := partie.heros_principal()
	heros.caracteristiques["charisme"] = 8
	heros.caracteristiques["dexterite"] = 18
	var ordre := OrdreParlerHistoire.new("convaincre", "festin")
	assert_eq(ordre.chance(partie), RegleReussite.chance(4, 13))
	assert_eq(partie.executer(ordre), "")
	if q["statut"] == "en_cours":
		_combat(partie, q["groupe"], "victoire")
	assert_true(partie.histoire.faits.has("allies_dejoues"))


func test_la_traque_attend_que_les_heros_soient_a_portee() -> void:
	var partie := _partie()
	var h := partie.histoire
	for id in ["convoi", "mine", "indice", "alliance", "emissaire", "festin", "clans", "duel", "refugies"]:
		h.evenements[id] = {"jour": 1, "issue": "gagne", "jour_issue": 1}
	h.faits.assign(["chef_connu", "allie_connu", "allie_ami", "ressource_dejouee"])
	partie.position = Vector2i(40, -10)
	_aube(partie, 14)
	assert_true(QuetesHistoire.de(h, "traque").is_empty(), "trop loin : les tueurs attendent")
	partie.position = Vector2i.ZERO
	_aube(partie, 15)
	var q := QuetesHistoire.de(h, "traque")
	assert_eq(q["echeance"], 17)
	assert_eq(CarteMonde.distance(QuetesHistoire.case_de(q), Vector2i.ZERO), 1, "aux portes de la ville")
	_aube(partie, 18)
	assert_true(h.faits.has("allie_mort"))
	assert_eq(h.replique("allie", 18), "")


func test_l_espion() -> void:
	var issues := {}
	var partie := _partie()
	for s in range(1, 13):
		partie.histoire.seed_partie = s
		var q := _ouvrir(partie, "espion")
		assert_eq(q["echeance"], 23)
		assert_string_contains(partie.executer(OrdreParlerHistoire.new("accuser", "espion")), "interroger")
		for pnj in ["donneur", "allie", "garde"]:
			assert_eq(partie.executer(OrdreParlerHistoire.new("interroger", "espion", pnj)), "")
		assert_ne(partie.executer(OrdreParlerHistoire.new("interroger", "espion", "garde")), "", "il a déjà tout dit")
		assert_eq(partie.horloge.actions_jouees, 0, "parler ne coûte aucune action")
		assert_eq(partie.executer(OrdreParlerHistoire.new("accuser", "espion")), "")
		issues[q["statut"]] = true
		assert_true(partie.histoire.faits.has("traitre_pris" if q["statut"] == "reussie" else "traitre_enfui"))
	assert_eq(issues.size(), 2)
	var sans_allie := _partie()
	_ouvrir(sans_allie, "espion", ["chef_connu", "allie_mort"])
	assert_ne(sans_allie.executer(OrdreParlerHistoire.new("interroger", "espion", "allie")), "", "l'allié est mort")
	sans_allie.executer(OrdreParlerHistoire.new("interroger", "espion", "donneur"))
	sans_allie.executer(OrdreParlerHistoire.new("interroger", "espion", "garde"))
	assert_eq(sans_allie.executer(OrdreParlerHistoire.new("accuser", "espion")), "")


func test_voir_le_camp_et_en_revenir() -> void:
	var partie := _partie()
	var q := _ouvrir(partie, "faiblesse")
	assert_eq(QuetesHistoire.case_de(q), partie.histoire.lieux["camp"])
	_combat(partie, q["groupe"], "victoire")
	assert_eq(q["etape"], "revenir")
	assert_eq(q["statut"], "en_cours")
	partie.position = Vector2i.ZERO
	QuetesHistoire.sur_case(partie.histoire, partie)
	assert_true(partie.histoire.faits.has("faiblesse_connue"))
	var repousse := _partie()
	_ouvrir(repousse, "faiblesse")
	_combat(repousse, QuetesHistoire.de(repousse.histoire, "faiblesse")["groupe"], "heros_fuient")
	assert_true(repousse.histoire.faits.has("faiblesse_cherchee"))


func test_les_refugies() -> void:
	var partie := _partie()
	var h := partie.histoire
	h.faits.assign(["chef_connu", "ressource_perdue"])
	h._declencher(partie, h.evenement("refugies"), 12)
	assert_eq(h.choix_en_attente().size(), 1)
	partie.ville.stocks["nourriture"] = 10
	assert_string_contains(partie.executer(OrdreChoixHistoire.new("refugies", true)), "20 vivres")
	partie.ville.stocks["nourriture"] = 50
	var habitants := partie.ville.habitants
	assert_eq(partie.executer(OrdreChoixHistoire.new("refugies", true)), "")
	assert_eq(partie.ville.stocks["nourriture"], 30)
	assert_eq(partie.ville.habitants, habitants + 8)
	assert_ne(partie.executer(OrdreChoixHistoire.new("refugies", false)), "", "on ne choisit qu'une fois")


# --- La finale ----------------------------------------------------------------------------

func test_la_finale_gagnee() -> void:
	var partie := _partie()
	_ajouter_un_compagnon(partie)
	var h := partie.histoire
	_aube(partie, 23)
	assert_eq(h.finale["etat"], "annoncee")
	assert_eq(h.intrigue(23)["jours_avant_la_finale"], 7)
	_aube(partie, 30)
	assert_eq(h.finale["etat"], "raid")
	var vagues: Array = (h.finale["vagues"] as Array).duplicate()
	assert_eq(vagues.size(), 3)
	for numero: int in vagues:
		assert_eq(partie.rencontre_en_attente, numero, "les vagues se suivent")
		assert_eq(h.intrigue(30)["nb_vagues"], 3)
		assert_eq(h.intrigue(30)["vagues_restantes"], 3 - vagues.find(numero))
		assert_eq(OrdreCombattre.contre_groupe(numero).verifier(partie), "")
		assert_eq(OrdreCombattre.contre_groupe(numero).actions(partie), 1)
		if numero == vagues.back():
			assert_true((partie.population().groupes[numero]["membres"] as Dictionary).keys().any(
				func(id: StringName) -> bool: return String(id).begins_with("monstres-chef-orc")), "le chef mène la dernière")
		assert_eq(_relue(partie).empreinte(), partie.empreinte())
		_combat(partie, numero, "victoire")
	assert_eq(h.finale["etat"], "victoire")
	assert_true(partie.villes.has(Partie.VILLE_DE_DEPART))
	assert_false(partie.est_terminee(), "le monde continue")
	assert_eq(partie.rencontre_en_attente, -1)
	var entrees := h.journal.size()
	_aube(partie, 31)
	assert_eq(h.journal.size(), entrees, "l'histoire est finie")


func test_la_horde_pille_la_ville_puis_repart() -> void:
	var partie := _partie()
	partie.tresor_pc = 10001
	partie.ville.stocks.merge({"nourriture": 101, "bois": 20, "pierre": 1, "fer": 0}, true)
	partie.ville.batiments.append({"id": &"batiments-ferme", "case": Vector2i(1, 0)})
	var batiments := partie.ville.batiments.size()
	var habitants := partie.ville.habitants
	var annonce := {}
	partie.bus.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"histoire_fin":
			annonce.merge(d))
	_aube(partie, 30)
	_combat(partie, partie.histoire.finale["vagues"][0], "heros_fuient")
	assert_eq(partie.histoire.finale["etat"], "defaite")
	assert_true(partie.villes.has(Partie.VILLE_DE_DEPART), "la ville reste au joueur")
	assert_false(partie.est_terminee())
	assert_eq(partie.tresor_pc, 5001, "la moitié de l'or")
	assert_eq(partie.ville.stocks["nourriture"], 51)
	assert_eq(partie.ville.stocks["bois"], 10)
	assert_eq(partie.ville.stocks["pierre"], 1)
	assert_eq(partie.ville.habitants, habitants)
	assert_eq(partie.ville.batiments.size(), batiments, "abîmés, pas détruits")
	var arretes := func() -> int: return partie.ville.batiments.filter(func(b: Dictionary) -> bool: return b.has("arret")).size()
	assert_eq(arretes.call(), 1, "une ferme sur deux")
	var pertes := {"or_pc": 5000, "stocks": {"nourriture": 50, "bois": 10}, "batiments": ["batiments-ferme"], "jours": 3}
	assert_eq(annonce["pertes"], pertes)
	assert_string_contains(annonce["epilogue"], "Ce chapitre est perdu")
	assert_false(str(annonce["epilogue"]).contains("village"), "les textes d'un héros qui a sa ville")
	assert_eq(partie.histoire.intrigue(30)["pertes"], pertes)
	assert_eq(_relue(partie).empreinte(), partie.empreinte())
	assert_eq(_relue(partie).histoire.intrigue(30)["pertes"], pertes)
	for i in 3:
		assert_eq(arretes.call(), 1)
		partie.tresor_pc = partie.ville.aube(partie.tresor_pc, partie.reglages, partie.monde(), catalogue)
	assert_eq(arretes.call(), 0, "la ferme reprend après 3 aubes")


func test_un_tresor_en_dette_n_est_pas_pille() -> void:
	var partie := _partie()
	partie.tresor_pc = -300
	_aube(partie, 30)
	_combat(partie, partie.histoire.finale["vagues"][0], "defaite")
	assert_eq(partie.tresor_pc, -300)


func test_le_budget_de_la_finale_suit_la_force_et_les_heros() -> void:
	var partie := _partie()
	assert_eq(GroupesHistoire.vagues_de_la_finale(partie).size(), 1, "un héros seul : une vague")
	var seul := GroupesHistoire.budget_de_la_finale(partie, 1.0)
	assert_lt(GroupesHistoire.budget_de_la_finale(partie, 0.6), seul)
	assert_gt(GroupesHistoire.budget_de_la_finale(partie, 1.55), seul * 1.55, "la force pèse plus que sa valeur")
	_ajouter_un_compagnon(partie)
	assert_eq(GroupesHistoire.vagues_de_la_finale(partie).size(), 3)
	assert_gt(GroupesHistoire.budget_de_la_finale(partie, 1.0), seul * 2.0)


func test_la_jauge_previent_avant_la_finale() -> void:
	var partie := _partie()
	var h := partie.histoire
	var heros := partie.heros_principal()
	heros.niveau = 13
	heros.pv = heros.pv_max
	assert_eq(h.intrigue(5, partie)["jauge"], {}, "rien avant l'annonce")
	h.evenements["convoi"] = {"jour": 3, "issue": "perd", "jour_issue": 6}
	h.faits.assign(["chef_connu", "armes_obtenues"])
	_aube(partie, 23)
	assert_eq(h.intrigue(23)["jauge"], {}, "sans la partie, on ne connaît pas les héros")
	var jauge: Dictionary = h.intrigue(23, partie)["jauge"]
	assert_between(int(jauge["chance"]), 36, 84)
	assert_true(["facile", "serré", "défavorable"].has(jauge["mot"]))
	assert_string_contains(jauge["detail"], "armes")
	heros.niveau = 5
	var faible: Dictionary = h.intrigue(23, partie)["jauge"]
	assert_eq(faible["chance"], 40)
	assert_eq(faible["mot"], "défavorable")
	assert_string_contains(faible["detail"], "expérience")
	heros.niveau = 13
	heros.pv_max = 20
	heros.pv = 5
	var blesse: Dictionary = h.intrigue(23, partie)["jauge"]
	assert_lt(blesse["chance"], jauge["chance"])
	assert_string_contains(blesse["detail"], "blessés")
	var avant := partie.empreinte()
	h.intrigue(23, partie)
	assert_eq(partie.empreinte(), avant, "la lire ne change rien")
	_aube(partie, 30)
	assert_false((h.intrigue(30, partie)["jauge"] as Dictionary).is_empty())
	_combat(partie, h.finale["vagues"][0], "victoire")
	assert_eq(h.intrigue(30, partie)["jauge"], {}, "la bataille est finie")


func test_la_jauge_suit_le_tableau() -> void:
	var regle: Dictionary = _partie().reglages.valeur("histoire.finale.jauge", {})
	assert_eq(JaugeFinale._chance_du_tableau(regle, 1, 13, 1.0), 77.0)
	assert_eq(JaugeFinale._chance_du_tableau(regle, 4, 11, 1.55), 43.0)
	assert_eq(JaugeFinale._chance_du_tableau(regle, 6, 40, 0.6), 99.0, "au-delà du tableau : le bord")
	assert_eq(JaugeFinale._chance_du_tableau(regle, 1, 1, 1.0), 40.0)
	assert_between(JaugeFinale._chance_du_tableau(regle, 3, 12, 1.2), 40.0, 81.0)


func test_un_vrai_combat_de_la_finale() -> void:
	var partie := _partie()
	_aube(partie, 30)
	var ordre := OrdreCombattre.contre_groupe(partie.rencontre_en_attente)
	assert_eq(partie.executer(ordre), "")
	assert_ne(ordre.bilan["issue"], "")
	assert_eq(_relue(partie).empreinte(), partie.empreinte())


func test_les_groupes_suivent_le_niveau_des_heros() -> void:
	var partie := _partie()
	var flux := func() -> FluxHasard: return Hasard.flux(1, "essai")
	var faible := GroupesHistoire.composer(flux.call(), partie, GroupesHistoire.xp_cible(partie, 1.0))
	partie.heros_principal().niveau = 40
	var fort := GroupesHistoire.composer(flux.call(), partie, GroupesHistoire.xp_cible(partie, 1.0))
	assert_gt(GroupesHistoire.xp_brute(fort, catalogue), GroupesHistoire.xp_brute(faible, catalogue))
