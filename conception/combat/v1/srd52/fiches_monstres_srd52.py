"""Fil [02] : fiches des 84 monstres V1 en D&D 2024 (SRD 5.2.1 officiel, francais). Valide par Alexandre le 14 dec. (« tout en 2024 »).
Source : /mnt/project-files/regles-srd52/FR_SRD_CC_v5.2.1.pdf, texte extrait par extraire.sh (deux colonnes par page) -> srd52_fr_colonnes.txt.
Le script lit les blocs de stats et ecrit monstres_srd52_v1.json : chiffres de la fiche app + texte integral du bloc.
Lancer : python3 fiches_monstres_srd52.py"""
import re, json
D = "/mnt/project-files/combat/v1/srd52/"
L = open(D + "srd52_fr_colonnes.txt").read().split("\n")
app = {x["id"]: x for x in json.load(open("/mnt/project-files/export/fiches-app.json"))["categories"]["monstres"] if x["tri"] == "v1"}

# monstre V1 de l'app -> blocs SRD 5.2 (le premier est la fiche principale, les autres des variantes du meme regroupement)
MAP = {
 "loup": ["Loup"], "ours-brun-noir-polaire": ["Ours brun", "Ours noir", "Ours polaire"], "sanglier": ["Sanglier"], "lion": ["Lion"], "hyene": ["Hyène"],
 "cheval-de-selle-de-trait-de-guerre": ["Cheval de selle", "Cheval de trait", "Destrier"], "aigle-geant": ["Aigle géant"], "araignee-geante": ["Araignée géante"],
 "licorne": ["Licorne"], "armure-animee": ["Armure animée"], "dragon-rouge": ["Dragon rouge adulte"], "dragon-vert": ["Dragon vert adulte"],
 "dragon-d-or": ["Dragon d’or adulte"], "dragon-d-argent": ["Dragon d’argent adulte"], "dragon-de-cuivre": ["Dragon de cuivre adulte"],
 "dragon-d-airain": ["Dragon d’airain adulte"], "vouivre": ["Vouivre"], "gargouille": ["Gargouille"], "dryade": ["Dryade"], "esprit-follet-sprite": ["Esprit follet"],
 "satyre": ["Satyre"], "chien-esquiveur": ["Chien esquiveur"], "guenaude-verte": ["Guenaude verte"], "rakshasa": ["Rakshasa"],
 "geant-des-collines": ["Géant des collines"], "geant-de-pierre": ["Géant des pierres"], "geant-des-nuages": ["Géant des nuages"], "geant-des-tempetes": ["Géant des tempêtes"],
 "ettin": ["Ettin"], "ogre": ["Ogre"], "troll": ["Troll"],
 "pnj-combattants-garde-bandit-chef-bandit-chevalier-": ["Garde", "Bandit", "Chef de bande", "Chevalier", "Vétéran"],
 "pnj-discrets-eclaireur-espion-assassin": ["Éclaireur", "Espion", "Assassin"], "pnj-civils-noble-roturier": ["Roturier", "Noble"],
 "pnj-religieux-cultiste-fanatique-acolyte-pretre-dru": ["Sectateur", "Fanatique de secte", "Acolyte", "Prêtre", "Druide"],
 "pnj-mages-mage-archimage": ["Mage", "Archimage"], "gobelin": ["Combattant gobelin", "Sbire gobelin"], "hobgobelin": ["Combattant hobgobelin", "Capitaine hobgobelin"],
 "gobelours": ["Combattant gobelours"], "kobold": ["Combattant kobold"], "gnoll": ["Combattant gnoll"], "loup-garou": ["Loup-garou"], "ankheg": ["Ankheg"],
 "bulette": ["Bulette"], "centaure": ["Soldat centaure"], "chimere": ["Chimère"], "cocatrix": ["Cockatrice"], "ettercap": ["Ettercap"], "griffon": ["Griffon"],
 "harpie": ["Harpie"], "hippogriffe": ["Hippogriffe"], "hibours-owlbear": ["Hibours"], "manticore": ["Manticore"], "mimique": ["Mimique"], "roc": ["Rukh"],
 "androsphinx": ["Sphinx valeureux"], "ver-pourpre": ["Ver pourpre"], "worg": ["Worg"], "sylvanien-treant": ["Sylvanien"], "arbre-eveille": ["Arbre éveillé"],
 "squelette": ["Squelette"], "zombie": ["Zombi"], "goule": ["Goule"], "bleme-ghast": ["Blême"], "ombre": ["Ombre"], "spectre": ["Spectre"],
 "necrophage-wight": ["Nécronte"], "fantome": ["Fantôme"], "seigneur-momie": ["Momie auguste"], "liche": ["Liche"], "vampire": ["Vampire"], "feu-follet": ["Feu follet"],
 "chef-de-bande-gobelin-leger": ["Chef gobelin"],
}
ABSENTS = {  # pas de bloc dans le SRD 5.2 : on garde la fiche 2014 de l'app, a trancher
 "qilin-ki-rin": None, "dragon-feerique": "Pseudodragon (le plus proche)", "lutin-pixie": None, "dracoliche": None, "titan": None, "jotun": None,
 "orc": None, "brindilles-malfaisantes-blights": "Arbuste éveillé (le plus proche)", "banshee": None, "demi-liche": None, "chevalier-de-la-mort": None}

