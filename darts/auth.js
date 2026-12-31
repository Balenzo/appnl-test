const sb = window.supabase?.createClient('https://yqrmubeihisuasgnvahn.supabase.co','sb_publishable_vxx5T3477wTrysXB2P7Srg_AAgsCASD');
const SUPPORT_ADMIN_PROFILE_ID = 'b1ab4737-e248-4c7f-9f7d-382d001853f1';
let authMode='login', recovery=false;
const returnUrl=()=>location.origin+location.pathname;
function authRefresh(){if(location.hash==='#profiel')render();}
if(sb)sb.auth.onAuthStateChange((event)=>{if(event==='PASSWORD_RECOVERY'){recovery=true;location.hash='profiel';}if(['SIGNED_IN','SIGNED_OUT','PASSWORD_RECOVERY'].includes(event))setTimeout(authRefresh,0);});
async function renderAccount(){const section=main.querySelector('.content');const backLabel=new URLSearchParams(location.search).get('return')==='pool'?'‹ Terug naar Pool':'‹ Home';section.innerHTML=`<button class="back" data-go="home">${backLabel}</button><h1>Mijn profiel</h1><div id="account" class="notice">Account laden…</div>`;const out=section.querySelector('#account');if(!sb){out.textContent='Supabase kon niet laden. Controleer je internetverbinding en vernieuw.';return;}try{const {data:{session},error}=await sb.auth.getSession();if(error)throw error;if(!out.isConnected)return;const field=(name,label,type='text',value='',extra='')=>`<label>${label}<input name="${name}" type="${type}" value="${esc(value)}" ${extra}></label>`;const msg='<p class="auth-message" role="status"></p>';let profile=null;if(session&&!recovery){const r=await sb.from('profiles').select('*').eq('id',session.user.id).single();if(r.error)throw r.error;profile=r.data;if(!out.isConnected)return;out.innerHTML=`<h2>${esc(profile.display_name||profile.first_name||'Mijn account')}</h2><p>${esc(session.user.email||'')} · ${profile.role==='admin'?'Beheerder':'Speler'}</p><form class="auth-form">${field('first_name','Voornaam','text',profile.first_name,'required maxlength="80"')}${field('last_name','Achternaam','text',profile.last_name,'required maxlength="80"')}${field('display_name','Weergavenaam','text',profile.display_name,'required maxlength="100"')}<div class="avatar-preview">${profile.avatar_url?`<img src="${esc(profile.avatar_url)}" alt="Profielfoto">`:icon('user')}</div><label>Profielfoto kiezen<input name="avatar_file" type="file" accept="image/*"></label><button class="auth-primary">Opslaan</button></form><section id="push-settings" class="notice push-settings-card"><h2>Pushmeldingen op dit toestel</h2><p>Schakel hier meldingen in voor wedstrijdvoorstellen en andere belangrijke updates.</p><p>Instellingen laden…</p></section><section id="scoreboard-pin-settings" class="notice">Persoonlijke scorebord-PIN laden…</section>${profile.role==='admin'?'':profile.ado_player_id?`<button class="item" data-go="player/${esc(profile.ado_player_id)}/26-27">Mijn ADO-profiel ›</button>`:'<div id="ado-link"></div>'}${profile.role==='admin'?'':'<section id="club-membership" class="notice">Clubprofiel controleren…</section><section class="player-statistics"><h2>Mijn dartsstatistieken</h2><div id="darts-stats" class="notice">Statistieken laden…</div></section>'}${profile.id===SUPPORT_ADMIN_PROFILE_ID?'':'<section class="notice admin-contact-card" style="display:grid;gap:10px;margin-top:14px"><div><h2>Vragen en/of opmerkingen?</h2><p>Heb je een vraag, opmerking of hulp nodig? Stuur rechtstreeks een privébericht naar Nicolas Mintjens.</p></div><button type="button" class="auth-primary" id="contact-administrator">Contacteer administrator</button></section>'}${profile.role==='admin'?'<a class="admin-link" href="admin.html">⚙ Beheerderspaneel ›</a>':''}<button id="reopen-onboarding" class="auth-secondary">Uitleg opnieuw bekijken</button><button id="logout" class="auth-secondary">Uitloggen</button>${msg}`;if(window.renderDartsPushSettings)window.renderDartsPushSettings(out.querySelector('#push-settings'));setupAccountPin(out);if(profile.role!=='admin'){setupClubMembership(out);if(!profile.ado_player_id)setupAdoLink(out,profile,session);loadDartsStats(out);}out.querySelector('#reopen-onboarding').onclick=()=>maybeShowOnboarding(true);out.querySelector('#logout').onclick=async()=>{const {error}=await sb.auth.signOut();if(error)out.querySelector('.auth-message').textContent=error.message;else location.replace(new URL('../', window.location.href).href);};const contactButton=out.querySelector('#contact-administrator');if(contactButton)contactButton.onclick=()=>{const target=new URL(location.href);target.searchParams.set('contactAdmin',SUPPORT_ADMIN_PROFILE_ID);target.hash='messages';location.assign(target.href);};}else{const mode=recovery?'recovery':authMode;out.innerHTML=`<h2>${({login:'Inloggen',signup:'Registreren',reset:'Wachtwoord vergeten',recovery:'Nieuw wachtwoord'})[mode]}</h2><form class="auth-form">${mode==='signup'?field('first_name','Voornaam','text','','required maxlength="80"')+field('last_name','Achternaam','text','','required maxlength="80"'):''}${mode!=='recovery'?field('email','E-mailadres','email','','required autocomplete="email"'):''}${mode!=='reset'?field('password','Wachtwoord','password','',`required minlength="8" autocomplete="${mode==='login'?'current-password':'new-password'}"`):''}<button class="auth-primary">${({login:'Inloggen',signup:'Account aanmaken',reset:'Verstuur herstelmail',recovery:'Wachtwoord opslaan'})[mode]}</button></form>${mode!=='recovery'?`<div class="auth-links">${[['login','Inloggen'],['signup','Registreren'],['reset','Wachtwoord vergeten?']].filter(x=>x[0]!==mode).map(x=>`<button class="auth-secondary" data-mode="${x[0]}">${x[1]}</button>`).join('')}</div>`:''}${msg}`;out.querySelectorAll('[data-mode]').forEach(b=>b.onclick=()=>{authMode=b.dataset.mode;renderAccount();});}out.querySelector('form').onsubmit=async e=>{e.preventDefault();const form=e.currentTarget,button=form.querySelector('button'),status=out.querySelector('.auth-message'),v=Object.fromEntries(new FormData(form));button.disabled=true;status.textContent='Even wachten…';try{let r;if(profile){const file=v.avatar_file;delete v.avatar_file;if(file?.size){const blob=await avatarBlob(file);const path=session.user.id+'/avatar.jpg';const upload=await sb.storage.from('avatars').upload(path,blob,{upsert:true,contentType:'image/jpeg'});if(upload.error)throw upload.error;v.avatar_url=sb.storage.from('avatars').getPublicUrl(path).data.publicUrl+'?v='+Date.now();}r=await sb.from('profiles').update(v).eq('id',session.user.id);if(r.error)throw r.error;status.textContent='Profiel opgeslagen.';renderAccount();}else if(recovery){r=await sb.auth.updateUser({password:v.password});if(r.error)throw r.error;recovery=false;renderAccount();}else if(authMode==='signup'){r=await sb.auth.signUp({email:v.email,password:v.password,options:{emailRedirectTo:returnUrl(),data:{first_name:v.first_name,last_name:v.last_name,display_name:v.first_name+' '+v.last_name,preferred_sport:'darts'}}});if(r.error)throw r.error;
              // Synchroniseer het nieuwe account met MailBlue. Dit staat los van de Supabase-registratie.
              const sync=await sb.functions.invoke('mailblue_sync',{body:{email:v.email.trim().toLowerCase(),firstName:v.first_name,lastName:v.last_name,sport:'darts'}});
              if(sync.error){
                console.error('MailBlue-synchronisatie mislukt:',sync.error);
                status.textContent='Je account is aangemaakt. De bevestigingsmail komt eraan, maar de synchronisatie met MailBlue is niet gelukt. Meld dit aan de beheerder.';
              }else{
                status.textContent='Account aangemaakt! Controleer je mailbox om je account te bevestigen.';
              }}else if(authMode==='reset'){r=await sb.auth.resetPasswordForEmail(v.email,{redirectTo:returnUrl()});if(r.error)throw r.error;status.textContent='Als het adres geregistreerd is, ontvang je een herstelmail.';}else{r=await sb.auth.signInWithPassword({email:v.email,password:v.password});if(r.error)throw r.error;let next='';try{next=sessionStorage.getItem('darts-auth-return')||'';sessionStorage.removeItem('darts-auth-return');}catch{}if(next&&['ladder','league','challenge','profiel','messages'].includes(next)){location.hash=next;return;}renderAccount();setTimeout(()=>maybeShowOnboarding(),0);}}catch(err){status.textContent=err.message;}finally{button.disabled=false;}};}catch(err){if(out.isConnected)out.textContent=err.message;}}

