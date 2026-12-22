"""Fil [02] Combat : classement des sorts et capacites dans les briques d'effet (tache 2.4). Propose.

Lit les fiches de l'app (export JSON, un fichier par fiche : f_sorts-*.json, f_capacites-*.json)
et ecrit classement_actions.csv : pour chaque sort ou capacite des classes V1,
  - les briques utilisees (degats, soin, etat, modificateur, deplacement, invocation, zone, declencheur, ressource, dissipation),
  - la forme de zone proposee (champ forme_zone a ajouter aux fiches),
  - la duree convertie (regle [01]),
  - la categorie du filtre V1 :
      FICHE    = la recette par defaut construite depuis les champs actuels de la fiche suffit,
      RECETTE  = il faut une liste "effets" (briques) en plus des champs,
      CARTE    = effet hors combat, gere par la couche carte ou l'inventaire,
      REPORTE  = demande un systeme absent de la V1 (plans, scrutation, souhait...).
Le classement est automatique (mots-cles + listes nommees) puis corrige a la main par les listes ci-dessous.
Lancer : python3 classer_actions.py <dossier des fiches>   (aucune dependance)
"""
import csv, glob, json, os, sys, collections

V1_SORTS = ("magicien", "clerc", "occultiste", "rôdeur")
V1_CAPA = ("guerrier", "magicien", "roublard", "clerc", "rôdeur", "occultiste", "toutes",
           "classes martiales", "classes de lanceurs", "guerrier, paladin, rôdeur", "barde, roublard",
           "clerc, paladin", "moine, roublard")

# Formes de zone D&D (zone de la fiche = rayon ; demi-cote pour un cube ; longueur pour cone, ligne et mur).
CONE = {"Mains brûlantes", "Couleurs dansantes", "Cône de froid", "Terreur", "Souffle du dragon",
        "Embruns prismatiques", "Rayon de soleil_"}
LIGNE = {"Éclair", "Bourrasque", "Rayon de soleil", "Rayon de lune_"}
CUBE = {"Toile d'araignée", "Graisse", "Vague tonnante", "Motif hypnotique", "Tonnerre_", "Enchevêtrement",
        "Tentacules noirs", "Sommeil_", "Croissance d'épines_"}
MUR = {"Mur d'eau", "Mur de sable", "Mur de feu", "Mur de glace", "Mur de force", "Mur de pierre", "Mur prismatique",
       "Mur de vent", "Mur d'épines", "Barrière de lames"}
CYLINDRE = {"Colonne de flamme", "Tempête de grêle", "Tempête de neige", "Nuée de météores", "Tourbillon",
            "Diable de poussière", "Rayon de lune", "Tempête vengeresse", "Fléau d'insectes"}
AURA = {"Coup de tonnerre", "Linceul spirituel", "Esprits gardiens", "Aura sacrée", "Aura anti-vie", "Détection de la magie",
        "Champ antimagie", "Invocation d'élémentaires mineurs", "Globe d'invulnérabilité", "Bouclier de feu",
        "Aura du croisé", "Aura de vitalité", "Petite hutte", "Cercle magique"}

