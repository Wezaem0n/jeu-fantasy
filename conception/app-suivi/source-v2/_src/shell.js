/* ===== Coquille de la refonte : navigation à 7 rubriques ===== */
const CATTABS=['apercu',...CATS.map(c=>c.k)];
function header(){
 const c=counts(items),tot=items.length,t=st.tab,inCat=CATTABS.includes(t);
 if(t==='regles'){const r=rgCount(),n=r.valide+r.dnd+r.propose+r.adecider;$('gbar').innerHTML=[['valide','var(--v1)'],['dnd','var(--srd)'],['propose','var(--patch)'],['adecider','var(--wotc)']].map(([k,cl])=>`<i style="width:${n?r[k]/n*100:0}%;background:${cl}"></i>`).join('');$('glegend').innerHTML=Object.keys(REG).map(k=>`<span>${REG[k]} <b>${r[k]}</b></span>`).join('')+`<span>Relevé du ${dfr(R2.source.releve)}</span>`}
 else if(inCat||t==='fiches'){$('gbar').innerHTML=barHTML(c,tot);$('glegend').innerHTML=['v1','patch','ecarte'].map(k=>`<span><i class="dot" style="background:var(--${k})"></i>${TRI[k]} <b>${c[k]}</b></span>`).join('')+`<span>Non trié <b>${c.none}</b> sur ${tot}</span>`}
 else{const E=SU._etat||{};$('gbar').innerHTML='';$('glegend').innerHTML=suState==='ok'?`<span>Suivi mis à jour le <b>${dfr(E.maj)}</b></span><span>Sources vérifiées le <b>${dfr(E.verif)}</b></span>`:''}
 $('gbar').style.display=$('gbar').innerHTML?'':'none';
 const tabs=[{k:'synthese',n:'Synthèse'},{k:'projet',n:'Projet'},{k:'regles',n:'Règles et décisions'},{k:'apercu',n:'Catalogue',on:inCat},{k:'fiches',n:'Atelier'},{k:'dev',n:'Développement'},{k:'qualite',n:'Historique et qualité'}];
 $('nav').innerHTML=tabs.map(x=>`<a href="#${x.k}" ${(x.on||t===x.k)?'aria-current="page"':''}>${x.n}</a>`).join('');
}
function render(){
 header();const m=$('main'),t=st.tab;
 FSET=new Set(Object.values(F).map(f=>f.from));
 m.innerHTML=t==='synthese'?renderSynthese():t==='projet'?renderProjet2():t==='regles'?renderRegles2():t==='dev'?renderDev():t==='qualite'?renderQualite():edOpen()?(t==='fiches'?'':subnav())+renderFicheEditor():t==='fiches'?renderAtelier():subnav()+(t==='apercu'?renderOverview():renderCat(t));
 if(t==='projet')installBtn();
}
function route(){
 const h=location.hash.slice(1);
 const ok=[...SUTABS,'fiches',...CATTABS];
 const t=ok.includes(h)?h:'synthese';
 if(t!==st.tab){st.tab=t;st.sub='';st.biome='';st.lic='';st.t='*';st.q='';st.fiche='';window.scrollTo(0,0)}
 render();
}