async function loadDartsStats(out){
 const box=out.querySelector('#darts-stats');if(!box||!sb)return;
 try{
  // The League identity is linked directly to the signed-in app profile;
  // it does not depend on an optional legacy club_players profile.
  const identity=await sb.rpc('app_get_my_competition_players');
  if(identity.error)throw identity.error;
  const leaguePlayer=identity.data?.league_player||null;
  const clubPlayer=identity.data?.club_player||null;
  const tabs=clubPlayer
   ?[['total','Totaal wedstrijden'],['league','League-historiek'],['ladder','Ladder'],['challenge','Challenge'],['training','Trainingsoefeningen']]
   :[['league','League-historiek'],['training','Trainingsoefeningen']];
  box.className='stats-panel';
  box.innerHTML=`<div class="stats-tabs">${tabs.map(([k,label],i)=>`<button data-stat-filter="${k}" class="${i===0?'selected':''}">${label}</button>`).join('')}</div><div class="stats-results">Laden…</div>`;
  const results=box.querySelector('.stats-results');

  async function showLeagueHistory(){
   const r=await sb.rpc('app_get_my_league_match_history');
   if(r.error)throw r.error;
   const data=r.data||{};
   const matches=Array.isArray(data.matches)?data.matches:[];
   const summary=`<div class="player-stat-grid league-history-summary">
    <div><b>${esc(data.matches_played??matches.length)}</b><small>Gespeeld</small></div>
    <div><b>${esc(data.matches_won??matches.filter(m=>m.won).length)}</b><small>Gewonnen</small></div>
    <div><b>${esc(data.matches_lost??matches.filter(m=>!m.won).length)}</b><small>Verloren</small></div>
   </div>`;
   if(!matches.length){
    results.innerHTML=`${summary}<p class="notice">Je hebt nog geen definitieve League-wedstrijden gespeeld. Na bevestiging verschijnt iedere uitslag hier automatisch.</p>`;
    return;
   }
   const fmtDate=value=>{
    if(!value)return 'Datum onbekend';
    const date=new Date(value);
    return Number.isNaN(date.getTime())?'Datum onbekend':date.toLocaleDateString('nl-BE',{day:'numeric',month:'short',year:'numeric'});
   };
   results.innerHTML=`${summary}<div class="league-history-list">${matches.map(m=>{
    const won=m.won===true;
    const score=`${Number(m.my_legs)||0} - ${Number(m.opponent_legs)||0}`;
    const details=[m.season_name,m.division_name,m.round_number?`Ronde ${m.round_number}`:null].filter(Boolean).map(esc).join(' · ');
    return `<article class="league-history-card">
      <div class="league-history-card-top"><div><b>${esc(m.opponent_name||'Tegenstander')}</b><small>${details||'Bal Enzo League'}</small></div><span class="league-history-outcome ${won?'won':'lost'}">${won?'Gewonnen':'Verloren'}</span></div>
      <div class="league-history-score"><strong>${esc(score)}</strong><span>${esc(fmtDate(m.played_at))}${m.forfeit?' · Forfait':''}</span></div>
      <div class="league-history-format">${esc(m.starting_score||501)} · Best of ${esc(m.best_of||9)}</div>
    </article>`;
   }).join('')}</div>`;
  }

  async function show(kind){
   box.querySelectorAll('[data-stat-filter]').forEach(b=>b.classList.toggle('selected',b.dataset.statFilter===kind));
   results.textContent='Statistieken laden…';
   if(kind==='league'){await showLeagueHistory();return;}
   if(kind==='training'){
    const r=await sb.rpc('app_get_my_training_statistics');if(r.error)throw r.error;const rows=r.data?.exercises||[];
    if(!rows.length){results.innerHTML='<p class="notice">Er zijn nog geen trainingsoefeningen geregistreerd.</p>';return;}
    const names={scoring:'Scoring',doubles:'Dubbels',checkouts:'Checkouts',bullseye:'Bullseye'};
    results.innerHTML=rows.map(x=>`<button class="exercise-stat exercise-stat-button" data-training-detail="${esc(x.exercise_type)}"><h3>${esc(names[x.exercise_type]||x.exercise_type)} ›</h3><div class="stat-grid"><div><b>${esc(x.sessions)}</b><small>Trainingen</small></div><div><b>${esc(x.rounds)}</b><small>Beurten</small></div><div><b>${esc(x.hits)}/${esc(x.darts_attempted)}</b><small>Treffers / pogingen</small></div><div><b>${esc(x.hit_percentage)}%</b><small>Trefferpercentage</small></div>${x.exercise_type==='checkouts'?`<div><b>${esc(x.successful_checkouts)}</b><small>Checkouts gelukt</small></div>`:''}</div><small>Bekijk details ›</small></button>`).join('');
    results.querySelectorAll('[data-training-detail]').forEach(b=>b.onclick=async()=>{const type=b.dataset.trainingDetail;results.textContent='Oefeningsdetails laden…';try{const d=await sb.rpc('app_get_my_training_exercise_detail',{p_exercise_type:type});if(d.error)throw d.error;const x=d.data||{},labels={scoring:'Scoring',doubles:'Dubbels',checkouts:'Checkouts',bullseye:'Bullseye'};const targets=x.targets||[],sessions=x.sessions||[];results.innerHTML=`<button class="auth-secondary" id="back-training">‹ Terug naar oefeningen</button><h3>${esc(labels[type]||type)} – details</h3><h4>Per doel</h4>${targets.length?`<div class="ado-scroll"><table class="detail-table"><thead><tr><th>Doel</th><th>Beurten</th><th>Treffers</th><th>%</th></tr></thead><tbody>${targets.map(t=>`<tr><td>${esc(t.target)}</td><td>${esc(t.rounds)}</td><td>${esc(t.hits)}/${esc(t.darts_attempted)}</td><td>${esc(t.hit_percentage)}%</td></tr>`).join('')}</tbody></table></div>`:'<p class="notice">Nog geen resultaten.</p>'}<h4>Recente trainingen</h4>${sessions.length?sessions.map(q=>`<article class="challenge-item"><div><b>${new Date(q.completed_at).toLocaleString('nl-BE')}</b><small>${esc(q.rounds)} beurten · ${esc(q.hits)}/${esc(q.darts_attempted)} treffers · ${esc(q.hit_percentage)}%</small></div></article>`).join(''):'<p class="notice">Nog geen trainingen.</p>'}`;results.querySelector('#back-training').onclick=()=>show('training');}catch(e){results.textContent='Details konden niet geladen worden: '+e.message;}});return;
   }
   if(!clubPlayer?.player_id){results.innerHTML='<p class="notice">Koppel je optionele clubprofiel om deze oudere clubstatistieken te bekijken. Je League-wedstrijdhistoriek blijft hierboven beschikbaar.</p>';return;}
   const competition=kind==='total'?null:kind;
   const r=await sb.rpc('get_player_darts_statistics',{p_player_id:clubPlayer.player_id,p_competition:competition,p_season_id:null,p_starting_score:null});if(r.error)throw r.error;const s=r.data?.statistics||{};const val=(v,suffix='')=>v===null||v===undefined?'–':String(v)+suffix;
   const cards=[['Wedstrijden',val(s.matches_played)],['Gewonnen',val(s.matches_won)],['Verloren',val(s.matches_lost)],['Winpercentage',val(s.win_percentage,'%')],['3-dartgemiddelde',val(s.average_3_darts)],['Eerste 9 darts',val(s.average_first9)],['Hoogste gemiddelde',val(s.highest_match_average)],['100+',val(s.scores_100)],['140+',val(s.scores_140)],['180',val(s.scores_180)],['Hoogste checkout',val(s.highest_checkout)],['Beste leg',s.best_leg?val(s.best_leg)+' darts':'–'],['Checkoutpercentage',val(s.checkout_percentage,'%')]];
   results.innerHTML=`<div class="player-stat-grid">${cards.map(([label,value])=>`<div><b>${esc(value)}</b><small>${esc(label)}</small></div>`).join('')}</div>`;
  }

  box.querySelectorAll('[data-stat-filter]').forEach(b=>b.onclick=()=>show(b.dataset.statFilter).catch(e=>{results.textContent='Statistieken konden niet geladen worden: '+e.message;}));
  await show(clubPlayer?'total':'league');
 }catch(e){if(box.isConnected){box.className='notice';box.textContent='Statistieken konden niet geladen worden: '+e.message;}}
}
async function avatarBlob(file){const img=new Image(),url=URL.createObjectURL(file);try{img.src=url;await img.decode();const scale=Math.min(1,800/Math.max(img.width,img.height));const canvas=document.createElement('canvas');canvas.width=Math.max(1,Math.round(img.width*scale));canvas.height=Math.max(1,Math.round(img.height*scale));const ctx=canvas.getContext('2d');ctx.fillStyle='#fff';ctx.fillRect(0,0,canvas.width,canvas.height);ctx.drawImage(img,0,0,canvas.width,canvas.height);return await new Promise((resolve,reject)=>canvas.toBlob(b=>b?resolve(b):reject(Error('Foto kon niet worden verwerkt.')),'image/jpeg',.82));}finally{URL.revokeObjectURL(url);}}
async function setupClubMembership(out){
 const box=out.querySelector('#club-membership');if(!box)return;
 try{
  const {data:sessionData,error:sessionError}=await sb.auth.getSession();if(sessionError)throw sessionError;
  const uid=sessionData.session?.user?.id;if(!uid)throw Error('Log opnieuw in om je clubprofiel te koppelen.');
  const mine=await sb.from('club_players').select('id,display_name,profile_id').eq('profile_id',uid).maybeSingle();
  if(mine.error)throw mine.error;
  let result;
  if(mine.data){result=await sb.rpc('app_register_my_club_player');if(result.error)throw result.error;}
  else{
   const pr=await sb.from('profiles').select('first_name,last_name').eq('id',uid).single();if(pr.error)throw pr.error;
   const all=await sb.from('club_players').select('id,first_name,last_name,display_name,profile_id,active').eq('active',true).limit(1000);if(all.error)throw all.error;
   const clean=x=>String(x||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9]+/g,' ').trim();
   const distance=(a,b)=>{const row=Array.from({length:b.length+1},(_,i)=>i);let prev=row;for(let i=1;i<=a.length;i++){const cur=[i];for(let j=1;j<=b.length;j++)cur[j]=Math.min(cur[j-1]+1,prev[j]+1,prev[j-1]+(a[i-1]===b[j-1]?0:1));prev=cur;}return prev[b.length];};
   const first=clean(pr.data.first_name),last=clean(pr.data.last_name),full=clean(first+' '+last);
   const candidates=all.data.filter(x=>!x.profile_id||x.profile_id===uid).map(x=>{const f=clean(x.first_name),l=clean(x.last_name),d=clean(x.display_name);let score=Math.min(distance(full,d),distance(full,f+' '+l));if(f===first)score=Math.min(score,Math.max(0,distance(last,l)-2));if(d.includes(full)||full.includes(d))score=Math.min(score,1);return {x,score};}).filter(x=>x.score<=Math.max(3,Math.floor(full.length*.38))).sort((a,b)=>a.score-b.score).slice(0,5);
   box.className='notice';
   box.innerHTML=`<h2>Bal Enzo Darts-clubprofiel</h2><p>Optioneel clubprofiel: koppel je bestaande profiel als je de Dartsladder, Challenges of oudere clubstatistieken wilt gebruiken. Voor de Bal Enzo League en privéberichten is dit niet nodig. Kies je eigen profiel als je al op de clublijst staat.</p><div class="club-profile-suggestions"></div><p class="club-link-status" role="status"></p><button type="button" class="auth-secondary" id="club-new-profile">Nieuw clubprofiel aanmaken (optioneel)</button>`;
   const list=box.querySelector('.club-profile-suggestions'),status=box.querySelector('.club-link-status');
   if(candidates.length){for(const {x,score} of candidates){const b=document.createElement('button');b.type='button';b.className='item';b.textContent=(x.display_name||[x.first_name,x.last_name].join(' '))+(score===0?' · sterke overeenkomst':' · mogelijke overeenkomst');b.onclick=async()=>{if(!confirm('Is dit jouw bestaande clubprofiel: '+(x.display_name||x.first_name+' '+x.last_name)+'?'))return;b.disabled=true;try{const r=await sb.rpc('app_register_my_club_player',{p_player_id:x.id});if(r.error)throw r.error;renderAccount();}catch(e){status.textContent=e.message;b.disabled=false;}};list.append(b);}}
   else list.textContent='We vonden geen duidelijke overeenkomst.';
   box.querySelector('#club-new-profile').onclick=async()=>{if(!confirm('Geen van de voorgestelde spelers is van jou? Maak dan een nieuw clubprofiel aan.'))return;const b=box.querySelector('#club-new-profile');b.disabled=true;try{const r=await sb.rpc('app_register_my_club_player',{p_player_id:null});if(r.error)throw r.error;renderAccount();}catch(e){status.textContent=e.message;b.disabled=false;}};
   return;
  }
  const d=result.data||{};box.className='notice';
  const myPlayer=await sb.rpc('app_get_my_player');if(myPlayer.error)throw myPlayer.error;
  const linkedPlayer=myPlayer.data?.player;
  box.innerHTML=`<h2>Bal Enzo Darts-clubprofiel</h2><p>${esc(d.message||'Je clubprofiel is gekoppeld.')}</p><p><b>${esc(d.player_name||linkedPlayer?.player_name||'')}</b></p>${d.league_enrolled?'<p>🏆 Je bent ingeschreven voor de League.</p><button id="league-withdraw" class="auth-secondary">Uitschrijven voor de League</button>':''}${d.ladder_enrolled?'<p>🎯 Je staat op de Dartsladder.</p>':''}`;
  const b=box.querySelector('#league-withdraw');if(b)b.onclick=async()=>{if(!confirm('Wil je je uitschrijven voor de komende League? Je blijft lid van de club en de Dartsladder.'))return;b.disabled=true;try{const w=await sb.rpc('app_withdraw_from_draft_league');if(w.error)throw w.error;box.querySelector('p').textContent=w.data?.message||'Je bent uitgeschreven.';b.remove();}catch(e){box.querySelector('p').textContent=e.message;b.disabled=false;}};
 }catch(e){box.className='notice';box.textContent='Clubprofiel kon niet gekoppeld worden: '+e.message;}
}

