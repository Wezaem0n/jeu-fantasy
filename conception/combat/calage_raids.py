import sys, math; sys.path.insert(0, "/mnt/project-files/combat")
import sim_raids as R, sim_combat as S
cas = [("garde", 4, [("gobelin", 2)]), ("garde", 4, [("gobelin", 4)]), ("garde", 8, [("gobelin", 4)]), ("garde", 2, [("gobelin", 4)]),
       ("garde", 4, [("orc", 1)]), ("garde", 2, [("orc", 1)]), ("garde", 8, [("orc", 2)]), ("garde", 4, [("orc", 2)]), ("garde", 16, [("orc", 2), ("gobelin", 4)]),
       ("garde", 18, [("ogre", 1)]), ("garde", 9, [("ogre", 1)]), ("garde", 12, [("hobgobelin", 4)]), ("garde", 6, [("hobgobelin", 4)]),
       ("veteran", 1, [("orc", 7)]), ("veteran", 1, [("orc", 4)]), ("veteran", 1, [("orc", 2)]), ("veteran", 2, [("ogre", 3)]), ("veteran", 2, [("ogre", 2)]),
       ("veteran", 1, [("ogre", 3)]), ("veteran", 3, [("ogre", 4), ("orc", 3)]), ("veteran", 4, [("ogre", 6)]), ("veteran", 4, [("ogre", 4), ("hobgobelin", 6)]),
       ("veteran", 6, [("ogre", 9)]), ("veteran", 5, [("ogre", 6), ("orc", 8)]), ("veteran", 3, [("ogre", 9)])]
n = int(sys.argv[1]); mode = sys.argv[2]
rows = []
for dn, dk, compo in cas:
    xd = S.FICHES[dn]["xp"] * dk; xr = sum(S.FICHES[m]["xp"] * k for m, k in compo); nr = sum(k for _, k in compo)
    r = xd / xr; ra = xd * R.mult(dk) / (xr * R.mult(nr))
    res = [R.essai(dn, dk, compo, a, n, moral_def=(mode if a else "normal"))[0] for a in (0, 2, 5)]
    rows.append((dn, dk, compo, r, ra, res))
    print(f"{dn} {dk:2} {' + '.join(f'{m} {k}' for m, k in compo):24} r {r:5.2f} raj {ra:5.2f} | " + " ".join(f"{x:5.0%}" for x in res), flush=True)
def lg(p): p = min(0.985, max(0.015, p)); return math.log(p / (1 - p))
for nomr, idx in (("r XP", 3), ("r ajuste", 4)):
    xs = [math.log(t[idx]) for t in rows]; ys = [lg(t[5][0]) for t in rows]
    # fit y = k (x + c)
    mx, my = sum(xs) / len(xs), sum(ys) / len(ys)
    k = sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / sum((x - mx) ** 2 for x in xs); c = my / k - mx
    err = sum((1 / (1 + math.exp(-k * (x + c))) - 1 / (1 + math.exp(-y))) ** 2 for x, y in zip(xs, ys)) / len(xs)
    print(f"{nomr}: p = (a r)^k / (1 + (a r)^k), k = {k:.2f}, a = {math.exp(c):.2f}, ecart type {math.sqrt(err):.0%}")
    for j, nommur in ((1, "palissade"), (2, "muraille")):
        # multiplicateur m tel que p_mur = f(a m r)
        ms = []
        for t in rows:
            y = lg(t[5][j]); x = math.log(t[idx])
            ms.append(math.exp(y / k - c - x))
        ms.sort(); print(f"   {nommur}: multiplicateur median {ms[len(ms)//2]:.2f} (quartiles {ms[len(ms)//4]:.2f} - {ms[3*len(ms)//4]:.2f})")
