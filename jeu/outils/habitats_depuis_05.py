"""Construit donnees/population/habitats.json depuis les fichiers du fil [05]
(bestiaire_v1_biomes.json et bestiaire_e4_ajouts.json, dans /mnt/project-files/ville-territoire/).

Provisoire : ces biomes devraient venir des fiches de l'app (champ « rencontres » des
fiches Environnement), qui n'en listent qu'une douzaine par biome. Lancer :
    python3 outils/habitats_depuis_05.py [dossier_05]
"""
import glob, json, os, re, sys

ICI = os.path.dirname(os.path.abspath(__file__))
JEU = os.path.dirname(ICI)
SOURCE = sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/ville-territoire"
BIOMES = {
    "Plaines et prairies": "environnements-prairies-et-plaines",
    "Forêt tempérée": "environnements-foret-temperee-ancienne-feerique-morte",
    "Forêt ancienne et féerique": "environnements-foret-temperee-ancienne-feerique-morte",
    "Collines": "environnements-collines",
    "Montagnes": "environnements-montagnes",
    "Ruines, cimetières, tertres": "environnements-urbain-ville-village-ruines-de-ville",
}
ids = {}
for chemin in glob.glob(os.path.join(JEU, "donnees/fiches/monstres/*.tres")):
    texte = open(chemin, encoding="utf-8").read()
    nom = re.search(r'^nom = "(.*?)"', texte, re.M).group(1)
    ids[nom] = re.search(r'^identifiant = &"(.*?)"', texte, re.M).group(1)

habitats = {}
for m in json.load(open(os.path.join(SOURCE, "bestiaire_v1_biomes.json"), encoding="utf-8")):
    habitats[ids[m["nom"]]] = {
        "biomes": sorted({BIOMES[b] for b in m["biomes"]}),
        "groupe": [m["gmin"], m["gmax"]], "rang": m["rang"], "type": m["type"],
    }
for m in json.load(open(os.path.join(SOURCE, "bestiaire_e4_ajouts.json"), encoding="utf-8")):
    habitats[m["id"]] = {
        "biomes": [BIOMES[m["biome_v1_propose"]]],
        "groupe": m["groupe_propose"], "rang": m["rang_propose"], "type": m["type"],
    }
sortie = {
    "_regle": "Provisoire (fil [06]) : biomes, groupes, rangs et types des monstres repris du modèle de population de [05] (bestiaire_v1_biomes.json, bestiaire_e4_ajouts.json avec le rang élite Validé le 1er décembre), en attendant que les fiches Environnement de l'app les listent. Produit par outils/habitats_depuis_05.py.",
    "monstres": dict(sorted(habitats.items())),
}
json.dump(sortie, open(os.path.join(JEU, "donnees/population/habitats.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(habitats), "monstres")
