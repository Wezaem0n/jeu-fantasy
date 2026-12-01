extends GutTest
## Tests du hasard reproductible (tâche 6.1).
## Critère du plan : même seed et mêmes choix = même partie.

const SEED := 123456789


func _tirer_d20(flux: FluxHasard, nombre: int) -> Array[int]:
	var jets: Array[int] = []
	for i in nombre:
		jets.append(flux.de(20))
	return jets


func test_meme_seed_meme_domaine_memes_des() -> void:
	var a := Hasard.flux(SEED, "combat", [7])
	var b := Hasard.flux(SEED, "combat", [7])
	assert_eq(_tirer_d20(a, 50), _tirer_d20(b, 50))


func test_autre_contexte_autres_des() -> void:
	var a := Hasard.flux(SEED, "combat", [7])
	var b := Hasard.flux(SEED, "combat", [8])
	assert_ne(_tirer_d20(a, 20), _tirer_d20(b, 20))


func test_autre_seed_autres_des() -> void:
	var a := Hasard.flux(SEED, "combat", [7])
	var b := Hasard.flux(SEED + 1, "combat", [7])
	assert_ne(_tirer_d20(a, 20), _tirer_d20(b, 20))


func test_un_tirage_de_butin_ne_decale_pas_le_combat() -> void:
	# Partie A : on tire le butin avant le combat. Partie B : on ne le tire pas.
	var partie_a := EtatHasard.new(SEED)
	partie_a.flux("butin", [3]).des(3, 6)
	var combat_a := _tirer_d20(partie_a.flux("combat", [3]), 10)
	var partie_b := EtatHasard.new(SEED)
	var combat_b := _tirer_d20(partie_b.flux("combat", [3]), 10)
	assert_eq(combat_a, combat_b)


func test_la_generation_ne_depend_pas_de_l_ordre() -> void:
	var dans_l_ordre: Array[float] = []
	for colonne in 10:
		dans_l_ordre.append(Hasard.valeur(SEED, "carte.detail", [Vector2i(colonne, 4)]))
	var a_l_envers: Array[float] = []
	for colonne in range(9, -1, -1):
		a_l_envers.push_front(Hasard.valeur(SEED, "carte.detail", [Vector2i(colonne, 4)]))
	assert_eq(dans_l_ordre, a_l_envers)


func test_sauvegarder_puis_recharger_redonne_les_memes_des() -> void:
	var partie := EtatHasard.new(SEED)
	var combat := partie.flux("combat", [42])
	_tirer_d20(combat, 13) # le combat est entamé
	# On sauvegarde en passant par du JSON, comme le fera la sauvegarde.
	var texte := JSON.stringify(partie.vers_dict())
	var suite_attendue := _tirer_d20(combat, 30)
	var rechargee := EtatHasard.depuis_dict(JSON.parse_string(texte))
	assert_not_null(rechargee)
	var combat_recharge := rechargee.flux("combat", [42])
	assert_eq(combat_recharge.tirages, 13)
	assert_eq(_tirer_d20(combat_recharge, 30), suite_attendue)


func test_une_sauvegarde_d_une_autre_version_est_refusee() -> void:
	var donnees := EtatHasard.new(SEED).vers_dict()
	donnees["version"] = Hasard.VERSION + 1
	assert_null(EtatHasard.depuis_dict(donnees))
	assert_push_error("autre version")


func test_fermer_un_flux_le_retire_de_la_sauvegarde() -> void:
	var partie := EtatHasard.new(SEED)
	partie.flux("combat", [1]).de(20)
	partie.flux("butin", [1]).de(20)
	partie.fermer("combat", [1])
	assert_eq(partie.nombre_de_flux_ouverts(), 1)
	assert_eq(partie.vers_dict()["flux"].size(), 1)


func test_les_des_restent_dans_leurs_bornes_et_sont_tous_tires() -> void:
	var flux := Hasard.flux(SEED, "test.bornes")
	var vus := {}
	for i in 2000:
		var jet := flux.de(20)
		assert_between(jet, 1, 20)
		vus[jet] = true
	assert_eq(vus.size(), 20, "les 20 faces sortent en 2 000 jets")