async function setupAccountPin(out){
 const box=out.querySelector('#scoreboard-pin-settings');if(!box||!sb)return;
 try{
  const r=await sb.rpc('app_get_my_competition_players');if(r.error)throw r.error;
  const data=r.data||{},league=data.league_player||{},club=data.club_player||{};
  const hasPin=Boolean(league.has_pin||club.has_pin);
  box.className='notice player-pin-settings';
  box.innerHTML=`<h2>Persoonlijke scorebord-PIN</h2><p>Stel hier je eigen 4-cijferige PIN in. Je hebt hiervoor geen Bal Enzo-clubprofiel nodig. Dezelfde PIN wordt gebruikt voor wedstrijden en bevestigingen waarvoor jouw account-PIN vereist is. Een clubprofiel blijft wel nodig om als clubspeler aan de Dartsladder en Challenge Matches deel te nemen.</p><form id="account-pin-form" class="auth-form"><label>${hasPin?'Nieuwe PIN':'PIN instellen'}<input name="pin" type="password" inputmode="numeric" pattern="[0-9]{4}" maxlength="4" minlength="4" autocomplete="new-password" required placeholder="4 cijfers"></label><button class="auth-primary">${hasPin?'PIN wijzigen':'PIN opslaan'}</button></form><p class="auth-message" id="account-pin-message" role="status">${hasPin?'Er is al een persoonlijke PIN ingesteld.':'Je hebt nog geen persoonlijke scorebord-PIN ingesteld.'}</p>`;
  if(!hasPin)showPinRequirementPopup(box);
  const form=box.querySelector('#account-pin-form');
  form.onsubmit=async e=>{
   e.preventDefault();const button=form.querySelector('button'),message=box.querySelector('#account-pin-message'),pin=new FormData(form).get('pin');
   if(!/^\d{4}$/.test(pin)){message.textContent='Vul exact 4 cijfers in.';return;}
   button.disabled=true;message.textContent='PIN opslaan…';
   try{const saved=await sb.rpc('app_set_my_league_pin',{p_pin:pin});if(saved.error)throw saved.error;if(saved.data?.success===false)throw Error(saved.data.message||saved.data.code||'PIN opslaan mislukt.');message.textContent='Je persoonlijke scorebord-PIN is opgeslagen.';form.reset();form.querySelector('button').textContent='PIN wijzigen';}
   catch(error){message.textContent='PIN kon niet worden opgeslagen: '+error.message;}
   finally{button.disabled=false;}
  };
 }catch(error){box.className='notice';box.textContent='PIN-instellingen konden niet geladen worden: '+error.message;}
}