CARTE = {"Alarme", "Appel de familier_", "Compréhension des langues", "Disque flottant", "Déguisement", "Détection de la magie",
         "Identification", "Serviteur invisible", "Écriture illusoire", "Aura magique", "Bouche magique", "Corde enchantée",
         "Déblocage", "Flamme éternelle", "Localisation d'objet", "Modification d'apparence", "Préservation des morts",
         "Verrou magique", "Vision dans le noir", "Antidétection", "Clairvoyance", "Communication à distance",
         "Don des langues", "Monture fantôme", "Petite hutte", "Respiration aquatique", "Prestidigitation", "Réparation",
         "Message", "Lumières dansantes", "Illusion mineure", "Contrôle des flammes", "Façonnage de l'eau", "Amis", "Contrôle des flammes",
         "Main de mage", "Lumière", "Poigne de la terre_", "Coffre secret", "Localisation de créature", "Œil magique",
         "Fabrication", "Façonnage de la pierre", "Gardes et sceaux", "Sanctuaire privé", "Terrain hallucinatoire",
         "Contact avec les plans", "Mythes et légendes", "Songe", "Création", "Passe-muraille", "Mirage",
         "Vision suprême", "Forteresse puissante", "Détection des pensées", "Lévitation_", "Pattes d'araignée_",
         "Feuille morte_", "Saut_", "Bénédiction_", "Augure", "Communion", "Divination", "Orientation",
         "Création de nourriture et d'eau", "Purification de nourriture et d'eau", "Détection du mal et du bien",
         "Détection du poison et des maladies", "Localisation d'animaux ou de plantes", "Localisation des pièges",
         "Communication avec les morts", "Communication avec les animaux", "Communication avec les plantes",
         "Communion avec la nature", "Thaumaturgie", "Druidisme", "Baies nourricières", "Passage sans trace",
         "Marche sur l'onde", "Zone de vérité", "Quête", "Sanctification", "Festin des héros", "Temple des dieux",
         "Rappel à la vie", "Résurrection", "Résurrection suprême", "Retour à la vie", "Réincarnation", "Restauration partielle",
         "Restauration supérieure", "Levée de malédiction", "Lien télépathique", "Télépathie", "Mot de rappel",
         "Contrôle du climat", "Voyage par les plantes", "Voyage par les arbres", "Messager animal", "Éveil",
         "Transmutation de la roche", "Glissement de terrain", "Contrôle de l'eau", "Rêve du voile bleu",
         "Création ou destruction d'eau", "Croissance végétale"}
REPORTE = {"Souhait", "Clone", "Demi-plan", "Simulacre", "Contingence", "Projection astrale", "Changement de plan", "Portail",
           "Téléportation", "Cercle de téléportation", "Labyrinthe", "Emprisonnement", "Modification de mémoire",
           "Illusion programmée", "Séquestre", "Manoir somptueux", "Scrutation", "Projection d'image", "Double illusoire",
           "Arrêt du temps", "Forme éthérée", "Métamorphose suprême", "Possession (réceptacle magique)", "Lien planaire",
           "Allié planaire", "Prison mentale", "Cage à âmes", "Symbole", "Glyphe de garde", "Coercition", "Suggestion de groupe",
           "Domination de personne", "Domination de monstre", "Domination de bête", "Couronne de folie", "Suggestion",
           "Antipathie/Sympathie", "Création de morts-vivants", "Simulacre de vie_", "Clignotement", "Inversion de la gravité",
           "Assassin imaginaire", "Ennemi subconscient (weird)", "Dragon illusoire", "Image majeure", "Esprit impénétrable",
           "Débilité mentale", "Changement de forme", "Métamorphose", "Métamorphose de groupe", "Forme gazeuse", "Mur prismatique",
           "Embruns prismatiques", "Champ antimagie", "Mot de pouvoir étourdissant_", "Divination_", "Résurrection_",
           "Charme de monstre", "Charme-personne", "Envoûtement", "Confusion", "Vortex d'aile", "Bannissement", "Interdiction",
           "Porte dimensionnelle_", "Contresort_", "Animation des morts", "Tsunami", "Tremblement de terre", "Vague destructrice"}
# Sorts dont la recette par defaut (champs de la fiche) suffit meme s'ils citent un modificateur dans le texte.
FORCE_FICHE = {"Projectile magique", "Trait de feu", "Bouffée de poison", "Coup de tonnerre", "Mains brûlantes", "Boule de feu",
               "Éclair", "Cône de froid", "Fracassement", "Catapulte", "Orbe chromatique", "Rayon ardent", "Doigt de mort",
               "Désintégration", "Cercle de mort", "Rayon de maladie", "Couleurs dansantes", "Immobilisation de personne",
               "Immobilisation de monstre", "Cécité / Surdité", "Fou rire", "Pyrotechnie", "Rayon de givre", "Sommeil",
               "Graisse", "Mot de pouvoir mortel", "Nuée de météores", "Flamme sacrée", "Soins", "Mot de guérison",
               "Soins de groupe", "Mot de guérison de groupe", "Guérison", "Blessure", "Décharge occulte", "Mise à mal",
               "Châtiment courroucé", "Châtiment tonitruant"}

