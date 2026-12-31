const paths={home:'M3 10 12 3 21 10 V21 H15 V14 H9 V21 H3Z',trophy:'M8 3H16V10Q16 15 12 15Q8 15 8 10Z M8 5H3V8Q3 12 8 12 M16 5H21V8Q21 12 16 12 M12 15V21 M7 21H17',target:'M12 2A10 10 0 1 0 12 22A10 10 0 1 0 12 2 M12 7A5 5 0 1 0 12 17A5 5 0 1 0 12 7 M12 11V13',user:'M12 3A4 4 0 1 0 12 11A4 4 0 1 0 12 3 M4 22V19Q4 14 12 14Q20 14 20 19V22',club:'M3 21V8L12 3 21 8V21Z M9 21V14H15V21',live:'M3 7H21V17H3Z M8 21H16 M12 17V21 M9 10L15 12 9 14Z',ladder:'M6 3V21 M18 3V21 M6 6H18 M6 12H18 M6 18H18',challenge:'M3 3L20 20 M21 3L4 20 M3 3V9 M3 3H9 M21 3H15 M21 3V9',score:'M5 2H19V22H5Z M8 6H16 M8 11H9 M15 11H16 M8 15H9 M15 15H16 M8 19H9 M15 19H16',message:'M3 5H21V18H8L3 22Z'};const icon=k=>`<svg class="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="${paths[k]||paths.target}"/></svg>`;const nav=[['home','Home','home'],['competities','Competities','trophy'],['club','Club','club'],['profiel','Profiel','user']];const items={live:['Live Scores','Volg wedstrijden live','live'],ladder:['Dartsladder','Klim naar de top','ladder'],league:['Bal Enzo League','Onze clubcompetitie','trophy'],challenge:['Challenge Match','Daag een speler uit','challenge'],score:['Scorebord','Start een wedstrijd','score'],boards:['Bordbeschikbaarheid','Bekijk de vrije dartborden','target'],messages:['Privéberichten','Spreek een wedstrijd af','message'],club:['Onze Club','Ontdek meer over Bal Enzo','club'],profiel:['Mijn profiel','Persoonlijke resultaten','user'],bull:['Bull-Enzo','ADO-team','trophy'],bar:['Barbruurs','ADO-team','trophy'],ado:['ADO','Alle reeksen en resultaten','trophy']};let fav;try{fav=JSON.parse(localStorage.getItem('darts-favorites-v1'))||['profiel','bull','bar']}catch{fav=['profiel','bull','bar']}if(!Array.isArray(fav))fav=['profiel','bull','bar'];fav=fav.filter(k=>Object.hasOwn(items,k)&&k!=='ladder');const returnToPool=new URLSearchParams(location.search).get('return')==='pool';const go=k=>{if(k==='home'&&returnToPool){const poolHome=new URL('../pool/',location.href);if(history.length>1){history.back();}else{location.assign(poolHome.href);}return;}location.hash=k;};const item=k=>`<button class="item" data-go="${k}">${icon(items[k][2])}<span><b>${items[k][0]}</b><small>${items[k][1]}</small></span>›</button>`;const main=document.querySelector('main');const appAuth=window.supabase?.createClient('https://yqrmubeihisuasgnvahn.supabase.co','sb_publishable_vxx5T3477wTrysXB2P7Srg_AAgsCASD');async function isLoggedIn(){try{if(!appAuth)return false;const {data:{user}}=await appAuth.auth.getUser();return !!user;}catch{return false;}}async function isLoggedInAdmin(){try{if(!appAuth)return false;const {data:{user}}=await appAuth.auth.getUser();if(!user)return false;const {data,error}=await appAuth.from('profiles').select('role').eq('id',user.id).single();return !error&&data?.role==='admin';}catch{return false;}}async function render(){const admin=await isLoggedInAdmin();let k=location.hash.slice(1)||'home';if(k==='ladder'){k='home';if(location.hash!=='#home')history.replaceState(null,'',location.pathname+location.search+'#home');}if(['ladder','challenge','profiel','messages','boards'].includes(k)&&!(await isLoggedIn())){try{sessionStorage.setItem('darts-auth-return',k);}catch{}k='profiel';if(location.hash!=='#profiel')history.replaceState(null,'',location.pathname+location.search+'#profiel');}if(k==='score'&&!admin){k='home';if(location.hash!=='#home')history.replaceState(null,'',location.pathname+location.search+'#home');}if(/^(team|player|match)\//.test(k)){renderDetail(k);return;}if(!nav.some(n=>n[0]===k)&&!Object.hasOwn(items,k))k='home';let active=nav.some(n=>n[0]===k)?k:['ado','bull','bar','ladder','league','live'].includes(k)?'competities':'home';for(const id of ['desktop','bottom'])document.getElementById(id).innerHTML=nav.map(([key,label,i])=>`<button data-go="${key}" class="${key===active?'active':''}" ${key===active?'aria-current="page"':''}>${icon(i)}${label}</button>`).join('');if(k==='home'){main.innerHTML=`<header class="hero"><img src="logo.png" alt="Bal Enzo"><strong>DARTS</strong></header><section class="content"><h2 class="heading">⭐ Mijn favorieten <button id="edit">Wijzig</button></h2><div class="favorites">${fav.filter(f=>f!=='score'||admin).map(f=>`<button class="favorite" data-go="${f}">${icon(items[f][2])}${items[f][0]}</button>`).join('')}</div><h2 class="heading">⚡ Snelle acties</h2><div class="push-home-strip"><div class="push-home-copy"><b>Pushmeldingen</b><small>Ontvang privéberichten en wedstrijdupdates op dit toestel.</small></div><button type="button" data-go="profiel">Instellen ›</button></div><div class="tiles">${(admin?['league','challenge','score','boards','messages']:['league','challenge','boards','messages']).map(f=>f==='boards'?`<button class="tile boards" data-go="boards"><span class="board-tile-mark" aria-hidden="true"><svg viewBox="0 0 64 64"><circle cx="32" cy="32" r="27"/><circle cx="32" cy="32" r="20"/><circle cx="32" cy="32" r="12"/><circle cx="32" cy="32" r="5"/><path d="M32 5V59M5 32H59M13 13L51 51M51 13L13 51"/></svg></span><b>${items.boards[0]}</b><small>${items.boards[1]}</small></button>`:`<button class="tile ${f}" data-go="${f}">${icon(items[f][2])}<b>${items[f][0]}</b><small>${items[f][1]}</small></button>`).join('')}</div></section>`;document.getElementById('edit').onclick=edit;await maybeShowOnboarding();return}let title=nav.find(n=>n[0]===k)?.[1]||items[k][0];let body=k==='competities'?`${item('live')}<h2 class="heading">Externe competitie</h2>${item('ado')}${item('bull')}${item('bar')}<h2 class="heading">Interne competities</h2>${item('league')}`:k==='score'?`<div class="notice">Open een van de twee vaste dartborden of gebruik het aparte derde scorebord als testomgeving op je laptop.</div><a class="item" href="tablet.html"><span><b>Dartbord 1 of 2 openen</b><small>Vaste scoreborden in de zaak</small></span>›</a><a class="item" href="tablet.html?test=3"><span><b>Testscorebord 3 openen op laptop</b><small>Afzonderlijke testregistratie; verandert niets aan bord 1 of 2</small></span>›</a>` :k==='boards'?`<div class="board-availability-intro"><span class="board-intro-mark" aria-hidden="true"><svg viewBox="0 0 64 64"><circle cx="32" cy="32" r="27"/><circle cx="32" cy="32" r="20"/><circle cx="32" cy="32" r="12"/><circle cx="32" cy="32" r="5"/><path d="M32 5V59M5 32H59M13 13L51 51M51 13L13 51"/></svg></span><div><b>Bordkalender</b><small>Bekijk per dag wanneer Bord 1 en Bord 2 bezet zijn.</small></div></div><div id="board-calendar" class="notice">Agenda laden…</div>`:k==='club'?`<div class="page-header club-page-header"><img src="logo.png" alt="" class="club-header-logo"><span>Club</span></div><div class="club-social-list">
<a class="club-pool-card" href="https://www.facebook.com/billiardsendarts" target="_blank" rel="noopener noreferrer"><span class="club-pool-icon"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M14 8h3V4h-3c-3 0-5 2-5 5v3H6v4h3v6h4v-6h3l1-4h-4V9c0-.7.3-1 1-1z"/></svg></span><span class="club-pool-info"><b>Facebook</b><small>Volg Bal Enzo op Facebook</small></span><span class="club-pool-arrow">›</span></a>
<a class="club-pool-card" href="https://www.instagram.com/balenzo_billiards_darts/" target="_blank" rel="noopener noreferrer"><span class="club-pool-icon"><svg viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.5" cy="6.5" r="1" class="club-pool-dot"/></svg></span><span class="club-pool-info"><b>Instagram</b><small>Bekijk onze foto's en updates</small></span><span class="club-pool-arrow">›</span></a>
<a class="club-pool-card" href="https://www.youtube.com/@bal-enzo_billiards_darts" target="_blank" rel="noopener noreferrer"><span class="club-pool-icon"><svg viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="6" width="18" height="12" rx="4"/><path d="M10 9l5 3-5 3z"/></svg></span><span class="club-pool-info"><b>YouTube</b><small>Bekijk video's en tutorials</small></span><span class="club-pool-arrow">›</span></a>
</div>`:k==='ado'?`${item('bull')}${item('bar')}<div class="notice">Automatische ADO-import volgt in fase 2. <a href="https://antwerpsedartsorganisatie.be/" target="_blank" rel="noopener">ADO-website</a></div>`:`<div class="notice">${items[k][1]}.<br>Dit onderdeel wordt in een volgende fase aangesloten. Er zijn nog geen echte gegevens of wedstrijden beschikbaar.</div>`;main.innerHTML=`<section class="content"><button class="back" data-go="home">‹ ${returnToPool?'Terug naar Pool':'Home'}</button><h1>${title}</h1>${body}</section>`;if(k==='profiel')renderAccount();else if(k==='challenge')renderChallengeHub();else if(['ladder','league'].includes(k))renderInternalCompetition(k);else if(['ado','bull','bar'].includes(k))renderADO(k);else if(k==='boards')renderBoardAvailability();else if(k==='messages')renderMessages(); }async function edit(){const admin=await isLoggedInAdmin();let d=document.getElementById('favorites');document.getElementById('choices').innerHTML=Object.entries(items).filter(([k])=>k!=='ladder'&&(k!=='score'||admin)).map(([k,v])=>`<label><input type="checkbox" value="${k}" ${fav.includes(k)?'checked':''}> ${v[0]}</label>`).join('');d.showModal()}document.getElementById('favorites').addEventListener('close',e=>{if(e.target.returnValue==='save'){fav=[...e.target.querySelectorAll('input:checked')].map(x=>x.value);try{localStorage.setItem('darts-favorites-v1',JSON.stringify(fav))}catch{}render()}});document.addEventListener('click',e=>{let b=e.target.closest('[data-go]');if(b)go(b.dataset.go)});window.addEventListener('hashchange',()=>{render();window.scrollTo(0,0)});

const ADO_API='https://balenzo-darts-api.nicolasmintjens-5f5.workers.dev';

const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const clubNames={bull:'Bull-Enzo',bar:'Barbruurs'};
const norm=v=>String(v).toLowerCase().replace(/[^a-z0-9]/g,'');
let adoSeason='26-27',adoDivision='Ere',adoTab='standings';
async function adoFetch(path,params){const r=await fetch(ADO_API+path+'?'+new URLSearchParams(params),{signal:AbortSignal.timeout(25000)});const d=await r.json();if(!r.ok||!d.success)throw Error(d.error||'Gegevens niet beschikbaar');return d;}
async function renderADO(k){
 const section=main.querySelector('.content');section.innerHTML=`<button class="back" data-go="competities">‹ Competities</button><h1>${esc(k==='ado'?'ADO Competitie':clubNames[k])}</h1><div class="ado-controls"><label>Seizoen<select id="ado-season">${['26-27','25-26','24-25'].map(s=>`<option value="${s}" ${s===adoSeason?'selected':''}>20${s.slice(0,2)}-20${s.slice(3)}</option>`).join('')}</select></label><label id="ado-div-label">Reeks<select id="ado-div" disabled></select></label></div><div class="ado-tabs">${[['standings','Klassement'],['calendar','Kalender'],['results','Uitslagen'],['players','Spelers'],['records','Prestaties']].map(([id,t])=>`<button data-tab="${id}" class="${adoTab===id?'selected':''}">${t}</button>`).join('')}</div><div id="ado-output" aria-live="polite" class="notice">Gegevens laden…</div><p>Bron: ADO / Teambeheer</p>`;
 const out=section.querySelector('#ado-output'), season=section.querySelector('#ado-season'), div=section.querySelector('#ado-div');let data=null,team=null,request=0;
 function paint(){if(!data)return;const rows=team?data.matches.filter(m=>m.homeId===team.teamId||m.awayId===team.teamId):data.matches;out.className='ado-output';if(adoTab==='players'||adoTab==='records'){paintRanking(out,adoTab,adoSeason,team?.team);return;}if(adoTab==='standings'){out.innerHTML=`<div class="ado-scroll"><table class="ado-table"><thead><tr>${['#','Team','M','W','G','V','P','Saldo'].map(x=>`<th>${x}</th>`).join('')}</tr></thead><tbody>${data.standings.map(t=>`<tr class="${Object.values(clubNames).some(n=>norm(n)===norm(t.team))?'ado-club':''}"><td>${esc(t.position)}</td><td><button class="ado-team" data-team="${esc(t.teamId)}">${esc(t.team)}</button></td>${[t.played,t.won,t.drawn,t.lost,t.points,t.balance].map(x=>`<td>${esc(x)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;return;}
 const list=rows.filter(m=>adoTab==='results'?m.status==='finished':m.status!=='finished').sort((a,b)=>adoTab==='results'?(b.date||'').localeCompare(a.date||''):(a.date||'9999').localeCompare(b.date||'9999'));
 out.innerHTML=(team?`<div class="notice">${esc(team.team)} <button id="ado-clear">Alle teams</button></div>`:'')+(list.length?list.map(m=>`<article class="ado-match" ${m.matchId&&m.status==='finished'?`data-go="match/${esc(m.matchId)}/${adoSeason}" tabindex="0" role="button"`: ''}><small>Speelweek ${esc(m.week)} · ${esc(m.dateLabel||'Datum volgt')}</small><div><span>${esc(m.home)}</span><b>${esc(m.score||'–')}</b><span>${esc(m.away)}</span></div></article>`).join(''):'<div class="notice">Geen wedstrijden beschikbaar.</div>');out.querySelector('#ado-clear')?.addEventListener('click',()=>{team=null;paint()});}
 function tabs(){section.querySelectorAll('[data-tab]').forEach(b=>b.classList.toggle('selected',b.dataset.tab===adoTab));}
 async function load(){const id=++request;data=null;team=null;section.querySelector('.team-shortcut')?.remove();out.className='notice';out.textContent='Gegevens laden…';div.disabled=true;try{const d=await adoFetch('/ado/divisions',{season:adoSeason});if(id!==request||!section.isConnected)return;div.innerHTML=d.divisions.map(x=>`<option value="${esc(x.code)}">${esc(x.name)}</option>`).join('');if(!d.divisions.some(x=>x.code===adoDivision))adoDivision=d.divisions[0].code;div.value=adoDivision;
 if(k==='ado'){data=await adoFetch('/ado/league',{season:adoSeason,division:adoDivision});}else{for(const x of d.divisions){if(id!==request||!section.isConnected)return;const league=await adoFetch('/ado/league',{season:adoSeason,division:x.code});const found=league.standings.find(t=>norm(t.team)===norm(clubNames[k]));if(found){data=league;team=found;div.value=x.code;break;}}if(!data)throw Error('Team niet gevonden in dit seizoen');}
 if(id!==request||!section.isConnected)return;div.disabled=k!=='ado';if(team){const btn=document.createElement('button');btn.className='item own-name';btn.textContent='Teamprofiel · '+team.team+' ›';btn.onclick=()=>go('team/'+team.teamId+'/'+adoSeason);section.querySelector('.team-shortcut')?.remove();btn.classList.add('team-shortcut');section.querySelector('.ado-controls').after(btn);}paint();}catch(e){if(id!==request||!section.isConnected)return;out.className='notice';out.textContent=e.message+' ';const retry=document.createElement('button');retry.textContent='Opnieuw proberen';retry.onclick=load;out.append(retry);div.disabled=k!=='ado';}}
 season.onchange=()=>{adoSeason=season.value;load()};div.onchange=()=>{adoDivision=div.value;load()};section.querySelectorAll('[data-tab]').forEach(b=>b.onclick=()=>{adoTab=b.dataset.tab;tabs();paint()});out.addEventListener('click',e=>{const b=e.target.closest('[data-team]');if(!b||!data)return;go('team/'+b.dataset.team+'/'+adoSeason)});load();
}

async function renderBoardAvailability(){
 const out=main.querySelector('#board-calendar');if(!out)return;
 const today=new Date();today.setHours(0,0,0,0);let selected=new Date(today),fixtures=[],reservations=[],pendingReservations=[],blackouts=[],openingHours=[],bookingOpen=false,boardCalendarNeedsRefresh=false;
 const dateKey=d=>`${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;
 const parseADODate=v=>{if(!v)return null;const s=String(v);let m=s.match(/^(\d{2})-(\d{2})-(\d{4})/);if(m)return new Date(+m[3],+m[2]-1,+m[1]);m=s.match(/^(\d{4})-(\d{2})-(\d{2})/);if(m)return new Date(+m[1],+m[2]-1,+m[3]);return null;};
 const label=d=>new Intl.DateTimeFormat('nl-BE',{weekday:'long',day:'numeric',month:'long',year:'numeric'}).format(d);
 const dateTimeLabel=v=>new Intl.DateTimeFormat('nl-BE',{weekday:'short',day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'}).format(new Date(v));
 const localDatePlus=(d,days)=>{const x=new Date(d);x.setDate(x.getDate()+days);return x;};
 const timeMinutes=value=>{const [h,m]=String(value||'00:00').slice(0,5).split(':').map(Number);return h*60+m;};
 function visibleHoursFor(date){
  const current=openingHours.find(x=>Number(x.day_of_week)===date.getDay());
  if(!current?.is_open)return [];
  const start=timeMinutes(current.opens_at),close=timeMinutes(current.closes_at),end=close>start?close:1440+close;
  const result=[];
  for(let m=start;m<end;m+=60){const offset=Math.floor(m/1440),minute=m%1440;result.push({label:`${String(Math.floor(minute/60)).padStart(2,'0')}:${String(minute%60).padStart(2,'0')}`,offset});}
  return result;
 }
 async function loadDay(){
  if(!sb||!(await isLoggedIn()))throw Error('Log in om je bordkalender te bekijken.');
  const from=localDatePlus(selected,-1),to=localDatePlus(selected,60);
  const [r,hoursResult]=await Promise.all([sb.rpc('app_get_board_calendar',{p_from:dateKey(from),p_to:dateKey(to)}),sb.rpc('app_get_club_opening_hours')]);
  if(r.error)throw r.error;
  if(hoursResult.error)throw hoursResult.error;
  openingHours=hoursResult.data?.hours||[];
  reservations=r.data?.reservations||[];
  pendingReservations=r.data?.pending_reservations||[];
  blackouts=r.data?.blackouts||[];
 }
 function reservationAt(board,rowTime){
  return reservations.find(r=>{
   if(Number(r.board_number)!==board)return false;
   const start=new Date(r.scheduled_at),end=new Date(start.getTime()+Number(r.duration_minutes||60)*60000);
   return rowTime>=start&&rowTime<end;
  });
 }
 function pendingAt(board,rowTime){
  return pendingReservations.find(r=>{
   if(Number(r.board_number)!==board)return false;
   const start=new Date(r.scheduled_at),end=new Date(start.getTime()+Number(r.duration_minutes||60)*60000);
   return rowTime>=start&&rowTime<end;
  });
 }
 async function draw(){
  // Een ADO-refresh mag een open reservatievenster nooit overschrijven.
  if(bookingOpen)return;
  const key=dateKey(selected),dayFixtures=fixtures.filter(f=>f.date&&dateKey(f.date)===key),dayBlackouts=blackouts.filter(f=>f.match_date===key),myPending=pendingReservations.slice().sort((a,b)=>new Date(a.scheduled_at)-new Date(b.scheduled_at)),daySlots=visibleHoursFor(selected);
  const isAdmin=await isLoggedInAdmin();
  out.className='board-calendar';
  const pendingHtml=myPending.length?`<section class="board-proposals"><h3>Reservatie- en Challengevoorstellen</h3>${myPending.map(r=>{
   const isChallenge=r.request_type==='challenge';
   const other=r.can_respond?'Je tegenstander wacht op jouw akkoord.':r.can_cancel?'Je voorstel wacht op akkoord van je tegenstander.':'Openstaand voorstel';
   const title=`${esc(r.player1_name)} – ${esc(r.player2_name)}`;
   const typeLabel=isChallenge?'Nieuwe Challenge':'Bestaande wedstrijd';
   const actions=isChallenge
    ? `${r.can_respond?`<button type="button" class="auth-primary" data-calendar-challenge-response="accept" data-challenge-id="${esc(r.id)}">Challenge + reservatie aanvaarden</button><button type="button" class="auth-secondary" data-calendar-challenge-response="decline" data-challenge-id="${esc(r.id)}">Weigeren</button>`:''}${r.can_cancel?`<button type="button" class="auth-secondary" data-calendar-challenge-cancel="${esc(r.id)}">Intrekken</button>`:''}`
    : `${r.can_respond?`<button type="button" class="auth-primary" data-reservation-accept="${esc(r.id)}">Goedkeuren</button><button type="button" class="auth-secondary" data-reservation-decline="${esc(r.id)}">Weigeren</button>`:''}${r.can_cancel?`<button type="button" class="auth-secondary" data-reservation-cancel="${esc(r.id)}">Voorstel intrekken</button>`:''}`;
   return `<article class="board-proposal"><div class="board-proposal-main"><b>${title}</b><span>Bord ${Number(r.board_number)} · ${dateTimeLabel(r.scheduled_at)} · ${Number(r.duration_minutes)} min</span><small>${typeLabel} · ${esc(other)}${isChallenge&&r.starting_score?` · ${esc(r.starting_score)} · Best of ${esc(r.best_of)}`:''}</small></div><div class="board-proposal-actions">${actions}</div></article>`;
  }).join('')}</section>`:`<p class="board-calendar-footnote">Geen openstaande reservatie- of Challengevoorstellen.</p>`;
  out.innerHTML=`${pendingHtml}<div class="board-calendar-controls"><button type="button" id="board-prev" aria-label="Vorige dag">‹</button><label><span>Datum</span><input id="board-date" type="date" value="${key}"></label><button type="button" id="board-next" aria-label="Volgende dag">›</button></div><div class="board-day-title">${esc(label(selected))}</div><p class="board-calendar-hint">Tik op een uur of op een vrij vak om een wedstrijd te plannen.</p><div id="board-book-form" class="board-book-form" aria-live="polite"></div>${daySlots.length ? `<div class="board-agenda"><div class="board-agenda-head"><span>UUR</span><b>BORD 1</b><b>BORD 2</b></div>${daySlots.map(slot=>{
   const hour=slot.label,slotDate=localDatePlus(selected,slot.offset),rowTime=new Date(`${dateKey(slotDate)}T${hour}:00`);
   const blockingFixture=fixtures.find(f=>{if(!f.date)return false;const start=new Date(`${dateKey(f.date)}T20:00`),end=new Date(start);end.setDate(end.getDate()+1);end.setHours(1,0,0,0);return rowTime>=start&&rowTime<end;});
   const blockingManual=blackouts.find(b=>{const start=new Date(`${b.match_date}T20:00`),end=new Date(start);end.setDate(end.getDate()+1);end.setHours(1,0,0,0);return rowTime>=start&&rowTime<end;});
   const isBlocked=!!(blockingFixture||blockingManual);
   return `<div class="board-agenda-row"><button type="button" class="board-agenda-hour" data-select-hour="${hour}" data-slot-offset="${slot.offset}" aria-label="Kies een dartbord om ${hour}">${hour}</button>${[1,2].map(board=>{
    const booking=reservationAt(board,rowTime),proposal=pendingAt(board,rowTime);
    const isStart=booking&&Math.abs(new Date(booking.scheduled_at).getTime()-rowTime.getTime())<60000;
    const proposalStart=proposal&&Math.abs(new Date(proposal.scheduled_at).getTime()-rowTime.getTime())<60000;
    const unavailable=isBlocked||!!booking||!!proposal;
    const title=booking?`${esc(booking.player1_name)} – ${esc(booking.player2_name)}`:proposal?`${esc(proposal.player1_name)} – ${esc(proposal.player2_name)}`:'';
    const sub=booking?(isStart?(booking.competition==='league'?'Bal Enzo League':'Challenge')+' · Definitief':'Gereserveerd'):proposal?(proposal.request_type==='challenge'?'Nieuwe Challenge · Wacht op akkoord':proposalStart?'Wacht op akkoord':'Voorstel'):'';
    return `<button type="button" class="board-agenda-cell ${isBlocked?'occupied':''} ${booking?'booked':''} ${proposal?'pending':''} ${unavailable?'':'available'}" ${unavailable?'disabled':`data-book-board="${board}" data-book-hour="${hour}" data-book-offset="${slot.offset}" aria-label="Reserveer Bord ${board} om ${hour}" title="Reserveer Bord ${board} om ${hour}"`}>${isBlocked?`<b>${esc(blockingFixture?.club||blockingManual?.club_name||'Thuismatch')}</b><small>Beide borden geblokkeerd</small>`:booking||proposal?`<b>${title||'Bezet'}</b><small>${esc(sub)}</small>`:'<span class="board-free-label">Vrij +</span>'}</button>`;
   }).join('')}</div>`;
  }).join('')}</div>` : `<div class="board-calendar-closed notice">Bal Enzo is op deze dag gesloten volgens de ingestelde openingsuren.</div>`}${dayFixtures.length||dayBlackouts.length?`<p class="board-calendar-footnote">Thuismatchblokkeringen voor deze datum: ${[...dayFixtures.map(f=>esc(f.club)+' – '+esc(f.opponent||'tegenstander onbekend')),...dayBlackouts.map(f=>esc(f.club_name)+' – '+esc(f.opponent_name))].join('; ')}. Beide borden zijn van 20:00 tot 01:00 geblokkeerd.</p>`:'<p class="board-calendar-footnote">Vrije tijdstippen blijven leeg. Selecteer een leeg uur om een wedstrijd voor te stellen. De reservatie wordt pas definitief na akkoord van beide spelers.</p>'}${isAdmin?`<details class="board-admin-block"><summary>Thuismatch handmatig blokkeren</summary><form id="board-blackout-form"><label>Club<select name="club"><option>Bull-Enzo</option><option>Barbruurs</option></select></label><label>Tegenstander<input name="opponent" required maxlength="120"></label><label>Reeks<input name="division" maxlength="80"></label><button class="auth-primary">Blokkering toevoegen</button><p class="auth-message"></p></form></details>`:''}`;
  out.querySelector('#board-prev').onclick=async()=>{selected.setDate(selected.getDate()-1);await refreshCalendar();};
  out.querySelector('#board-next').onclick=async()=>{selected.setDate(selected.getDate()+1);await refreshCalendar();};
  out.querySelector('#board-date').onchange=async e=>{if(e.target.value){const [y,m,d]=e.target.value.split('-').map(Number);selected=new Date(y,m-1,d);await refreshCalendar();}};
  out.querySelectorAll('[data-book-board]').forEach(b=>b.onclick=()=>openBooking(Number(b.dataset.bookBoard),b.dataset.bookHour,[Number(b.dataset.bookBoard)],Number(b.dataset.bookOffset||0)));
  out.querySelectorAll('[data-select-hour]').forEach(b=>b.onclick=()=>chooseBoardForHour(b.dataset.selectHour,Number(b.dataset.slotOffset||0)));
  out.querySelectorAll('[data-reservation-accept]').forEach(b=>b.onclick=()=>respondReservation(b.dataset.reservationAccept,true));
  out.querySelectorAll('[data-reservation-decline]').forEach(b=>b.onclick=()=>respondReservation(b.dataset.reservationDecline,false));
  out.querySelectorAll('[data-reservation-cancel]').forEach(b=>b.onclick=()=>cancelReservation(b.dataset.reservationCancel));
  out.querySelectorAll('[data-calendar-challenge-response]').forEach(b=>b.onclick=()=>respondChallengeCalendar(b.dataset.challengeId,b.dataset.calendarChallengeResponse==='accept'));
  out.querySelectorAll('[data-calendar-challenge-cancel]').forEach(b=>b.onclick=()=>cancelChallengeCalendar(b.dataset.calendarChallengeCancel));
  const blackoutForm=out.querySelector('#board-blackout-form');if(blackoutForm)blackoutForm.onsubmit=async e=>{e.preventDefault();const v=Object.fromEntries(new FormData(blackoutForm));const r=await sb.from('board_blackouts').insert({match_date:key,club_name:v.club,opponent_name:v.opponent,division:v.division||null,created_by:(await sb.auth.getUser()).data.user.id});const msg=blackoutForm.querySelector('.auth-message');if(r.error)msg.textContent=r.error.message;else{await refreshCalendar();}};
 }
 function chooseBoardForHour(hour,slotOffset=0){
  const hourButton=[...out.querySelectorAll('[data-select-hour]')].find(x=>x.dataset.selectHour===hour&&Number(x.dataset.slotOffset||0)===slotOffset);
  const row=hourButton?.closest('.board-agenda-row');
  const available=[...(row?.querySelectorAll('[data-book-board]')||[])].map(cell=>Number(cell.dataset.bookBoard));
  openBooking(null,hour,available,slotOffset);
 }
 function closeBooking(){bookingOpen=false;const box=out.querySelector('#board-book-form');if(box)box.replaceChildren();if(boardCalendarNeedsRefresh){boardCalendarNeedsRefresh=false;refreshCalendar();}}
 async function refreshCalendar(){bookingOpen=false;boardCalendarNeedsRefresh=false;try{await loadDay();await draw();}catch(e){out.insertAdjacentHTML('afterbegin',`<p class="notice">${esc(e.message||e)}</p>`);}}
 async function respondReservation(id,accept){
  const verb=accept?'goedkeuren':'weigeren';if(!confirm(`Wil je dit reservatievoorstel ${verb}?`))return;
  try{const r=await sb.rpc('respond_board_reservation_request',{p_request_id:id,p_accept:accept});if(r.error)throw r.error;await refreshCalendar();}catch(e){alert(e.message||String(e));}
 }
 async function cancelReservation(id){
  if(!confirm('Wil je je reservatievoorstel intrekken?'))return;
  try{const r=await sb.rpc('cancel_board_reservation_request',{p_request_id:id});if(r.error)throw r.error;await refreshCalendar();}catch(e){alert(e.message||String(e));}
 }
 async function respondChallengeCalendar(id,accept){
  const verb=accept?'aanvaarden inclusief het voorgestelde bordmoment':'weigeren';
  if(!confirm(`Wil je deze Challenge ${verb}?`))return;
  try{
   const r=await sb.rpc('respond_to_challenge',{p_challenge_id:id,p_accept:accept});
   if(r.error)throw r.error;
   await refreshCalendar();
   if(accept)alert('Challenge aanvaard. De voorgestelde datum, het uur en het dartbord zijn nu definitief ingepland.');
  }catch(e){alert(e.message||String(e));}
 }
 async function cancelChallengeCalendar(id){
  if(!confirm('Wil je deze Challenge en het bijbehorende reservatievoorstel intrekken?'))return;
  try{const r=await sb.rpc('cancel_challenge',{p_challenge_id:id});if(r.error)throw r.error;await refreshCalendar();}catch(e){alert(e.message||String(e));}
 }
 async function openBooking(board,hour,availableBoards=null,slotOffset=0){
  const box=out.querySelector('#board-book-form');if(!box)return;
  bookingOpen=true;
  const options=availableBoards|| (board?[Number(board)]:[]);
  const appointmentDate=localDatePlus(selected,slotOffset);
  const localDate=dateKey(appointmentDate);
  const local=new Date(`${localDate}T${hour}:00`);
  const scheduledAt=local.toISOString();
  const initialBoard=board|| (options.length===1?options[0]:null);
  const boardOptions=options.map(n=>`<option value="${n}" ${initialBoard===n?'selected':''}>Bord ${n}</option>`).join('');
  const showMessage=(heading,body)=>{
   box.innerHTML=`<div class="board-book-message"><b>${esc(heading)}</b><p>${esc(body)}</p><button type="button" class="auth-secondary" id="board-book-close">Sluiten</button></div>`;
   box.querySelector('#board-book-close').onclick=closeBooking;
   box.scrollIntoView({behavior:'smooth',block:'center'});
  };
  box.innerHTML=`<div class="board-book-message" role="status"><b>${esc(hour)} · Wedstrijd plannen</b><p>Wedstrijden en spelers laden…</p></div>`;
  box.scrollIntoView({behavior:'smooth',block:'center'});
  if(!options.length){showMessage(`${hour} · Geen vrij dartbord`,'Beide borden zijn op dit uur bezet of geblokkeerd. Kies een ander uur.');return;}
  if(!sb||!(await isLoggedIn())){showMessage('Inloggen vereist','Log in om een League-wedstrijd of nieuwe Challenge voor te stellen.');return;}
  try{
   const [matchesR,meR,playersR]=await Promise.all([
    sb.rpc('app_get_bookable_matches'),
    sb.rpc('app_get_my_competition_players'),
    sb.rpc('app_get_challenge_players')
   ]);
   const isAdmin=await isLoggedInAdmin();
   if(matchesR.error)throw matchesR.error;
   if(meR.error)throw meR.error;
   if(playersR.error)throw playersR.error;
   const matches=Array.isArray(matchesR.data)?matchesR.data:[];
   const leagueMe=meR.data?.league_player;
   const me=meR.data?.club_player||null;
   const leagueMatches=leagueMe?.player_id?matches.filter(m=>m.competition==='league'&&[m.player1_id,m.player2_id].includes(leagueMe.player_id)):[];
   const challengeMatches=me?.player_id?matches.filter(m=>m.competition==='challenge'&&[m.player1_id,m.player2_id].includes(me.player_id)):[];
   const opponents=playersR.error?[]:(playersR.data?.players||[]);
   const challengePlayerOptions=opponents.length>=2?opponents.map(p=>`<option value="${esc(p.player_id)}">${esc(p.player_name)}</option>`).join(''):'';
   const scrollForm=()=>box.scrollIntoView({behavior:'smooth',block:'center'});
   const backButton=`<button type="button" class="auth-secondary" data-book-back>‹ Terug</button>`;
   const durationOptions=`<option value="30">30 minuten</option><option value="60" selected>60 minuten</option><option value="90">90 minuten</option><option value="120">120 minuten</option>`;

   function renderTypeChoice(){
    box.innerHTML=`<div class="board-booking-stack">
     <h3 class="board-book-title">${esc(localDate)} · ${esc(hour)}</h3>
     <section class="board-book-section board-book-choice">
      <h3>Wat wil je inplannen?</h3>
      <p class="board-book-description">Kies welk type wedstrijd je op dit tijdstip wilt spelen.</p>
      <form id="board-book-type-form">
       <div class="board-book-kind-grid">
        <label class="board-book-kind-option"><input type="radio" name="kind" value="challenge" required ${me?.player_id||isAdmin?"":"disabled"}><span><b>⚔️ Challenge match</b><small>${me?.player_id||isAdmin?"Kies twee spelers en stel meteen het bordmoment voor.":"Voor Challenges blijft een gekoppeld clubspelersprofiel nodig."}</small></span></label>
        <label class="board-book-kind-option"><input type="radio" name="kind" value="league" required ${leagueMe?.player_id?"":"disabled"}><span><b>🏆 Bal Enzo League</b><small>${leagueMe?.player_id?'Kies een League-wedstrijd die je nog moet spelen.':'Je hebt geen League-deelname om in te plannen.'}</small></span></label>
       </div>
       <div class="board-book-step-actions"><button type="button" class="auth-secondary" id="board-book-cancel">Sluiten</button><button type="submit" class="auth-primary" id="board-book-next" disabled>Volgende</button></div>
      </form>
     </section>
    </div>`;
    box.querySelector('#board-book-cancel').onclick=closeBooking;
    const form=box.querySelector('#board-book-type-form'),next=box.querySelector('#board-book-next');
    form.querySelectorAll('input[name="kind"]').forEach(r=>r.onchange=()=>{next.disabled=false;});
    form.onsubmit=e=>{e.preventDefault();const kind=new FormData(form).get('kind');if(kind==='challenge')renderChallenge();else if(kind==='league')renderLeagueMatches();};
    scrollForm();
   }

   function renderChallenge(){
    if(!me?.player_id&&!isAdmin){box.innerHTML=`<div class="board-booking-stack">${backButton}<section class="board-book-section"><h3>Challenge match</h3><p class="board-book-description">Voor Challenges blijft een gekoppeld clubspelersprofiel nodig. Je kunt wel gewoon je League-wedstrijden plannen met je app-account.</p></section><button type="button" class="auth-secondary" id="board-book-cancel">Sluiten</button></div>`;box.querySelector('[data-book-back]').onclick=renderTypeChoice;box.querySelector('#board-book-cancel').onclick=closeBooking;scrollForm();return;}
    const existingChallengeHtml=challengeMatches.length?`<section class="board-book-section board-existing-challenge">
     <h3>Bestaande Challenge inplannen</h3>
     <p class="board-book-description">Kies een eerder aanvaarde Challenge die je nog moet spelen.</p>
     <form id="board-existing-challenge-form">
      <label>Wedstrijd<select name="match" required><option value="">Kies je Challenge</option>${challengeMatches.map(m=>`<option value="${esc(m.id)}">${esc(m.player1_name)} – ${esc(m.player2_name)}</option>`).join('')}</select></label>
      <label>Dartbord<select name="board" required><option value="">Kies een dartbord</option>${boardOptions}</select></label>
      <label>Speelduur<select name="duration">${durationOptions}</select></label>
      <button class="auth-primary">Reservatievoorstel versturen</button><p class="auth-message" role="status"></p>
     </form>
    </section>`:'';
    const newChallengeHtml=challengePlayerOptions?`<section class="challenge-create board-book-section board-new-challenge">
     <h3>Nieuwe Challenge voorstellen</h3>
     <p class="board-book-description">${isAdmin?'Kies als beheerder zelf beide spelers.':'Kies jezelf als Speler 1 en selecteer daarna Speler 2.'} De tweede speler ontvangt de uitdaging. Beide spelers hebben een persoonlijke PIN nodig om de wedstrijd op het scorebord te starten.</p>
     <form id="board-new-challenge-form">
      <label>Speler 1<select name="player1" required><option value="">Kies speler 1</option>${challengePlayerOptions}</select></label>
      <label>Speler 2<select name="player2" required><option value="">Kies speler 2</option>${challengePlayerOptions}</select></label>
      <div class="challenge-form-grid"><label>Startscore<select name="score"><option value="501" selected>501</option><option value="301">301</option><option value="701">701</option></select></label><label>Best of<select name="best"><option value="1">1 leg</option><option value="3">3 legs</option><option value="5" selected>5 legs</option><option value="7">7 legs</option><option value="9">9 legs</option><option value="11">11 legs</option><option value="13">13 legs</option><option value="15">15 legs</option><option value="17">17 legs</option></select></label></div>
      <label>Dartbord<select name="board" required><option value="">Kies een dartbord</option>${boardOptions}</select></label>
      <label>Speelduur<select name="duration">${durationOptions}</select></label>
      <label>Bericht (optioneel)<input name="message" maxlength="500" placeholder="Bijvoorbeeld: tot dan!" /></label>
      <button class="auth-primary">Challenge + reservatie voorstellen</button><p class="auth-message" role="status"></p>
     </form>
    </section>`:`<section class="board-book-section"><h3>Nieuwe Challenge voorstellen</h3><p class="board-book-description">Er zijn momenteel onvoldoende spelers met een gekoppeld appaccount om twee deelnemers te kiezen.</p></section>`;
    if(!challengeMatches.length&&!challengePlayerOptions){
     box.innerHTML=`<div class="board-booking-stack">${backButton}<section class="board-book-section"><h3>Challenge match</h3><p class="board-book-description">Er is nog geen aanvaarde Challenge beschikbaar en er zijn momenteel onvoldoende spelers met een gekoppeld appaccount om twee deelnemers te kiezen.</p><button type="button" class="auth-secondary" id="board-book-cancel">Sluiten</button></section></div>`;
     box.querySelector('[data-book-back]').onclick=renderTypeChoice;box.querySelector('#board-book-cancel').onclick=closeBooking;scrollForm();return;
    }
    box.innerHTML=`<div class="board-booking-stack">${backButton}
     <h3 class="board-book-title">${esc(localDate)} · ${esc(hour)}</h3>
     ${existingChallengeHtml}${newChallengeHtml}
     <button type="button" class="auth-secondary" id="board-book-cancel">Sluiten</button>
    </div>`;
    box.querySelector('[data-book-back]').onclick=renderTypeChoice;
    box.querySelector('#board-book-cancel').onclick=closeBooking;

    const existingForm=box.querySelector('#board-existing-challenge-form');
    if(existingForm)existingForm.onsubmit=async e=>{
     e.preventDefault();
     const form=e.currentTarget,v=Object.fromEntries(new FormData(form)),btn=form.querySelector('.auth-primary'),msg=form.querySelector('.auth-message');
     if(!v.match||!v.board){msg.textContent='Kies een Challenge en een dartbord.';return;}
     btn.disabled=true;msg.textContent='Reservatievoorstel versturen…';
     try{
      const r=await sb.rpc('create_board_reservation',{p_board_number:Number(v.board),p_match_id:v.match,p_scheduled_at:scheduledAt,p_duration_minutes:Number(v.duration)});
      if(r.error)throw r.error;
      alert(r.data?.message||'Voorstel verstuurd. De tegenstander moet dit nog goedkeuren.');
      await refreshCalendar();
     }catch(error){msg.textContent=error.message||String(error);btn.disabled=false;}
    };

    const challengeForm=box.querySelector('#board-new-challenge-form');
    if(challengeForm)challengeForm.onsubmit=async e=>{
     e.preventDefault();
     const form=e.currentTarget,v=Object.fromEntries(new FormData(form)),btn=form.querySelector('.auth-primary'),msg=form.querySelector('.auth-message');
     if(!v.player1||!v.player2||!v.board||v.player1===v.player2){msg.textContent='Kies twee verschillende spelers en een dartbord.';return;}
     if(!isAdmin&&me?.player_id&&v.player1!==me.player_id){msg.textContent='Kies jezelf als Speler 1.';return;}
     btn.disabled=true;msg.textContent='Challenge en reservatievoorstel versturen…';
     try{
      const r=await sb.rpc('create_scheduled_challenge_for_players',{
       p_player1_id:v.player1,p_player2_id:v.player2,p_board_number:Number(v.board),p_scheduled_at:scheduledAt,
       p_duration_minutes:Number(v.duration),p_starting_score:Number(v.score),
       p_best_of:Number(v.best),p_double_out:true,p_message:v.message||null
      });
      if(r.error)throw r.error;
      alert(r.data?.message||'Challenge en reservatievoorstel verstuurd. Speler 2 moet de uitdaging en het bordmoment goedkeuren.');
      await refreshCalendar();
     }catch(error){msg.textContent=error.message||String(error);btn.disabled=false;}
    };
    scrollForm();
   }
   function renderLeagueMatches(){
    if(!leagueMe?.player_id){box.innerHTML=`<div class="board-booking-stack">${backButton}<section class="board-book-section"><h3>Bal Enzo League</h3><p class="board-book-description">Je hebt geen actieve League-inschrijving. Je kunt wel een Challenge plannen door twee spelers te kiezen.</p></section><button type="button" class="auth-secondary" id="board-book-cancel">Sluiten</button></div>`;box.querySelector('[data-book-back]').onclick=renderTypeChoice;box.querySelector('#board-book-cancel').onclick=closeBooking;scrollForm();return;}
    if(!leagueMatches.length){
     box.innerHTML=`<div class="board-booking-stack">${backButton}<section class="board-book-section"><h3>Bal Enzo League</h3><p class="board-book-description">Je hebt momenteel geen openstaande League-wedstrijden die je kunt inplannen. Controleer of je bent ingeschreven in een actieve reeks en of de wedstrijden voor jouw reeks zijn aangemaakt.</p><button type="button" class="auth-secondary" id="board-book-cancel">Sluiten</button></section></div>`;
     box.querySelector('[data-book-back]').onclick=renderTypeChoice;box.querySelector('#board-book-cancel').onclick=closeBooking;scrollForm();return;
    }
    const matchOptions=leagueMatches.map((m,i)=>{
     const mineIsOne=m.player1_id===leagueMe.player_id;
     const mineName=mineIsOne?m.player1_name:m.player2_name;
     const opponentName=mineIsOne?m.player2_name:m.player1_name;
     const state=m.status==='postponed'?'Uitgesteld':'Nog te spelen';
     let scheduled='';
     if(m.scheduled_at){const d=new Date(m.scheduled_at);if(!Number.isNaN(d.getTime()))scheduled=` · ${dateTimeLabel(d)}`;}
     return `<label class="board-league-match-option"><input type="radio" name="match" value="${esc(m.id)}" required><span><b>${esc(mineName||leagueMe.player_name||'Jij')} – ${esc(opponentName||'Tegenstander')}</b><small>Bal Enzo League · ${state}${scheduled}</small></span></label>`;
    }).join('');
    box.innerHTML=`<div class="board-booking-stack">${backButton}
     <h3 class="board-book-title">${esc(localDate)} · ${esc(hour)}</h3>
     <section class="board-book-section board-league-book-section">
      <h3>Jouw openstaande League-wedstrijden</h3>
      <p class="board-book-description">Dit zijn jouw niet-afgewerkte League-wedstrijden. Je app-account is voldoende om ze te plannen. Kies de wedstrijd die je op dit tijdstip wilt spelen.</p>
      <form id="board-league-match-form">
       <div class="board-league-match-list">${matchOptions}</div>
       <label>Dartbord<select name="board" required><option value="">Kies een dartbord</option>${boardOptions}</select></label>
       <label>Speelduur<select name="duration">${durationOptions}</select></label>
       <button class="auth-primary">League-reservatie voorstellen</button><p class="auth-message" role="status"></p>
      </form>
     </section>
     <button type="button" class="auth-secondary" id="board-book-cancel">Sluiten</button>
    </div>`;
    box.querySelector('[data-book-back]').onclick=renderTypeChoice;
    box.querySelector('#board-book-cancel').onclick=closeBooking;
    const leagueForm=box.querySelector('#board-league-match-form');
    leagueForm.onsubmit=async e=>{
     e.preventDefault();
     const form=e.currentTarget,v=Object.fromEntries(new FormData(form)),btn=form.querySelector('.auth-primary'),msg=form.querySelector('.auth-message');
     if(!v.match||!v.board){msg.textContent='Kies een League-wedstrijd en een dartbord.';return;}
     btn.disabled=true;msg.textContent='League-reservatievoorstel versturen…';
     try{
      const r=await sb.rpc('create_board_reservation',{p_board_number:Number(v.board),p_match_id:v.match,p_scheduled_at:scheduledAt,p_duration_minutes:Number(v.duration)});
      if(r.error)throw r.error;
      alert(r.data?.message||'League-reservatievoorstel verstuurd. De tegenstander moet dit nog goedkeuren.');
      await refreshCalendar();
     }catch(error){msg.textContent=error.message||String(error);btn.disabled=false;}
    };
    scrollForm();
   }

   renderTypeChoice();
  }catch(e){showMessage('Reserveren lukt momenteel niet',e.message||String(e));}
 }
 async function refreshADO(){
  try{
   const divisions=await adoFetch('/ado/divisions',{season:'26-27'});fixtures=[];
   for(const d of divisions.divisions||[]){
    const league=await adoFetch('/ado/league',{season:'26-27',division:d.code});
    for(const m of (league.matches||[])){
     const club=Object.keys(clubNames).find(k=>norm(m.home)===norm(clubNames[k]));
     if(club)fixtures.push({date:parseADODate(m.date||m.dateLabel),club:clubNames[club],homeClub:true,opponent:m.away,division:d.name,match:m});
    }
   }
   if(sb&&await isLoggedInAdmin()){
    const user=(await sb.auth.getUser()).data.user;
    const sync=fixtures.filter(f=>f.date).map(f=>({match_date:dateKey(f.date),club_name:f.club,opponent_name:f.opponent||'ADO-thuismatch',division:f.division||null,created_by:user.id}));
    if(sync.length){const saved=await sb.from('board_blackouts').upsert(sync,{onConflict:'match_date,club_name,opponent_name'});if(saved.error)console.warn('ADO-speeldatums konden niet in de bordkalender worden opgeslagen:',saved.error.message);}
   }
   if(!bookingOpen){await loadDay();await draw();}else{boardCalendarNeedsRefresh=true;}
  }catch(e){
   fixtures=[];
   console.warn('ADO-kalender tijdelijk niet beschikbaar; eigen kalender blijft actief:',e.message||e);
   if(!bookingOpen)await draw();else{boardCalendarNeedsRefresh=true;}
  }
 }
 try{await loadDay();await draw();refreshADO();}
 catch(e){out.className='notice';out.textContent='Je eigen bordkalender kon niet worden geladen: '+(e.message||e);}
}
function own(n){return Object.values(clubNames).some(x=>norm(x)===norm(n))?'own-name':''}
function decode(v){return String(v??'').replace(/&amp;/g,'&').replace(/&quot;/g,'"').replace(/&#39;/g,"'")}
function person(p,s){return `<button class="ado-team" data-go="player/${esc(p.playerId)}/${s}">${esc(decode(p.name))}</button>`}
function teamLink(n,id,s){return id?`<button class="ado-team ${own(n)}" data-go="team/${esc(id)}/${s}">${esc(decode(n))}</button>`:esc(n)}
function fixtureCard(m,s,id){let result=id&&m.status==='finished'?(m.homeId===id?m.homeScore-m.awayScore:m.awayScore-m.homeScore):0;return `<article class="ado-match" ${m.matchId&&m.status==='finished'?`data-go="match/${esc(m.matchId)}/${s}" role="button" tabindex="0"`:''}><small>${esc(m.dateLabel||'Datum volgt')} · ${m.competition==='cup'?'Beker':'Competitie'}</small><div><span class="${own(m.home)}">${esc(m.home)}</span><b class="${result>0?'win':result<0?'loss':''}">${esc(m.score||'–')}</b><span class="${own(m.away)}">${esc(m.away)}</span></div></article>`}
function table(headers,rows){return `<div class="ado-scroll"><table class="detail-table"><thead><tr>${headers.map(x=>`<th>${esc(x)}</th>`).join('')}</tr></thead><tbody>${rows.map(r=>`<tr>${r.map(x=>`<td>${x}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`}
function empty(){return '<div class="notice">Geen gegevens beschikbaar.</div>'}
async function paintRanking(out,kind,s,team){const token=Symbol();out.rankToken=token;out.innerHTML=`${kind==='records'?'<select class="detail-select" id="record-type"><option value="1">180’s</option><option value="2">Hoogste finishes</option><option value="3">Snelste legs</option><option value="4">171’s</option></select>':''}<input class="detail-select" placeholder="Zoek speler of team" aria-label="Zoek speler of team"><div class="rank-list">Gegevens laden…</div>`;const list=out.querySelector('.rank-list'),input=out.querySelector('input'),select=out.querySelector('select');let req=0;async function load(){const r=++req;list.textContent='Gegevens laden…';try{const d=await adoFetch(kind==='players'?'/ado/players':'/ado/achievements',{season:s,...(select?{type:select.value}:{})});if(r!==req||out.rankToken!==token||!list.isConnected)return;const data=(d.players||d.achievements||[]).filter(p=>!team||norm(p.team)===norm(team));function show(){const q=input.value.toLowerCase();const a=data.filter(p=>(p.name+' '+p.team).toLowerCase().includes(q));list.innerHTML=a.length?table(kind==='players'?['#','Speler / team','M','W','P']:['#','Speler / team','Waarde'],a.map(p=>[esc(p.position),person(p,s)+`<small class="${own(p.team)}">${esc(p.team)}</small>`,...(kind==='players'?[esc(p.singles),esc(p.won),esc(p.points)]:[esc(p.value)])])):empty()}input.oninput=show;show()}catch(e){if(list.isConnected&&r===req)list.textContent=e.message}}if(select)select.onchange=load;load()}
async function renderDetail(route){const [kind,id,s]=route.split('/');const season=/^\d{2}-\d{2}$/.test(s)?s:adoSeason;for(const n of ['desktop','bottom'])document.getElementById(n).innerHTML=nav.map(([key,label,i])=>`<button data-go="${key}" class="${key==='competities'?'active':''}">${icon(i)}${label}</button>`).join('');main.innerHTML='<section class="content"><button class="back" id="detail-back">‹ Terug</button><div class="notice" id="detail-body">Gegevens laden…</div></section>';main.querySelector('#detail-back').onclick=()=>history.length>1?history.back():go('ado');const out=main.querySelector('#detail-body');try{const d=await adoFetch('/ado/'+kind,{id,season});if(!out.isConnected)return;out.className='';let tab='overview',filter='all';const tabs=kind==='team'?[['overview','Overzicht'],['players','Spelers'],['matches','Wedstrijden']]:kind==='player'?[['overview','Overzicht'],['matches','Wedstrijden'],['records','Prestaties']]:[];function paint(){let body='';const matches=(d.matches||[]).filter(m=>filter==='all'||m.competition===filter);const filters=`<select class="detail-select" id="competition-filter"><option value="all">Alle wedstrijden</option><option value="league">Competitie</option><option value="cup">Beker</option></select>`;if(kind==='team'){if(tab==='players')body=table(['Speler','Singles','Winst'],d.players.map(p=>[person(p,season)+(p.role?` <small>${esc(p.role)}</small>`:''),esc(p.singles),p.singles?esc(p.winPercentage)+'%':'–']));else if(tab==='matches')body=filters+(matches.map(m=>fixtureCard(m,season,id)).join('')||empty());else{const league=d.matches.filter(m=>m.competition==='league'&&m.status==='finished');const last=d.matches.filter(m=>m.status==='finished').at(-1),next=d.matches.find(m=>m.status==='scheduled');body=`${d.photo&&/^https:\/\/data\.teambeheer\.nl\//.test(d.photo)?`<img class="team-photo" src="${esc(d.photo)}" alt="Teamfoto">`:''}<p>${esc(decode(d.venue))} · Reeks ${esc(d.division)}</p><div class="stat-grid"><div><b>${d.players.length}</b>Spelers</div><div><b>${league.length}</b>Competitiematchen</div></div><h2>Laatste wedstrijd</h2>${last?fixtureCard(last,season,id):empty()}<h2>Volgende wedstrijd</h2>${next?fixtureCard(next,season,id):empty()}<h2>Bijzondere prestaties</h2>${table(['Speler','180','Finish'],d.achievements.map(r=>r.map(esc)))}<h2>Teamhistorie</h2>${table(['Seizoen','Team','Reeks','Pos.'],d.history.map(r=>r.map(esc)))}`}}
else if(kind==='player'){const games=matches.flatMap(m=>m.games||[]).filter(g=>g.status==='finished'&&Number.isFinite(g.playerScore)&&Number.isFinite(g.opponentScore));const stat=t=>{const a=games.filter(g=>g.type===t);return a.length?`${a.filter(g=>g.playerScore>g.opponentScore).length}/${a.length}`:'–'};if(tab==='overview')body=filters+`<div class="stat-grid"><div><b>${stat('single')}</b>Singles gewonnen</div><div><b>${stat('double')}</b>Koppels gewonnen</div></div><p>Gebaseerd op beschikbare individuele partijen; mogelijk onvolledig.</p><h2>Teamhistorie</h2>${table(['Seizoen','Team','Wedstrijden'],d.history.map(r=>r.map(esc)))}`;else if(tab==='records')body=filters+matches.filter(m=>Object.values(m.achievements||{}).some(Boolean)).map(m=>`<div class="notice"><small>${esc(m.dateLabel)}</small>${Object.entries(m.achievements).filter(([k,v])=>v).map(([k,v])=>`<div>${esc(({scores171:'171',scores180:'180',finish:'Finish',shortLeg:'Snelste leg'})[k]||k)}: ${esc(v)}</div>`).join('')}</div>`).join('')+d.achievements.map(r=>`<p>${r.map(esc).join(' ')}</p>`).join('');else body=filters+matches.slice().reverse().map(m=>`<section class="player-fixture">${fixtureCard(m,season)}${m.games.map(g=>{const home=g.homePlayers.some(p=>p.playerId===id),opp=home?g.awayPlayers:g.homePlayers,partner=(home?g.homePlayers:g.awayPlayers).filter(p=>p.playerId!==id);return `<div class="game-line"><span><small>${g.type==='single'?'Single':'Koppel'}${partner.length?' · met '+partner.map(p=>esc(p.name)).join(', '):''}</small>${opp.map(p=>person(p,season)).join(' / ')}</span><b class="${g.playerScore>g.opponentScore?'win':g.playerScore<g.opponentScore?'loss':''}">${esc(g.playerScore)} - ${esc(g.opponentScore)}</b></div>`}).join('')}</section>`).join('')}
else{body=`<p>${esc(d.dateLabel)}</p><div class="match-total">${d.teams.map(t=>teamLink(t.name,t.teamId,season)).join(' · ')}<strong>${esc(d.total?.score||'–')}</strong></div>${d.games.map(g=>`<article class="ado-match"><small>${esc(g.type)}</small><div><span>${g.homePlayers.map(p=>person(p,season)).join('<br>')}</span><b>${esc(g.score||'–')}</b><span>${g.awayPlayers.map(p=>person(p,season)).join('<br>')}</span></div></article>`).join('')}<h2>Bijzondere prestaties</h2>${d.achievements.map(a=>`<p>${esc(a.text.replace(/([a-zA-Z])(?=\d)/g,'$1 · '))}</p>`).join('')||empty()}`}
out.innerHTML=`<h1 class="${own(d.name)}">${esc(d.name)}</h1><p>Seizoen ${esc(season)}</p>${tabs.length?`<div class="ado-tabs">${tabs.map(([k,n])=>`<button data-detail-tab="${k}" class="${tab===k?'selected':''}">${n}</button>`).join('')}</div>`:''}${body}<p>Bron: ADO / Teambeheer</p>`;out.querySelectorAll('[data-detail-tab]').forEach(b=>b.onclick=()=>{tab=b.dataset.detailTab;paint()});const f=out.querySelector('#competition-filter');if(f){f.value=filter;f.onchange=()=>{filter=f.value;paint()}}}paint()}catch(e){if(out.isConnected)out.textContent=e.message}}
document.addEventListener('keydown',e=>{if((e.key==='Enter'||e.key===' ')&&e.target.matches('[role="button"][data-go]')){e.preventDefault();go(e.target.dataset.go)}});

render();

const PRIVATE_MESSAGE_ADMIN_PROFILE_ID = 'b1ab4737-e248-4c7f-9f7d-382d001853f1';

async function renderMessages(){
 const section=main.querySelector('.content');if(!section||!sb)return;
 const admin=await isLoggedInAdmin();
 section.innerHTML=`<button class="back" data-go="home">‹ ${returnToPool?'Terug naar Pool':'Home'}</button>
  <div class="messages-page-heading"><div><div class="messages-kicker">BAL ENZO CLUB APPS</div><h1>Privéberichten</h1><p>Één algemene berichtenomgeving voor Pool en Darts.</p></div><span class="messages-heading-icon">✉</span></div>
  <div id="private-messages" class="notice">Berichten laden…</div>`;
 const box=section.querySelector('#private-messages');
 try{
  const {data:{user},error:userError}=await sb.auth.getUser();if(userError)throw userError;if(!user)throw Error('Log in om privéberichten te gebruiken.');
  const [conversationsR,playersR]=await Promise.all([sb.rpc('app_get_player_conversations'),sb.rpc('app_get_messageable_players')]);
  if(conversationsR.error)throw conversationsR.error;if(playersR.error)throw playersR.error;
  let conversations=conversationsR.data||[],players=playersR.data||[];
  let selectedSport='all',searchValue='';
  const groupStorageKey='balenzo-message-groups-preview-v1';
  let customGroups=[];try{customGroups=JSON.parse(localStorage.getItem(groupStorageKey)||'[]');if(!Array.isArray(customGroups))customGroups=[];}catch{customGroups=[];}
  const poolPlayers=players.filter(p=>p.preferred_sport==='pool');
  const dartsPlayers=players.filter(p=>p.preferred_sport==='darts');
  const unassignedPlayers=players.filter(p=>!['pool','darts'].includes(p.preferred_sport));
  function standardGroupMarkup(name,emoji,members,description){
   return `<details class="message-group-block"><summary><span class="message-group-summary-copy"><b>${emoji} ${name}</b><small>${description}</small></span><strong>${members.length} spelers</strong></summary><div class="message-group-name-list">${members.length?members.map(p=>`<span>${esc(p.player_name)}</span>`).join(''):'<small>Nog geen spelers in deze groep.</small>'}</div></details>`;
  }
  function groupDialog(){
   const existing=document.getElementById('message-groups-dialog');existing?.remove();
   const dialog=document.createElement('dialog');dialog.id='message-groups-dialog';dialog.className='messages-dialog';
   dialog.innerHTML=`<form method="dialog" class="messages-dialog-card"><div class="messages-dialog-top"><div><small>BERICHTENGROEPEN</small><h2>Groepen beheren</h2></div><button value="close" aria-label="Sluiten">×</button></div>
    <p>De standaardgroepen worden automatisch samengesteld op basis van de voorkeursport in het spelersprofiel. Nieuwe leden komen daardoor vanzelf in de juiste groep terecht.</p>
    <div class="message-group-presets"><span>Automatische standaardgroepen</span>
     ${standardGroupMarkup('Poolspelers','🎱',poolPlayers,'Voorkeursport: Pool')}
     ${standardGroupMarkup('Dartsspelers','🎯',dartsPlayers,'Voorkeursport: Darts')}
     ${unassignedPlayers.length?standardGroupMarkup('Nog niet ingedeeld','👤',unassignedPlayers,'Geen geldige voorkeursport ingesteld'):''}
    </div>
    <div class="message-custom-groups-heading"><b>Eigen groepen</b><small>Zelf samengestelde selecties op dit toestel</small></div>
    ${customGroups.length?`<div class="message-custom-group-list">${customGroups.map(g=>`<span>${esc(g.name)} <small>${(g.playerIds||[]).length} spelers</small></span>`).join('')}</div>`:'<p class="messages-local-note">Je hebt nog geen eigen groepen aangemaakt.</p>'}
    <label class="messages-field">Nieuwe groepnaam<input id="new-message-group-name" maxlength="40" placeholder="Bijvoorbeeld: Competitieteam"></label>
    <div class="messages-group-members"><b>Spelers selecteren</b>${players.map(p=>`<label><input type="checkbox" value="${esc(p.player_id)}"> ${esc(p.player_name)} <small>${p.preferred_sport==='pool'?'Pool':p.preferred_sport==='darts'?'Darts':'Niet ingedeeld'}</small></label>`).join('')||'<small>Nog geen spelers beschikbaar.</small>'}</div>
    <div class="messages-dialog-actions"><button type="button" class="auth-secondary" id="cancel-message-group">Sluiten</button><button type="button" class="auth-primary" id="save-message-group">Groep bewaren</button></div>
    <p class="messages-local-note">Eigen groepen worden voorlopig alleen op dit toestel bewaard. De Pool- en Dartsspelersgroepen worden automatisch uit de centrale spelersprofielen opgebouwd.</p></form>`;
   document.body.append(dialog);dialog.showModal();
   dialog.querySelector('#cancel-message-group').onclick=()=>dialog.close();
   dialog.querySelector('#save-message-group').onclick=()=>{
    const name=dialog.querySelector('#new-message-group-name').value.trim();
    const ids=[...dialog.querySelectorAll('.messages-group-members input:checked')].map(x=>x.value);
    if(!name){dialog.querySelector('#new-message-group-name').focus();return;}
    if(!ids.length){dialog.querySelector('.messages-local-note').textContent='Selecteer minstens één speler voor je eigen groep.';return;}
    customGroups.push({name,playerIds:ids});try{localStorage.setItem(groupStorageKey,JSON.stringify(customGroups));}catch{}
    dialog.close();dialog.remove();paint();
   };
   dialog.addEventListener('close',()=>dialog.remove(),{once:true});
  }
  function bulkPanel(){
   const target=box.querySelector('#bulk-message-panel');if(!target)return;
   target.innerHTML=`<form class="bulk-message-form" id="bulk-message-form"><div class="bulk-message-heading"><div><small>BEHEERDER</small><h2>Bericht naar meerdere spelers</h2><p>Iedere geselecteerde speler ontvangt een afzonderlijk privébericht.</p></div><button type="button" class="messages-close" id="close-bulk">×</button></div>
    <div class="bulk-message-filters"><button type="button" class="selected" data-bulk-sport="darts">Dartsspelers</button><button type="button" data-bulk-sport="pool">Poolspelers</button></div>
    <div class="bulk-message-search"><input id="bulk-player-search" placeholder="Zoek speler…" aria-label="Zoek speler"></div>
    <div class="bulk-player-actions"><label><input type="checkbox" id="bulk-select-all"> Alle zichtbare spelers</label><span id="bulk-selected-count">0 geselecteerd</span></div>
    <div class="bulk-player-list"></div>
    <label class="messages-field">Bericht<textarea id="bulk-message-body" maxlength="2000" rows="4" placeholder="Typ het bericht dat iedereen afzonderlijk ontvangt…"></textarea></label>
    <div class="bulk-message-footer"><span>Verzending naar meerdere spelers wordt later aangesloten.</span><button type="button" class="auth-primary" disabled>Versturen naar selectie</button></div></form>`;
   target.hidden=false;
   box.querySelector('#close-bulk').onclick=()=>{target.hidden=true;target.replaceChildren();};
   const list=target.querySelector('.bulk-player-list');
   let bulkSport='darts';
   const updateCount=()=>{const count=list.querySelectorAll('input:checked').length;target.querySelector('#bulk-selected-count').textContent=`${count} geselecteerd`;};
   const renderBulkPlayers=()=>{
    const query=target.querySelector('#bulk-player-search').value.trim().toLowerCase();
    const members=players.filter(p=>p.preferred_sport===bulkSport&&p.player_name.toLowerCase().includes(query));
    list.innerHTML=members.length?members.map(p=>`<label class="bulk-player-option" data-player-name="${esc(p.player_name.toLowerCase())}"><input type="checkbox" value="${esc(p.player_id)}"><span class="mini-avatar">${esc((p.player_name||'S').slice(0,1).toUpperCase())}</span><b>${esc(p.player_name)}</b><small>${bulkSport==='pool'?'Pool':'Darts'}</small></label>`).join(''):'<p class="notice">Geen spelers in deze groep gevonden.</p>';
    target.querySelector('#bulk-select-all').checked=false;updateCount();
   };
   target.querySelectorAll('[data-bulk-sport]').forEach(button=>button.onclick=()=>{
    bulkSport=button.dataset.bulkSport;
    target.querySelectorAll('[data-bulk-sport]').forEach(item=>item.classList.toggle('selected',item===button));
    renderBulkPlayers();
   });
   list.addEventListener('change',updateCount);
   target.querySelector('#bulk-select-all').onchange=e=>{list.querySelectorAll('.bulk-player-option input').forEach(x=>x.checked=e.target.checked);updateCount();};
   target.querySelector('#bulk-player-search').oninput=renderBulkPlayers;
   renderBulkPlayers();
  }
  async function paint(){
   const refreshed=await sb.rpc('app_get_player_conversations');if(!refreshed.error)conversations=refreshed.data||[];
   const playerSportById=new Map(players.map(p=>[p.player_id,p.preferred_sport]));
   const rows=conversations.map(c=>({
    c,
    display:c.peer_name,
    sport:c.peer_preferred_sport||playerSportById.get(c.peer_user_id)||'unassigned',
    last:c.last_message?{body:c.last_message,created_at:c.last_message_at}:null,
    unread:c.unread_count||0
   }));
   const visibleRows=rows.filter(r=>(selectedSport==='all'||r.sport===selectedSport)&&(`${r.display} ${r.last?.body||''}`).toLowerCase().includes(searchValue));
   const poolConversationCount=rows.filter(r=>r.sport==='pool').length;
   const dartsConversationCount=rows.filter(r=>r.sport==='darts').length;
   const noConversationsMessage=selectedSport==='pool'?'Je hebt nog geen Poolgesprekken. Start een nieuw bericht naar een Poolspeler.':selectedSport==='darts'?'Je hebt nog geen Dartsgesprekken. Start een nieuw bericht naar een Dartsspeler.':'Je hebt nog geen gesprekken.';
   box.className='private-messages messages-v2';
   box.innerHTML=`<div class="messages-topline"><div><b>Jouw gesprekken</b><small>Berichten tussen leden van Bal Enzo</small></div><button class="auth-primary" id="new-conversation">＋ Nieuw bericht</button></div>
    <div class="messages-sport-tabs" role="tablist" aria-label="Spelersgroep"><button type="button" role="tab" aria-selected="${selectedSport==='all'}" data-message-sport="all" class="${selectedSport==='all'?'selected':''}">Alle berichten</button><button type="button" role="tab" aria-selected="${selectedSport==='pool'}" data-message-sport="pool" class="${selectedSport==='pool'?'selected':''}">Pool <span>${poolConversationCount} gesprekken</span></button><button type="button" role="tab" aria-selected="${selectedSport==='darts'}" data-message-sport="darts" class="${selectedSport==='darts'?'selected':''}">Darts <span>${dartsConversationCount} gesprekken</span></button></div>
    <div class="messages-tools"><label class="messages-search"><span>⌕</span><input id="message-search" type="search" value="${esc(searchValue)}" placeholder="Zoek gesprekken of spelers…"></label><button type="button" class="auth-secondary" id="manage-message-groups">Groepen beheren</button></div>
    ${admin?'<button type="button" class="bulk-message-launch" id="open-bulk-message"><span>✉</span><span><b>Bericht naar meerdere spelers</b><small>Iedereen ontvangt een apart privébericht</small></span><i>›</i></button>':''}
    <div id="bulk-message-panel" hidden></div>
    <div class="messages-content-grid"><section class="messages-list-panel"><div class="messages-list-title"><b>${selectedSport==='pool'?'Poolgesprekken':selectedSport==='darts'?'Dartsgesprekken':'Recente gesprekken'}</b><span>${visibleRows.length}</span></div>
    <div class="conversation-list">${visibleRows.length?visibleRows.map(r=>`<button class="conversation-row" data-conversation="${r.c.id}"><span class="conversation-avatar">${esc((r.display||'S').slice(0,1).toUpperCase())}</span><span class="conversation-copy"><b>${esc(r.display)}</b><small>${r.last?esc(r.last.body):'Nog geen berichten'}</small></span><span class="conversation-meta">${r.last?`<time>${new Date(r.last.created_at).toLocaleString('nl-BE',{dateStyle:'short',timeStyle:'short'})}</time>`:''}${r.unread?`<i>${r.unread}</i>`:''}</span></button>`).join(''):`<p class="messages-empty">${esc(noConversationsMessage)}</p>`}</div>
    </section><section class="messages-detail-panel"><div id="message-thread"><div class="messages-placeholder"><span>💬</span><b>Kies een gesprek</b><p>Selecteer links een gesprek of start een nieuw bericht.</p></div></div></section></div>
    <div class="messages-groups-summary"><b>Jouw groepen</b><div><span>Poolspelers · ${poolPlayers.length}</span><span>Dartsspelers · ${dartsPlayers.length}</span>${customGroups.map(g=>`<span>${esc(g.name)}</span>`).join('')}</div><button type="button" id="manage-message-groups-bottom">Groepen beheren</button></div>`;
   box.querySelector('#new-conversation').onclick=()=>newConversation(players);
   box.querySelector('#manage-message-groups').onclick=groupDialog;box.querySelector('#manage-message-groups-bottom').onclick=groupDialog;
   box.querySelectorAll('[data-message-sport]').forEach(b=>b.onclick=()=>{selectedSport=b.dataset.messageSport;paint();});
   box.querySelector('#message-search').oninput=e=>{searchValue=e.target.value.toLowerCase();const q=searchValue;box.querySelectorAll('.conversation-row').forEach(row=>row.hidden=!row.innerText.toLowerCase().includes(q));};
   if(admin)box.querySelector('#open-bulk-message').onclick=bulkPanel;
   box.querySelectorAll('[data-conversation]').forEach(b=>b.onclick=()=>openThread(b.dataset.conversation));
  }
  async function newConversation(list){
   document.getElementById('new-chat-dialog')?.remove();
   const dialog=document.createElement('dialog');
   dialog.id='new-chat-dialog';
   dialog.className='message-compose-dialog';
   dialog.setAttribute('aria-labelledby','new-chat-title');
   const initialSport=selectedSport==='pool'||selectedSport==='darts'?selectedSport:'all';
   dialog.innerHTML=`<form class="message-compose-dialog-card" id="new-chat-form">
    <div class="message-compose-head"><div><small>NIEUW GESPREK</small><h2 id="new-chat-title">Nieuw privébericht</h2><p>Kies een sportgroep en stuur een bericht.</p></div><button type="button" class="messages-close" id="close-new-chat" aria-label="Sluiten">×</button></div>
    <label>Sportgroep<select name="sport"><option value="all" ${initialSport==='all'?'selected':''}>Alle spelers</option><option value="pool" ${initialSport==='pool'?'selected':''}>Poolspelers</option><option value="darts" ${initialSport==='darts'?'selected':''}>Dartsspelers</option></select></label>
    <label>Speler<select name="player" required><option value="">Kies speler</option></select></label>
    <label>Bericht<textarea name="body" required maxlength="2000" placeholder="Typ je bericht…"></textarea></label>
    <p class="auth-message" aria-live="polite"></p>
    <div class="message-compose-actions"><button type="button" class="auth-secondary" id="cancel-new-chat">Annuleren</button><button type="submit" class="auth-primary message-compose-submit">Versturen</button></div>
   </form>`;
   document.body.append(dialog);
   const form=dialog.querySelector('form');
   const sportSelect=form.querySelector('select[name="sport"]');
   const playerSelect=form.querySelector('select[name="player"]');
   const renderPlayerOptions=()=>{
    const sport=sportSelect.value;
    const matching=list.filter(player=>sport==='all'||player.preferred_sport===sport);
    playerSelect.innerHTML=`<option value="">${matching.length?'Kies speler':'Geen spelers in deze groep'}</option>`+
     matching.map(player=>`<option value="${esc(player.player_id)}">${esc(player.player_name)}${sport==='all'?` · ${player.preferred_sport==='pool'?'Pool':player.preferred_sport==='darts'?'Darts':'Niet ingedeeld'}`:''}</option>`).join('');
    playerSelect.disabled=matching.length===0;
   };
   sportSelect.onchange=renderPlayerOptions;
   renderPlayerOptions();
   const closeDialog=()=>{if(dialog.open)dialog.close();else dialog.remove();};
   dialog.querySelector('#close-new-chat').onclick=closeDialog;
   dialog.querySelector('#cancel-new-chat').onclick=closeDialog;
   dialog.addEventListener('click',e=>{if(e.target===dialog)closeDialog();});
   dialog.addEventListener('close',()=>dialog.remove(),{once:true});
   dialog.showModal();
   playerSelect.focus();
   form.onsubmit=async e=>{
    e.preventDefault();
    const v=Object.fromEntries(new FormData(form));
    const msg=form.querySelector('.auth-message'),btn=form.querySelector('button[type="submit"]');
    const body=String(v.body||'').trim();
    if(!v.player){playerSelect.focus();return;}
    if(!body){form.querySelector('textarea').focus();return;}
    btn.disabled=true;btn.textContent='Versturen…';
    try{
     const cr=await sb.rpc('app_start_player_conversation',{p_other_player_id:v.player});
     if(cr.error)throw cr.error;
     const ins=await sb.from('player_messages').insert({conversation_id:cr.data,sender_id:user.id,body});
     if(ins.error)throw ins.error;
     if(v.sport==='pool'||v.sport==='darts')selectedSport=v.sport;
     form.querySelector('textarea')?.blur();
     if(document.activeElement&&typeof document.activeElement.blur==='function')document.activeElement.blur();
     closeDialog();
     await paint();
     await openThread(cr.data);
    }catch(err){
     msg.textContent=err.message||'Het bericht kon niet worden verstuurd.';
     btn.disabled=false;btn.textContent='Versturen';
    }
   };
  }
  async function openThread(id){
   active=id;const thread=box.querySelector('#message-thread');thread.innerHTML='<p class="notice">Gesprek laden…</p>';
   const r=await sb.from('player_messages').select('*').eq('conversation_id',id).order('created_at',{ascending:true});if(r.error){thread.textContent=r.error.message;return;}
   await sb.rpc('app_mark_conversation_read',{p_conversation_id:id});
   const conversation=conversations.find(c=>c.id===id);
   const threadSport=conversation?.peer_preferred_sport||players.find(p=>p.player_id===conversation?.peer_user_id)?.preferred_sport;
   const threadSportLabel=threadSport==='pool'?'Pool':threadSport==='darts'?'Darts':'Speler';
   thread.innerHTML=`<div class="message-thread"><div class="message-thread-head"><span class="conversation-avatar">${esc((conversation?.peer_name||'S').slice(0,1).toUpperCase())}</span><span><b>${esc(conversation?.peer_name||'Gesprek')}</b><small>${threadSportLabel} · privégesprek</small></span></div><div class="message-list">${(r.data||[]).map(m=>`<div class="message-bubble ${m.sender_id===user.id?'mine':''}"><p>${esc(m.body)}</p><time>${new Date(m.created_at).toLocaleString('nl-BE',{dateStyle:'short',timeStyle:'short'})}</time></div>`).join('')||'<p class="notice">Start het gesprek met een bericht.</p>'}</div><form id="send-message-form"><textarea name="body" required maxlength="2000" placeholder="Typ je bericht…"></textarea><button class="auth-primary">Versturen</button><p class="auth-message"></p></form></div>`;
   const form=thread.querySelector('form');form.onsubmit=async e=>{e.preventDefault();const body=new FormData(form).get('body').trim(),msg=form.querySelector('.auth-message'),btn=form.querySelector('button.auth-primary');if(!body)return;btn.disabled=true;const ins=await sb.from('player_messages').insert({conversation_id:id,sender_id:user.id,body});if(ins.error){msg.textContent=ins.error.message;btn.disabled=false;}else{form.querySelector('textarea')?.blur();if(document.activeElement&&typeof document.activeElement.blur==='function')document.activeElement.blur();await openThread(id);}};
  }
  await paint();
  const contactAdminId=new URLSearchParams(location.search).get('contactAdmin');
  if(contactAdminId===PRIVATE_MESSAGE_ADMIN_PROFILE_ID){
   const cleanUrl=new URL(location.href);
   cleanUrl.searchParams.delete('contactAdmin');
   history.replaceState(null,'',cleanUrl.pathname+cleanUrl.search+cleanUrl.hash);
   try{
    if(!players.some(player=>player.player_id===PRIVATE_MESSAGE_ADMIN_PROFILE_ID)){
     throw new Error('De administrator is momenteel niet beschikbaar in de spelerslijst.');
    }
    const conversationResult=await sb.rpc('app_start_player_conversation',{p_other_player_id:PRIVATE_MESSAGE_ADMIN_PROFILE_ID});
    if(conversationResult.error)throw conversationResult.error;
    await paint();
    await openThread(conversationResult.data);
   }catch(contactError){
    const thread=box.querySelector('#message-thread');
    if(thread){thread.innerHTML='<p class="notice"></p>';thread.querySelector('.notice').textContent='Het privébericht aan de administrator kon niet worden geopend: '+(contactError.message||String(contactError));}
   }
  }
 }catch(e){box.className='notice';box.textContent='Privéberichten konden niet geladen worden: '+e.message;}
}

async function maybeShowOnboarding(force=false){
 if(!sb)return;try{const {data:{user}}=await sb.auth.getUser();if(!user)return;const existing=await sb.from('player_onboarding').select('user_id').eq('user_id',user.id).maybeSingle();if(existing.error)throw existing.error;if(existing.data&&!force){window.showBalEnzoClubUpdate?.();return;}showOnboarding(user.id,force);}catch(e){console.warn('Onboarding kon niet gecontroleerd worden:',e.message);}
}
function showOnboarding(userId,force=false){
 document.getElementById('player-onboarding')?.remove();const wrap=document.createElement('div');wrap.id='player-onboarding';wrap.className='onboarding-backdrop';wrap.innerHTML=`<section class="onboarding-panel" role="dialog" aria-modal="true" aria-labelledby="onboarding-title"><div class="onboarding-kicker">BAL ENZO DARTS</div><h2 id="onboarding-title">Welkom bij Bal Enzo Darts</h2><p>Alles voor jouw clubcompetities, wedstrijden en persoonlijke vooruitgang op één plek.</p><div class="onboarding-topic"><b>Competities</b><span>Volg de Bal Enzo League en Challengewedstrijden. Je ziet je wedstrijden en klassementen in de app.</span></div><div class="onboarding-topic"><b>Bal Enzo League</b><div class="onboarding-topic-copy"><p>De Bal Enzo League vervangt de huidige Dartsladder en wordt onze nieuwe interne clubcompetitie. De spelers worden verdeeld over verschillende reeksen. Binnen je reeks speelt iedereen tegen alle andere spelers. Na iedere wedstrijd wordt het klassement bijgewerkt. Aan het einde van elke ronde promoveren de twee best geplaatste spelers naar een hogere reeks en degraderen de twee laatst geplaatste spelers naar een lagere reeks.</p><p>Bij je eerste wedstrijd betaal je het inschrijvingsgeld van € 10 per speler. De voorziene prijzengelden worden na iedere ronde uitbetaald. Tijdens een lopende ronde kun je niet meer rechtstreeks inschrijven. Je kunt je wel op de wachtlijst laten plaatsen voor de volgende ronde.</p><p>Je spreekt zelf met je tegenstanders af wanneer jullie spelen en plant de wedstrijden in via de kalender in de app.</p><p><strong>Belangrijk:</strong> schrijf je je in voor de Bal Enzo League, dan engageer je je om alle wedstrijden van die ronde te spelen. Zo blijft de competitie eerlijk en kan elke ronde vlot verlopen.</p></div></div><div class="onboarding-topic"><b>Berichten</b><span>Stuur via de app berichten naar spelers met wie je wil afspreken.</span></div><div class="onboarding-topic"><b>Statistieken</b><span>Bekijk je wedstrijdresultaten en persoonlijke dartsstatistieken via Profiel.</span></div><div class="onboarding-topic"><b>Optioneel clubspelersprofiel</b><span>Koppel dit alleen als je ook de Dartsladder, Challenges of oudere clubstatistieken wilt gebruiken. Voor de Bal Enzo League en privéberichten volstaat je app-account.</span></div><div class="onboarding-actions"><button id="onboarding-profile" class="auth-secondary">Naar mijn profiel</button><button id="onboarding-done" class="auth-primary">Begrepen</button></div></section>`;document.body.append(wrap);
 wrap.querySelector('#onboarding-profile').onclick=async()=>{if(!force){await sb.from('player_onboarding').upsert({user_id:userId});}wrap.remove();go('profiel');window.showBalEnzoClubUpdate?.();};
 wrap.querySelector('#onboarding-done').onclick=async()=>{const b=wrap.querySelector('#onboarding-done');b.disabled=true;const r=await sb.from('player_onboarding').upsert({user_id:userId});if(r.error){b.disabled=false;wrap.querySelector('.onboarding-actions').insertAdjacentHTML('beforeend',`<p class="auth-message">${esc(r.error.message)}</p>`);}else{wrap.remove();window.showBalEnzoClubUpdate?.();}};
}