func test_le_d20_est_equilibre() -> void:
	# 20 000 jets : chaque face doit sortir entre 4 et 6 % du temps.
	var flux := Hasard.flux(SEED, "test.equilibre")
	var compte := {}
	for i in 20000:
		var jet := flux.de(20)
		compte[jet] = compte.get(jet, 0) + 1
	for face in range(1, 21):
		assert_between(compte[face], 800, 1200, "face %d" % face)


func test_reussite_suit_le_pourcentage_affiche() -> void:
	var flux := Hasard.flux(SEED, "test.pourcentage")
	var reussites := 0
	for i in 10000:
		if flux.reussite(65):
			reussites += 1
	assert_between(reussites, 6300, 6700)


func test_choix_pondere_suit_les_poids() -> void:
	var flux := Hasard.flux(SEED, "test.pondere")
	var compte := [0, 0]
	for i in 10000:
		compte[flux.choisir_pondere([70, 30])] += 1
	assert_between(compte[0], 6750, 7250)
	assert_eq(flux.choisir_pondere([0, 0]), -1)


func test_caracteristique_4d6_reste_entre_3_et_18() -> void:
	var flux := Hasard.flux(SEED, "test.4d6")
	for i in 500:
		assert_between(flux.caracteristique_4d6(), 3, 18)


func test_melanger_garde_tous_les_elements() -> void:
	var liste := [1, 2, 3, 4, 5, 6, 7, 8]
	Hasard.flux(SEED, "test.melange").melanger(liste)
	var triee := liste.duplicate()
	triee.sort()
	assert_eq(triee, [1, 2, 3, 4, 5, 6, 7, 8])
	assert_ne(liste, [1, 2, 3, 4, 5, 6, 7, 8])


func test_code_de_seed_aller_retour() -> void:
	for seed_test in [0, 1, 31, 32, SEED, Hasard.MAX_SEED]:
		var code := Hasard.seed_vers_code(seed_test)
		assert_eq(code.length(), 9, code)
		assert_eq(Hasard.texte_vers_seed(code), seed_test, code)
	# Le joueur peut taper en minuscules, sans tiret, avec O à la place de 0.
	var code_seed := Hasard.seed_vers_code(SEED)
	assert_eq(Hasard.texte_vers_seed(code_seed.to_lower().replace("-", "").replace("0", "o")), SEED)


func test_un_mot_donne_toujours_la_meme_seed() -> void:
	assert_eq(Hasard.texte_vers_seed("dragon"), Hasard.texte_vers_seed("  Dragon "))
	assert_ne(Hasard.texte_vers_seed("dragon"), Hasard.texte_vers_seed("dragons"))
	assert_between(Hasard.texte_vers_seed("dragon"), 0, Hasard.MAX_SEED)


func test_seed_aleatoire_dans_les_bornes() -> void:
	for i in 20:
		assert_between(Hasard.seed_aleatoire(), 0, Hasard.MAX_SEED)


func test_valeurs_de_reference() -> void:
	# Garde-fou : si ce test casse, une mise à jour (du code ou de Godot) a changé
	# le hasard. Les anciennes seeds ne redonnent plus le même monde : il faut
	# augmenter Hasard.VERSION, puis recopier les nouvelles valeurs ici.
	assert_eq(Hasard.empreinte("dragon"), REFERENCE_EMPREINTE)
	assert_eq(Hasard.graine_derivee(SEED, "combat", [7]), REFERENCE_GRAINE)
	assert_eq(_tirer_d20(Hasard.flux(SEED, "combat", [7]), 10), REFERENCE_D20)
	assert_eq(Hasard.seed_vers_code(SEED), REFERENCE_CODE)


const REFERENCE_EMPREINTE := 4161811998
const REFERENCE_GRAINE := 1947615685787263099
const REFERENCE_D20: Array[int] = [8, 4, 2, 4, 19, 18, 8, 7, 5, 3]
const REFERENCE_CODE := "003N-QK8N"