BRIQUES = ["degats", "soin", "etat", "modificateur", "deplacement", "invocation", "zone", "declencheur", "ressource", "dissipation"]


def forme(s):
    n = s["nom"]
    if not s.get("zone"):
        return ""
    for name, f in ((CONE, "cone"), (LIGNE, "ligne"), (MUR, "mur"), (CYLINDRE, "cylindre"), (AURA, "aura"), (CUBE, "cube")):
        if n in name:
            return f
    d = s["description"].lower()
    if "cône" in d: return "cone"
    if "ligne" in d: return "ligne"
    if "mur" in d: return "mur"
    if "autour de soi" in d or "aura" in d: return "aura"
    if s["cible"] == "une_creature":
        return "rebond"           # 2e cible voisine (Lame aux flammes vertes)
    return "sphere"


def duree_jeu(s):
    """Conversion [01] : rounds = combat ; 10 min et 1 h = fin de l'action ; 2 a 8 h = crepuscule ; 24 h et plus = jour ou permanent."""
    t, d = s.get("duree", 0), s["description"].lower()
    if t == 0: return "instantané"
    if t <= 10: return f"{t} round(s)" if t < 10 else "1 minute (10 rounds)"
    if t <= 100: return "10 min à 1 h : fin de l'action"
    if "dissipation" in d or "plusieurs jours" in d: return "jusqu'à dissipation"
    if "24 heures" in d: return "jusqu'à la même action le lendemain"
    return "8 h : jusqu'au crépuscule"


def briques_sort(s):
    d, b = s["description"].lower(), set()
    dt = s.get("degats_type", "")
    if dt and dt != "soin": b.add("degats")
    if dt == "soin" or "pv temporaires" in d or "soigne" in d or "regagne" in d: b.add("soin")
    if s.get("etat_inflige"): b.add("etat")
    if any(k in d for k in ("ca", "avantage", "désavantage", "résistance", "immunité", "+1d", "−1d", "cases de déplacement",
                            "vitesse", "bonus", "action en plus", "arme +1", "taille ×2", "maîtrise")): b.add("modificateur")
    if any(k in d for k in ("repousse", "attire", "téléporte", "pousse", "renverse", "bouge d'une case", "aspire")): b.add("deplacement")
    if any(k in d for k in ("invoque", "esprit", "familier", "crée un squelette", "serviteur", "élémentaire", "monture")) or s["nom"].startswith("Invocation"):
        b.add("invocation")
    if s["cible"] == "zone" and s.get("duree", 0) > 0 and s.get("zone", 0) > 0: b.add("zone")
    if any(k in d for k in ("mur", "brouillard", "ténèbres", "nuage", "terrain difficile", "toile", "sol ")): b.add("zone")
    if d.startswith("réaction") or "si la cible" in d or "déclench" in d or "si une créature" in d: b.add("declencheur")
    if any(k in d for k in ("met fin", "annule", "dissip")): b.add("dissipation")
    return b


def categorie_sort(s, b):
    n = s["nom"]
    if n in REPORTE: return "REPORTE"
    if n in CARTE: return "CARTE"
    if n in FORCE_FICHE: return "FICHE"
    if not b: return "CARTE"
    simple = b <= {"degats", "soin", "etat"}
    if simple and not (s["cible"] == "plusieurs" and not s["des"]["nombre"]):
        return "FICHE"
    return "RECETTE"


