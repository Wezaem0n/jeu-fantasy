/* ===== Suivi du projet : Synthèse, Projet, Règles et décisions, Développement, Historique et qualité ===== */
const R2=window.__R||{sections:[],source:{}};
const DEV={afaire:'À faire',encours:'En cours',bloque:'Bloqué',termine:'Terminé',averifier:'À vérifier'};
const DEVO=['encours','bloque','averifier','afaire','termine'];
const REG={valide:'Validé',dnd:'D&D',propose:'Proposé',adecider:'À décider'};
const RK={v:'valide',d:'dnd',p:'propose',pv:'propose',a:'adecider'};
const QUAL={verifie:'Actuel et vérifié',nonverifie:'Actuel, non vérifié récemment',remplace:'Remplacé par une autre version',obsolete:'Ancien ou obsolète',doublon:'Doublon possible',averifier:'À vérifier',aarbitrer:'À arbitrer'};
const ATYPE={contradiction:'Contradiction',ancien:'Information ancienne',non_confirme:'Statut non confirmé',source_manquante:'Source manquante',verification:'À vérifier'};
const TYPEN={jalon:'Jalon',tache:'Tâche',decision:'Décision',question:'Question',alerte:'Alerte'};
const IMP={1:'Haute',2:'Moyenne',3:'Basse'};
const PROJ='https://claude.ai/code/project/chan_01XPvmBLVvKTkbu4gG7CShkG';
const FILS={
 principal:{n:'Fil principal (chat du projet)',th:PROJ},
 '00':{n:'[00] Direction générale',doc:'https://claude.ai/artifact/PugfctUAQ7wnxeGPpZPeKz',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkG7JEDaVWvyaPcNPPZXqDRrw'},
 '01':{n:'[01] Gameplay, temps et actions',doc:'https://claude.ai/artifact/QeDyE6rsVMV7k9hykpKLUU',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGK2MiHXuUiSpjHAgA2gQGcq'},
 '02':{n:'[02] Combat, moteur tactique',doc:'https://claude.ai/artifact/Swy885GazTEzkwypSQtt39',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGHDDmyuyLXqg3Dtf8M1UmyM'},
 '03':{n:'[03] Progression, personnages et XP',doc:'https://claude.ai/artifact/5abAWv874q7rBjKpU7dYiK',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGFV73gWSB7r6mAqMVNfkXNw'},
 '04':{n:'[04] Narration, quêtes et événements',doc:'https://claude.ai/artifact/ERqDSerYe8sNNyvuxVYqU7',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGTSmiFm3Be37njvQMrk6v3M'},
 '05':{n:'[05] Gestion, ville et territoire',doc:'https://claude.ai/artifact/T7H5qBAA3LVtd7BfPMwBU6',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGB7C2ig87gyjFUTvbwSa4HY'},
 '06':{n:'[06] Technique, sauvegarde et V1',doc:'https://claude.ai/artifact/7QSaTPcPxJs3i7CpPrXGWW',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGTXzE3yq79btbyURmgHgJDz'}};
const REPO='https://github.com/Wezaem0n/jeu-fantasy';
let SU={},JR=[],suState='loading',dl=null,sf={dev:'',type:'',fil:'',q:'',rs:'',rsec:'',qa:'',jq:''},suCur=null,suEdit=false;
const safeUrl=u=>/^https:\/\//.test(String(u||''))?u:'';
const ext=(u,t)=>safeUrl(u)?`<a href="${esc(u)}" target="_blank" rel="noopener">${esc(t)}</a>`:esc(t);
const dfr=s=>{if(!s)return '—';const m=String(s).match(/^(\d{4})-(\d\d)-(\d\d)(?:T(\d\d):(\d\d))?/);if(!m)return esc(s);const M=['janv.','févr.','mars','avr.','mai','juin','juil.','août','sept.','oct.','nov.','déc.'];const d=+m[3];let r=`${d===1?'1er':d} ${M[+m[2]-1]} ${m[1]}`;if(m[4]){const x=new Date(s);if(!isNaN(x))r+=' à '+x.toLocaleTimeString('fr-FR',{hour:'2-digit',minute:'2-digit'})}return r};
const today=()=>{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`};
const items_=t=>Object.entries(SU).filter(([id,x])=>id[0]!=='_'&&x&&(!t||x.type===t)).map(([id,x])=>Object.assign({id},x));
const live=x=>x.qualite!=='remplace'&&x.qualite!=='obsolete';
const devB=v=>v?`<span class="sd sd-${esc(v)}"><i></i>${esc(DEV[v]||v)}</span>`:'';
const regB=(v,pv)=>v?`<span class="sr sr-${esc(v)}">${esc(REG[v]||v)}${pv?' · provisoire':''}</span>`:'';
const priB=v=>v&&TRI[v]?`<span class="sp sp-${esc(v)}">${esc(TS[v]==='✕'?'Écarté':TS[v]==='P'?'Patch':'V1')}</span>`:'';
const quaB=v=>v&&QUAL[v]?`<span class="sq sq-${esc(v)}">${esc(QUAL[v])}</span>`:'';
const filB=f=>f&&FILS[f]?`<span class="sf">${esc(f==='principal'?'Fil principal':'['+f+']')}</span>`:'';
function suRow(x,extra=''){return `<button class="srow" data-su="${esc(x.id)}"><span class="st-t"><b>${esc(x.titre)}</b>${x.resume?`<small>${esc(x.resume)}</small>`:''}</span><span class="st-m">${filB(x.fil)}${priB(x.prio)}${regB(x.regle,x.provisoire)}${devB(x.dev)}${extra}</span></button>`}
function emptySU(){return suState==='loading'?'<div class="empty">Chargement du suivi…</div>':suState==='off'?'<div class="empty">Le suivi est enregistré dans la base en ligne de l\'app, qui n\'est pas disponible ici. Ouvre l\'app depuis Claude pour le voir.</div>':''}
function rgAll(){const o=[];for(const s of R2.sections)for(const r of s.r)o.push({s:s.t,t:r[0],k:r[1],x:r[2]});return o}
function rgCount(){const c={valide:0,dnd:0,propose:0,adecider:0,pv:0};for(const r of rgAll()){c[RK[r.k]]++;if(r.k==='pv')c.pv++}return c}
function etat(){return SU._etat||{}}
/* ---------- Synthèse ---------- */
function renderSynthese(){
 if(suState!=='ok')return `<div class="page-h"><h2>Synthèse</h2></div>`+emptySU();
 const E=etat(),T=items_('tache').filter(live),J=items_('jalon').filter(live),D=items_('decision'),Q=items_('question').filter(x=>live(x)&&x.etat!=='tranche'),A=items_('alerte').filter(x=>x.etat!=='resolu');
 const work=[...J,...T];const dc={};for(const k of DEVO)dc[k]=work.filter(x=>x.dev===k).length;
 const attente=Q.length;
 const rc=rgCount(),rt=Object.values(rc).reduce((a,b)=>a+b,0)-rc.pv;
 const c=counts(items);
 const pri=work.filter(x=>x.rang).sort((a,b)=>a.rang-b.rang).slice(0,3);
 const dv=D.filter(x=>x.regle==='valide'&&live(x)).sort((a,b)=>String(b.date||'').localeCompare(String(a.date||''))).slice(0,4);
 const arb=Q.filter(x=>x.arbitrage).sort((a,b)=>(a.importance||3)-(b.importance||3));
 const prop=Q.filter(x=>!x.arbitrage);
 const at={};for(const a of A)(at[a.a_type]=at[a.a_type]||[]).push(a);
 const cur=J.find(x=>x.id===E.etape_id);
 let h=`<section class="hero"><div class="hero-main"><div class="eyebrow">Étape actuelle</div><h2>${esc(cur?cur.titre:E.etape||'—')}</h2><p>${esc(E.etat||'')}</p>
 <div class="hero-meta"><span>Mise à jour du suivi : <b>${dfr(E.maj)}</b></span><span>Dernière vérification des sources : <b>${dfr(E.verif)}</b></span>${E.etat_general?`<span>État général : <b>${esc(E.etat_general)}</b></span>`:''}</div></div>
 <div class="hero-side">${cur?`<button class="btn" data-su="${esc(cur.id)}">Voir le jalon</button>`:''}<a class="btn" href="#projet">Projet détaillé</a></div></section>`;
 h+=`<section class="kgrid" aria-label="Avancement réel">${[['termine','Terminés'],['encours','En cours'],['afaire','À faire'],['bloque','Bloqués'],['averifier','À vérifier']].map(([k,n])=>`<button class="kpi k-${k}" data-pf="${k}"><span class="kn">${dc[k]}</span><span class="kl">${n}</span></button>`).join('')}<button class="kpi k-attente" data-gotab="regles" data-rs2="attente"><span class="kn">${attente}</span><span class="kl">En attente de validation</span></button></section>
 <p class="hint">Jalons et tâches du suivi, comptés par avancement réel du développement (${work.length} en tout). Aucun pourcentage global n'est calculé : les trois mesures ci-dessous sont indépendantes.</p>`;
 h+=`<div class="s3">
 <section class="panel"><h3>Conception</h3><p class="pl">Règles du document de référence, relevées le ${dfr(R2.source.releve)} (révision ${esc(R2.source.rev)}).</p>${stackBar([[rc.valide,'var(--v1)','Validé'],[rc.dnd,'var(--srd)','D&D'],[rc.propose,'var(--patch)','Proposé'],[rc.adecider,'var(--wotc)','À décider']],rt)}
 <ul class="leg">${[['valide','var(--v1)'],['dnd','var(--srd)'],['propose','var(--patch)'],['adecider','var(--wotc)']].map(([k,cl])=>`<li><i class="dot" style="background:${cl}"></i>${REG[k]} <b>${rc[k]}</b></li>`).join('')}</ul><p class="hint">dont ${rc.pv} marquées « Provisoire » dans le document. <a href="#regles">Voir les règles</a></p></section>
 <section class="panel"><h3>Implémentation</h3><p class="pl">Jalons du code, d'après les PR fusionnées et les tests (Godot 4).</p>${stackBar(DEVO.map(k=>[J.filter(x=>x.dev===k).length,`var(--d-${k})`,DEV[k]]),J.length)}
 <ul class="leg">${DEVO.map(k=>`<li><i class="dot" style="background:var(--d-${k})"></i>${DEV[k]} <b>${J.filter(x=>x.dev===k).length}</b></li>`).join('')}</ul><p class="hint">${esc((SU._prs&&SU._prs.resume)||'')} <a href="#dev">Développement</a></p></section>
 <section class="panel"><h3>Contenu de la V1</h3><p class="pl">Tri du catalogue (${items.length} éléments), enregistré dans l'app.</p>${stackBar([[c.v1,'var(--v1)','V1'],[c.patch,'var(--patch)','Patch'],[c.ecarte,'var(--ecarte)','Écarté']],items.length)}
 <ul class="leg"><li><i class="dot" style="background:var(--v1)"></i>V1 <b>${c.v1}</b></li><li><i class="dot" style="background:var(--patch)"></i>Patch <b>${c.patch}</b></li><li><i class="dot" style="background:var(--ecarte)"></i>Écarté <b>${c.ecarte}</b></li><li>Non trié <b>${c.none}</b></li></ul><p class="hint">Classé V1 ne veut pas dire développé. <a href="#apercu">Catalogue</a></p></section></div>`;
 h+=`<div class="s2"><section class="panel"><div class="ph"><h3>Priorités</h3><a href="#projet">Tout le projet</a></div>${pri.length?`<ol class="prio">${pri.map(x=>`<li><button data-su="${esc(x.id)}"><span class="pn">${x.rang}</span><span class="pt"><b>${esc(x.titre)}</b><small>Importance ${esc(IMP[x.importance]||'—')}${(x.deps||[]).length?' · dépend de : '+x.deps.map(d=>esc((SU[d]&&SU[d].titre)||d)).join(', '):''}</small></span>${devB(x.dev)}</button></li>`).join('')}</ol>`:'<p class="hint">Aucune priorité définie.</p>'}</section>
 <section class="panel"><div class="ph"><h3>Décisions</h3><a href="#regles">Règles et décisions</a></div>
 ${arb.length?`<h4>À toi de trancher <span class="cnt">${arb.length}</span></h4>${arb.slice(0,4).map(x=>suRow(x)).join('')}${arb.length>4?`<a class="more" href="#regles">+ ${arb.length-4} autres</a>`:''}`:''}
 ${prop.length?`<h4>Propositions en attente <span class="cnt">${prop.length}</span></h4>${prop.slice(0,2).map(x=>suRow(x)).join('')}`:''}
 <h4>Dernières décisions validées</h4>${dv.map(x=>suRow(x,`<small class="dt">${dfr(x.date)}</small>`)).join('')||'<p class="hint">Aucune.</p>'}</section></div>`;
 h+=`<div class="s2"><section class="panel"><div class="ph"><h3>Alertes</h3><a href="#qualite">Qualité</a></div>${Object.keys(ATYPE).filter(k=>at[k]).map(k=>`<h4>${ATYPE[k]} <span class="cnt">${at[k].length}</span></h4>${at[k].slice(0,3).map(x=>suRow(x,quaB(x.qualite))).join('')}`).join('')||'<p class="hint">Aucune alerte ouverte.</p>'}</section>
 <section class="panel"><div class="ph"><h3>Activité récente</h3><a href="#qualite" data-qa="hist">Historique</a></div>${journalList(JR.slice(0,7))}</section></div>`;
 return h}
function stackBar(parts,tot){return `<div class="sbar" role="img" aria-label="${parts.map(p=>p[2]+' '+p[0]).join(', ')}">${parts.map(([n,cl,l])=>n?`<i style="width:${tot?n/tot*100:0}%;background:${cl}" title="${esc(l)} : ${n}"></i>`:'').join('')}</div>`}
function journalList(a){if(!a.length)return '<p class="hint">Aucune entrée.</p>';return `<ol class="jl">${a.map(j=>`<li><time>${dfr(j.t)}</time><div><b>${esc(j.titre||'')}</b>${j.avant||j.apres?`<small>${esc(j.avant||'—')} → ${esc(j.apres||'—')}</small>`:''}${j.source?`<small class="src">${esc(j.source)}</small>`:''}</div>${j.ref&&SU[j.ref]?`<button class="lk" data-su="${esc(j.ref)}">Ouvrir</button>`:''}</li>`).join('')}</ol>`}
/* ---------- Projet ---------- */
function renderProjet2(){
 let h=`<div class="page-h"><h2>Projet</h2><p>Jalons, tâches et priorités. Le statut affiché est l'avancement réel : il ne passe à « Terminé » que sur preuve (PR fusionnée, tests).</p></div>`;
 if(suState!=='ok')return h+emptySU()+`<h3 class="sec">Étapes du projet (vue d'origine)</h3>`+renderProjet();
 const all=[...items_('jalon'),...items_('tache')];
 const fl=all.filter(x=>(!sf.dev||x.dev===sf.dev)&&(!sf.fil||x.fil===sf.fil)&&(!sf.q||norm(x.titre+' '+(x.resume||'')).includes(norm(sf.q))));
 h+=`<div class="tools"><input class="search" id="sq" type="search" placeholder="Chercher un jalon ou une tâche" value="${esc(sf.q)}" aria-label="Recherche"></div>`;
 h+=chipsSF('Avancement','dev',[{v:'',n:'Tous',c:all.length},...DEVO.map(k=>({v:k,n:DEV[k],c:all.filter(x=>x.dev===k).length}))]);
 h+=chipsSF('Fil','fil',[{v:'',n:'Tous'},...Object.keys(FILS).filter(f=>all.some(x=>x.fil===f)).map(f=>({v:f,n:f==='principal'?'Principal':'['+f+']',c:all.filter(x=>x.fil===f).length}))]);
 const J=fl.filter(x=>x.type==='jalon').sort((a,b)=>(a.ordre||99)-(b.ordre||99)),T=fl.filter(x=>x.type==='tache').sort((a,b)=>(a.rang||99)-(b.rang||99)||DEVO.indexOf(a.dev)-DEVO.indexOf(b.dev));
 h+=`<section class="panel"><div class="ph"><h3>Jalons</h3><span class="cnt">${J.length}</span></div>${J.map(x=>suRow(x)).join('')||'<p class="hint">Aucun jalon pour ces filtres.</p>'}</section>`;
 h+=`<section class="panel"><div class="ph"><h3>Tâches</h3><span class="cnt">${T.length}</span>${db?'<button class="btn" data-newsu="tache">Nouvelle tâche</button>':''}</div>${T.map(x=>suRow(x,x.rang?`<span class="rk">Priorité ${x.rang}</span>`:'')).join('')||'<p class="hint">Aucune tâche pour ces filtres.</p>'}</section>`;
 h+=`<details class="panel arch"><summary><b>Étapes du projet</b> · vue d'origine conservée (liste du 30 novembre complétée jusqu'au 14 décembre)</summary>${renderProjet()}</details>`;
 return h}
function chipsSF(label,key,opts){return `<div class="flabel">${label}</div><div class="chips">${opts.map(o=>`<button class="chip" data-sf="${key}" data-v="${esc(o.v)}" aria-pressed="${sf[key]===o.v}">${esc(o.n)}${o.c!=null?`<small>${o.c}</small>`:''}</button>`).join('')}</div>`}
/* ---------- Règles et décisions ---------- */
function renderRegles2(){
 const rc=rgCount(),rt=rc.valide+rc.dnd+rc.propose+rc.adecider,src=R2.source;
 let h=`<div class="page-h"><h2>Règles et décisions</h2><p>La référence est le document <a href="${esc(src.url)}" target="_blank" rel="noopener">Règles du jeu</a> : il fait foi. Cette page en montre un relevé daté ; en cas d'écart, c'est le document qui compte.</p></div>`;
 h+=`<section class="panel ref"><div class="ph"><h3>Référence des règles</h3><span class="hint">Relevé du ${dfr(src.releve)}, révision ${esc(src.rev)} du document · ${rt} règles</span></div>${stackBar([[rc.valide,'var(--v1)','Validé'],[rc.dnd,'var(--srd)','D&D'],[rc.propose,'var(--patch)','Proposé'],[rc.adecider,'var(--wotc)','À décider']],rt)}
 <p class="leg2">${Object.keys(REG).map(k=>`<span class="sr sr-${k}">${REG[k]} ${rc[k]}</span>`).join(' ')} <span class="hint">· ${rc.pv} règles portent « Provisoire » dans le document : affichées en Proposé avec la mention provisoire, en attendant ton arbitrage (voir Qualité).</span></p>
 <p class="hint">Validé : décidé par Alexandre. D&D : règle de D&D appliquée par défaut. Proposé : recommandation en attente de ta réponse. À décider : pas encore tranché, aucun contenu ne doit en dépendre. Un statut de règle ne dit rien de l'implémentation.</p></section>`;
 if(suState==='ok'){
  const D=items_('decision'),Q=items_('question');
  const qa=Q.filter(x=>live(x)&&x.etat!=='tranche'&&x.arbitrage),qp=Q.filter(x=>live(x)&&x.etat!=='tranche'&&!x.arbitrage);
  h+=`<div class="s2"><section class="panel"><div class="ph"><h3>Questions à trancher</h3><span class="cnt">${qa.length}</span></div>${qa.map(x=>suRow(x)).join('')||'<p class="hint">Aucune.</p>'}${qp.length?`<h4>Propositions en attente</h4>${qp.map(x=>suRow(x)).join('')}`:''}</section>
  <section class="panel"><div class="ph"><h3>Décisions enregistrées</h3><span class="cnt">${D.length}</span>${db?'<button class="btn" data-newsu="decision">Enregistrer une décision</button>':''}</div>${D.sort((a,b)=>String(b.date||'').localeCompare(String(a.date||''))).map(x=>suRow(x,`<small class="dt">${dfr(x.date)}</small>${x.qualite==='remplace'?quaB('remplace'):''}`)).join('')||'<p class="hint">Aucune.</p>'}</section></div>`;
 }else h+=emptySU();
 const secs=R2.sections;
 h+=`<div class="tools" id="rg-top"><input class="search" id="rq" type="search" placeholder="Chercher dans les règles" value="${esc(sf.rq||'')}" aria-label="Recherche dans les règles"></div>`;
 h+=chipsSF('Statut','rs',[{v:'',n:'Tous',c:rt},...Object.keys(REG).map(k=>({v:k,n:REG[k],c:rc[k]})),{v:'pv',n:'Provisoire',c:rc.pv}]);
 h+=`<nav class="rg-toc" aria-label="Parties des règles">${secs.map((s,i)=>`<a href="#regles" data-rg="${i}">${esc(s.t)}</a>`).join('')}<a href="#regles" data-rg="test">Test du garde-fou</a><a href="#regles" data-rg="q">Questions tranchées</a><a href="#regles" data-rg="liens">Liens avec les fils</a><a href="#regles" data-rg="arch">Ancienne copie</a></nav>`;
 const q=norm(sf.rq||'');let shown=0;
 h+=secs.map((s,i)=>{const rr=s.r.filter(r=>(!sf.rs||(sf.rs==='pv'?r[1]==='pv':RK[r[1]]===sf.rs))&&(!q||norm(r[0]+' '+r[2]).includes(q)));shown+=rr.length;if(!rr.length)return '';return `<section class="panel rg-sec" id="rg-${i}"><div class="ph"><h3>${esc(s.t)}</h3><span class="cnt">${rr.length}</span></div><table class="stack"><thead><tr><th>Règle</th><th>Statut</th></tr></thead><tbody>${rr.map(r=>`<tr><td>${esc(r[0])}</td><td>${regB(RK[r[1]],r[1]==='pv')}${r[2]?`<small class="rq">${esc(r[2])}</small>`:''}</td></tr>`).join('')}</tbody></table></section>`}).join('');
 if(!shown)h+='<div class="empty">Aucune règle ne correspond.</div>';
 h+=`<section class="panel" id="rg-test"><h3>Le test du garde-fou</h3><p class="pl">Avant d'ajouter un contenu au catalogue, on répond à ces 7 questions (document de référence).</p><ol>${(R2.test||[]).map(x=>`<li>${esc(x)}</li>`).join('')}</ol></section>`;
 h+=`<section class="panel" id="rg-q"><h3>Questions tranchées</h3><p class="pl">Rubrique « Questions encore ouvertes » du document : toutes ont une réponse.</p><ol>${(R2.q||[]).map(x=>`<li>${esc(x)}</li>`).join('')}</ol></section>`;
 h+=`<section class="panel" id="rg-liens"><h3>Liens avec les autres fils</h3><div class="scroll"><table class="stack"><thead><tr><th>Fil</th><th>Ce qu'il décide</th><th>Ce qu'il doit respecter</th><th>Point à accorder</th></tr></thead><tbody>${(R2.liens||[]).map(l=>`<tr>${l.map(c=>`<td>${esc(c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div><h4>Fils du projet</h4><ul class="fils">${Object.entries(FILS).map(([k,f])=>`<li><b>${esc(f.n)}</b> ${f.th?ext(f.th,'Ouvrir la discussion'):''}${f.doc?' · '+ext(f.doc,'Document du fil'):''}</li>`).join('')}</ul></section>`;
 h+=`<details class="panel arch" id="rg-arch"><summary><b>Ancienne copie des règles dans l'app</b> · copie du ${esc(RG.maj)}, 213 règles, remplacée le 14 décembre 2026 par le relevé ci-dessus</summary>${renderRegles()}</details>`;
 return h}
/* ---------- Développement ---------- */
function renderDev(){
 let h=`<div class="page-h"><h2>Développement</h2><p>Implémentation Godot 4 dans le dépôt ${ext(REPO,'Wezaem0n/jeu-fantasy')}. Seules les PR fusionnées et les tests comptent comme preuve.</p></div>`;
 if(suState!=='ok')return h+emptySU();
 const P=SU._prs||{},L=(P.liste||[]).slice().sort((a,b)=>b.n-a.n);
 const J=items_('jalon').filter(x=>x.fil==='06'||x.dev).sort((a,b)=>(a.ordre||99)-(b.ordre||99));
 const T=items_('tache').filter(x=>x.fil==='06').sort((a,b)=>DEVO.indexOf(a.dev)-DEVO.indexOf(b.dev));
 h+=`<section class="kgrid">${[['PR fusionnées',L.filter(p=>p.fusion).length],['Tests verts (dernier relevé)',P.tests||'—'],['Dernière fusion',P.derniere?dfr(P.derniere):'—'],['Branche principale',P.branche||'main']].map(([l,v])=>`<div class="kpi"><span class="kn sm">${esc(v)}</span><span class="kl">${l}</span></div>`).join('')}</section><p class="hint">${esc(P.note||'')}</p>`;
 h+=`<div class="s2"><section class="panel"><div class="ph"><h3>Jalons de l'implémentation</h3></div>${J.map(x=>suRow(x)).join('')}</section><section class="panel"><div class="ph"><h3>Tâches techniques [06]</h3></div>${T.map(x=>suRow(x)).join('')||'<p class="hint">Aucune.</p>'}</section></div>`;
 h+=`<section class="panel"><div class="ph"><h3>Pull requests</h3><span class="cnt">${L.length}</span></div><div class="scroll"><table class="stack"><thead><tr><th>PR</th><th>Sujet</th><th>Fusion</th></tr></thead><tbody>${L.map(p=>`<tr><td>${ext(REPO+'/pull/'+p.n,'#'+p.n)}</td><td>${esc(p.t)}</td><td>${p.fusion?dfr(p.fusion):'non fusionnée'}</td></tr>`).join('')}</tbody></table></div><p class="hint">Liste relevée sur GitHub le ${dfr(P.releve)}.</p></section>`;
 return h}
/* ---------- Historique et qualité ---------- */
function dupCandidates(){const by={},out=[];const key=s=>norm(s).replace(/\(.*?\)/g,'').replace(/[^a-z0-9]+/g,' ').trim();
 for(const i of items){const k=key(i.nom);(by[k]=by[k]||[]).push(i)}
 for(const [k,a] of Object.entries(by))if(a.length>1&&new Set(a.map(i=>i.cat)).size<a.length)out.push({k,a,why:'même nom dans la même catégorie'});
 const cats={};for(const i of items)(cats[i.cat]=cats[i.cat]||[]).push(i);
 for(const a of Object.values(cats)){const ks=a.map(i=>[key(i.nom),i]);for(const [k1,i1] of ks)for(const [k2,i2] of ks){if(i1.id<i2.id&&k1.length>=4&&k2.length>k1.length&&(k2.startsWith(k1+' ')||k2.startsWith(k1.slice(0,-1))&&Math.abs(k2.length-k1.length)<=3))out.push({k:k1,a:[i1,i2],why:'noms très proches dans la même catégorie'})}}
 return out}
function renderQualite(){
 const tabs=[['alertes','Alertes et contradictions'],['classement','Classement des données'],['doublons','Doublons possibles'],['hist','Historique'],['methode','Méthode de mise à jour'],['sauvegarde','Sauvegarde et persistance']];
 const qa=sf.qa||'alertes';
 let h=`<div class="page-h"><h2>Historique et qualité</h2><p>Ce qui a changé, ce qui est ancien, ce qui se contredit et ce qui attend une validation. Rien n'est supprimé : une information remplacée reste liée à celle qui la remplace.</p></div><div class="chips" role="tablist">${tabs.map(([k,n])=>`<button class="chip" data-sf="qa" data-v="${k}" aria-pressed="${qa===k}">${n}</button>`).join('')}</div>`;
 if(qa==='doublons'){const d=dupCandidates();return h+`<section class="panel"><div class="ph"><h3>Doublons possibles du catalogue</h3><span class="cnt">${d.length}</span></div><p class="pl">Détection automatique sur les noms. Rien n'est fusionné ni supprimé : à vérifier un par un.</p>${d.map(x=>`<div class="dup"><span class="hint">${esc(x.why)}</span>${x.a.map(i=>`<button class="mchip" data-open="${esc(i.id)}">${esc(i.nom)} <small>${esc((CAT[i.cat]||{n:i.cat}).n)}</small></button>`).join('')}</div>`).join('')||'<p class="hint">Aucun.</p>'}</section>`}
 if(qa==='methode')return h+methodeHTML();
 if(qa==='sauvegarde')return h+sauvegardeHTML();
 if(suState!=='ok')return h+emptySU();
 if(qa==='hist'){const jq=norm(sf.jq||'');const a=JR.filter(j=>!jq||norm([j.titre,j.avant,j.apres,j.source].join(' ')).includes(jq));return h+`<div class="tools"><input class="search" id="jq" type="search" placeholder="Chercher dans l'historique" value="${esc(sf.jq||'')}" aria-label="Recherche dans l'historique"></div><section class="panel"><div class="ph"><h3>Historique des modifications</h3><span class="cnt">${a.length}</span></div>${journalList(a)}</section>`}
 if(qa==='classement'){const all=items_();return h+`<section class="panel"><h3>Classement des informations du suivi</h3><div class="qgrid">${Object.keys(QUAL).map(k=>{const a=all.filter(x=>x.qualite===k);return `<div><div class="ph"><h4>${quaB(k)}</h4><span class="cnt">${a.length}</span></div>${a.map(x=>suRow(x)).join('')}</div>`}).join('')}</div></section>`}
 const A=items_('alerte').sort((a,b)=>(a.etat==='resolu')-(b.etat==='resolu')||(a.importance||3)-(b.importance||3));
 return h+`<section class="panel"><div class="ph"><h3>Alertes et contradictions</h3><span class="cnt">${A.filter(x=>x.etat!=='resolu').length} ouvertes</span></div>${A.map(x=>suRow(x,`${x.etat==='resolu'?'<span class="sq sq-verifie">Traitée</span>':quaB(x.qualite)}<span class="sf">${esc(ATYPE[x.a_type]||'')}</span>`)).join('')}</section>`}
const TRANSMIT=`Élément : <identifiant ou nom exact>
Changement obtenu : <ce qui a réellement changé>
Statut : <système (priorité / règle / avancement)> <avant> → <après>
Décision : <texte court> · niveau : Validé / D&D / Proposé / À décider
Source et date : <fil, document, PR ou message d'Alexandre> · <AAAA-MM-JJ>
Conséquences : <éléments touchés ou « aucune »>
Reste à valider : <contradiction ou validation attendue, ou « rien »>`;
function methodeHTML(){return `<section class="panel"><h3>Format de transmission depuis les fils</h3><p class="pl">À coller dans le fil principal seulement s'il y a un changement utile. 7 lignes, 10 au plus. Pas de résumé s'il n'y a rien à transmettre.</p><pre id="tx">${esc(TRANSMIT)}</pre><button class="btn" data-copyid="tx">Copier le format</button></section>
<section class="panel"><h3>Mettre à jour le suivi sans tout relire</h3><ol class="steps2">
<li><b>Une donnée, un document.</b> Chaque jalon, tâche, décision, question ou alerte est un document de la collection <code>suivi</code> avec un identifiant stable. La Synthèse, le Projet, les Règles et décisions, le Développement et la Qualité lisent tous ces mêmes documents : il n'y a pas de copie.</li>
<li><b>Modifier.</b> Dans l'app : ouvrir l'élément, « Modifier », enregistrer. Pour Claude : un seul <code>db_write</code> (merge) sur <code>suivi/&lt;id&gt;</code>, plus une entrée <code>journal/&lt;id&gt;</code>. Pas de republication de la page.</li>
<li><b>Historique.</b> Chaque modification ajoute une entrée courte dans <code>journal</code> : élément, avant, après, source, date.</li>
<li><b>Remplacer sans effacer.</b> Une décision remplacée garde son document, passe en « Remplacé par une autre version » et pointe vers la nouvelle (<code>remplace_par</code>) ; la nouvelle pointe vers l'ancienne (<code>remplace</code>).</li>
<li><b>Contradiction.</b> Créer une alerte de type contradiction avec les deux informations, leurs sources et leurs dates ; si aucune source ne remplace l'autre, qualité « À arbitrer ». Claude ne tranche pas.</li>
<li><b>Dépendances.</b> Le champ <code>deps</code> liste les identifiants dont l'élément dépend ; la fiche montre aussi ce qui en dépend.</li>
<li><b>Code de l'app.</b> Seulement pour changer l'interface : modifier le fichier concerné (<code>js/app.js</code>, <code>css/app.css</code>) par remplacement ciblé, sans relire les données (<code>data/*.json</code>). Les tris et fiches restent dans la base.</li>
<li><b>Règles.</b> Le document Règles du jeu fait foi. Le relevé <code>data/regles.json</code> se refait seulement quand le document change, avec sa révision et sa date.</li></ol></section>`}
function sauvegardeHTML(){return `<section class="panel"><h3>Où sont les données</h3><table class="stack"><thead><tr><th>Donnée</th><th>Stockage</th><th>Conservée</th></tr></thead><tbody>
<tr><td>Interface (code)</td><td>Fichiers de l'artifact : <code>index.html</code>, <code>css/app.css</code>, <code>js/app.js</code>. Chaque publication crée une version.</td><td>Oui, par version</td></tr>
<tr><td>Catalogue de départ, relevé des règles</td><td>Fichiers <code>data/catalogue.json</code>, <code>data/regles.json</code> (et l'ancienne copie <code>data/regles-copie-7dec.json</code>)</td><td>Oui, par version</td></tr>
<tr><td>Tri V1 / Patch / Écarté</td><td>Base de l'app, collection <code>tri</code></td><td>Oui, partagée entre appareils</td></tr>
<tr><td>Fiches de l'Atelier</td><td>Base de l'app, collection <code>fiches</code></td><td>Oui, partagée entre appareils</td></tr>
<tr><td>Suivi (jalons, tâches, décisions, questions, alertes) et historique</td><td>Base de l'app, collections <code>suivi</code> et <code>journal</code></td><td>Oui, partagée entre appareils</td></tr>
<tr><td>Filtres et affichage</td><td>Ce navigateur seulement (copie locale)</td><td>Sur cet appareil</td></tr></tbody></table>
<p class="hint">La base est commune à tous ceux qui peuvent ouvrir l'app (aujourd'hui toi seul). Publier une nouvelle version de la page ne touche pas la base ; revenir à une ancienne version ne restaure pas les données : il faut un export.</p></section>
<section class="panel"><h3>Exporter une sauvegarde complète</h3><p class="pl">Un fichier JSON avec le tri, les fiches, le suivi et l'historique, lus dans la base au moment de l'export.</p><p><button class="btn primary" id="exp"${db?'':' disabled'}>Exporter une sauvegarde</button> <button class="btn" id="expc"${db?'':' disabled'}>Copier la sauvegarde</button></p><p class="hint" id="exps">${db?'':'Base indisponible ici.'}</p></section>
<section class="panel"><h3>Avant une mise à jour risquée</h3><ol><li>Exporter une sauvegarde complète.</li><li>Noter la version de la page (elle reste dans l'historique des versions).</li><li>Ne jamais supprimer les documents <code>tri/_plan_v1b</code> et <code>fiches/_seed</code> : sans eux, l'app relancerait un tri ou des fiches automatiques.</li><li>Garder la capacité de base de données dans la déclaration de l'app.</li></ol></section>`}
async function exportAll(copy){const s=$('exps');if(!db){return}try{s.textContent='Lecture de la base…';const out={app:'Projet jeu vidéo',exporte_le:new Date().toISOString(),collections:{}};for(const c of ['tri','fiches','suivi','journal']){const snap=await db.collection(c).get();out.collections[c]=Object.fromEntries(snap.docs.map(d=>[d.id,d.data()]))}const n=Object.values(out.collections).reduce((a,c)=>a+Object.keys(c).length,0);const txt=JSON.stringify(out);
 if(copy){await navigator.clipboard.writeText(txt);s.textContent=`${n} documents copiés (${Math.round(txt.length/1024)} Ko).`;return}
 dl=dl||await claude.use('downloads');if(!dl){s.textContent='Téléchargement indisponible ici : utilise « Copier la sauvegarde ».';return}await dl.save({filename:`suivi-jeu-sauvegarde-${today()}.json`,data:txt});s.textContent=`Sauvegarde proposée : ${n} documents (${Math.round(txt.length/1024)} Ko).`}catch(e){s.textContent='Export interrompu : '+(e&&(e.message||e.code)||e)}}
/* ---------- Fiche d'un élément du suivi ---------- */
const deps_of=id=>items_().filter(x=>(x.deps||[]).includes(id));
function openSU(id,edit){const x=SU[id];if(!x)return;suCur=id;suEdit=!!edit;cur=null;const dr=$('drawer');
 const li=(l,v)=>v?`<dt>${l}</dt><dd>${v}</dd>`:'';
 const lk=i=>SU[i]?`<button class="lk" data-su="${esc(i)}">${esc(SU[i].titre)}</button>`:esc(i);
 let b=`<dl>${li('Type',esc(TYPEN[x.type]||x.type))}${li('Identifiant',`<code>${esc(id)}</code>`)}${li('Fil',x.fil&&FILS[x.fil]?ext(FILS[x.fil].th,FILS[x.fil].n):'')}${li('Priorité du contenu',priB(x.prio))}${li('Statut de la règle',regB(x.regle,x.provisoire))}${li('Avancement réel',devB(x.dev))}${li('Qualité',quaB(x.qualite))}${li('Importance',esc(IMP[x.importance]||''))}${li('Date de décision',x.date?dfr(x.date):'')}${li('Modifié le',x.maj?dfr(x.maj):'')}${li('Vérifié le',x.verif?dfr(x.verif):'')}${li('Source',x.source?(x.url?ext(x.url,x.source):esc(x.source)):'<span class="warn">Source inconnue</span>')}</dl>`;
 if(x.detail)b+=`<p class="dtx">${esc(x.detail)}</p>`;
 if(x.infos&&x.infos.length)b+=`<h3 class="sec">Informations en présence</h3>${x.infos.map((f,i)=>`<div class="info"><b>${String.fromCharCode(65+i)}.</b> ${esc(f.texte)}<small>${esc(f.source||'')}${f.date?' · '+dfr(f.date):''}</small></div>`).join('')}${x.resolution?`<p class="hint">${esc(x.resolution)}</p>`:''}`;
 if(x.preuves&&x.preuves.length)b+=`<h3 class="sec">Preuves</h3><ul>${x.preuves.map(p=>`<li>${ext(p.url,p.l)}</li>`).join('')}</ul>`;
 const dp=deps_of(id);if((x.deps||[]).length||dp.length)b+=`<h3 class="sec">Dépendances</h3>${(x.deps||[]).length?`<p>Dépend de : ${x.deps.map(lk).join(', ')}</p>`:''}${dp.length?`<p>Impacte : ${dp.map(d=>lk(d.id)).join(', ')}</p>`:''}`;
 if(x.remplace||x.remplace_par)b+=`<h3 class="sec">Versions</h3>${x.remplace?`<p>Remplace : ${lk(x.remplace)}</p>`:''}${x.remplace_par?`<p>Remplacé par : ${lk(x.remplace_par)}</p>`:''}`;
 if(x.lien)b+=`<p><a class="btn" href="#${esc(x.lien)}">Voir la rubrique détaillée</a></p>`;
 const hj=JR.filter(j=>j.ref===id);if(hj.length)b+=`<h3 class="sec">Historique</h3>${journalList(hj)}`;
 if(suEdit)b=editForm(id,x);
 dr.innerHTML=`<div class="dh"><div class="x"><span class="hint" style="color:inherit;opacity:.8">${esc(TYPEN[x.type]||'')}</span><span>${db&&!suEdit?'<button id="suedit">Modifier</button> ':''}<button id="close" aria-label="Fermer">✕</button></span></div><h2 id="dtitle">${esc(x.titre)}</h2>${x.resume?`<div class="alt">${esc(x.resume)}</div>`:''}</div><div class="db">${b}</div>`;
 document.body.classList.add('open');setTimeout(()=>{const f=dr.querySelector(suEdit?'#fe-titre':'#close');f&&f.focus()},50)}
const opt=(o,v,blank=true)=>(blank?'<option value="">—</option>':'')+Object.entries(o).map(([k,n])=>`<option value="${k}"${v===k?' selected':''}>${esc(n)}</option>`).join('');
function editForm(id,x){return `<form id="sufrm" data-id="${esc(id)}" class="sform">
<div class="fld wide"><label for="fe-titre">Titre</label><input id="fe-titre" name="titre" value="${esc(x.titre||'')}" required></div>
<div class="fld wide"><label for="fe-resume">Résumé (une ligne)</label><input id="fe-resume" name="resume" value="${esc(x.resume||'')}"></div>
<div class="fgrid"><div class="fld"><label>Avancement réel</label><select name="dev">${opt(DEV,x.dev)}</select></div>
<div class="fld"><label>Statut de la règle</label><select name="regle">${opt(REG,x.regle)}</select></div>
<div class="fld"><label>Priorité du contenu</label><select name="prio">${opt(TRI,x.prio)}</select></div>
<div class="fld"><label>Qualité</label><select name="qualite">${opt(QUAL,x.qualite)}</select></div>
<div class="fld"><label>Importance</label><select name="importance">${opt(IMP,String(x.importance||''))}</select></div>
<div class="fld"><label>Rang de priorité (1 à 3)</label><input name="rang" type="number" min="0" max="9" value="${esc(x.rang||'')}"></div>
<div class="fld"><label>Fil</label><select name="fil">${opt(Object.fromEntries(Object.entries(FILS).map(([k,f])=>[k,f.n])),x.fil)}</select></div>
<div class="fld"><label>Date de décision</label><input name="date" type="date" value="${esc(x.date||'')}"></div>
${x.type==='question'||x.type==='alerte'?`<div class="fld"><label>État</label><select name="etat">${opt(x.type==='alerte'?{ouvert:'Ouverte',resolu:'Traitée'}:{ouvert:'En attente',tranche:'Tranchée'},x.etat||'ouvert',false)}</select></div>`:''}</div>
<div class="fld wide"><label>Source</label><input name="source" value="${esc(x.source||'')}" placeholder="Fil, document, PR ou message d'Alexandre"></div>
<div class="fld wide"><label>Lien de la source (https)</label><input name="url" value="${esc(x.url||'')}"></div>
<div class="fld wide"><label>Dépend de (identifiants séparés par des virgules)</label><input name="deps" value="${esc((x.deps||[]).join(', '))}"></div>
<div class="fld wide"><label>Remplacé par (identifiant)</label><input name="remplace_par" value="${esc(x.remplace_par||'')}"></div>
<div class="fld wide"><label>Détail</label><textarea name="detail" rows="4">${esc(x.detail||'')}</textarea></div>
<label class="ckl"><input type="checkbox" name="verif_auj"> Sources vérifiées aujourd'hui</label>
<p class="fact2"><button class="btn primary" type="submit">Enregistrer</button> <button class="btn" type="button" id="sucancel">Annuler</button></p><p class="hint" id="sumsg">Seul cet élément est réécrit, avec une entrée dans l'historique.</p></form>`}
const FL={titre:'titre',resume:'résumé',dev:'avancement',regle:'statut de règle',prio:'priorité',qualite:'qualité',importance:'importance',rang:'rang',fil:'fil',date:'date',etat:'état',source:'source',url:'lien',deps:'dépendances',remplace_par:'remplacé par',detail:'détail'};
const VL=(k,v)=>k==='dev'?DEV[v]:k==='regle'?REG[v]:k==='prio'?TRI[v]:k==='qualite'?QUAL[v]:k==='importance'?IMP[v]:Array.isArray(v)?v.join(', '):v;
async function saveSU(f){const id=f.dataset.id,old=SU[id]||{},fd=new FormData(f),nx={};const msg=$('sumsg');
 for(const k of Object.keys(FL)){if(!fd.has(k))continue;let v=String(fd.get(k)).trim();if(k==='deps')v=v?v.split(/[,\s]+/).filter(Boolean):[];else if(k==='importance'||k==='rang')v=v?+v:'';if(k==='url'&&v&&!safeUrl(v)){msg.textContent='Le lien doit commencer par https://';return}nx[k]=v}
 const ch=Object.keys(nx).filter(k=>JSON.stringify(nx[k]??'')!==JSON.stringify(old[k]??''));
 if(fd.get('verif_auj'))nx.verif=today();
 if(!ch.length&&!nx.verif){suEdit=false;openSU(id);return}
 nx.maj=new Date().toISOString();
 try{msg.textContent='Enregistrement…';await db.collection('suivi').doc(id).set(Object.assign({},old,nx,{type:old.type||f.dataset.type}));
  if(nx.remplace_par&&nx.remplace_par!==old.remplace_par&&SU[nx.remplace_par])await db.collection('suivi').doc(nx.remplace_par).update({remplace:id});
  const jid='j'+Date.now().toString(36)+Math.random().toString(36).slice(2,5);
  const main=ch.filter(k=>['dev','regle','prio','qualite','etat'].includes(k));
  await db.collection('journal').doc(jid).set({t:nx.maj,ref:id,titre:(old.titre?'':'Création : ')+(nx.titre||old.titre)+(ch.length?' · '+ch.map(k=>FL[k]).join(', '):' · vérifié'),avant:main.map(k=>VL(k,old[k])||'—').join(' / '),apres:main.map(k=>VL(k,nx[k])||'—').join(' / '),source:nx.source||old.source||'',par:'app'});
  await db.collection('suivi').doc('_etat').set(Object.assign({},SU._etat||{},{maj:nx.maj}));
  suEdit=false;msg.textContent='Enregistré.'}catch(e){msg.textContent='Échec de l\'enregistrement ('+(e&&e.code||e)+').'}}
function newSU(type){const n=items_(type).length+1;const pre={tache:'T',decision:'D',question:'Q',alerte:'A',jalon:'J'}[type];let id;do{id=`${pre}-${today().slice(5).replace('-','')}-${Math.random().toString(36).slice(2,5)}`}while(SU[id]);SU[id]={type,titre:'',qualite:'nonverifie',etat:'ouvert',date:type==='decision'?today():'',_new:1};openSU(id,true);const f=$('sufrm');if(f)f.dataset.type=type}
function startSuiviSync(){suState='loading';const timer=setTimeout(()=>{if(suState==='loading'){suState='off';rerenderKeepFocus()}},10000);
 db.collection('suivi').onSnapshot(s=>{clearTimeout(timer);const n={};for(const d of s.docs)n[d.id]=d.data();for(const [k,v] of Object.entries(SU))if(v&&v._new&&!n[k])n[k]=v;SU=n;suState='ok';refreshSU()},e=>{clearTimeout(timer);suState='off';rerenderKeepFocus()});
 db.collection('journal').orderBy('t','desc').limit(300).onSnapshot(s=>{JR=s.docs.map(d=>Object.assign({id:d.id},d.data()));refreshSU()},()=>{})}
function refreshSU(){if(SUTABS.includes(st.tab)){const a=document.activeElement;if(!(a&&a.closest&&a.closest('#sufrm')))rerenderKeepFocus()}if(suCur&&!suEdit&&document.body.classList.contains('open'))openSU(suCur)}
const SUTABS=['synthese','projet','regles','dev','qualite'];
document.addEventListener('click',e=>{const t=e.target.closest('button,a');if(!t)return;
 if(t.dataset.su){e.preventDefault();openSU(t.dataset.su);return}
 if(t.id==='suedit'){openSU(suCur,true);return}
 if(t.id==='sucancel'){const x=SU[suCur];if(x&&x._new){delete SU[suCur];closeItem()}else openSU(suCur);return}
 if(t.id==='close'||t.closest('#close')){suCur=null;suEdit=false}
 if(t.dataset.newsu){newSU(t.dataset.newsu);return}
 if(t.dataset.sf){const k=t.dataset.sf;sf[k]=sf[k]===t.dataset.v&&k!=='qa'?'':t.dataset.v;rerenderKeepFocus();return}
 if(t.dataset.pf!=null){sf.dev=t.dataset.pf;sf.fil='';location.hash='projet';if(st.tab==='projet')render();return}
 if(t.dataset.gotab){sf.rs='';location.hash=t.dataset.gotab;return}
 if(t.dataset.qa){sf.qa=t.dataset.qa;if(st.tab==='qualite')render()}
 if(t.dataset.copyid){const el=$(t.dataset.copyid);if(el&&navigator.clipboard)navigator.clipboard.writeText(el.textContent).then(()=>{t.textContent='Copié'},()=>{t.textContent='Copie refusée'});return}
 if(t.id==='exp'){exportAll(false);return}if(t.id==='expc'){exportAll(true);return}});
document.addEventListener('submit',e=>{if(e.target.id==='sufrm'){e.preventDefault();saveSU(e.target)}});
document.addEventListener('input',e=>{const id=e.target.id;if(id==='sq'){sf.q=e.target.value;rerenderKeepFocus()}else if(id==='rq'){sf.rq=e.target.value;rerenderKeepFocus()}else if(id==='jq'){sf.jq=e.target.value;rerenderKeepFocus()}});
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&suCur&&document.body.classList.contains('open')){suCur=null;suEdit=false;closeItem()}});
$('scrim').addEventListener('click',()=>{suCur=null;suEdit=false});