idx = {}
for i, l in enumerate(L):
    if i > 9000 and re.search(r"^[A-ZÉ]\S*(?: [\wé()-]+)* de taille (TP|P|M|G|TG|Gig)\b", l):
        nom = L[i - 1].strip()
        if nom and not nom.startswith("==="): idx.setdefault(nom, i - 1)
ordre = sorted(idx.values())
def bloc(nom):
    i = idx[nom]; j = next((k for k in ordre if k > i + 3), i + 150)
    lignes = [l for l in L[i:j] if not l.lstrip("\x0c").startswith("=== PAGE") and "Document de Référence" not in l and not re.fullmatch(r"\d{3}", l.strip())]
    return "\n".join(lignes).strip()
def num(x): return int(x.replace(" ", "").replace(" ", "").replace("−", "-").replace("–", "-"))
def m_en_cases(m): return round(float(m.replace(",", ".")) / 1.5)
def parse(t):
    f = {}
    g = lambda r: re.search(r, t)
    if (m := g(r"\nCA (\d+)")): f["ca"] = int(m.group(1))
    if (m := g(r"Pv (\d+) \(([^)]*)\)")): f["pv"] = int(m.group(1)); f["des_de_vie"] = m.group(2).replace(" ", "")
    if (m := g(r"Initiative ([+−–-]\d+)")): f["initiative"] = num(m.group(1))
    if (m := g(r"Vitesse ([^\n]*)")):
        f["vitesse_texte"] = m.group(1)
        v = re.findall(r"(?:(vol|nage|escalade|fouissement) )?(\d+(?:,\d+)?) m", m.group(1))
        f["mouvement"] = {(k or "marche"): m_en_cases(x) for k, x in v}
    if (m := g(r"de taille (TP|P|M|G|TG|Gig)\b")): f["taille_srd"] = m.group(1)
    car = {}
    for k, nom in (("For", "force"), ("Dex", "dexterite"), ("Con", "constitution"), ("Int", "intelligence"), ("Sag", "sagesse"), ("Cha", "charisme")):
        if (m := re.search(rf"{k} (\d+) ([+−–-]\d+) ([+−–-]\d+)", t)): car[nom] = int(m.group(1)); car["js_" + nom] = num(m.group(3))
    f["caracteristiques"] = car
    if (m := g(r"FP ([\d/]+) \(([\d\s  ]+) PX(?: ; BM \+(\d+))?")): f["fp"] = m.group(1); f["xp"] = num(m.group(2)); f["bm"] = int(m.group(3) or 0)
    elif (m := g(r"FP ([\d/]+) \(PX ([\d\s\u00a0\u202f]+)[^;]*; BM \+(\d+)")): f["fp"] = m.group(1); f["xp"] = num(m.group(2)); f["bm"] = int(m.group(3))
    for champ, cle in (("Résistances", "resistances"), ("Immunités", "immunites"), ("Vulnérabilités", "vulnerabilites"), ("Sens", "sens"), ("Langues", "langues"),
                       ("Compétences", "competences"), ("Équipement", "equipement")):
        if (m := re.search(rf"\n{champ} ([^\n]*(?:\n(?!(?:Résistances|Immunités|Vulnérabilités|Sens|Langues|Compétences|Équipement|FP|Traits|Actions|MOD|JS|\x0c|=== )\b)[^\n]+)*)", t)): f[cle] = " ".join(m.group(1).split())
    att = []
    plat = " ".join(t.split())
    for m in re.finditer(r"([A-ZÉÈÀÂÎÔ][^.:]{1,40}?)(?: \(([^)]*)\))?\. (Corps à corps|À distance|Corps à corps ou à distance) : ([+−–-]\d+)(?: \([^)]*\))?, (?:allonge ([\d,]+) m)?(?: ou )?(?:portée ([\d,]+)(?:/([\d,]+))? m)?\. Touché : (\d+) \(([^)]*)\) dégâts ([\wéèàêûôï’' -]+?)(?=[.,]| plus)", plat):
        nom = m.group(1).strip(); nom = re.sub(r"^.*?(Actions(?: Bonus)?|Réactions|Traits) ", "", nom)
        a = {"nom": nom, "type": m.group(3), "bonus": num(m.group(4)), "degats_moyens": int(m.group(8)), "des": m.group(9).replace(" ", ""), "type_degats": m.group(10).strip()}
        if m.group(5): a["allonge_cases"] = m_en_cases(m.group(5))
        if m.group(6): a["portee_cases"] = (m_en_cases(m.group(6)), m_en_cases(m.group(7) or m.group(6)))
        if m.group(2): a["note"] = m.group(2)
        reste = plat[m.end(): m.end() + 260]
        if (p := re.match(r" plus (\d+) \(([^)]*)\) dégâts ([\wéèàêûôï’' -]+?)[.,]", reste)): a["plus"] = {"des": p.group(2).replace(" ", ""), "type_degats": p.group(3).strip()}
        att.append(a)
    f["attaques"] = att
    if (m := re.search(r"Attaques multiples\. ([^\n]*(?:\n(?![A-ZÉ][^.]{2,40}\.)[^\n]*)*)", t)): f["attaques_multiples"] = " ".join(m.group(1).split())
    return f

