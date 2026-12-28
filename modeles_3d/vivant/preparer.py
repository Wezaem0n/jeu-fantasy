"""Range dans donnees/ juste ce qui sert, a partir des sources telechargees (voir LISEZMOI.md).

    python3 -I preparer.py <dossier data de MakeHuman> <ual1.glb> <ual2.glb>
"""
import json, struct, sys
from pathlib import Path
import numpy as np

ICI = Path(__file__).resolve().parent / "donnees"
CIBLES = ("macrodetails/", "torso/torso-scale", "torso/torso-vshape", "torso/torso-muscle", "chin/", "head/", "nose/", "neck/", "breast/", "forehead/", "eyebrows/",
    "mouth/", "ears/", "cheek/", "stomach/", "expression/units/caucasian/", *(f"armslegs/{c}-{m}-muscle-incr" for c in "lr" for m in ("upperarm", "upperarm-shoulder", "lowerarm")))
SANS = ("baby", "child", "/asian", "/african", "uncommonproportions", "minweight", "minmuscle", "/cup", "nipple")
MOUVEMENTS = {
    "mouvements_1": ("Idle_Loop", "Sword_Idle", "Walk_Loop", "Jog_Fwd_Loop", "Sword_Attack", "Hit_Chest", "Death01",
                     "Spell_Simple_Idle_Loop", "Spell_Simple_Enter", "Spell_Simple_Shoot", "Spell_Simple_Exit", "Crouch_Idle_Loop", "Punch_Cross"),
    "mouvements_2": ("Idle_Shield_Loop", "OverhandThrow", "TreeChopping_Loop", "Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C"),
}


def corps(d):
    b = np.load(d / "3dobjs/base.npz")
    t = np.load(d / "targets.npz")
    r = json.load(open(d / "rigs/game_engine.mhskel"))
    w = json.load(open(d / "rigs/default_weights.mhw"))["weights"]
    noms = [n[8:-6] for n in t.files if n.endswith(".index") and n[8:].startswith(CIBLES) and not any(x in n for x in SANS)]
    ou = np.cumsum([0] + [len(t[f"targets/{n}.index"]) for n in noms])
    texte = lambda x: np.frombuffer(json.dumps(x, separators=(",", ":")).encode(), np.uint8)
    utiles = {q for o in r["bones"].values() for q in (o.get("weights_reference") or o["reference"] or [])}
    np.savez_compressed(ICI / "corps.npz", **{k: b[k] for k in ("coord", "texco", "fuvs", "fvert", "group", "fgstr", "fgidx")},
        cibles=texte(noms), ou=ou, index=np.concatenate([t[f"targets/{n}.index"] for n in noms]),
        vecteur=np.concatenate([t[f"targets/{n}.vector"] for n in noms]),
        squelette=texte({"joints": r["joints"], "bones": r["bones"]}),
        poids=texte({k: v for k, v in w.items() if k in utiles}))


def mouvements(glb, nom, garde):
    """Le meme .glb, sans les corps ni les mouvements dont on ne se sert pas."""
    b = glb.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j, bloc = json.loads(b[20:20 + n]), b[28 + n:]
    print(nom, sorted(a["name"] for a in j["animations"]))
    sortie, vues, acces = b"", [], []

    def copie(i):
        nonlocal sortie
        a = dict(j["accessors"][i])
        v = j["bufferViews"][a["bufferView"]]
        t = {5126: 4, 5123: 2, 5125: 4}[a["componentType"]] * {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]] * a["count"]
        o = v.get("byteOffset", 0) + a.pop("byteOffset", 0)
        a["bufferView"] = len(vues)
        vues.append({"buffer": 0, "byteOffset": len(sortie), "byteLength": t})
        sortie += bloc[o:o + t] + b"\0" * (-t % 4)
        acces.append(a)
        return len(acces) - 1

    anims = []
    for a in j["animations"]:
        if a["name"] in garde:
            vu = {}
            for s in a["samplers"]:
                for k in ("input", "output"):
                    s[k] = vu.setdefault(s[k], None) if vu.get(s[k]) is not None else vu.__setitem__(s[k], copie(s[k])) or vu[s[k]]
            anims.append(a)
    peau = dict(j["skins"][0])
    peau["inverseBindMatrices"] = copie(peau["inverseBindMatrices"])
    noeuds = [{k: v for k, v in x.items() if k not in ("mesh", "skin")} for x in j["nodes"]]
    neuf = {"asset": j["asset"], "nodes": noeuds, "skins": [peau], "animations": anims, "accessors": acces,
        "bufferViews": vues, "buffers": [{"byteLength": len(sortie)}]}
    t = json.dumps(neuf, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    (ICI / f"{nom}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(sortie))
        + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(sortie), b"BIN\0") + sortie)


if __name__ == "__main__":
    ICI.mkdir(exist_ok=True)
    corps(Path(sys.argv[1]))
    for (nom, garde), f in zip(MOUVEMENTS.items(), sys.argv[2:4]):
        mouvements(Path(f), nom, garde)
