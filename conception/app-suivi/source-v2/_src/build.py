import re, json, os, sys, html as H
SRC = '/home/user/work/orig/index.html'
OUT = '/home/user/work/build'
L = open(SRC, encoding='utf-8').read().split('\n')
os.makedirs(OUT + '/css', exist_ok=True); os.makedirs(OUT + '/js', exist_ok=True); os.makedirs(OUT + '/data', exist_ok=True)

def rep(s, a, b, n=1):
    c = s.count(a)
    assert c == n, (a[:80], c)
    return s.replace(a, b)

# --- data
m = re.search(r'<script id="data" type="application/json">(.*)</script>', L[222])
D = json.loads(m.group(1))
json.dump(D, open(OUT + '/data/catalogue.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
RG = json.loads(L[960][len('const RG='):].rstrip().rstrip(';'))
json.dump(RG, open(OUT + '/data/regles-copie-7dec.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))

# --- css
i0 = next(i for i, l in enumerate(L) if l=='<style>')
i1 = next(i for i, l in enumerate(L) if l.startswith('</style></head>'))
css = '\n'.join(L[i0+1:i1])
css += '\n' + open('/home/user/work/src/new.css', encoding='utf-8').read()
open(OUT + '/css/app.css', 'w', encoding='utf-8').write(css)
head_links = '\n'.join(l for l in L[:i0] if l.startswith('<link'))

# --- header markup
j0 = next(i for i, l in enumerate(L) if l.startswith('<header class="top">'))
markup = '\n'.join(L[j0:222])

# --- js
js = '\n'.join(L[224:1101])  # between "<script>{" (line 225 '{') and closing '}'
assert js.lstrip().startswith('{'), js[:20]
js = rep(js, "const D=JSON.parse(document.getElementById('data').textContent);", "const D=window.__D;")
js = js.replace(L[960], "const RG=window.__RGOLD;")
js = rep(js, "tab:'projet',q:''", "tab:'synthese',q:''")
js = rep(js, "function header(){", "function headerOld(){")
js = rep(js, "function render(){\n", "function renderOld(){\n")
js = rep(js, "function route(){", "function routeOld(){")
js = rep(js, "const edOpen=()=>st.tab!=='projet'&&", "const edOpen=()=>!SUTABS.includes(st.tab)&&")
js = rep(js, "${s.etat==='encours'?` · ${p} %`:''}", "${s.t?` · ${s.t.filter(x=>x.ok).length} tâches cochées sur ${s.t.length}`:''}")
js = rep(js, "${s.etat==='encours'?`<div class=\"bar pbar\"><i style=\"width:${p}%;background:var(--v1)\"></i></div>`:''}", "")
js = rep(js, "<h2>En ce moment</h2><p>", "<h2>En ce moment</h2><p class=\"hint\">Texte du 30 novembre, ancien : remplacé par la Synthèse le 14 décembre et gardé pour l'historique.</p><p style=\"opacity:.7\">")
js = rep(js, "  startFichesSync();\n", "  startFichesSync();startSuiviSync();\n")
js = rep(js, "if(!db){setSave(", "if(!db){suState='off';setSave(")
new = open('/home/user/work/src/suivi.js', encoding='utf-8').read() + '\n' + open('/home/user/work/src/shell.js', encoding='utf-8').read()
js = rep(js, "window.addEventListener('hashchange',route);", new + "\nwindow.addEventListener('hashchange',route);")
open(OUT + '/js/app.js', 'w', encoding='utf-8').write(js + '\n')

idx = f'''<!DOCTYPE html>
<html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Projet jeu vidéo</title>
<meta name="claude:search" content="Application de pilotage d'un jeu vidéo de fantasy au tour par tour sous Godot 4, inspiré de D&D. On y suit la synthèse du projet, les jalons et tâches, les règles et décisions, un catalogue de contenu trié en V1, Patch ou Écarté, un atelier de fiches avec calculs, le développement et l'historique. Interface sobre au bandeau lie-de-vin, proche d'un logiciel de gestion de projet.">
{head_links}
<link rel="stylesheet" href="css/app.css">
</head><body>
{markup}
<script>
{{
 const st=document.getElementById('save');
 const get=u=>fetch(u).then(r=>{{if(!r.ok)throw new Error(u+' '+r.status);return r.json()}});
 Promise.all([get('data/catalogue.json'),get('data/regles.json'),get('data/regles-copie-7dec.json')]).then(([d,r,o])=>{{
  window.__D=d;window.__R=r;window.__RGOLD=o;
  const s=document.createElement('script');s.src='js/app.js';s.onerror=()=>{{st.textContent='Le code de l\\'app n\\'a pas pu être chargé.'}};document.body.appendChild(s);
 }}).catch(e=>{{st.textContent='Les données de l\\'app n\\'ont pas pu être chargées ('+e.message+').'}});
}}
</script>
</body></html>
'''
open(OUT + '/index.html', 'w', encoding='utf-8').write(idx)
for f in ['index.html', 'css/app.css', 'js/app.js', 'data/catalogue.json', 'data/regles.json', 'data/regles-copie-7dec.json']:
    print(f, os.path.getsize(OUT + '/' + f))