out, manquants = [], []
for slug, noms in MAP.items():
    mid = "monstres-" + slug
    if mid not in app: manquants.append(mid); continue
    blocs = []
    for n in noms:
        if n not in idx: manquants.append(n); continue
        t = bloc(n); blocs.append({"nom_srd52": n, "texte": t, **parse(t)})
    out.append({"id": mid, "nom_app": app[mid]["nom"], "source": "SRD 5.2.1 (FR)", "statut": "Validé (passage en 2024) ; chiffres repris tels quels du SRD", "blocs": blocs})
for slug, proche in ABSENTS.items():
    out.append({"id": "monstres-" + slug, "nom_app": app.get("monstres-" + slug, {}).get("nom"), "source": None, "absent_srd52": True, "plus_proche": proche,
                "statut": "À décider : pas de bloc dans le SRD 5.2, fiche 2014 de l'app gardée en attendant"})
json.dump({"fil": "[02] Combat", "date": "2026-12-14", "monstres": out}, open(D + "monstres_srd52_v1.json", "w"), ensure_ascii=False, indent=1)
couverts = [x for x in out if not x.get("absent_srd52")]
print(len(out), "monstres ;", len(couverts), "avec bloc SRD 5.2 ;", len(ABSENTS), "absents ; manquants :", manquants)
print("sans attaque lue :", [b["nom_srd52"] for x in couverts for b in x["blocs"] if not b["attaques"]])
print("sans CA/PV/FP :", [b["nom_srd52"] for x in couverts for b in x["blocs"] if not all(k in b for k in ("ca", "pv", "fp"))])