def briques_capa(k):
    e, b = (k.get("effet") or k.get("description") or "").lower(), set()
    if k.get("bonus_degats") or "dégâts" in e: b.add("degats")
    if k.get("pv_soignes") or "pv" in e and ("regagne" in e or "soin" in e): b.add("soin")
    if any(k2 in e for k2 in ("étourdi", "effray", "fuient")): b.add("etat")
    if k.get("bonus_attaque") or k.get("bonus_ca") or k.get("bonus_deplacement") or k.get("resistance_pct") or k.get("avantage") \
            or any(x in e for x in ("ca", "avantage", "+2", "+1", "résistance", "maîtrise", "relance", "double")):
        b.add("modificateur")
    if k.get("type") == "reaction" or e.startswith("réaction") or "une fois par tour" in e: b.add("declencheur")
    if any(x in e for x in ("action en plus", "récupère", "emplacements", "points", "charges", "attaques par action")): b.add("ressource")
    if "foncer" in e or "désengager" in e: b.add("deplacement")
    return b


CAPA_CARTE = {"Argot des voleurs", "Explorateur-né", "Grimoire", "Expertise", "Talent fiable", "Camouflage naturel",
              "Druidique (langue secrète)", "Corps intemporel", "Amélioration de caractéristique", "Pas dans la nature"}
CAPA_REPORTE = {"Intervention divine"}


def main(src):
    rows = []
    for f in sorted(glob.glob(os.path.join(src, "f_sorts-*.json"))):
        s = json.load(open(f))["data"]
        cl = [c.strip() for c in s.get("classes", "").split(",")]
        if not any(c in V1_SORTS for c in cl):
            continue
        b = briques_sort(s)
        rows.append({"type": "sort", "nom": s["nom"], "niveau": s["niveau"], "classes": ", ".join(c for c in cl if c in V1_SORTS),
                     "briques": " + ".join(x for x in BRIQUES if x in b), "forme_zone": forme(s), "zone": s.get("zone", 0),
                     "duree_jeu": duree_jeu(s), "concentration": s.get("concentration"), "categorie": categorie_sort(s, b)})
    for f in sorted(glob.glob(os.path.join(src, "f_capacites-*.json"))):
        k = json.load(open(f))["data"]
        if k["classe"] not in V1_CAPA:
            continue
        b = briques_capa(k)
        cat = "REPORTE" if k["nom"] in CAPA_REPORTE else "CARTE" if k["nom"] in CAPA_CARTE else \
            "FICHE" if b <= {"soin", "modificateur"} and k.get("type") in ("passive", "action_bonus") and not ("ressource" in b) else "RECETTE"
        rows.append({"type": "capacite", "nom": k["nom"], "niveau": k["niveau_obtention"], "classes": k["classe"],
                     "briques": " + ".join(x for x in BRIQUES if x in b), "forme_zone": "", "zone": 0,
                     "duree_jeu": "", "concentration": False, "categorie": cat})
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "classement_actions.csv")
    with open(out, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
        w.writeheader(); w.writerows(rows)
    # Resume
    def resume(filtre, titre):
        sel = [r for r in rows if filtre(r)]
        c = collections.Counter(r["categorie"] for r in sel)
        br = collections.Counter(x for r in sel for x in r["briques"].split(" + ") if x)
        print(f"{titre} : {len(sel)} | " + ", ".join(f"{k} {c[k]}" for k in ("FICHE", "RECETTE", "CARTE", "REPORTE")))
        print("   briques : " + ", ".join(f"{k} {v}" for k, v in br.most_common()))
    resume(lambda r: r["type"] == "sort" and "magicien" in r["classes"], "Magicien, tous niveaux")
    resume(lambda r: r["type"] == "sort" and "magicien" in r["classes"] and r["niveau"] <= 1, "Magicien, niveaux 0-1 (J1)")
    resume(lambda r: r["type"] == "sort", "Sorts des 4 classes à sorts V1")
    resume(lambda r: r["type"] == "capacite", "Capacités des classes V1")
    resume(lambda r: r["type"] == "capacite" and r["classes"] in ("guerrier", "classes martiales", "guerrier, paladin, rôdeur", "toutes"), "Capacités du Guerrier")
    fz = collections.Counter(r["forme_zone"] for r in rows if r["forme_zone"])
    print("formes de zone : " + ", ".join(f"{k} {v}" for k, v in fz.most_common()))
    print("écrit :", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