function showPinRequirementPopup(pinBox){
 document.getElementById('pin-requirement-popup')?.remove();
 const wrap=document.createElement('div');wrap.id='pin-requirement-popup';wrap.className='onboarding-backdrop';wrap.innerHTML=`<section class="onboarding-panel pin-required-panel" role="dialog" aria-modal="true" aria-labelledby="pin-required-title"><div class="onboarding-kicker">BAL ENZO DARTS</div><h2 id="pin-required-title">Stel je persoonlijke PIN in</h2><p>Je hebt nog geen persoonlijke scorebord-PIN ingesteld.</p><div class="onboarding-topic"><b>Waarom is deze PIN nodig?</b><span>Met je persoonlijke PIN bevestig je op het scorebord dat jij zelf aan de wedstrijd of training deelneemt. Bij Challenge- en League-wedstrijden wordt de start en/of uitslag zo door de juiste spelers bevestigd. Bij trainingen koppelt de app je prestaties aan jouw spelersprofiel.</span></div><div class="onboarding-topic"><b>Goed om te weten</b><span>De PIN bestaat uit vier cijfers. Je stelt hem hier in via Profiel. Je hebt hiervoor geen clubprofiel nodig. Heb je wel een clubprofiel, dan wordt dezelfde PIN daarmee gekoppeld.</span></div><div class="onboarding-actions"><button id="pin-required-later" class="auth-secondary">Later</button><button id="pin-required-set" class="auth-primary">PIN instellen</button></div></section>`;document.body.append(wrap);
 wrap.querySelector('#pin-required-later').onclick=()=>wrap.remove();
 wrap.querySelector('#pin-required-set').onclick=()=>{wrap.remove();pinBox.scrollIntoView({behavior:'smooth',block:'center'});pinBox.querySelector('input[name="pin"]')?.focus();};
}

