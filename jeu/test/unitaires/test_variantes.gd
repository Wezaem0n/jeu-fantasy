extends GutTest
## Les variantes posées sur la carte (bandit, dragonnet…) se battent avec leur propre fiche
## (donnees/correctifs/variantes_rencontres.json), pas avec celle de leur famille.

const SEED := 20261207
const COMBATTANTS := "monstres-pnj-combattants-garde-bandit-chef-bandit-chevalier-"
## L'âge que décrit déjà la fiche du dragon.
const SANS_FICHE := ["adulte"]

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func test_chaque_variante_posee_a_le_fp_de_sa_fiche_de_combat() -> void:
	var vues := {}
	var par_biome := Population.especes_des_biomes(catalogue)
	for biome: String in par_biome:
		for id: String in par_biome[biome]:
			var espece: Dictionary = par_biome[biome][id]
			if str(espece["variante"]).is_empty() or vues.has(id):
				continue
			vues[id] = true
			var fiche_id := Population.fiche_de_combat(StringName(id), catalogue)
			if not SANS_FICHE.has(espece["variante"]):
				assert_ne(fiche_id, espece["base"], "%s a sa fiche" % id)
			assert_eq(str(catalogue.fiche(fiche_id).valeur("fp")), str(espece["fp"]), "FP de %s" % id)
	assert_gt(vues.size(), 30)


func test_un_bandit_n_a_pas_les_chiffres_du_veteran() -> void:
	var bandit := Combattant.depuis_monstre(catalogue.fiche(Population.fiche_de_combat(StringName(COMBATTANTS + "#bandit"), catalogue)), 1, catalogue)
	assert_eq([bandit.nom, bandit.pv_max, bandit.ca_base], ["Bandit", 11, 12])
	assert_true(bandit.capacites.is_empty(), "une seule attaque")
	assert_eq(ImagesCombat.nom_du_portrait(bandit), "bandit", "le portrait de sa famille")
	assert_eq(ProfilsIA.du_combattant(bandit), ProfilsIA.de(StringName(COMBATTANTS)), "l'IA de sa famille")
	var dragonnet := Combattant.depuis_monstre(catalogue.fiche(Population.fiche_de_combat(&"monstres-dragon-d-airain#dragonnet", catalogue)), 1, catalogue)
	assert_eq([dragonnet.nom, dragonnet.pv_max], ["Dragonnet d'airain", 22])


func test_une_espece_sans_variante_garde_sa_fiche() -> void:
	assert_eq(Population.fiche_de_combat(&"monstres-loup", catalogue), &"monstres-loup")
	assert_eq(Population.fiche_de_combat(&"monstres-dragon-vert#adulte", catalogue), &"monstres-dragon-vert")


func test_les_variantes_battues_quittent_leur_groupe() -> void:
	var partie := Partie.lancer(Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var id := StringName(COMBATTANTS + "#garde")
	var numero := partie.population().ajouter_groupe(partie.monde().zone_de(partie.position), partie.position, {id: 1})
	partie.rencontre_en_attente = numero
	partie.groupe[0].pv_max = 500
	partie.groupe[0].pv = 500
	var ordre := OrdreCombattre.contre_groupe(numero)
	assert_eq(ordre.composition(partie)[0]["fiche"], COMBATTANTS + "garde")
	assert_eq(partie.executer(ordre), "")
	assert_eq(ordre.bilan["issue"], "victoire")
	assert_eq(Population.effectif(partie.population().groupes[numero]), 0)
