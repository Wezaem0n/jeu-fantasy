"""Met les 24 fiches de factions_v1_fiches.json au format de l'app (export/fiches-app.json),
en gardant l'économie remplie par [05] (fiche.economie). Fil [04], Proposé."""
import json, os, unicodedata
ICI = os.path.dirname(os.path.abspath(__file__))
EXPORT = os.path.join(ICI, "..", "export", "fiches-app.json")
ECO = ("taille", "villes_depart", "remise_max_pct", "services")   # champs de [05], dans fiche.economie

def norm(s): return unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()

app = json.load(open(EXPORT))["categories"]["factions"]
par_nom = {norm(x["nom"]): x for x in app}
par_fiche = {x["fiche"]["id"]: x["id"] for x in app if x.get("fiche", {}).get("id")}
mine = json.load(open(os.path.join(ICI, "factions_v1_fiches.json")))
sortie, err = [], []
for f in mine["factions"]:
    x = par_nom.get(norm(f["nom"]))
    if not x: err.append(f"{f['id']} : pas de ligne dans l'app"); continue
    fiche = {k: v for k, v in f.items() if k not in ECO}
    eco = x.get("fiche", {}).get("economie")
    if not eco: err.append(f"{f['id']} : pas d'économie de [05]")
    for k in ("attitude_depart", "puissance"):
        if k in x.get("fiche", {}) and x["fiche"][k] != fiche.get(k):
            err.append(f"{f['id']} : {k} diffère de l'app")
    fiche["economie"] = eco
    sortie.append({k: x[k] for k in ("id", "nom", "sous_categorie", "licence", "tri", "catalogue")} | {"fiche": fiche})
    par_fiche[f["id"]] = x["id"]
recip = {}
for r in mine["reciproques_a_ajouter_aux_fiches_existantes"]:
    recip.setdefault(r["fiche"], {"id_app": par_fiche.get(r["fiche"]), "fiche": r["fiche"], "ajouter": []})["ajouter"].append(
        {"faction": r["faction"], "relation": r["relation"]})
err += [f"fiche {k} introuvable dans l'app" for k, v in recip.items() if not v["id_app"]]
json.dump({"_regle": "Fil [04], Proposé. Même format que export/fiches-app.json (categories.factions) : "
           "remplacer chaque ligne par son id ; fiche.economie est celle de [05], inchangée. "
           "« relations_a_ajouter » : à ajouter à fiche.relations des 14 fiches existantes.",
           "factions": sortie, "relations_a_ajouter": list(recip.values())},
          open(os.path.join(ICI, "factions_v1_fiches_app.json"), "w"), ensure_ascii=False, indent=1)
print(len(sortie), "fiches,", sum(len(v["ajouter"]) for v in recip.values()), "relations à ajouter sur", len(recip), "fiches")
print("vérification :", "aucune erreur" if not err else "\n".join(err))