async function setupAdoLink(out,profile,session){const el=out.querySelector('#ado-link');el.innerHTML='<h2>Mijn ADO-koppeling</h2><p>Kies je eigen spelersprofiel.</p><input class="detail-select" aria-label="Zoek speler" placeholder="Zoek op naam"><div class="ado-suggestions"></div><p class="link-status" role="status"></p>';const input=el.querySelector('input'),list=el.querySelector('.ado-suggestions'),status=el.querySelector('.link-status');const clean=x=>String(x||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().trim();input.value=[profile.first_name,profile.last_name].filter(Boolean).join(' ');const r=await sb.from('ado_club_players').select('ado_player_id,player_name,team_name,division');if(r.error){status.textContent=r.error.message;return;}const distance=(a,b)=>{let row=Array.from({length:b.length+1},(_,i)=>i);for(let i=1;i<=a.length;i++){let next=[i];for(let j=1;j<=b.length;j++)next[j]=Math.min(next[j-1]+1,row[j]+1,row[j-1]+(a[i-1]===b[j-1]?0:1));row=next;}return row[b.length];};function show(){const q=clean(input.value);const rows=r.data.map(p=>({p,score:clean(p.player_name).includes(q)?0:distance(q,clean(p.player_name))})).sort((a,b)=>a.score-b.score).slice(0,5);list.replaceChildren();for(const {p} of rows){const b=document.createElement('button');b.className='item';b.textContent=p.player_name+' · '+p.team_name;b.onclick=async()=>{if(!confirm('Dit is jouw ADO-profiel: '+p.player_name+'?'))return;b.disabled=true;const res=await sb.rpc('link_ado_player',{p_player_id:p.ado_player_id});if(res.error){status.textContent=res.error.message;b.disabled=false;}else renderAccount();};list.append(b);}}input.oninput=show;show();}


async function renderChallengeHub(){
 const section=main.querySelector('.content');if(!section||!sb)return;
 section.innerHTML='<button class="back" data-go="home">‹ Home</button><h1>Challenge Match</h1><div id="challenge-hub" class="notice">Challenges laden…</div>';
 const box=section.querySelector('#challenge-hub');
 try{
  const [meRes,playersRes,challengesRes,adminRes]=await Promise.all([sb.rpc('app_get_my_player'),sb.rpc('app_get_challenge_players'),sb.rpc('app_get_my_challenges',{p_limit:50,p_offset:0}),sb.rpc('is_darts_admin')]);
  if(meRes.error)throw meRes.error;if(playersRes.error)throw playersRes.error;if(challengesRes.error)throw challengesRes.error;
  const me=meRes.data?.player,isAdmin=adminRes.data===true;if(!me&&!isAdmin){box.textContent='Koppel eerst je clubspelersprofiel om Challenges aan te maken.';return;}
  const players=playersRes.data?.players||[],challenges=challengesRes.data?.challenges||[];
  const options=players.map(p=>`<option value="${esc(p.player_id)}" data-has-pin="${p.has_pin===false?'false':'true'}">${esc(p.player_name)}${p.has_pin===false?' (PIN ontbreekt)':''}</option>`).join('');
  const instructions=isAdmin?'Als beheerder kies je zelf beide spelers.':'Kies jezelf als Speler 1; Speler 2 ontvangt de uitnodiging.';
  box.className='challenge-hub';box.innerHTML=`<section class="challenge-create"><h2>Daag een clubspeler uit</h2><p>${instructions}</p><p>Beide spelers hebben een persoonlijke PIN nodig om de wedstrijd op het scorebord te starten. Spelers zonder PIN blijven zichtbaar en kunnen die instellen via Profiel → Persoonlijke scorebord-PIN.</p><p class="auth-message" id="challenge-pin-help" role="status"></p><form id="challenge-form"><label>Speler 1<select name="player1" required><option value="">Kies speler 1</option>${options}</select></label><label>Speler 2<select name="player2" required><option value="">Kies speler 2</option>${options}</select></label><div class="challenge-form-grid"><label>Startscore<select name="score"><option>501</option><option>301</option><option>701</option></select></label><label>Best of<select name="best"><option value="1">1</option><option value="3">3</option><option value="5" selected>5</option><option value="7">7</option><option value="9">9</option><option value="11">11</option><option value="13">13</option><option value="15">15</option><option value="17">17</option></select></label></div><label>Voorgestelde datum en uur (optioneel)<input name="when" type="datetime-local"></label><label>Bericht (optioneel)<input name="message" maxlength="500" placeholder="Bijvoorbeeld: vrijdag na de training"></label><button class="auth-primary">Challenge versturen</button><p class="auth-message" role="status"></p></form></section><section><h2>Mijn challenges</h2><div class="challenge-list">${challenges.length?challenges.map(c=>{const incoming=c.opponent_id===me?.player_id&&c.status==='pending';const outgoing=c.challenger_id===me?.player_id&&c.status==='pending';const status={pending:'In afwachting',accepted:'Aanvaard',declined:'Geweigerd',cancelled:'Geannuleerd',in_progress:'Bezig',completed:'Gespeeld',expired:'Verlopen'}[c.status]||c.status;return `<article class="challenge-item"><div><b>${esc(c.challenger_name)} – ${esc(c.opponent_name)}</b><small>${esc(c.starting_score)} · Best of ${esc(c.best_of)} · ${esc(status)}${c.proposed_at?' · '+esc(new Date(c.proposed_at).toLocaleString('nl-BE')):''}${c.proposed_board_number?' · Bord '+esc(c.proposed_board_number)+' · '+esc(c.proposed_duration_minutes)+' min':''}</small>${c.message?`<p>${esc(c.message)}</p>`:''}</div>${incoming?`<div class="challenge-actions"><button data-respond="accept" data-id="${esc(c.id)}">Aanvaarden</button><button data-respond="decline" data-id="${esc(c.id)}">Weigeren</button></div>`:outgoing?`<div class="challenge-actions"><button data-cancel-challenge="${esc(c.id)}">Intrekken</button></div>`:''}</article>`;}).join(''):'<p class="notice">Je hebt nog geen challenges.</p>'}</div></section>`;
  const pinHint=box.querySelector('#challenge-pin-help');const refreshPinHint=()=>{const missing=[box.querySelector('[name="player1"]'),box.querySelector('[name="player2"]')].filter(x=>x.value&&x.selectedOptions[0]?.dataset.hasPin==='false').map(x=>x.selectedOptions[0].textContent);pinHint.textContent=missing.length?'PIN ontbreekt bij: '+missing.join(' en ')+'. Stel die eerst in via Profiel.':'';};box.querySelectorAll('[name="player1"],[name="player2"]').forEach(x=>x.onchange=refreshPinHint);
  const form=box.querySelector('#challenge-form');form.onsubmit=async e=>{e.preventDefault();const b=form.querySelector('button'),msg=form.querySelector('.auth-message'),v=Object.fromEntries(new FormData(form));if(!v.player1||!v.player2||v.player1===v.player2){msg.textContent='Kies twee verschillende spelers.';return;}const missing=[form.elements.player1,form.elements.player2].filter(x=>x.selectedOptions[0]?.dataset.hasPin==='false');if(missing.length){msg.textContent='Stel eerst een persoonlijke PIN in via Profiel → Persoonlijke scorebord-PIN.';return;}if(!isAdmin&&v.player1!==me?.player_id){msg.textContent='Kies jezelf als Speler 1.';return;}b.disabled=true;msg.textContent='Challenge versturen…';try{const proposed=v.when?new Date(v.when).toISOString():null;const r=await sb.rpc('create_challenge_for_players',{p_player1_id:v.player1,p_player2_id:v.player2,p_starting_score:Number(v.score),p_best_of:Number(v.best),p_double_out:true,p_message:v.message||null,p_proposed_at:proposed});if(r.error)throw r.error;const successMessage=r.data?.message||'Challenge verstuurd. Speler 2 ontvangt de uitnodiging.';await renderChallengeHub();const refreshed=main.querySelector('#challenge-hub');if(refreshed){const notice=document.createElement('p');notice.className='notice';notice.textContent=successMessage;refreshed.prepend(notice);}}catch(err){msg.textContent=err.message;b.disabled=false;}};
  box.querySelectorAll('[data-respond]').forEach(b=>b.onclick=async()=>{b.disabled=true;try{const r=await sb.rpc('respond_to_challenge',{p_challenge_id:b.dataset.id,p_accept:b.dataset.respond==='accept'});if(r.error)throw r.error;await renderChallengeHub();}catch(e){alert(e.message);b.disabled=false;}});
  box.querySelectorAll('[data-cancel-challenge]').forEach(b=>b.onclick=async()=>{if(!confirm('Deze challenge intrekken?'))return;b.disabled=true;try{const r=await sb.rpc('cancel_challenge',{p_challenge_id:b.dataset.cancelChallenge});if(r.error)throw r.error;await renderChallengeHub();}catch(e){alert(e.message);b.disabled=false;}});
 }catch(e){box.className='notice';box.textContent='Challenges konden niet geladen worden: '+e.message;}
}



async function renderLeagueOverview(section){
 let leagueIntroCount=0;
 try{
  const {data:{user}}=await sb.auth.getUser();
  if(user){
   const countRes=await sb.rpc('app_register_league_intro_view');
   if(!countRes.error)leagueIntroCount=Number(countRes.data?.count??countRes.data??0);
  }
 }catch(e){console.warn('League-uitlegweergaven konden niet worden bijgehouden:',e.message);}

 const showLeagueIntro=leagueIntroCount<=5;
 const intro=`<section class="league-intro" ${showLeagueIntro?'':'hidden'}>
  <h2>Bal Enzo League</h2>
  <p>De Bal Enzo League vervangt de huidige Dartsladder en wordt onze nieuwe interne clubcompetitie. De spelers worden verdeeld over verschillende reeksen. Binnen je reeks speelt iedereen tegen alle andere spelers. Na iedere wedstrijd wordt het klassement bijgewerkt. Aan het einde van elke ronde promoveren de twee best geplaatste spelers naar een hogere reeks en degraderen de twee laatst geplaatste spelers naar een lagere reeks.</p>
  <p>Bij je eerste wedstrijd betaal je het inschrijvingsgeld van € 10 per speler. De voorziene prijzengelden worden na iedere ronde uitbetaald. Tijdens een lopende ronde kun je niet meer rechtstreeks inschrijven. Je kunt je wel op de wachtlijst laten plaatsen voor de volgende ronde.</p>
  <p>Je spreekt zelf met je tegenstanders af wanneer jullie spelen en plant de wedstrijden in via de kalender in de app.</p>
  <p><strong>Inschrijven kan gewoon met je app-account.</strong> Een apart clubspelersprofiel is niet nodig. Een ADO-koppeling is optioneel. Voor de wedstrijdtablet stel je na je inschrijving een persoonlijke PIN van vier cijfers in.</p>
  <p><strong>Belangrijk:</strong> schrijf je je in voor de Bal Enzo League, dan engageer je je om alle wedstrijden van die ronde te spelen. Zo blijft de competitie eerlijk en kan elke ronde vlot verlopen.</p>
  <button class="auth-primary" id="league-show-roster">Uitleg sluiten</button>
 </section>`;

 section.innerHTML=`<button class="back" data-go="competities">‹ Competities</button><h1>Bal Enzo League</h1>${intro}<div id="league-roster" class="notice">League laden…</div>`;
 const introBox=section.querySelector('.league-intro');
 const roster=section.querySelector('#league-roster');
 if(!showLeagueIntro)introBox.hidden=true;
 const reopen=document.createElement('button');
 reopen.type='button';
 reopen.className='auth-secondary league-reopen-intro';
 reopen.id='league-reopen-intro';
 reopen.textContent='Uitleg opnieuw bekijken';
 introBox.before(reopen);
 reopen.hidden=showLeagueIntro;
 reopen.onclick=()=>{introBox.hidden=false;introBox.scrollIntoView({behavior:'smooth',block:'start'});};

 const showButton=section.querySelector('#league-show-roster');
 showButton.onclick=async event=>{
  if(event.isTrusted){introBox.hidden=true;reopen.hidden=false;}
  roster.className='notice';
  roster.textContent='Leaguegegevens laden…';
  try{
   const r=await sb.rpc('app_get_league_signup_overview');
   if(r.error)throw r.error;
   const seasons=r.data?.seasons||[];
   if(!seasons.length){
    roster.innerHTML='<p>Er is momenteel geen League-seizoen beschikbaar.</p>';
    return;
   }

   const activeSeasons=seasons.filter(s=>s.status==='active');
   const draftSeasons=seasons.filter(s=>s.status==='draft');
   roster.className='league-overview-list';
   roster.innerHTML=[
    ...activeSeasons.map(s=>renderActiveLeagueShell(s,r.data)),
    ...draftSeasons.map(s=>renderDraftLeagueCard(s,r.data))
   ].join('');

   roster.querySelectorAll('[data-league-join]').forEach(button=>button.onclick=async()=>{
    button.disabled=true;
    button.textContent='Inschrijving verwerken…';
    try{
     const joined=await sb.rpc('app_set_my_season_signup',{p_season_id:button.dataset.leagueJoin,p_join:true});
     if(joined.error)throw joined.error;
     await loadRosterAgain();
    }catch(e){
     const p=document.createElement('p');
     p.className='auth-message';
     p.textContent=e.message;
     button.after(p);
     button.disabled=false;
     button.textContent='Inschrijven voor de Bal Enzo League';
    }
   });

   roster.querySelectorAll('[data-league-pin]').forEach(form=>bindLeaguePinForm(form));
   for(const season of activeSeasons){
    const card=roster.querySelector(`[data-active-season="${season.id}"]`);
    if(card)await loadActiveLeagueSeason(card,season);
   }
  }catch(e){
   roster.className='notice';
   roster.textContent='De League-gegevens konden niet geladen worden: '+e.message;
  }
 };
 await showButton.click();
 async function loadRosterAgain(){showButton.click();}
}

function renderDraftLeagueCard(season,data){
 const people=season.players||[];
 const status=season.status==='draft'?'Inschrijvingen open':'';
 const pinHtml=season.enrolled?leaguePinFormMarkup(season.id,data?.has_pin):'';
 return `<section class="league-season-card">
  <h2>${esc(season.name||'Bal Enzo League')}</h2>
  <p class="league-season-status">${esc(status)}${season.start_date?' · Start '+new Date(season.start_date+'T12:00:00').toLocaleDateString('nl-BE'):''}</p>
  <div class="league-roster-count"><b>${people.length}</b> ${people.length===1?'speler ingeschreven':'spelers ingeschreven'}</div>
  ${people.length?`<ol class="league-player-list">${people.map(p=>`<li>${esc(p.player_name)}</li>`).join('')}</ol>`:'<p class="notice">Er zijn nog geen spelers ingeschreven.</p>'}
  ${season.enrolled?'<p class="league-joined">Je bent ingeschreven voor deze League.</p>':season.can_join?`<button class="auth-primary" data-league-join="${esc(season.id)}">Inschrijven voor de Bal Enzo League</button>`:!season.linked?'<p class="notice">Log in met je app-account om je in te schrijven.</p>':'<p class="notice">Inschrijven is momenteel niet mogelijk.</p>'}
  ${pinHtml}
 </section>`;
}

function leaguePinFormMarkup(seasonId,hasPin){
 return `<details class="league-pin-details">
  <summary>Persoonlijke scorebord-PIN ${hasPin?'wijzigen':'instellen'}</summary>
  <div class="league-pin-panel"><p>${hasPin?'Je persoonlijke tablet-PIN is ingesteld. Je kunt die hier wijzigen.':'Stel hier je persoonlijke PIN van vier cijfers in. Je hebt die nodig om League-wedstrijden op de tablet te bevestigen.'}</p>
   <form data-league-pin="${esc(seasonId)}">
    <label>Nieuwe PIN<input name="pin" type="password" inputmode="numeric" autocomplete="new-password" minlength="4" maxlength="4" pattern="[0-9]{4}" required placeholder="4 cijfers"></label>
    <label>PIN herhalen<input name="pin2" type="password" inputmode="numeric" autocomplete="new-password" minlength="4" maxlength="4" pattern="[0-9]{4}" required placeholder="Herhaal PIN"></label>
    <button class="auth-secondary">PIN opslaan</button><p class="auth-message" role="status"></p>
   </form>
  </div>
 </details>`;
}

function bindLeaguePinForm(form){
 form.onsubmit=async e=>{
  e.preventDefault();
  const pin=form.elements.pin.value;
  const pin2=form.elements.pin2.value;
  const msg=form.querySelector('.auth-message');
  const button=form.querySelector('button');
  if(!/^\d{4}$/.test(pin)){msg.textContent='Gebruik exact vier cijfers.';return;}
  if(pin!==pin2){msg.textContent='De pincodes komen niet overeen.';return;}
  button.disabled=true;
  msg.textContent='PIN opslaan…';
  try{
   const saved=await sb.rpc('app_set_my_league_pin',{p_pin:pin});
   if(saved.error)throw saved.error;
   form.reset();
   msg.textContent='Je League-tablet-PIN is opgeslagen.';
  }catch(err){msg.textContent=err.message||String(err);}
  finally{button.disabled=false;}
 };
}

function renderActiveLeagueShell(season,data){
 const peopleCount=(season.players||[]).length;
 const pinHtml=season.enrolled?leaguePinFormMarkup(season.id,data?.has_pin):'';
 return `<section class="league-active-card" data-active-season="${esc(season.id)}">
  <header class="league-active-heading"><div><h2>${esc(season.name||'Bal Enzo League')}</h2><p>${peopleCount} deelnemers${season.start_date?' · Gestart '+new Date(season.start_date+'T12:00:00').toLocaleDateString('nl-BE'):''}</p></div><span class="league-active-badge">Actief</span></header>
  <div class="league-active-view-tabs" role="tablist" aria-label="League-weergave"><button type="button" class="selected" data-league-view="standings">Stand</button><button type="button" data-league-view="schedule">Speelschema</button></div>
  <nav class="league-division-tabs" aria-label="Kies je reeks" data-division-tabs></nav>
  <div class="league-active-content" data-league-content aria-live="polite">Stand en speelschema laden…</div>
  ${season.enrolled?pinHtml:'<p class="league-active-note">De inschrijvingen voor deze ronde zijn gesloten.</p>'}
 </section>`;
}

async function loadActiveLeagueSeason(card,season){
 const output=card.querySelector('[data-league-content]');
 const divisionTabs=card.querySelector('[data-division-tabs]');
 const viewButtons=[...card.querySelectorAll('[data-league-view]')];
 let selectedView='standings';
 let selectedDivisionId='';
 try{
  const [divisionResult,matchResult]=await Promise.all([
   sb.rpc('app_get_league_divisions',{p_season_id:season.id}),
   sb.rpc('app_get_competition_matches',{p_season_id:season.id,p_limit:100,p_offset:0})
  ]);
  if(divisionResult.error)throw divisionResult.error;
  if(matchResult.error)throw matchResult.error;
  const divisions=divisionResult.data?.divisions||[];
  const matches=matchResult.data?.matches||[];
  if(!divisions.length){output.innerHTML='<p class="notice">De reeksen voor deze League zijn nog niet aangemaakt.</p>';return;}
  selectedDivisionId=divisions[0].id;

  function renderDivisionTabs(){
   divisionTabs.innerHTML=divisions.length>1
    ?divisions.map(d=>`<button type="button" data-division="${esc(d.id)}" class="${d.id===selectedDivisionId?'selected':''}">${esc(d.name)}</button>`).join('')
    :`<span class="league-single-division">${esc(divisions[0].name)}</span>`;
   divisionTabs.querySelectorAll('[data-division]').forEach(button=>button.onclick=()=>{
    selectedDivisionId=button.dataset.division;
    renderDivisionTabs();
    renderContent();
   });
  }

  function renderStandings(division){
   const rows=division.standings||[];
   if(!rows.length)return '<p class="notice">Er zijn nog geen uitslagen verwerkt.</p>';
   return `<div class="league-active-table-wrap"><table class="league-active-table"><thead><tr><th>#</th><th>Speler</th><th>G</th><th>W</th><th>V</th><th>Legs</th><th>Pt</th></tr></thead><tbody>${rows.map(row=>`<tr><td>${esc(row.position)}</td><td>${esc(row.player_name||row.display_name||'')}</td><td>${esc(row.matches_played)}</td><td>${esc(row.matches_won)}</td><td>${esc(row.matches_lost)}</td><td>${esc(row.legs_won)}-${esc(row.legs_lost)}</td><td><b>${esc(row.points)}</b></td></tr>`).join('')}</tbody></table></div>`;
  }

  function renderSchedule(division){
   const rows=matches.filter(m=>m.division_id===division.id);
   if(!rows.length)return '<p class="notice">Er zijn nog geen wedstrijden in het speelschema.</p>';
   const roundNumbers=[...new Set(rows.map(m=>Number(m.round_number)||0))].sort((a,b)=>a-b);
   const labels={scheduled:'Nog te spelen',postponed:'Uitgesteld',awaiting_start_confirmation:'Start bevestigen',in_progress:'Bezig',paused:'Gepauzeerd',awaiting_result_confirmation:'Uitslag bevestigen',completed:'Gespeeld',forfeit:'Forfait',cancelled:'Geannuleerd'};
   return roundNumbers.map(round=>{
    const fixtures=rows.filter(m=>(Number(m.round_number)||0)===round);
    return `<section class="league-fixture-round"><h3>${round?'Ronde '+round:'Wedstrijden'}</h3>${fixtures.map(m=>{
     const hasResult=['completed','forfeit'].includes(m.status);
     const score=hasResult?`${Number(m.player1_legs||0)}-${Number(m.player2_legs||0)}`:'–';
     const dateValue=m.scheduled_at||m.deadline_at;
     const date=dateValue?new Date(dateValue).toLocaleDateString('nl-BE',{day:'numeric',month:'short'}):'';
     return `<article class="league-fixture-row"><div><b>${esc(m.player1_name||'Speler 1')} – ${esc(m.player2_name||'Speler 2')}</b><small>${esc(labels[m.status]||m.status)}${date?' · '+esc(date):''}</small></div><strong>${score}</strong></article>`;
    }).join('')}</section>`;
   }).join('');
  }

  function renderContent(){
   const division=divisions.find(d=>d.id===selectedDivisionId)||divisions[0];
   output.innerHTML=selectedView==='standings'?renderStandings(division):renderSchedule(division);
  }

  viewButtons.forEach(button=>button.onclick=()=>{
   selectedView=button.dataset.leagueView;
   viewButtons.forEach(tab=>tab.classList.toggle('selected',tab===button));
   renderContent();
  });
  renderDivisionTabs();
  renderContent();
 }catch(error){output.className='notice';output.textContent='De League-stand en het speelschema konden niet geladen worden: '+error.message;}
}


async function renderInternalCompetition(kind){
 const section=main.querySelector('.content');if(!section||!sb)return;
 const title=kind==='ladder'?'Dartsladder':'Bal Enzo League';
 if(kind==='league'){await renderLeagueOverview(section);return;}
 section.innerHTML=`<button class="back" data-go="competities">‹ Competities</button><h1>${title}</h1><div id="internal-competition" class="notice">Competitiegegevens laden…</div>`;
 const box=section.querySelector('#internal-competition');
 try{
  const [seasonRes,meRes]=await Promise.all([sb.rpc('app_get_competition_seasons'),sb.rpc('app_get_my_player')]);
  if(seasonRes.error)throw seasonRes.error;if(meRes.error)throw meRes.error;
  const seasons=(seasonRes.data?.seasons||[]).filter(s=>s.competition===kind);
  const me=meRes.data?.player;
  if(!seasons.length){box.textContent='Er is momenteel geen '+title.toLowerCase()+'seizoen beschikbaar.';return;}
  const preferred=seasons.find(s=>s.status==='active')||seasons[0];
  box.className='internal-competition';box.innerHTML=`<label class="season-picker">Seizoen<select id="season">${seasons.map(s=>`<option value="${esc(s.id)}" ${s.id===preferred.id?'selected':''}>${esc(s.name)}${s.status==='active'?' · Actief':''}</option>`).join('')}</select></label><div id="competition-data" class="notice">Laden…</div>`;
  const seasonSelect=box.querySelector('#season'),dataBox=box.querySelector('#competition-data');
  async function load(){dataBox.textContent='Competitiegegevens laden…';try{
    const seasonId=seasonSelect.value;
    const matchesRes=await sb.rpc('app_get_competition_matches',{p_season_id:seasonId,p_limit:100,p_offset:0});if(matchesRes.error)throw matchesRes.error;
    const matches=matchesRes.data?.matches||[];
    let body='';
    if(kind==='ladder'){
      const r=await sb.rpc('app_get_ladder_ranking',{p_season_id:seasonId});if(r.error)throw r.error;const ranking=r.data?.ranking||[];
      body=`<h2>Klassement</h2>${ranking.length?`<div class="ado-scroll"><table class="detail-table"><thead><tr><th>#</th><th>Speler</th><th>Status</th></tr></thead><tbody>${ranking.map(x=>`<tr class="${me&&x.player_id===me.player_id?'my-ranking-row':''}"><td>${esc(x.position)}</td><td>${esc(x.player_name)}${me&&x.player_id===me.player_id?' <b>(jij)</b>':''}</td><td>${x.active?'Actief':'Niet actief'}</td></tr>`).join('')}</tbody></table></div>`:'<p class="notice">Nog geen ranking beschikbaar.</p>'}`;
    }else{
      const r=await sb.rpc('app_get_league_divisions',{p_season_id:seasonId});if(r.error)throw r.error;const divisions=r.data?.divisions||[];
      body=divisions.map(d=>`<section class="league-division"><h2>${esc(d.name)}</h2>${(d.standings||[]).length?`<div class="ado-scroll"><table class="detail-table"><thead><tr><th>#</th><th>Speler</th><th>G</th><th>W</th><th>V</th><th>Legs</th><th>Pt</th></tr></thead><tbody>${d.standings.map(x=>`<tr class="${me&&x.player_id===me.player_id?'my-ranking-row':''}"><td>${esc(x.position)}</td><td>${esc(x.player_name)}${me&&x.player_id===me.player_id?' <b>(jij)</b>':''}</td><td>${esc(x.matches_played)}</td><td>${esc(x.matches_won)}</td><td>${esc(x.matches_lost)}</td><td>${esc(x.legs_won)}-${esc(x.legs_lost)}</td><td><b>${esc(x.points)}</b></td></tr>`).join('')}</tbody></table></div>`:'<p class="notice">Nog geen uitslagen.</p>'}</section>`).join('')||'<p class="notice">Nog geen divisies beschikbaar.</p>';
    }
    const statusLabel={scheduled:'Gepland',in_progress:'Bezig',paused:'Gepauzeerd',completed:'Gespeeld',forfeit:'Forfait',awaiting_start_confirmation:'Wacht op startbevestiging',awaiting_result_confirmation:'Wacht op resultaatbevestiging'};
    body+=`<section class="competition-fixtures"><h2>Wedstrijden</h2>${matches.length?matches.map(m=>`<article class="challenge-item"><div><b>${esc(m.player1_name)} – ${esc(m.player2_name)}</b><small>${esc(statusLabel[m.status]||m.status)} · ${esc(m.starting_score)} · Best of ${esc(m.best_of)}</small></div><strong>${m.status==='completed'||m.status==='forfeit'?`${esc(m.player1_legs)} – ${esc(m.player2_legs)}`:'–'}</strong></article>`).join(''):'<p class="notice">Nog geen wedstrijden beschikbaar.</p>'}</section>`;
    dataBox.className='competition-data';dataBox.innerHTML=body;
   }catch(e){dataBox.className='notice';dataBox.textContent='Competitiegegevens konden niet geladen worden: '+e.message;}}
  seasonSelect.onchange=load;await load();
 }catch(e){box.className='notice';box.textContent='Competitie kon niet geladen worden: '+e.message;}
}
