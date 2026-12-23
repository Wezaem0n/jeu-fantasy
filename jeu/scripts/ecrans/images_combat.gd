class_name ImagesCombat
extends RefCounted
## Les images du plan de combat (res://images/combat/) : portraits, sols et décors.
## Seulement de l'habillage : une image absente se remplace par l'ancien dessin (lettre
## dans un rond, case de couleur), rien ne bloque.

const DOSSIER := "res://images/combat/"
const PORTRAITS_DES_CLASSES := {
	&"classes-guerrier": "guerrier", &"classes-magicien": "magicien", &"classes-roublard": "roublard",
	&"classes-clerc": "clerc", &"classes-rodeur": "rodeur", &"classes-occultiste-warlock": "occultiste",
}
## Portraits propres à une espèce : « espèce/classe », prioritaires sur celui de la classe.
const PORTRAITS_D_ESPECE := {"especes-nain/classes-guerrier": "guerrier_nain"}
const PORTRAITS_DES_MONSTRES := {
	&"monstres-gobelin": "gobelin", &"monstres-chef-de-bande-gobelin-leger": "chef_gobelin",
	&"monstres-loup": "loup", &"monstres-lion": "lion", &"monstres-ours-brun-noir-polaire": "ours",
	&"monstres-lutin-pixie": "lutin", &"monstres-pnj-civils-noble-roturier": "civil",
	&"monstres-pnj-religieux-cultiste-fanatique-acolyte-pretre-dru": "cultiste",
	&"monstres-pnj-combattants-garde-bandit-chef-bandit-chevalier-": "bandit",
	&"monstres-pnj-discrets-eclaireur-espion-assassin": "eclaireur",
}
## Sol de chaque type de case décrit par [02] (GrilleCarree.type_case).
const SOLS := {
	"Prairie": "prairie", "Bosquet": "prairie", "Clairière": "prairie", "Ruisseau": "prairie", "Vallon": "prairie",
	"Forêt dense": "foret", "Colline": "colline", "Colline basse": "colline", "Affleurement rocheux": "roche",
	"Ruines": "terre", "Cimetière": "prairie", GrilleCarree.SALLE_DE_DONJON: "dalles",
}

static var _cache: Dictionary = {}


## L'image « sous_dossier/nom », ou null si elle n'existe pas.
static func image(chemin: String) -> Texture2D:
	if not _cache.has(chemin):
		var trouvee: Texture2D = null
		for extension in [".png", ".webp"]:
			if ResourceLoader.exists(DOSSIER + chemin + extension):
				trouvee = load(DOSSIER + chemin + extension)
				break
		_cache[chemin] = trouvee
	return _cache[chemin]


## Le nom du portrait d'un combattant, "" s'il n'en a pas encore.
static func nom_du_portrait(c: Combattant) -> String:
	if c.personnage:
		return nom_du_portrait_de(c.personnage)
	return PORTRAITS_DES_MONSTRES.get(c.fiche_id, PORTRAITS_DES_MONSTRES.get(c.fiche_mere, ""))


## Le nom du portrait d'un personnage (héros ou compagnon), "" s'il n'en a pas encore.
static func nom_du_portrait_de(p: Personnage) -> String:
	var propre: String = PORTRAITS_D_ESPECE.get("%s/%s" % [p.espece, p.classe], "")
	return propre if not propre.is_empty() else PORTRAITS_DES_CLASSES.get(p.classe, "")


static func portrait_de(p: Personnage) -> Texture2D:
	var nom := nom_du_portrait_de(p)
	return image("pions/" + nom) if not nom.is_empty() else null


static func portrait(c: Combattant) -> Texture2D:
	var nom := nom_du_portrait(c)
	return image("pions/" + nom) if not nom.is_empty() else null


static func sol(type_case: String) -> Texture2D:
	return image("sols/" + str(SOLS.get(type_case, "prairie")))
