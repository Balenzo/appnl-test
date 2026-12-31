/* Bal Enzo Club App Darts tablet client · V7.10.59 */
(()=>{'use strict';
const SUPABASE_URL='https://yqrmubeihisuasgnvahn.supabase.co',SUPABASE_KEY='sb_publishable_vxx5T3477wTrysXB2P7Srg_AAgsCASD';
const APP_URL=new URL('./', location.href).href;const TEST_BOARD_MODE=new URLSearchParams(location.search).get('test')==='3';const TEST_PATH=/(^|\/)appnltest(\/|$)/i.test(location.pathname);const TOKEN_KEY='balenzo_dartboard_device_token_v1'+(TEST_PATH?'_appnltest':'')+(TEST_BOARD_MODE?'_test3':'');
const $=s=>document.querySelector(s), esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
let sb,token,board,players=[],matches=[],match=null,activeMatchInfo=null,localFree=null,localFreeHistory=[],localGame=null,localGameHistory=[],activeMatchId=null,revision=0,entry='',checkoutAttempts='Auto',dartsThrown=3,manualBust=false,refreshTimer,lastTabletInteraction=Date.now(),trainingState=null,scoreSubmitting=false,scoreUndoing=false,checkoutPromptOpen=false,resumingSuspendedChallenge=false;
const app=$('#app');
function isOnlineReady(){return !!sb&&navigator.onLine!==false;}
function rpc(name,args){if(!isOnlineReady())return Promise.reject(new Error('Geen internetverbinding. De lokale scorebordfuncties blijven beschikbaar.'));return sb.rpc(name,args).then(({data,error})=>{if(error)throw error;return data;});}
function shell(content){app.innerHTML=`<section class="screen">${content}</section>`;}
function top(title,action=''){return `<header class="top"><img src="logo.png" alt="Bal Enzo"><h1>${esc(title)}</h1><span class="spacer"></span>${action}</header>`;}
function modal(html){const d=document.createElement('div');d.className='modal';d.innerHTML=`<section class="dialog">${html}</section>`;app.append(d);return d;}
function status(s){const n=$('.status');if(n)n.textContent=s;}
// Tablet-home polling must never redraw the app while a player is using a menu,
// form, training screen, Cricket board or match. Also wait after the last touch
// so an async action that closes a modal has time to finish.
function noteTabletInteraction(){lastTabletInteraction=Date.now();}
function canRefreshTabletHome(){
  return document.visibilityState==='visible' &&
    !!app.querySelector('.home-screen') &&
    !app.querySelector('.modal') &&
    !match && !cricket && !localFree && !trainingState &&
    Date.now()-lastTabletInteraction>=60000;
}
const ACTIVE_MATCH_STATUSES = new Set(['awaiting_start_confirmation','pending_start_confirmation','in_progress','paused','awaiting_result_confirmation']);
function isActiveMatchState(value){return ACTIVE_MATCH_STATUSES.has(String(value?.status||''));}
function isChallengeMatch(value){return String(value?.competition||value?.competition_type||'').toLowerCase()==='challenge';}
function home(){
match=null;
const canResume=!!activeMatchId&&['awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation'].includes(String(activeMatchInfo?.status||''));
const hasLocalResume=!!(localFree||localGame||cricket);
const canStopRemote=!!activeMatchId&&isActiveMatchState(activeMatchInfo);
const canStop=canStopRemote||hasLocalResume;
const activeActions=`${hasLocalResume?'<button class="home-tool resume-match-tool" id="resume-local" title="Hervat lokale wedstrijd">Hervat lokaal</button>':''}${canResume?'<button class="home-tool resume-match-tool" id="resume-match" aria-label="Hervat actieve wedstrijd" title="Hervat actieve wedstrijd">Hervat</button>':''}${canStop?'<button class="home-tool stop-match-tool" id="stop-home-match" aria-label="Stop actieve wedstrijd" title="Stop actieve wedstrijd">Stop match</button>':''}`;
const action=`${activeActions}<button class="home-tool" id="refresh" aria-label="Verversen" title="Verversen">⟳</button><button class="smallbtn admin-exit" id="manage-exit">Beheer · Uitgang</button>`;
shell(`${top(board?.board_name||board?.name||'Dartbord',action)}
<section class="home-screen-content">
  <header class="brand-hero">
    <div class="brand-darts" aria-hidden="true"><span>➤</span><span>➤</span><span>➤</span></div>
    <img class="brand-mark" src="icon-512.png" alt="Bal Enzo Darts logo">
    <h2>BAL ENZO <em>DARTS</em></h2>
    <p>Jouw club. Jouw wedstrijden. Jouw statistieken.</p>
  </header>
  <div class="choose-heading"><span aria-hidden="true">◎</span><div><h2>Kies je speltype</h2><i></i></div></div>
  <section class="game-grid" aria-label="Kies je speltype">
    <button class="game-card" id="free"><span class="game-icon people-icon" aria-hidden="true">♙<b>♟</b></span><strong>Vrij spelen</strong><span class="game-description">Speel een losse wedstrijd<br>tegen elkaar.</span><span class="game-start">Starten <b>›</b></span></button>
    <button class="game-card" id="challenge"><span class="game-icon challenge-icon" aria-hidden="true">⚔</span><strong>Challenge match</strong><span class="game-description">Daag een clubspeler uit en<br>hou je statistieken bij.</span><span class="game-start">Starten <b>›</b></span></button>
    <button class="game-card" id="league"><span class="game-icon trophy-icon" aria-hidden="true">♜<b>★</b></span><strong>League</strong><span class="game-description">Speel je wedstrijd binnen<br>de Bal Enzo League.</span><span class="game-start">Starten <b>›</b></span></button>
  </section>
  <button class="league-help-link hidden" id="league-help" type="button">Uitleg opnieuw bekijken</button>
  <h2 class="exercise-heading">Trainingsoefeningen</h2>
  <section class="exercise-grid" aria-label="Trainingsoefeningen">
    <button class="exercise-card" data-exercise="Scoring"><span>◎</span><b>Scoring</b><small>Train hoge scores (20, 19, 18).</small><em>Starten ›</em></button>
    <button class="exercise-card" data-exercise="Dubbels"><span>◉</span><b>Dubbels</b><small>Verbeter je nauwkeurigheid op dubbels.</small><em>Starten ›</em></button>
    <button class="exercise-card" data-exercise="Checkouts"><span>⚑</span><b>Checkouts</b><small>Oefen finishes van 41 tot 170.</small><em>Starten ›</em></button>
    <button class="exercise-card" data-exercise="Bullseye"><span>◎</span><b>Bullseye</b><small>Train op 25 en 50 punten.</small><em>Starten ›</em></button>
  </section>
  <footer class="install-footer">
    <div class="install-phone"><img src="icon-512.png" alt="Bal Enzo Darts"></div>
    <div class="install-copy"><h3><em>Download en installeer</em> de clubapp!</h3>
      <ol>
        <li>Scan de QR-code met je smartphone.</li>
        <li>Open Bal Enzo Darts in je browser.</li>
        <li>Tik op <b>‘Toevoegen aan startscherm’</b> (Android: ‘Installeren’).</li>
        <li>Geef de app eventueel een naam, bijvoorbeeld <b>Bal Enzo Darts</b>.</li>
        <li>Bevestig. De app staat nu op je startscherm.</li>
      </ol>
      <p class="install-hint">Daarna open je Bal Enzo Darts rechtstreeks vanaf je startscherm.</p>
    </div>
    <div class="qr-wrap"><div class="qr" id="qr"></div><small>Scan om Bal Enzo Darts te openen</small></div>
  </footer>
</section><div class="status"></div>`);
$('.screen').classList.add('home-screen');
if(window.QRCode)new QRCode($('#qr'),{text:APP_URL,width:240,height:240,colorDark:'#08090b',colorLight:'#ffffff',correctLevel:QRCode.CorrectLevel.M});
$('#refresh').onclick=loadHome;$('#free').onclick=()=>choosePlayers(false);$('#challenge').onclick=()=>{if(!isOnlineReady()){alert('Challenge Match vereist een internetverbinding. Vrij spelen blijft lokaal beschikbaar.');return;}showTabletTeaser('challenge');};$('#league').onclick=()=>{if(!isOnlineReady()){alert('League vereist een internetverbinding. Vrij spelen blijft lokaal beschikbaar.');return;}showTabletTeaser('league');};$('#league-help').onclick=()=>showTabletTeaser('league',true);$('#manage-exit').onclick=adminExit;document.querySelectorAll('[data-exercise]').forEach(b=>b.onclick=()=>{if(!isOnlineReady()){alert('Training vereist een internetverbinding om resultaten aan je profiel te koppelen.');return;}exerciseInfo(b.dataset.exercise);});
if($('#resume-local'))$('#resume-local').onclick=resumeLocalGame;if($('#stop-home-match'))$('#stop-home-match').onclick=stopHomeMatch;
const leagueIntroCount=Number(localStorage.getItem('balenzo_tablet_league_intro_count_v1')||0);if(leagueIntroCount>=5)$('#league-help')?.classList.remove('hidden');if(activeMatchId)$('#resume-match')?.addEventListener('click',resumeActiveMatch);
}
function showTabletTeaser(kind,manual=false){
 if(kind==='league'&&!manual){
  const key='balenzo_tablet_league_intro_count_v1';
  const count=Number(localStorage.getItem(key)||0);
  if(count>=5){showCompetitionMatches('league');return;}
  const next=count+1;localStorage.setItem(key,String(next));
  if(next>=5)$('#league-help')?.classList.remove('hidden');
 }
 const info={
  league:{icon:'🏆',title:'Bal Enzo League',tag:'Strijd mee voor de titel!',body:'Een echte clubcompetitie met vaste tegenstanders, klassementen en promotie en degradatie. Speel je wedstrijden en probeer kampioen van jouw reeks te worden.',extra:'Nieuwe competitie start op 11 januari 2027.',cta:'Bekijk League-wedstrijden'},
  challenge:{icon:'⚔️',title:'Challenge Match',tag:'Daag iemand uit!',body:'Speel een rechtstreeks duel tegen een andere clubspeler. Kies een geplande uitdaging of start samen ter plekke een nieuwe wedstrijd. Geen competitieklassement, wel eer en persoonlijke statistieken.',extra:'Beide spelers bevestigen met hun persoonlijke PIN.',cta:'Verder naar Challenge Match'},
 }[kind];
 const d=modal(`<div class="tablet-teaser"><div class="teaser-icon">${info.icon}</div><p class="teaser-kicker">BAL ENZO DARTS</p><h2>${info.title}</h2><h3>${info.tag}</h3><p>${info.body}</p><div class="teaser-extra">${info.extra}</div><div class="actions"><button id="teaser-back">Terug</button><button id="teaser-go" class="primary">${info.cta}</button></div></div>`);
 d.querySelector('#teaser-back').onclick=()=>d.remove();
 d.querySelector('#teaser-go').onclick=()=>{d.remove();if(kind==='challenge')showChallengeOptions();else showCompetitionMatches(kind);};
}
function showChallengeOptions(){
 const d=modal(`<h2>Challenge match</h2><p>Kies hoe jullie willen spelen.</p><div class="challenge-choice-list"><button class="challenge-choice" id="resume-challenges"><b>Onderbroken challenge hervatten</b><small>Open een eerder tijdelijk onderbroken wedstrijd en bevestig opnieuw met beide PIN-codes.</small><span>Openstaande wedstrijden ›</span></button><button class="challenge-choice" id="planned"><b>Geplande challenge</b><small>Kies een uitdaging die eerder via de mobiele app werd afgesproken.</small><span>Geplande wedstrijden ›</span></button><button class="challenge-choice" id="onsite"><b>Nieuwe challenge ter plekke</b><small>Kies twee clubspelers en start onmiddellijk. Beide spelers bevestigen met hun PIN.</small><span>Nu spelen ›</span></button></div><div class="actions"><button id="close">Terug</button></div>`);
 d.querySelector('#close').onclick=()=>d.remove();
 d.querySelector('#planned').onclick=()=>{d.remove();showCompetitionMatches('challenge');};
 d.querySelector('#onsite').onclick=()=>{d.remove();createOnsiteChallenge();};
 d.querySelector('#resume-challenges').onclick=()=>{d.remove();showSuspendedChallenges();};
}
async function showSuspendedChallenges(){
 try{const result=await rpc('list_suspended_board_challenges',{p_device_token:token});const rows=Array.isArray(result?.matches)?result.matches:[];const d=modal(`<h2>Onderbroken challenges</h2><div class="match-list">${rows.length?rows.map(m=>`<button class="match-row" data-match="${esc(m.match_id)}"><span><b>${esc(m.player1_name||'Speler 1')} – ${esc(m.player2_name||'Speler 2')}</b><small>${esc(m.starting_score||501)} · Best of ${esc(m.best_of||1)} · ${m.player1_legs||0}-${m.player2_legs||0} legs</small></span><b>›</b></button>`).join(''):'<p class="empty">Er zijn geen onderbroken challenges voor dit dartbord.</p>'}</div><div class="actions"><button id="close">Terug</button></div>`);d.querySelector('#close').onclick=()=>d.remove();d.querySelectorAll('[data-match]').forEach(b=>b.onclick=async()=>{d.remove();await resumeSuspendedChallenge(b.dataset.match);});}
 catch(e){alert(e.message||'Onderbroken challenges konden niet worden geladen.');}
}
async function resumeSuspendedChallenge(id){try{const result=await rpc('resume_suspended_board_challenge',{p_device_token:token,p_match_id:id});resumingSuspendedChallenge=true;activeMatchId=id;activeMatchInfo=result?.match||result;await openMatch(id);}catch(e){resumingSuspendedChallenge=false;alert(e.message||'Challenge hervatten is niet gelukt.');await loadHome();}}
function showCompetitionMatches(kind){
 const label=kind==='ladder'?'Ladder':kind==='challenge'?'Challenge match':'Bal Enzo League';
 const allowed=kind==='challenge'?['scheduled','pending','paused','in_progress']:['scheduled','pending'];
 const rows=matches.filter(m=>m.competition===kind&&allowed.includes(m.status));
 const leagueNames=kind==='league'?[...new Map(rows.flatMap(m=>[m.player1_name||'Speler 1',m.player2_name||'Speler 2']).filter(Boolean).map(name=>[String(name).toLocaleLowerCase('nl-BE'),String(name)])).values()].sort((a,b)=>a.localeCompare(b,'nl-BE')):[];
 const search=kind==='league'?'<div class="field match-search-field"><label for="league-match-search">Zoek of selecteer een speler</label><input id="league-match-search" type="search" placeholder="Typ enkele letters of kies een naam…" autocomplete="off" autocapitalize="none" aria-autocomplete="list" aria-controls="league-player-suggestions" aria-expanded="false"><div class="league-player-suggestions" id="league-player-suggestions" role="listbox" aria-label="Overeenkomstige spelers" hidden></div><p class="league-selected-player" id="league-selected-player" hidden></p><button type="button" class="league-clear-filter" id="league-clear-filter" hidden>Toon alle wedstrijden</button></div>':'';
 const list=rows.length?rows.map(m=>{
  const player1=m.player1_name||'Speler 1',player2=m.player2_name||'Speler 2';
  return `<button class="match-row" data-match="${esc(m.match_id||m.id)}" data-player1="${esc(player1)}" data-player2="${esc(player2)}"><span><b>${esc(player1)} – ${esc(player2)}</b><small>${esc(m.season_name||label)}${m.division_name?' · '+esc(m.division_name):''}${m.round_number?' · Ronde '+esc(m.round_number):''} · ${esc(m.starting_score||501)} · Best of ${esc(m.best_of||1)}${m.status==='paused'?' · Onderbroken':''}</small></span><b>›</b></button>`;
 }).join(''):'<p class="empty">Geen beschikbare '+label.toLowerCase()+'wedstrijden op dit moment.</p>';
 const d=modal(`<h2>${label} – geplande wedstrijden</h2>${search}<div class="match-list" id="competition-match-list">${list}</div><p class="empty" id="match-search-empty" hidden>Geen wedstrijden gevonden voor deze naam.</p><div class="actions"><button id="close">Terug</button></div>`);
 d.querySelector('#close').onclick=()=>d.remove();
 const searchInput=d.querySelector('#league-match-search');
 if(searchInput){
  const suggestionBox=d.querySelector('#league-player-suggestions');
  const selectedNote=d.querySelector('#league-selected-player');
  const clearButton=d.querySelector('#league-clear-filter');
  const matchButtons=[...d.querySelectorAll('[data-match]')];
  let selectedPlayer='';
  const lower=value=>String(value||'').trim().toLocaleLowerCase('nl-BE');
  const updateMatches=(query='',exactPlayer='')=>{
   let visible=0;
   matchButtons.forEach(button=>{
    const p1=lower(button.dataset.player1),p2=lower(button.dataset.player2);
    const show=exactPlayer?(p1===lower(exactPlayer)||p2===lower(exactPlayer)):(!query||p1.includes(query)||p2.includes(query));
    button.hidden=!show;if(show)visible++;
   });
   const empty=d.querySelector('#match-search-empty');if(empty)empty.hidden=visible>0;
  };
  const renderSuggestions=query=>{
   const found=leagueNames.filter(name=>!query||lower(name).includes(query));
   suggestionBox.innerHTML=found.length?found.map(name=>`<button type="button" class="league-player-suggestion" role="option" aria-selected="false" data-player="${esc(name)}">${esc(name)}</button>`).join(''):'<p class="league-suggestions-empty">Geen overeenkomende spelers.</p>';
   suggestionBox.hidden=false;searchInput.setAttribute('aria-expanded','true');
  };
  searchInput.onfocus=()=>{if(!selectedPlayer)renderSuggestions(lower(searchInput.value));};
  searchInput.oninput=()=>{
   selectedPlayer='';selectedNote.hidden=true;clearButton.hidden=true;
   const query=lower(searchInput.value);updateMatches(query);renderSuggestions(query);
  };
  suggestionBox.addEventListener('click',event=>{
   const option=event.target.closest('[data-player]');if(!option)return;
   selectedPlayer=option.dataset.player||'';searchInput.value=selectedPlayer;
   suggestionBox.hidden=true;searchInput.setAttribute('aria-expanded','false');
   selectedNote.textContent='Wedstrijden van '+selectedPlayer;selectedNote.hidden=false;clearButton.hidden=false;
   updateMatches('',selectedPlayer);
  });
  clearButton.onclick=()=>{
   selectedPlayer='';searchInput.value='';selectedNote.hidden=true;clearButton.hidden=true;
   suggestionBox.hidden=true;searchInput.setAttribute('aria-expanded','false');updateMatches();searchInput.focus();
  };
  searchInput.onkeydown=event=>{if(event.key==='Escape'){suggestionBox.hidden=true;searchInput.setAttribute('aria-expanded','false');}};
  d.addEventListener('click',event=>{if(!event.target.closest('.match-search-field')){suggestionBox.hidden=true;searchInput.setAttribute('aria-expanded','false');}});
 }
 d.querySelectorAll('[data-match]').forEach(b=>b.onclick=()=>{d.remove();reserveMatch(b.dataset.match);});
}
function createOnsiteChallenge(){
 const opts=playerOptions();
 if(!opts){alert('Er zijn geen actieve clubspelers met een gekoppeld app-account.');return;}
 const d=modal(`<h2>Nieuwe challenge ter plekke</h2><div class="field"><label>Speler 1</label><select id="p1">${opts}</select></div><div class="field"><label>Speler 2</label><select id="p2">${opts}</select></div><div class="field"><label>Startscore</label><select id="start"><option>501</option><option>301</option><option>701</option></select></div><div class="field"><label>Best of</label><select id="best"><option value="1">1</option><option value="3">3</option><option value="5" selected>5</option><option value="7">7</option><option value="9">9</option><option value="11">11</option><option value="13">13</option><option value="15">15</option><option value="17">17</option></select></div><div class="field"><label><input type="checkbox" id="double" checked style="width:auto;min-height:auto"> Double out</label></div><p class="notice">Alle actieve spelers met een app-account zijn zichtbaar. Een persoonlijke PIN is nodig om de Challenge te starten. Ontbreekt die? Stel hem eerst in via de app bij Profiel → Persoonlijke scorebord-PIN.</p><p class="status" id="challenge-pin-hint" role="status"></p><div class="actions"><button id="cancel">Annuleren</button><button id="start-match">Start challenge</button></div>`);
 d.querySelector('#cancel').onclick=()=>d.remove();
 const updateChallengePinHint=()=>{const missing=[d.querySelector('#p1'),d.querySelector('#p2')].filter(sel=>sel.value&&sel.selectedOptions[0]?.dataset.hasPin==='false').map(sel=>sel.selectedOptions[0].textContent.replace(' (PIN ontbreekt)',''));d.querySelector('#challenge-pin-hint').textContent=missing.length?'PIN ontbreekt bij: '+missing.join(' en ')+'. Stel de PIN in via Profiel → Persoonlijke scorebord-PIN.':'';};d.querySelector('#p1').onchange=updateChallengePinHint;d.querySelector('#p2').onchange=updateChallengePinHint;
 d.querySelector('#start-match').onclick=async()=>{const s1=d.querySelector('#p1').selectedOptions[0],s2=d.querySelector('#p2').selectedOptions[0],p1=d.querySelector('#p1').value,p2=d.querySelector('#p2').value;if(!p1||!p2||p1===p2){alert('Kies twee verschillende spelers.');return;}const missing=[s1,s2].filter(o=>o?.dataset.hasPin==='false');if(missing.length){alert('Deze speler(s) hebben nog geen persoonlijke PIN: '+missing.map(o=>o.textContent.replace(' (PIN ontbreekt)','')).join(', ')+'.\n\nOpen de Bal Enzo Darts-app → Profiel → Persoonlijke scorebord-PIN. Stel daar eerst een PIN van 4 cijfers in.');return;}const b=d.querySelector('#start-match');b.disabled=true;try{const r=await rpc('create_board_challenge_match',{p_device_token:token,p_player1_id:p1,p_player2_id:p2,p_starting_score:Number(d.querySelector('#start').value),p_best_of:Number(d.querySelector('#best').value),p_double_out:d.querySelector('#double').checked,p_starting_side:1});activeMatchId=r.match_id;activeMatchInfo={...r,competition:'challenge'};d.remove();await openMatch(r.match_id,r);}catch(e){b.disabled=false;alert(e.message||'Challenge kon niet gestart worden.');}};
}
const FREE_GAME_RULES={
 '301':'Beide spelers of alle deelnemers starten op 301. De score wordt per beurt afgetrokken. Wie exact nul bereikt, wint; bij Double Out moet de laatste pijl in een dubbel eindigen. De speler die als eerste nul haalt, wint de wedstrijd.',
 '501':'Standaard darts: iedere speler start op 501. Per beurt worden maximaal drie darts gegooid en de beurt score wordt afgetrokken. De eerste speler die exact nul bereikt wint. Bij Double Out moet de laatste pijl een dubbel zijn.',
 '701':'Zoals 501, maar iedere speler start op 701. Handig voor langere wedstrijden of grotere groepen.',
 'cricket':'Sluit 20, 19, 18, 17, 16, 15 en Bull door ieder doelwit drie keer te raken. Zodra je een nummer gesloten hebt, kun je daarop punten scoren zolang minstens één tegenstander het nog open heeft. Wie alles sluit en minstens evenveel punten heeft als de tegenstanders, wint.',
 'tactics':'Kies vooraf zes nummers tussen 10 en 20. Bull hoort er altijd bij. Sluit elk doelwit met drie treffers (single = 1, double = 2, triple = 3). Als je een doelwit gesloten hebt, scoor je daarop zolang minstens één tegenstander het nog open heeft. Als alle doelwitten door iedereen gesloten zijn, wint de speler met de meeste punten.',
 'around':'Raak de nummers in volgorde van 1 tot 20 en eindig met Bull. Iedere speler gooit om de beurt maximaal drie darts. In de gewone variant telt elke treffer op het gevraagde nummer. Je kunt ook Doubles, Triples of de omgekeerde volgorde kiezen. De eerste die de reeks voltooit, wint.',
 'killer':'Iedere speler krijgt een uniek thuisnummer van 1 tot 20 en start met een aantal levens. Raak je eigen nummer drie keer om Killer te worden (een triple telt als drie). Daarna kun je levens van tegenstanders afnemen door hun thuisnummer te raken. De laatste speler met levens wint.',
 'shanghai':'Per ronde is één nummer actief: ronde 1 = 1, ronde 2 = 2, enzovoort. Single telt als 1×, double als 2× en triple als 3× de waarde van het ronde-nummer. Een Shanghai (single, double en triple van dat nummer in dezelfde beurt) wint onmiddellijk. Anders wint na de laatste ronde de speler met de meeste punten.',
 'halveit':'Iedere speler start met 40 punten (aanpasbaar). De rondedoelen zijn 20, 16, D7, 14, T10, 17, Bull en Double Bull. Je score stijgt met de waarde van een geslaagde treffer. Raak je in een volledige beurt geen enkel doelwit, dan wordt je totaalscore gehalveerd. Hoogste score na de laatste ronde wint.'
};
function showFreeGameRules(type){const title=({'301':'301','501':'501','701':'701',cricket:'Cricket',tactics:'Tactics',around:'Around the Clock',killer:'Killer',shanghai:'Shanghai',halveit:'Halve It'})[type]||type;const d=modal(`<p class="summary-kicker">SPELREGELS</p><h2>${esc(title)}</h2><p>${esc(FREE_GAME_RULES[type]||'Spelregels niet beschikbaar.')}</p><div class="actions"><button id="rules-close" class="primary">Begrepen</button></div>`);d.querySelector('#rules-close').onclick=()=>d.remove();}
function promptStartingPlayer(names,onChoose){
 const d=modal(`<div class="starting-player-prompt"><p class="summary-kicker">BAL ENZO DARTS</p><h2>Wie start wedstrijd?</h2><p>Kies wie de eerste pijl gooit.</p><div class="starting-player-choices">${names.map((name,i)=>`<button type="button" class="starting-player-choice" data-start-player="${i}">${esc(name)}</button>`).join('')}</div><button type="button" class="starting-player-back" id="starting-player-back">Terug</button></div>`);
 d.querySelectorAll('[data-start-player]').forEach(button=>button.onclick=()=>{const selected=Number(button.dataset.startPlayer);d.remove();onChoose(selected);});
 d.querySelector('#starting-player-back').onclick=()=>d.remove();
}
function choosePlayers(training,mode='practice'){
 const isFree=!training;
 const freeForm=`<h2>Vrij spelen</h2><div class="field"><label>Aantal spelers</label><select id="player-count">${Array.from({length:7},(_,i)=>`<option value="${i+2}" ${i===0?'selected':''}>${i+2} spelers</option>`).join('')}</select></div><div id="free-player-fields"></div><div class="field"><label>Speltype</label><div class="game-select-row"><select id="gametype"><option value="501">501</option><option value="301">301</option><option value="701">701</option><option value="cricket">Cricket</option><option value="tactics">Tactics</option><option value="around">Around the Clock</option><option value="killer">Killer</option><option value="shanghai">Shanghai</option><option value="halveit">Halve It</option></select><button type="button" id="game-rules">Uitleg</button></div></div><div id="x01-options"><div class="field"><label>Best of</label><select id="best"><option value="1">1 leg</option><option value="3">3 legs</option><option value="5" selected>5 legs</option><option value="7">7 legs</option><option value="9">9 legs</option><option value="11">11 legs</option><option value="13">13 legs</option><option value="15">15 legs</option><option value="17">17 legs</option></select></div><div class="field"><label><input type="checkbox" id="double" checked style="width:auto;min-height:auto"> Double out</label></div></div><div id="mini-game-options" class="hidden"></div><p class="notice">Vrij spelen werkt lokaal op dit scorebord. Je hebt geen account, PIN of internetverbinding nodig. Vrije wedstrijden worden niet aan persoonlijke statistieken gekoppeld.</p><div class="actions"><button id="cancel">Annuleren</button><button id="start-match" class="primary">Start wedstrijd</button></div>`;
 const trainingForm=`<h2>${mode==='challenge'?'Challenge match':'Training met statistieken'}</h2><div class="field"><label>Speler 1</label><select id="p1">${playerOptions()}</select></div><div class="field"><label>Speler 2</label><select id="p2">${playerOptions()}</select></div><div class="field"><label>Startscore</label><select id="start"><option>501</option><option>301</option><option>701</option></select></div><div class="field"><label>Best of</label><select id="best"><option value="1">1</option><option value="3">3</option><option value="5" selected>5</option><option value="7">7</option><option value="9">9</option><option value="11">11</option><option value="13">13</option><option value="15">15</option><option value="17">17</option></select></div><div class="field"><label><input type="checkbox" id="double" checked style="width:auto;min-height:auto"> Double out</label></div><p class="notice">Beide spelers loggen in met hun persoonlijke PIN-code. Zo worden de wedstrijd en jullie statistieken aan de juiste profielen gekoppeld.</p><div class="actions"><button id="cancel">Annuleren</button><button id="start-match">Start wedstrijd</button></div>`;
 const d=modal(isFree?freeForm:trainingForm);
 d.querySelector('#cancel').onclick=()=>d.remove();
 if(isFree){
  const fields=d.querySelector('#free-player-fields'),count=d.querySelector('#player-count'),type=d.querySelector('#gametype'),x01=d.querySelector('#x01-options'),mini=d.querySelector('#mini-game-options');
  const drawNames=()=>{const n=Number(count.value);fields.innerHTML=Array.from({length:n},(_,i)=>`<div class="field"><label>Naam speler ${i+1}</label><input id="guest${i+1}" maxlength="100" placeholder="Naam speler ${i+1}" autocomplete="off"></div>`).join('');fields.querySelectorAll('input').forEach(input=>input.addEventListener('input',()=>{if(type.value==='killer')updateMiniOptions();}));updateMiniOptions();};
  const updateMiniOptions=()=>{const game=type.value,isX01=['301','501','701'].includes(game);x01.classList.toggle('hidden',!isX01);mini.classList.toggle('hidden',isX01||game==='cricket');
   if(game==='around')mini.innerHTML=`<div class="field"><label>Variant</label><select id="around-mode"><option value="single">Gewoon (één treffer per nummer)</option><option value="all-rings">Single, double én triple per nummer</option><option value="doubles">Enkel dubbels</option><option value="triples">Enkel triples</option><option value="reverse">Omgekeerde volgorde (20 naar 1)</option></select></div>`;
   else if(game==='shanghai')mini.innerHTML=`<div class="field"><label>Aantal rondes</label><select id="shanghai-rounds"><option value="7">1–7 (kort)</option><option value="9">1–9</option><option value="10">1–10</option><option value="20">1–20</option></select></div>`;
   else if(game==='killer')mini.innerHTML=`<div class="field"><label>Levens per speler</label><select id="killer-lives"><option value="1">1 leven</option><option value="3" selected>3 levens</option><option value="5">5 levens</option></select></div><p class="notice">Kies voor iedere speler een uniek thuisnummer.</p>${Array.from({length:Number(count.value)},(_,i)=>`<div class="field"><label>Thuisnummer ${esc(d.querySelector('#guest'+(i+1))?.value||'Speler '+(i+1))}</label><input type="number" min="1" max="20" data-killer-number="${i}" value="${i+1}"></div>`).join('')}`;
   else if(game==='halveit')mini.innerHTML=`<div class="field"><label>Startscore per speler</label><select id="halve-start"><option value="40" selected>40 punten</option><option value="50">50 punten</option><option value="100">100 punten</option></select></div>`;
   else if(game==='tactics')mini.innerHTML=`<p class="notice">Selecteer exact zes nummers. Bull wordt automatisch toegevoegd.</p><div class="tactics-number-grid">${Array.from({length:11},(_,i)=>20-i).map(n=>`<label><input type="checkbox" data-tactics-num="${n}" ${n>=15?'checked':''}> ${n}</label>`).join('')}</div>`;
   else mini.innerHTML='';
  };
  count.onchange=drawNames;type.onchange=updateMiniOptions;drawNames();
  d.querySelector('#game-rules').onclick=()=>showFreeGameRules(type.value);
  d.querySelector('#start-match').onclick=()=>{
   const names=Array.from({length:Number(count.value)},(_,i)=>d.querySelector(`#guest${i+1}`).value.trim());
   if(names.some(x=>!x)){alert('Vul de namen van alle spelers in.');return;}if(new Set(names.map(x=>x.toLowerCase())).size!==names.length){alert('Elke speler moet een verschillende naam hebben.');return;}
   const game=type.value,best=Number(d.querySelector('#best')?.value||1),doubleOut=!!d.querySelector('#double')?.checked;
   if(game==='killer'&&names.length<3){alert('Killer speel je met minstens 3 spelers.');return;}
   const settings={};
   if(game==='around')settings.mode=d.querySelector('#around-mode').value;
   if(game==='shanghai')settings.rounds=Number(d.querySelector('#shanghai-rounds').value);
   if(game==='killer'){settings.lives=Number(d.querySelector('#killer-lives').value);settings.targets=[...d.querySelectorAll('[data-killer-number]')].map(x=>Number(x.value));if(settings.targets.some(n=>!Number.isInteger(n)||n<1||n>20)||new Set(settings.targets).size!==names.length){alert('Iedere speler moet een uniek thuisnummer tussen 1 en 20 hebben.');return;}}
   if(game==='halveit')settings.starting=Number(d.querySelector('#halve-start').value);
   if(game==='tactics'){settings.targets=[...d.querySelectorAll('[data-tactics-num]:checked')].map(x=>Number(x.dataset.tacticsNum));if(settings.targets.length!==6){alert('Selecteer exact zes nummers voor Tactics.');return;}}
   promptStartingPlayer(names,firstPlayer=>{
    d.remove();
    if(game==='cricket'){startCricket(names,firstPlayer);return;}
    if(['301','501','701'].includes(game)){startLocalFree(names,Number(game),best,doubleOut,firstPlayer);return;}
    startLocalMiniGame(names,game,settings,firstPlayer);
   });
  };
 } else {
  d.querySelector('#start-match').onclick=async()=>{const p1=d.querySelector('#p1').value,p2=d.querySelector('#p2').value;if(!p1||!p2||p1===p2){alert('Kies twee verschillende clubspelers.');return;}try{const result=await rpc('create_practice_match',{p_device_token:token,p_player1_id:p1,p_player2_id:p2,p_guest1_name:'Gast 1',p_guest2_name:'Gast 2',p_starting_score:Number(d.querySelector('#start').value),p_best_of:Number(d.querySelector('#best').value),p_double_out:d.querySelector('#double').checked,p_starting_side:1,p_count_statistics:true});d.remove();await openMatch(result.match_id||result.id,result);}catch(e){alert(e.message);}};
 }
}
const TRAINING_LABELS={scoring:'Scoring',doubles:'Dubbels',checkouts:'Checkouts',bullseye:'Bullseye'};
const TRAINING_TARGETS={scoring:['20','19','18'],doubles:Array.from({length:20},(_,i)=>'D'+(i+1)),bullseye:['25','50']};
const TRAINING_CHECKOUT_TARGETS=Array.from({length:130},(_,i)=>i+41).filter(n=>![159,162,163,165,166,168,169].includes(n));
function exerciseInfo(label){
 const type=Object.keys(TRAINING_LABELS).find(k=>TRAINING_LABELS[k].toLowerCase()===String(label).toLowerCase());
 if(!type){alert('Deze trainingsoefening is niet beschikbaar.');return;}
 const available=players.filter(p=>p.available!==false);
 if(!available.length){alert('Er zijn geen actieve clubspelers met een gekoppeld app-account.');return;}
 const options=available.map(p=>{const name=p.display_name||p.player_name||[p.first_name,p.last_name].filter(Boolean).join(' ');return `<option value="${esc(p.player_id||p.id)}" data-has-pin="${p.has_pin===false?'false':'true'}">${esc(name)}${p.has_pin===false?' (PIN ontbreekt)':''}</option>`;}).join('');
 const d=modal(`<h2>${TRAINING_LABELS[type]} starten</h2><p>Je traint individueel. Iedere beurt wordt aan jouw spelersprofiel gekoppeld en verschijnt nadien bij Profiel → Mijn dartsstatistieken → Trainingsoefeningen.</p><div class="field"><label>Speler</label><select id="training-player">${options}</select></div><div class="field"><label>Persoonlijke PIN (4 cijfers)</label><input id="training-pin" type="password" inputmode="numeric" maxlength="4" autocomplete="one-time-code" placeholder="4 cijfers"></div><p class="notice" id="training-pin-help">Een persoonlijke PIN is nodig om je identiteit te bevestigen en de training veilig aan jouw statistieken te koppelen.</p><div class="actions"><button id="training-cancel">Annuleren</button><button id="training-start" class="primary">Training starten</button></div>`);
 const player=d.querySelector('#training-player'),hint=d.querySelector('#training-pin-help'),start=d.querySelector('#training-start');
 const refreshHint=()=>{const missing=player.selectedOptions[0]?.dataset.hasPin==='false';hint.textContent=missing?'Deze speler heeft nog geen PIN. Stel die eerst in via de Bal Enzo Darts-app → Profiel → Persoonlijke scorebord-PIN.':'Je persoonlijke PIN is nodig om je identiteit te bevestigen en de training aan jouw statistieken te koppelen.';start.disabled=missing;};
 player.onchange=refreshHint;refreshHint();
 d.querySelector('#training-cancel').onclick=()=>d.remove();
 start.onclick=async()=>{const playerId=player.value,pin=d.querySelector('#training-pin').value;if(!/^\d{4}$/.test(pin)){hint.textContent='Vul je persoonlijke PIN van exact 4 cijfers in.';return;}if(player.selectedOptions[0]?.dataset.hasPin==='false'){refreshHint();return;}start.disabled=true;hint.textContent='Training wordt gestart…';try{const r=await rpc('start_dart_training',{p_device_token:token,p_player_id:playerId,p_pin:pin,p_exercise_type:type});if(!r?.success||!r.session_id)throw Error(r?.message||r?.code||'Training kon niet gestart worden.');trainingState={sessionId:r.session_id,playerId,playerName:r.player_name||player.selectedOptions[0].textContent,type,rounds:Number(r.rounds||0),hits:Number(r.hits||0),dartsAttempted:Number(r.darts_attempted||0),successfulCheckouts:Number(r.successful_checkouts||0),target:type==='checkouts'?'41':(TRAINING_TARGETS[type][0]),hitsThisRound:0,checkoutResult:'miss',checkoutDarts:1};d.remove();renderTraining();}catch(e){hint.textContent=e.message;start.disabled=false;}};
}
function renderTraining(){
 const t=trainingState;if(!t)return;const type=t.type,targets=TRAINING_TARGETS[type]||[];
 const targetControl=type==='checkouts'?`<div class="training-target-select"><label>Te oefenen checkout<select id="training-target">${TRAINING_CHECKOUT_TARGETS.map(n=>`<option value="${n}" ${String(n)===String(t.target)?'selected':''}>${n}</option>`).join('')}</select></label></div>`:`<div class="training-target-grid ${type==='doubles'?'training-doubles':''}">${targets.map(v=>`<button type="button" data-training-target="${v}" class="${String(t.target)===String(v)?'selected':''}">${v==='25'?'Outer Bull (25)':v==='50'?'Bullseye (50)':v}</button>`).join('')}</div>`;
 const checkoutControl=type==='checkouts'?`<div class="training-result-grid">${[['miss','Niet uitgegooid'],['1','Gelukt in 1 dart'],['2','Gelukt in 2 darts'],['3','Gelukt in 3 darts']].map(([v,label])=>`<button type="button" data-checkout-result="${v}" class="${String(t.checkoutResult)===v?'selected':''}">${label}</button>`).join('')}</div>`:`<div class="training-hit-grid"><span>Darts geraakt (op 3)</span>${[0,1,2,3].map(n=>`<button type="button" data-training-hits="${n}" class="${t.hitsThisRound===n?'selected':''}">${n}</button>`).join('')}</div>`;
 shell(`${top('Training · '+TRAINING_LABELS[type],'<button class="smallbtn" id="training-stop">Stoppen</button>')}<section class="training-board"><p class="training-player">${esc(t.playerName)}</p><div class="training-target-head"><small>OEFENDOEL</small><strong>${type==='checkouts'?esc(t.target):esc(t.target==='25'?'Outer Bull · 25':t.target==='50'?'Bullseye · 50':t.target)}</strong></div>${targetControl}${checkoutControl}<div class="training-live-stats"><div><b>${t.rounds}</b><small>Beurten</small></div><div><b>${t.hits}</b><small>Treffers / finishes</small></div><div><b>${t.dartsAttempted}</b><small>Darts / pogingen</small></div><div><b>${t.dartsAttempted?Math.round(t.hits/t.dartsAttempted*100):0}%</b><small>Succes</small></div>${type==='checkouts'?`<div><b>${t.successfulCheckouts}</b><small>Checkouts gelukt</small></div>`:''}</div><p id="training-status" class="status" role="status">${esc(t.statusMessage||'Registreer na iedere beurt je resultaat.')}</p><div class="training-actions"><button id="training-save" class="primary">Beurt opslaan</button><button id="training-finish">Training afronden</button></div><p class="training-hint">Je kunt zoveel beurten oefenen als je wilt. Na afronden worden de resultaten aan het profiel van ${esc(t.playerName)} toegevoegd.</p></section>`);
 $('#training-stop').onclick=()=>cancelTraining();
 document.querySelectorAll('[data-training-target]').forEach(b=>b.onclick=()=>{t.target=b.dataset.trainingTarget;renderTraining();});
 document.querySelectorAll('[data-training-hits]').forEach(b=>b.onclick=()=>{t.hitsThisRound=Number(b.dataset.trainingHits);renderTraining();});
 document.querySelectorAll('[data-checkout-result]').forEach(b=>b.onclick=()=>{t.checkoutResult=b.dataset.checkoutResult;renderTraining();});
 const checkoutSelect=$('#training-target');if(checkoutSelect)checkoutSelect.onchange=()=>{t.target=checkoutSelect.value;const head=document.querySelector('.training-target-head strong');if(head)head.textContent=t.target;};
 $('#training-save').onclick=saveTrainingAttempt;$('#training-finish').onclick=finishTraining;
}
async function saveTrainingAttempt(){
 const t=trainingState;if(!t)return;const button=$('#training-save'),message=$('#training-status');button.disabled=true;
 try{
  let args;if(t.type==='checkouts'){const success=t.checkoutResult!=='miss';args={p_device_token:token,p_session_id:t.sessionId,p_target:String(t.target),p_darts_attempted:1,p_hits:success?1:0,p_darts_used:success?Number(t.checkoutResult):null,p_success:success};}
  else{args={p_device_token:token,p_session_id:t.sessionId,p_target:String(t.target),p_darts_attempted:3,p_hits:Number(t.hitsThisRound),p_darts_used:null,p_success:null};}
  const r=await rpc('record_dart_training_attempt',args);t.rounds=Number(r.rounds??t.rounds+1);t.hits=Number(r.hits??t.hits+args.p_hits);t.dartsAttempted+=args.p_darts_attempted;if(t.type==='checkouts'&&args.p_hits===1)t.successfulCheckouts++;t.hitsThisRound=0;t.checkoutResult='miss';t.statusMessage='Beurt opgeslagen.';renderTraining();
 }catch(e){message.textContent=e.message||'Resultaat kon niet worden opgeslagen.';button.disabled=false;}
}
async function cancelTraining(){const t=trainingState;if(!t)return;if(!confirm('Training stoppen zonder de resultaten in je statistieken op te nemen?'))return;try{await rpc('finish_dart_training',{p_device_token:token,p_session_id:t.sessionId,p_cancel:true});trainingState=null;await loadHome();}catch(e){alert(e.message||'Training kon niet gestopt worden.');}}
async function finishTraining(){const t=trainingState;if(!t)return;if(!t.rounds){alert('Registreer eerst minstens één beurt.');return;}const button=$('#training-finish');button.disabled=true;try{const result=await rpc('finish_dart_training',{p_device_token:token,p_session_id:t.sessionId,p_cancel:false});trainingState=null;const pct=Number(result.hit_percentage||0).toFixed(1);const d=modal(`<div class="training-complete"><p class="summary-kicker">BAL ENZO DARTS</p><h2>Training afgerond</h2><h3>${esc(t.playerName)} · ${TRAINING_LABELS[t.type]}</h3><div class="training-complete-stats"><div><b>${esc(result.rounds??t.rounds)}</b><small>Beurten</small></div><div><b>${esc(result.hits??t.hits)}/${esc(result.darts_attempted??t.dartsAttempted)}</b><small>Treffers / pogingen</small></div><div><b>${pct}%</b><small>Succespercentage</small></div>${t.type==='checkouts'?`<div><b>${esc(result.successful_checkouts??t.successfulCheckouts)}</b><small>Checkouts gelukt</small></div>`:''}</div><p>De training is opgeslagen bij de persoonlijke dartsstatistieken van ${esc(t.playerName)}.</p><button id="training-done" class="summary-home">Terug naar startscherm</button></div>`);d.querySelector('#training-done').onclick=async()=>{d.remove();await loadHome();};}catch(e){button.disabled=false;alert(e.message||'Training kon niet afgerond worden.');}}

const CRICKET_TARGETS=[20,19,18,17,16,15,'B'];let cricket=null,cricketMultiplier=1,cricketHistory=[];
const CRICKET_STORAGE_KEY='balenzo_local_cricket_v1';
function startCricket(names,startingPlayer=0){if(!Array.isArray(names))names=[...arguments];const first=Math.max(0,Math.min(names.length-1,Number(startingPlayer)||0));cricket={names:[...names],startingPlayer:first,marks:names.map(()=>({})),points:names.map(()=>0),side:first+1,darts:0,turnScore:0,finished:false,lastVisit:null};CRICKET_TARGETS.forEach(t=>cricket.marks.forEach(m=>m[t]=0));cricketHistory=[];saveCricket();renderCricket();}
function saveCricket(){try{localStorage.setItem(CRICKET_STORAGE_KEY,JSON.stringify({cricket,history:cricketHistory}));}catch(_){}}
function cricketOpen(side,t){return Number(cricket.marks[side-1][t]||0)>=3;}
function cricketHit(t,m){if(!cricket||cricket.finished||cricket.darts>=3)return;cricketHistory.push(JSON.stringify(cricket));const i=cricket.side-1,old=Number(cricket.marks[i][t]||0),add=Math.min(3-old,m),overflow=m-add;cricket.marks[i][t]=old+add;let gained=0;if(overflow>0&&cricket.marks.some((marks,j)=>j!==i&&Number(marks[t]||0)<3)){const value=t==='B'?25:Number(t);gained=value*overflow;cricket.points[i]+=gained;}cricket.turnScore=Number(cricket.turnScore||0)+gained;cricket.darts++;if(cricket.darts>=3){cricket.lastVisit={name:cricket.names[i],score:cricket.turnScore,darts:3};if(CRICKET_TARGETS.every(x=>cricketOpen(i+1,x))&&cricket.points.every((v,j)=>j===i||cricket.points[i]>=v))cricket.finished=true;}saveCricket();renderCricket();}
function cricketUndo(){if(!cricketHistory.length)return;cricket=JSON.parse(cricketHistory.pop());saveCricket();renderCricket();}
function cricketNext(){if(!cricket||cricket.finished)return;cricket.side=cricket.side%cricket.names.length+1;cricket.darts=0;cricket.turnScore=0;cricketMultiplier=1;saveCricket();renderCricket();}
function renderCricket(){if(!cricket)return;const s=cricket.side-1;const marks=t=>{const n=Number(cricket.marks[s][t]||0);return n>=3?'✕':n===2?'／':n===1?'／':''};const dots=t=>{const n=Number(cricket.marks[s][t]||0);return n===0?'':n===1?'／':n===2?'／／':'✕';};
 shell(`${top('Cricket scorebord',`<button class="smallbtn stop-match-button" id="cricket-exit">Stop match</button><button class="smallbtn" id="cricket-home">Startscherm</button>`)}<section class="cricket-board"><div class="cricket-score-row" style="grid-template-columns:repeat(${cricket.names.length},minmax(0,1fr))">${cricket.names.map((name,i)=>`<div class="cricket-player ${s===i?'turn':''}"><b>${esc(name)}</b><strong>${cricket.points[i]}</strong><small>${s===i?'AAN DE BEURT':' '}</small></div>`).join('')}</div><div class="cricket-darts">Beurt ${Math.floor((cricket.darts)/3)+1} · ${cricket.finished?'Wedstrijd afgelopen':`Darts deze beurt: ${cricket.darts}/3`}</div>${cricket.lastVisit?`<div class="last-visit"><b>LAATSTE BEURT</b><span>${esc(cricket.lastVisit.name)} · ${esc(cricket.lastVisit.score)} punten</span></div>`:''}<div class="cricket-grid" style="grid-template-columns:.65fr repeat(${cricket.names.length},1fr)"><div class="cricket-grid-head">DOEL</div>${cricket.names.map(n=>`<div class="cricket-grid-head">${esc(n)}</div>`).join('')}${CRICKET_TARGETS.map(t=>`<div class="cricket-target">${t==='B'?'BULL':t}</div>${cricket.names.map((_,i)=>`<div class="cricket-mark ${cricketOpen(i+1,t)?'closed':''}">${Number(cricket.marks[i][t])===0?'—':Number(cricket.marks[i][t])===1?'／':Number(cricket.marks[i][t])===2?'／／':'✕'}</div>`).join('')}`).join('')}</div><div class="cricket-rule">Sluit 15–20 en Bull met 3 treffers. Na sluiten scoor je zolang je tegenstander dat doel nog open heeft. Alles dicht? Hoogste score wint.</div>${cricket.finished?`<div class="cricket-winner">🏆 ${esc(cricket.names[s])} wint!</div>`:`<div class="cricket-entry"><div class="cricket-mult"><button data-mult="1" class="${cricketMultiplier===1?'selected':''}">Single</button><button data-mult="2" class="${cricketMultiplier===2?'selected':''}">Double</button><button data-mult="3" class="${cricketMultiplier===3?'selected':''}">Triple</button></div><div class="cricket-target-buttons">${CRICKET_TARGETS.map(t=>`<button data-target="${t}">${t==='B'?'Bull':t}</button>`).join('')}</div><p>Kies het type worp en tik daarna het geraakte doel.</p></div>`}<div class="cricket-actions"><button id="cricket-undo" ${cricketHistory.length?'':'disabled'}>↶ Ongedaan</button><button id="cricket-next" ${cricket.finished||cricket.darts<3?'disabled':''}>Volgende speler</button><button id="cricket-new">Nieuw spel</button></div></section>`);
 $('.screen').classList.add('cricket-screen');
 $('#cricket-exit').onclick=()=>{if(confirm('Cricket definitief stoppen? De score wordt verwijderd.')){cricket=null;cricketHistory=[];localStorage.removeItem(CRICKET_STORAGE_KEY);home();}};$('#cricket-home').onclick=home;
 $('#cricket-undo').onclick=cricketUndo;$('#cricket-next').onclick=cricketNext;$('#cricket-new').onclick=()=>{if(confirm('Huidig spel wissen en opnieuw beginnen?'))promptStartingPlayer([...cricket.names],first=>startCricket([...cricket.names],first));};
 document.querySelectorAll('[data-mult]').forEach(b=>b.onclick=()=>{cricketMultiplier=Number(b.dataset.mult);renderCricket();});document.querySelectorAll('[data-target]').forEach(b=>b.onclick=()=>cricketHit(b.dataset.target,cricketMultiplier));
}
const MINI_GAME_STORAGE_KEY='balenzo_local_minigame_v1';
const HALVE_TARGETS=[{label:'20',value:20,ring:'any'},{label:'16',value:16,ring:'any'},{label:'D7',value:14,ring:'double'},{label:'14',value:14,ring:'any'},{label:'T10',value:30,ring:'triple'},{label:'17',value:17,ring:'any'},{label:'Bull',value:25,ring:'bull'},{label:'Double Bull',value:50,ring:'inner-bull'}];
function miniClone(value){return JSON.parse(JSON.stringify(value));}
function saveMiniGame(){try{if(localGame)localStorage.setItem(MINI_GAME_STORAGE_KEY,JSON.stringify({game:localGame,history:localGameHistory}));else localStorage.removeItem(MINI_GAME_STORAGE_KEY);}catch(_){}}
function startLocalMiniGame(names,type,settings={},startingPlayer=0){
 const first=Math.max(0,Math.min(names.length-1,Number(startingPlayer)||0));
 const g={type,names:[...names],startingPlayer:first,side:first,round:1,dartsInTurn:0,finished:false,winner:-1,lastVisit:null,settings:{...settings},turnScore:0,turnHits:0};
 if(type==='around'){g.sequence=settings.mode==='reverse'?Array.from({length:20},(_,i)=>20-i):Array.from({length:20},(_,i)=>i+1).concat(['Bull']);g.progress=names.map(()=>0);g.ringProgress=names.map(()=>({}));}
 if(type==='shanghai'){g.roundLimit=Number(settings.rounds||7);g.scores=names.map(()=>0);g.turnMultipliers=[];}
 if(type==='halveit'){g.roundLimit=HALVE_TARGETS.length;g.scores=names.map(()=>Number(settings.starting||40));g.halveTargets=HALVE_TARGETS;}
 if(type==='tactics'){g.targets=[...(settings.targets||[20,19,18,17,16,15]),'B'];g.marks=names.map(()=>Object.fromEntries(g.targets.map(t=>[t,0])));g.points=names.map(()=>0);}
 if(type==='killer'){g.lives=names.map(()=>Number(settings.lives||3));g.homeNumbers=[...(settings.targets||names.map((_,i)=>i+1))];g.killerMarks=names.map(()=>0);g.killers=names.map(()=>false);}
 localGame=g;localGameHistory=[];entry='';saveMiniGame();renderLocalMiniGame();
}
function miniGameTitle(type){return ({around:'Around the Clock',killer:'Killer',shanghai:'Shanghai',halveit:'Halve It',tactics:'Tactics'})[type]||'Dartspel';}
function miniTargetLabel(g){if(g.type==='around')return g.sequence[g.progress[g.side]]||'Klaar';if(g.type==='shanghai')return String(g.round);if(g.type==='halveit')return g.halveTargets[g.round-1]?.label||'Klaar';return '';}
function miniLastVisit(){const v=localGame?.lastVisit;if(!v)return '';return `<div class="last-visit"><b>LAATSTE BEURT</b><span>${esc(v.name)} · ${esc(v.label||v.score+' punten')}</span></div>`;}
function miniWinner(g){if(g.type==='around')return g.progress.findIndex(v=>v>=g.sequence.length);if(g.type==='shanghai'||g.type==='halveit'){if(g.round>g.roundLimit){const max=Math.max(...g.scores);return g.scores.indexOf(max);}}if(g.type==='tactics'){const allClosed=g.targets.every(t=>g.marks.every(m=>Number(m[t]||0)>=3));if(allClosed){const max=Math.max(...g.points);return g.points.indexOf(max);}}if(g.type==='killer'){const alive=g.lives.map((v,i)=>v>0?i:-1).filter(i=>i>=0);if(alive.length===1)return alive[0];}return -1;}
function finishMiniTurn(g){const side=g.side;
 if(g.type==='halveit'&&g.turnHits===0)g.scores[side]=Math.floor(g.scores[side]/2);
 const summary=g.type==='around'?`Doel ${g.sequence[Math.max(0,g.progress[side]-1)]||g.sequence[0]} · ${g.progress[side]}/${g.sequence.length}`:g.type==='killer'?`${g.turnScore} levens/treffers`:g.type==='tactics'?`${g.turnScore} punten`:g.type==='shanghai'||g.type==='halveit'?`${g.turnScore} punten`:String(g.turnScore);
 g.lastVisit={name:g.names[side],score:g.turnScore,label:summary,darts:g.dartsInTurn};
 g.turnScore=0;g.turnHits=0;g.dartsInTurn=0;
 let next=side;for(let i=0;i<g.names.length;i++){next=(next+1)%g.names.length;if(g.type!=='killer'||g.lives[next]>0)break;}g.side=next;
 if(g.type==='shanghai'||g.type==='halveit'){if(g.side===(Number(g.startingPlayer)||0))g.round++;}
 if(g.type==='shanghai')g.turnMultipliers=[];
 const winner=miniWinner(g);if(winner>=0){g.finished=true;g.winner=winner;}
}
function applyMiniDart(target,multiplier){const g=localGame;if(!g||g.finished||g.dartsInTurn>=3)return;localGameHistory.push(miniClone(g));const side=g.side,m=Number(multiplier||0);let gained=0;
 if(g.type==='around'){
  const needed=g.sequence[g.progress[side]];const mode=g.settings.mode||'single';const ring=String(target||'any');const isBull=needed==='Bull';const ringOk=mode==='doubles'?m===2:mode==='triples'?m===3:mode==='all-rings'?(isBull?m>0:['single','double','triple'].includes(ring)):m>0;
  if(m>0&&ringOk&&needed!==undefined){if(mode==='all-rings'&&!isBull){const marks=g.ringProgress[side][String(needed)]||[];if(!marks.includes(ring))marks.push(ring);g.ringProgress[side][String(needed)]=marks;if(['single','double','triple'].every(r=>marks.includes(r)))g.progress[side]++;}else g.progress[side]++;gained=0;}
 } else if(g.type==='shanghai'){
  if(m>0){gained=g.round*m;g.scores[side]+=gained;g.turnMultipliers.push(m);if([1,2,3].every(x=>g.turnMultipliers.includes(x))){g.finished=true;g.winner=side;}}
 } else if(g.type==='halveit'){
  if(m>0){const t=g.halveTargets[g.round-1];let valid=false;if(t.ring==='any')valid=m>=1&&m<=3;if(t.ring==='double')valid=m===2;if(t.ring==='triple')valid=m===3;if(t.ring==='bull')valid=m===1;if(t.ring==='inner-bull')valid=m===2;if(valid){gained=t.ring==='bull'?25:t.ring==='inner-bull'?50:t.ring==='any'?t.value*m:t.value;g.scores[side]+=gained;g.turnHits++;}}
 } else if(g.type==='tactics'){
  const key=target==='B'?'B':Number(target);const old=Number(g.marks[side][key]||0);const add=Math.min(3-old,m);const overflow=m-add;g.marks[side][key]=old+add;
  if(overflow>0&&g.marks.some((marks,i)=>i!==side&&Number(marks[key]||0)<3)){const value=key==='B'?50:Number(key);gained=value*overflow;g.points[side]+=gained;}
 } else if(g.type==='killer'){
  const targetNumber=Number(target),own=Number(g.homeNumbers[side]);
  if(m>0&&targetNumber===own&&!g.killers[side]){g.killerMarks[side]=Math.min(3,g.killerMarks[side]+m);if(g.killerMarks[side]>=3)g.killers[side]=true;gained=0;}
  else if(m>0&&targetNumber!==own&&g.killers[side]){const victim=g.homeNumbers.indexOf(targetNumber);if(victim>=0&&g.lives[victim]>0){const before=g.lives[victim];g.lives[victim]=Math.max(0,before-m);gained=before-g.lives[victim];}}
 }
 g.turnScore+=gained;g.dartsInTurn++;
 if(g.type==='shanghai'&&g.finished){g.lastVisit={name:g.names[side],score:g.turnScore,label:`Shanghai! ${g.turnScore} punten`,darts:g.dartsInTurn};}
 else if(g.dartsInTurn>=3)finishMiniTurn(g);
 const winner=miniWinner(g);if(winner>=0){g.finished=true;g.winner=winner;if(g.dartsInTurn>0)g.lastVisit={name:g.names[side],score:g.turnScore,label:g.type==='killer'?`${g.turnScore} levens/treffers`:`${g.turnScore} punten`,darts:g.dartsInTurn};}
 saveMiniGame();renderLocalMiniGame();
}
function skipMiniTurn(){if(!localGame||localGame.finished)return;localGameHistory.push(miniClone(localGame));localGame.dartsInTurn=3;finishMiniTurn(localGame);saveMiniGame();renderLocalMiniGame();}
function undoMiniGame(){if(!localGameHistory.length)return;localGame=localGameHistory.pop();saveMiniGame();renderLocalMiniGame();}
function resumeLocalGame(){if(localGame)renderLocalMiniGame();else if(localFree)renderLocalFree();else if(cricket)renderCricket();}
function renderLocalMiniGame(){const g=localGame;if(!g)return;const side=g.side;let cards='',extra='',controls='';
 if(g.type==='around'){
  cards=g.names.map((name,i)=>`<div class="mini-player ${i===side?'active':''}"><b>${esc(name)}</b><strong>${Math.min(g.progress[i],g.sequence.length)}/${g.sequence.length}</strong><small>${g.progress[i]>=g.sequence.length?'Afgerond':'Volgend: '+esc(g.sequence[g.progress[i]])}</small></div>`).join('');
  const mode=g.settings.mode||'single',target=g.sequence[g.progress[side]];const rings=['single','double','triple'];const done=g.ringProgress?.[side]?.[String(target)]||[];const needed=mode==='all-rings'?rings.filter(r=>!done.includes(r)):[];const required=mode==='all-rings'?(target==='Bull'?'any':(needed[0]||'Klaar')):mode==='doubles'?'double':mode==='triples'?'triple':'any';controls=`<div class="mini-current-target">DOEL: <b>${esc(target||'Klaar')}</b>${mode==='all-rings'?` · RING: <b>${esc(required==='Klaar'?'Afgerond':required.toUpperCase())}</b>`:''}</div><div class="mini-actions"><button data-mini-around-hit="${required}" ${target?'':'disabled'}>Treffer registreren</button><button data-mini-dart="0">Gemist</button></div><small class="mini-hint">${mode==='all-rings'?'Raak per nummer achtereenvolgens single, double en triple.':mode==='doubles'?'Alleen dubbels tellen.':mode==='triples'?'Alleen triples tellen.':'Een treffer op het gevraagde nummer telt.'}</small>`;
 } else if(g.type==='shanghai'||g.type==='halveit'){
  cards=g.names.map((name,i)=>`<div class="mini-player ${i===side?'active':''}"><b>${esc(name)}</b><strong>${g.scores[i]}</strong><small>${i===side?'AAN DE BEURT':'Ronde '+g.round}</small></div>`).join('');
  const target=g.type==='shanghai'?String(g.round):g.halveTargets[g.round-1]?.label||'Klaar';extra=`<div class="mini-current-target">RONDE ${g.round}/${g.roundLimit} · DOEL: <b>${esc(target)}</b></div>`;
  if(g.type==='shanghai')controls=`<div class="mini-actions">${[['0','Mis'],['1','Single'],['2','Double'],['3','Triple']].map(([v,l])=>`<button data-mini-dart="${v}">${l}</button>`).join('')}</div><small class="mini-hint">Shanghai: single, double en triple in dezelfde beurt wint onmiddellijk.</small>`;
  else {const t=g.halveTargets[g.round-1];let hits='';if(t?.ring==='any')hits=`<button data-mini-dart="1">Single · ${t.value}</button><button data-mini-dart="2">Double · ${t.value*2}</button><button data-mini-dart="3">Triple · ${t.value*3}</button>`;else if(t?.ring==='double')hits=`<button data-mini-dart="2">D${t.value/2} geraakt</button>`;else if(t?.ring==='triple')hits=`<button data-mini-dart="3">T${t.value/3} geraakt</button>`;else if(t?.ring==='bull')hits=`<button data-mini-dart="1">Outer bull · 25</button><button data-mini-dart="2">Double bull · 50</button>`;else if(t?.ring==='inner-bull')hits=`<button data-mini-dart="2">Double bull · 50</button>`;controls=`<div class="mini-actions">${hits}<button data-mini-dart="0">Gemist</button></div><small class="mini-hint">Geen enkele treffer op het doelwit in je beurt? Je totaalscore wordt gehalveerd.</small>`;}
 } else if(g.type==='tactics'){
  cards=g.names.map((name,i)=>`<div class="mini-player ${i===side?'active':''}"><b>${esc(name)}</b><strong>${g.points[i]}</strong><small>${i===side?'AAN DE BEURT':'Punten'}</small></div>`).join('');
  extra=`<div class="mini-tactics-board"><div class="mini-tactics-head"><b>Doel</b>${g.names.map(n=>`<b>${esc(n)}</b>`).join('')}</div>${g.targets.map(t=>`<div class="mini-tactics-row"><b>${t==='B'?'Bull':t}</b>${g.names.map((_,i)=>`<span>${Number(g.marks[i][t]||0)>=3?'✕':'●'.repeat(Number(g.marks[i][t]||0))}</span>`).join('')}</div>`).join('')}</div>`;
  controls=`<div class="mini-control-row"><select id="mini-target">${g.targets.map(t=>`<option value="${t}">${t==='B'?'Bull':t}</option>`).join('')}</select><select id="mini-mult"><option value="1">Single</option><option value="2">Double</option><option value="3">Triple</option></select></div><div class="mini-actions"><button id="mini-register">Worp registreren</button><button data-mini-dart="0">Gemist</button></div>`;
 } else if(g.type==='killer'){
  cards=g.names.map((name,i)=>`<div class="mini-player ${i===side?'active':''} ${g.lives[i]<=0?'eliminated':''}"><b>${esc(name)}</b><strong>${g.lives[i]}</strong><small>${g.killers[i]?'KILLER':`Nummer ${g.homeNumbers[i]} · ${g.killerMarks[i]}/3`}</small></div>`).join('');
  controls=`<div class="mini-control-row"><select id="mini-target">${g.names.map((n,i)=>`<option value="${g.homeNumbers[i]}">${esc(n)} · ${g.homeNumbers[i]}</option>`).join('')}</select><select id="mini-mult"><option value="1">Single</option><option value="2">Double</option><option value="3">Triple</option></select></div><div class="mini-actions"><button id="mini-register">Worp registreren</button><button data-mini-dart="0">Gemist</button></div><small class="mini-hint">Raak eerst je eigen nummer drie keer om Killer te worden.</small>`;
 }
 const winner=g.finished&&g.winner>=0?`<div class="mini-winner">🏆 ${esc(g.names[g.winner])} wint!</div>`:'';
 shell(`${top(miniGameTitle(g.type),'<button class="smallbtn stop-match-button" id="mini-stop">Stop match</button><button class="smallbtn" id="mini-home">Startscherm</button>')}<section class="mini-board"><div class="mini-player-grid" style="grid-template-columns:repeat(${g.names.length},minmax(0,1fr))">${cards}</div><div class="mini-turn">${g.finished?'Wedstrijd afgelopen':`Beurt ${g.dartsInTurn}/3 · ${esc(g.names[side])} aan de beurt`}</div>${extra}${controls}${miniLastVisit()}${winner}<div class="mini-footer"><button id="mini-undo" ${localGameHistory.length?'':'disabled'}>↶ Ongedaan</button><button id="mini-skip" ${g.finished?'disabled':''}>Beurt beëindigen</button><button id="mini-new">Nieuw spel</button></div><p class="status">${g.finished?'Wedstrijd afgerond.': 'De wedstrijd wordt lokaal op dit scorebord bewaard.'}</p></section>`);
 $('#mini-stop').onclick=()=>{if(confirm('Deze wedstrijd definitief stoppen? De score en voortgang worden verwijderd.')){localGame=null;localGameHistory=[];saveMiniGame();home();}};$('#mini-home').onclick=home;$('#mini-undo').onclick=undoMiniGame;$('#mini-skip').onclick=skipMiniTurn;$('#mini-new').onclick=()=>{if(confirm('Een nieuw spel starten? De huidige lokale wedstrijd wordt vervangen.'))promptStartingPlayer([...g.names],first=>startLocalMiniGame([...g.names],g.type,g.settings,first));};
 document.querySelectorAll('[data-mini-dart]').forEach(b=>b.addEventListener('pointerdown',e=>{e.preventDefault();applyMiniDart(g.type==='tactics'||g.type==='killer'?($('#mini-target')?.value||0):null,Number(b.dataset.miniDart));},{passive:false}));
 document.querySelectorAll('[data-mini-around-hit]').forEach(b=>b.addEventListener('pointerdown',e=>{e.preventDefault();const ring=b.dataset.miniAroundHit;const mult=ring==='double'?2:ring==='triple'?3:1;applyMiniDart(ring==='any'?null:ring,mult);},{passive:false}));
 if($('#mini-register'))$('#mini-register').onclick=()=>applyMiniDart($('#mini-target').value,Number($('#mini-mult').value));
}
const LOCAL_FREE_STORAGE_KEY='balenzo_local_free_v1';
function saveLocalFree(){try{if(localFree)localStorage.setItem(LOCAL_FREE_STORAGE_KEY,JSON.stringify({game:localFree,history:localFreeHistory}));else localStorage.removeItem(LOCAL_FREE_STORAGE_KEY);}catch(_){}}
// Bewaar de starter van de volgende leg onafhankelijk van wie de vorige leg won.
// Oude opgeslagen wedstrijden zonder legStarter worden veilig gemigreerd op basis
// van het aantal reeds gewonnen legs.
function normalizeLocalFreeTurnState(game){
 if(!game||!Array.isArray(game.names)||!game.names.length)return game;
 const completedLegs=(Array.isArray(game.legs)?game.legs:[]).reduce((sum,value)=>sum+Math.max(0,Number(value)||0),0);
 if(!Number.isInteger(game.legStarter)||game.legStarter<0||game.legStarter>=game.names.length){
  game.legStarter=completedLegs%game.names.length;
 }
 return game;
}
function startLocalFree(names,starting,best,doubleOut,startingPlayer=0){const first=Math.max(0,Math.min(names.length-1,Number(startingPlayer)||0));localFree={names:[...names],scores:names.map(()=>starting),legs:names.map(()=>0),starting,best,doubleOut,startingPlayer:first,legStarter:first,side:first,darts:0,finished:false,winner:-1,legWinner:-1,summaryEvents:[],lastVisit:null};localFreeHistory=[];match=null;entry='';manualBust=false;dartsThrown=3;saveLocalFree();renderLocalFree();}
function renderLocalFree(){
 if(!localFree)return;
 normalizeLocalFreeTurnState(localFree);
 const g=localFree,n=g.names.length,gridCols=n<=4?2:3;
 const cards=g.names.map((name,i)=>`<div class="score-card local-free-card ${g.side===i?'active':''}" aria-label="${esc(name)}: ${g.scores[i]} punten resterend"><span class="local-free-score">${g.scores[i]}</span></div>`).join('');
 const playerHeaders=g.names.map((name,i)=>`<div class="player-head local-player-head ${g.side===i?'is-turn':''}"><div class="local-player-identity"><span class="local-player-name">${esc(name)}</span>${g.side===i?'<small class="local-player-turn">AAN BEURT</small>':''}</div><div class="local-player-legs"><small>LEGS</small><b>${Number(g.legs[i]||0)}</b></div></div>`).join('');
 const last=g.lastVisit?`<div class="last-visit"><b>LAATSTE BEURT</b><span>${esc(g.lastVisit.name)} · ${esc(g.lastVisit.score)} punten${g.lastVisit.bust?' · Bust':''}</span></div>`:'';
 shell(`${top('Vrij spelen','<button class="smallbtn stop-match-button" id="local-exit">Stop match</button><button class="smallbtn" id="local-home">Startscherm</button>')}<div class="score-head local-free-head local-free-count-${n}" style="grid-template-columns:repeat(${gridCols},minmax(0,1fr))">${playerHeaders}</div><div class="scores local-free-scores local-free-count-${n}" style="grid-template-columns:repeat(${gridCols},minmax(0,1fr));gap:4px">${cards}</div>${n===2?checkoutPanelMarkup(g.scores[g.side],g.doubleOut):''}${last}<div class="entry"><div class="entry-value" id="entry">${entry||'Voer score in'}</div><button class="undo undo-labeled" id="local-undo" aria-label="Laatste beurt ongedaan maken" title="Laatste geregistreerde beurt ongedaan maken" ${localFreeHistory.length?'':'disabled'}><span aria-hidden="true">↶</span><span>Ongedaan</span></button></div><div class="key-area"><div class="keypad">${['1','2','3','4','5','6','7','8','9','C','0','OK'].map(x=>`<button class="${x==='C'?'clear':x==='OK'?'ok':''}" data-key="${x}">${x}</button>`).join('')}</div><div class="sidekeys local-free-sidekeys"><button id="local-bust">Bust: ${manualBust?'Ja':'Nee'}</button><button id="local-attempts">Dubbels<br>${checkoutAttempts}</button><button id="local-new">Nieuw spel</button></div></div><div class="status">${g.finished?`🏆 ${esc(g.names[g.winner])} wint de wedstrijd!`:g.legWinner>=0?`${esc(g.names[g.legWinner])} wint deze leg.`:`Beurt ${Math.floor(g.darts/3)+1} · ${g.darts}/3 darts`}</div>`);
 bindKeyButtons(localKey);$('#local-undo').onclick=undoLocalFree;$('#local-bust').onclick=()=>{manualBust=!manualBust;renderLocalFree();};$('#local-attempts').onclick=()=>{checkoutAttempts=checkoutAttempts==='Auto'?'0':String((Number(checkoutAttempts)+1)%4);renderLocalFree();};$('#local-new').onclick=()=>{if(confirm('Nieuwe wedstrijd starten?'))promptStartingPlayer([...g.names],first=>startLocalFree([...g.names],g.starting,g.best,g.doubleOut,first));};$('#local-home').onclick=home;$('#local-exit').onclick=()=>{if(confirm('Deze vrije wedstrijd definitief stoppen? De score en legs worden verwijderd.')){localFree=null;localFreeHistory=[];saveLocalFree();home();}};
}
function bindKeyButtons(handler){document.querySelectorAll('[data-key]').forEach(b=>b.addEventListener('pointerdown',e=>{e.preventDefault();handler(b.dataset.key);},{passive:false}));}
function localKey(k){if(k==='C'){entry='';manualBust=false;}else if(k==='OK'){submitLocalFree();return;}else if(entry.length<3)entry+=k;const el=$('#entry');if(el)el.textContent=entry||'Voer score in';}
function showLocalFreeSummary(game){
  const winnerName=game.names[game.winner]||'Onbekend';
  const playersHtml=game.names.map((name,i)=>renderDetailedSummaryPlayer(name,Number(game.legs[i]||0),calculateSummaryStats(game.summaryEvents||[],i+1,game.doubleOut))).join('');
  const d=modal(`<div class="match-summary"><p class="summary-kicker">BAL ENZO DARTS</p><h2>Wedstrijdsamenvatting</h2><p class="summary-format">Vrij spelen · ${Number(game.starting)} · Best of ${Number(game.best)}${game.doubleOut?' · Double Out':' · Straight Out'}</p><div class="summary-winner">🏆 ${esc(winnerName)} wint de wedstrijd</div><div class="summary-players">${playersHtml}</div><p class="summary-footnote">Statistieken zijn opgebouwd uit de geregistreerde beurten op dit scorebord. Doubles Hit telt geslaagde checkout-dubbels; losse dubbelhits worden niet afzonderlijk geregistreerd.</p><button id="summary-home" class="summary-home">Terug naar startscherm</button></div>`);
  d.querySelector('#summary-home').onclick=()=>{d.remove();localFree=null;home();};
}
function askCheckoutDarts(onChoose){
 if(checkoutPromptOpen)return;
 checkoutPromptOpen=true;
 const d=modal(`<h2>Hoeveel darts had je nodig?</h2><p>Je hebt uitgegooid. Duid aan hoeveel darts je in deze laatste beurt gebruikte.</p><div class="checkout-darts-choice">${[1,2,3].map(n=>`<button data-checkout-darts="${n}">${n} ${n===1?'dart':'darts'}</button>`).join('')}</div><button type="button" class="checkout-back" id="checkout-back">Terug</button>`);
 d.querySelectorAll('[data-checkout-darts]').forEach(b=>b.onclick=()=>{
  const n=Number(b.dataset.checkoutDarts);
  checkoutPromptOpen=false;
  d.remove();
  onChoose(n);
 });
 d.querySelector('#checkout-back').onclick=()=>{
  checkoutPromptOpen=false;
  d.remove();
  const field=$('#entry');
  if(field)field.textContent=entry||'Voer score in';
 };
}
function submitLocalFree(dartsOverride=null){
 const g=localFree;if(!g||!entry)return;const score=Number(entry);if(score>180){status('Een beurt kan maximaal 180 punten zijn.');return;}const i=g.side,remain=g.scores[i],next=remain-score;const predictedBust=manualBust||next<0||(g.doubleOut&&next===1)||(g.doubleOut&&next===0&&checkoutAttempts==='0');if(!predictedBust&&next===0&&dartsOverride===null){askCheckoutDarts(n=>submitLocalFree(n));return;}
 const dartsForVisit=dartsOverride??3;localFreeHistory.push(JSON.stringify(g));const bust=predictedBust;const checkout=!bust&&next===0;
 if(!bust)g.scores[i]=next;
 g.darts+=dartsForVisit;entry='';manualBust=false;checkoutAttempts='Auto';g.legWinner=-1;dartsThrown=3;
 if(g.scores[i]===0&&!bust){g.legs[i]++;g.legWinner=i;if(g.legs[i]>=Math.ceil(g.best/2)){g.finished=true;g.winner=i;}else{g.scores=g.names.map(()=>g.starting);g.legStarter=(g.legStarter+1)%g.names.length;g.side=g.legStarter;g.darts=0;}}
 else if(g.darts>=3){g.side=(i+1)%g.names.length;g.darts=0;}
 g.summaryEvents=g.summaryEvents||[];g.summaryEvents.push({side:i+1,score:bust?0:score,darts:dartsForVisit,bust,checkout,checkoutValue:checkout?remain:null,legWinner:g.legWinner>=0?g.legWinner+1:null,doubleOut:g.doubleOut});g.lastVisit={name:g.names[i],score:bust?0:score,darts:dartsForVisit,bust};saveLocalFree();
 renderLocalFree();if(bust)status('Bust – score blijft behouden.');else if(g.finished)showLocalFreeSummary(g);
}
function undoLocalFree(){if(!localFreeHistory.length)return;localFree=normalizeLocalFreeTurnState(JSON.parse(localFreeHistory.pop()));entry='';manualBust=false;saveLocalFree();renderLocalFree();}
function playerOptions(){return players.filter(p=>p.available!==false).map(p=>{const name=p.display_name||p.player_name||[p.first_name,p.last_name].filter(Boolean).join(' ');const missing=p.has_pin===false;return `<option value="${esc(p.player_id||p.id)}" data-has-pin="${missing?'false':'true'}">${esc(name)}${missing?' (PIN ontbreekt)':''}</option>`;}).join('');}
async function loadHome(){
  try{
    const d=await rpc('app_get_tablet_home',{p_device_token:token});
    board=d.board||board;
    matches=Array.isArray(d.matches)?d.matches:(d.matches?.matches||[]);
    players=Array.isArray(d.players)?d.players:(d.players?.players||[]);
    try{localStorage.setItem('balenzo_tablet_cached_home_v1',JSON.stringify({board,matches,players}));}catch(_){}
    try{const roster=await rpc('get_board_players_with_pin',{p_device_token:token});if(Array.isArray(roster?.players))players=roster.players;}catch(e){console.warn('PIN-status spelers kon niet worden geladen:',e.message);}
    // Validate both the server's current-board pointer and the last known match.
    // Some home payloads omit a match that is still awaiting the two PINs; keeping
    // the previous ID lets the Challenge-only Reset remain available after Cancel.
    const candidate=board?.current_match||null;
    const candidateId=candidate?.match_id||candidate?.id||null;
    const previousId=activeMatchId;
    const previousInfo=activeMatchInfo;
    const checkIds=[...new Set([candidateId,previousId].filter(Boolean))];
    activeMatchId=null;activeMatchInfo=null;
    for(const id of checkIds){
      try{
        const state=await rpc('get_board_match_state',{p_device_token:token,p_match_id:id});
        const fresh=state.match||state;
        if(isActiveMatchState(fresh)){
          activeMatchId=id;
          activeMatchInfo={...(id===candidateId?candidate||{}:{}),...(id===previousId?previousInfo||{}:{}),...fresh};
          break;
        }
      }catch(_){/* Oude of niet meer actieve verwijzing negeren. */}
    }
    home();
  }catch(e){const cached=readCachedTabletHome();if(cached){board=cached.board||board;matches=cached.matches||[];players=cached.players||[];home();status('Offline modus: lokale wedstrijden blijven beschikbaar. Online wedstrijden en trainingen zijn tijdelijk niet beschikbaar.');}else status(e.message);}
}
function readCachedTabletHome(){try{return JSON.parse(localStorage.getItem('balenzo_tablet_cached_home_v1')||'null');}catch(_){return null;}}
async function resumeActiveMatch(){
  if(!activeMatchId)return;
  try{
    const id=activeMatchId;
    const state=await rpc('get_board_match_state',{p_device_token:token,p_match_id:id});
    const fresh=state.match||state;
    if(!isActiveMatchState(fresh)){
      activeMatchId=null;activeMatchInfo=null;
      await loadHome();
      return;
    }
    await openMatch(id,state);
  }catch(e){activeMatchId=null;activeMatchInfo=null;await loadHome();alert(e.message||'Er is geen actieve wedstrijd om te hervatten.');}
}
async function resetActiveChallenge(){
  if(!activeMatchId||!isChallengeMatch(activeMatchInfo)||!isActiveMatchState(activeMatchInfo))return;
  if(!confirm('Deze actieve Challenge Match beëindigen? Er wordt geen uitslag verwerkt. De Challenge wordt geannuleerd en het dartbord komt opnieuw vrij.'))return;
  const b=$('#reset-challenge');if(b)b.disabled=true;
  try{
    const id=activeMatchId;
    const state=await rpc('get_board_match_state',{p_device_token:token,p_match_id:id});
    const fresh=state.match||state;
    if(!isChallengeMatch(fresh)||!isActiveMatchState(fresh))throw Error('Alleen een actieve Challenge Match kan via deze resetknop worden beëindigd.');
    await rpc('reset_board_challenge',{p_device_token:token,p_match_id:id,p_expected_revision:Number(fresh.revision??state.revision??activeMatchInfo.revision??0)});
    activeMatchId=null;activeMatchInfo=null;entry='';manualBust=false;checkoutAttempts='Auto';
    await loadHome();
  }catch(e){if(b)b.disabled=false;alert(e.message||'Challenge resetten is niet gelukt.');}
}
async function reserveMatch(id){try{await rpc('reserve_board_match',{p_device_token:token,p_match_id:id});await openMatch(id);}catch(e){alert(e.message);}}
async function openMatch(id,initial){try{const d=initial?.match_id?await rpc('get_board_match_state',{p_device_token:token,p_match_id:id}):initial||await rpc('get_board_match_state',{p_device_token:token,p_match_id:id});match=d.match||d;revision=Number(match.revision||d.revision||0);if(isActiveMatchState(match)){activeMatchId=id;activeMatchInfo=match;}if(['awaiting_start_confirmation','pending_start_confirmation'].includes(match.status)){await startConfirm();return;}if(match.status==='awaiting_result_confirmation'){await resultConfirm();return;}renderScore();}catch(e){alert(e.message);await loadHome();}}
function currentSide(){return Number(match.current_side||match.active_side||1);}function remaining(side){return Number(match['player'+side+'_remaining']??match['player'+side+'_score']??match.starting_score??501);}function playerName(side){return match['player'+side+'_name']||match['player'+side]?.display_name||`Speler ${side}`;}

const CHECKOUT_TARGETS=(()=>{
  const targets=[];
  for(let n=20;n>=1;n--)targets.push({label:`T${n}`,value:n*3,kind:'triple',rank:20-n});
  for(let n=20;n>=1;n--)targets.push({label:`S${n}`,value:n,kind:'single',rank:30+(20-n)});
  for(let n=20;n>=1;n--)targets.push({label:`D${n}`,value:n*2,kind:'double',rank:55+(20-n)});
  targets.push({label:'25',value:25,kind:'single',rank:85},{label:'Bull',value:50,kind:'double',rank:86});
  return targets;
})();
const CHECKOUT_FINISH_ORDER=['D20','D16','D18','Bull','D12','D10','D8','D14','D6','D4','D2','D1','D19','D17','D15','D13','D11','D9','D7','D5','D3'];
function checkoutSuggestions(score,doubleOut=true){
  score=Number(score);
  if(!Number.isInteger(score)||score<2||score>170)return [];
  const finishTargets=doubleOut?CHECKOUT_TARGETS.filter(t=>t.kind==='double'):CHECKOUT_TARGETS;
  const finishRank=t=>{const i=CHECKOUT_FINISH_ORDER.indexOf(t.label);return i<0?100+t.rank:i;};
  const setupTargets=CHECKOUT_TARGETS.filter(t=>t.kind!=='double').sort((a,b)=>a.rank-b.rank);
  for(let darts=1;darts<=3;darts++){
    const found=[];
    const walk=(left,depth,path)=>{
      if(depth===1){
        const choices=finishTargets.filter(t=>t.value===left).sort((a,b)=>finishRank(a)-finishRank(b));
        for(const target of choices){found.push([...path,target]);}
        return;
      }
      for(const target of setupTargets){
        if(target.value>=left)continue;
        walk(left-target.value,depth-1,[...path,target]);
      }
    };
    walk(score,darts,[]);
    if(found.length){
      found.sort((a,b)=>{
        // Prefer familiar, high-value doubles (D20, D16, D18) before
        // ranking the setup darts, so a mathematically valid but awkward
        // low double is not the first recommendation when a better finish exists.
        const aFinish=finishRank(a[a.length-1]),bFinish=finishRank(b[b.length-1]);
        if(aFinish!==bFinish)return aFinish-bFinish;
        const aSetup=a.slice(0,-1).reduce((sum,t)=>sum+t.rank,0);
        const bSetup=b.slice(0,-1).reduce((sum,t)=>sum+t.rank,0);
        return aSetup-bSetup;
      });
      const unique=[];const seen=new Set();
      for(const route of found){const key=route.map(t=>t.label).join('|');if(!seen.has(key)){seen.add(key);unique.push(route.map(t=>t.label));}if(unique.length===3)break;}
      return unique;
    }
  }
  return [];
}
function checkoutPanelMarkup(score,doubleOut=true){
  score=Number(score);
  if(!Number.isFinite(score)||score<2)return '';
  if(score>170)return `<section class="checkout-panel checkout-waiting"><div class="checkout-panel-heading"><b>MOGELIJKE OUT</b><span>${score} punten</span></div><p class="checkout-none">Checkoutvoorstellen verschijnen zodra je score 170 of lager is.</p></section>`;
  const routes=checkoutSuggestions(score,doubleOut);
  return `<section class="checkout-panel"><div class="checkout-panel-heading"><b>MOGELIJKE OUT</b><span>${score} punten</span></div>${routes.length?`<div class="checkout-routes">${routes.map((r,i)=>`<span class="checkout-route"><small>${i===0?'VOORSTEL':`ALTERNATIEF ${i}`}</small><b>${r.map(esc).join(' <i>›</i> ')}</b></span>`).join('')}</div>`:'<p class="checkout-none">Geen mogelijke checkout met maximaal 3 darts.</p>'}</section>`;
}
function numericStat(source,keys){for(const key of keys){const value=Number(source?.[key]);if(source?.[key]!==null&&source?.[key]!==undefined&&source?.[key]!==''&&Number.isFinite(value))return value;}return null;}
const MATCH_STATS_PREFIX='balenzo_match_stats_v1_';
function matchStatsKey(id){return MATCH_STATS_PREFIX+String(id||'unknown');}
function readMatchSummaryEvents(id){try{const value=JSON.parse(localStorage.getItem(matchStatsKey(id))||'[]');return Array.isArray(value)?value:[];}catch(_){return [];}}
function writeMatchSummaryEvents(id,events){try{localStorage.setItem(matchStatsKey(id),JSON.stringify(events.slice(-2000)));}catch(_){/* Private mode/quota: current match still works without persisted summary stats. */}}
function recordMatchSummaryVisit(id,event){if(!id)return;const events=readMatchSummaryEvents(id);events.push(event);writeMatchSummaryEvents(id,events);}
function undoMatchSummaryVisit(id){if(!id)return;const events=readMatchSummaryEvents(id);events.pop();writeMatchSummaryEvents(id,events);}
function calculateSummaryStats(events,side,doubleOut=true){
 const bands=[['180s',180,180],['160 - 179',160,179],['140 - 159',140,159],['120 - 139',120,139],['100 - 119',100,119],['80 - 99',80,99],['60 - 79',60,79],['0 - 59',0,59]];
 const counts=Object.fromEntries(bands.map(([name])=>[name,0]));
 let points=0,darts=0,visits=0,highest=null,doubles=0,bestLeg=null,played=0,currentLegDarts=Array(9).fill(0);
 for(const e of (Array.isArray(events)?events:[])){
  const who=Number(e.side);if(!Number.isInteger(who)||who<1||who>8)continue;
  const value=Math.max(0,Math.min(180,Number(e.score)||0)),thrown=Math.max(0,Math.min(3,Number(e.darts)||0));
  if(who===side){visits++;points+=value;darts+=thrown;for(const [name,min,max] of bands)if(value>=min&&value<=max){counts[name]++;break;}currentLegDarts[who]+=thrown;
   if(e.checkout){const checkoutValue=Number(e.checkoutValue)||0;if(checkoutValue>0)highest=Math.max(highest||0,checkoutValue);if(doubleOut&&e.doubleOut!==false)doubles++;}
  }
  if(e.legWinner){
   played++;
   const winner=Number(e.legWinner);if(winner===side){const used=currentLegDarts[side];if(used>0)bestLeg=bestLeg===null?used:Math.min(bestLeg,used);}
   for(let playerSide=1;playerSide<=8;playerSide++)currentLegDarts[playerSide]=0;
  }
 }
 return {points,darts,visits,counts,threeDartAverage:darts?points*3/darts:null,oneDartAverage:darts?points/darts:null,highestCheckout:highest,doublesHit:doubles,dartsThrown:darts,bestLegOutIn:bestLeg,playedLegs:played};
}
function summaryValue(value,decimals=0){return value===null||value===undefined||!Number.isFinite(Number(value))?'N.A.':decimals?Number(value).toFixed(decimals):String(value);}
function summaryMetricRow(label,value){return `<div class="summary-stat-row"><span>${esc(label)}</span><b>${esc(value)}</b></div>`;}
function renderDetailedSummaryPlayer(name,legs,stats){
 const amount=Object.entries(stats.counts||{}).map(([label,count])=>summaryMetricRow(label,count)).join('');
 return `<article class="summary-player-card"><header class="summary-player-head"><b>${esc(name)}</b><strong>${Number(legs)||0}</strong><small>legs gewonnen</small></header><section class="summary-stat-group"><h3>GAME AVERAGES</h3>${summaryMetricRow('3 DART',summaryValue(stats.threeDartAverage,2))}${summaryMetricRow('1 DART',summaryValue(stats.oneDartAverage,2))}${stats.legAverage===null?'':summaryMetricRow('LEGGEMIDDELDE',summaryValue(stats.legAverage,2))}</section><section class="summary-stat-group"><h3>AMOUNT</h3>${amount}</section><section class="summary-stat-group"><h3>FINISH</h3>${summaryMetricRow('HIGHEST',summaryValue(stats.highestCheckout))}${summaryMetricRow('DOUBLES HIT',summaryValue(stats.doublesHit))}</section><section class="summary-stat-group"><h3>LEGS</h3>${summaryMetricRow('DARTS THROWN',summaryValue(stats.dartsThrown))}${summaryMetricRow('BEST LEG OUT IN',stats.bestLegOutIn===null?'N.A.':stats.bestLegOutIn+' darts')}${summaryMetricRow('PLAYED LEGS',summaryValue(stats.playedLegs))}</section></article>`;
}
function showMatchSummary(source,finalResult={}){
  const m=source||match||{};
  const p1=Number(m.player1_legs||0),p2=Number(m.player2_legs||0);
  const winner=Number(m.winner_side||finalResult.winner_side||0)||(p1===p2?0:p1>p2?1:2);
  const winnerName=winner===1?playerNameFrom(m,1):winner===2?playerNameFrom(m,2):'';
  const matchId=m.id||m.match_id||activeMatchId;
  const events=readMatchSummaryEvents(matchId);
  const stats1=calculateSummaryStats(events,1,m.double_out!==false);
  const stats2=calculateSummaryStats(events,2,m.double_out!==false);
  // Retain server averages for older matches or when this device has no visit log.
  for(const [side,stats] of [[1,stats1],[2,stats2]]){
    const serverAverage=numericStat(m,[`player${side}_average`,`player${side}_match_average`]);
    if(serverAverage!==null){stats.threeDartAverage=serverAverage;stats.oneDartAverage=serverAverage/3;}
    stats.legAverage=numericStat(m,[`player${side}_leg_average`]);
  }
  const format=Number(m.starting_score||501)+' · Best of '+Number(m.best_of||1)+(m.double_out===false?' · Straight Out':' · Double Out');
  const comp={challenge:'Challenge Match',league:'Bal Enzo League',ladder:'Dartsladder',practice:'Vrij spelen'}[m.competition]||'Wedstrijd';
  const playersHtml=renderDetailedSummaryPlayer(playerNameFrom(m,1),p1,stats1)+renderDetailedSummaryPlayer(playerNameFrom(m,2),p2,stats2);
  const footnote=events.length?'Statistieken zijn opgebouwd uit de beurten die op dit scorebord zijn geregistreerd. Doubles Hit telt geslaagde checkout-dubbels; losse dubbelhits worden niet afzonderlijk geregistreerd.':'Er is geen lokale beurtlog voor deze wedstrijd beschikbaar. Oudere gemiddelden uit de server blijven zichtbaar; ontbrekende details worden als N.A. getoond.';
  const d=modal(`<div class="match-summary"><p class="summary-kicker">BAL ENZO DARTS</p><h2>Wedstrijdsamenvatting</h2><p class="summary-format">${esc(comp)} · ${esc(format)}</p>${winnerName?`<div class="summary-winner">🏆 ${esc(winnerName)} wint de wedstrijd</div>`:'<div class="summary-winner">Wedstrijd beëindigd</div>'}<div class="summary-players">${playersHtml}</div><p class="summary-footnote">${esc(footnote)}</p><button id="summary-home" class="summary-home">Terug naar startscherm</button></div>`);
  d.querySelector('#summary-home').onclick=async()=>{d.remove();if(matchId){try{localStorage.removeItem(matchStatsKey(matchId));}catch(_){}}activeMatchId=null;activeMatchInfo=null;entry='';manualBust=false;checkoutAttempts='Auto';await loadHome();};
}
function playerNameFrom(source,side){return source?.[`player${side}_name`]||source?.[`player${side}`]?.display_name||`Speler ${side}`;}
function latestMatchVisitMarkup(){const id=match?.id||match?.match_id;const events=readMatchSummaryEvents(id);const v=events.at(-1);if(!v)return '<div class="last-visit"><b>LAATSTE BEURT</b><span>Nog geen beurt ingevoerd</span></div>';const name=playerName(Number(v.side)||1);return `<div class="last-visit"><b>LAATSTE BEURT</b><span>${esc(name)} · ${esc(v.bust?'Bust':v.score+' punten')}</span></div>`;}
function renderScore(){
 const s=currentSide();
 const playersHeader=[1,2].map(i=>`<div class="player-head match-player-head ${s===i?'is-turn':''}"><div class="match-player-identity"><span class="match-player-name">${esc(playerName(i))}</span>${s===i?'<small class="match-player-turn">AAN BEURT</small>':''}</div><div class="match-player-legs"><small>LEGS</small><b>${Number(match[`player${i}_legs`]||0)}</b></div></div>`).join('');
 shell(`${top('Dartbord '+(board?.board_number||''),'<button class="smallbtn stop-match-button" id="stop-now">Stop match</button><button class="smallbtn" id="home">Startscherm</button>')}<div class="score-head match-score-head">${playersHeader}</div><div class="scores match-scores"><div class="score-card ${s===1?'active':''}"><span class="match-score-value">${remaining(1)}</span></div><div class="score-card ${s===2?'active':''}"><span class="match-score-value">${remaining(2)}</span></div></div><div class="averages"><span>wg: ${esc(match.player1_average??'-')} | lg: ${esc(match.player1_leg_average??'-')}</span><span>wg: ${esc(match.player2_average??'-')} | lg: ${esc(match.player2_leg_average??'-')}</span></div>${latestMatchVisitMarkup()}${checkoutPanelMarkup(remaining(s),match.double_out!==false)}<div class="entry"><div class="entry-value" id="entry">${entry||'Voer score in'}</div><button class="undo undo-labeled" id="undo" aria-label="Laatste beurt ongedaan maken" title="Laatste beurt ongedaan maken"><span aria-hidden="true">↶</span><span>Ongedaan</span></button></div><div class="key-area"><div class="keypad">${['1','2','3','4','5','6','7','8','9','C','0','OK'].map(x=>`<button class="${x==='C'?'clear':x==='OK'?'ok':''}" data-key="${x}">${x}</button>`).join('')}</div><div class="sidekeys"><button id="attempts">Dubbel pogingen<br>${checkoutAttempts}</button><button id="bust">Bust: ${manualBust?'Ja':'Nee'}</button><button id="pause">${match.status==='paused'?'Hervatten':'Pauze'}</button><button id="finish">Wedstrijdopties</button></div></div><div class="status"></div>`);
 $('#home').onclick=home;$('#stop-now').onclick=()=>stopMatch();$('#undo').onclick=undo;$('#attempts').onclick=()=>{checkoutAttempts=checkoutAttempts==='Auto'?'0':String((Number(checkoutAttempts)+1)%4);$('#attempts').innerHTML=`Dubbel pogingen<br>${checkoutAttempts}`;};$('#bust').onclick=()=>{manualBust=!manualBust;$('#bust').textContent='Bust: '+(manualBust?'Ja':'Nee');};$('#pause').onclick=pauseMatch;$('#finish').onclick=matchOptions;bindKeyButtons(key);
}
function key(k){if(scoreSubmitting)return;if(k==='C'){entry='';manualBust=false;}else if(k==='OK'){submitScore();return;}else if(entry.length<3)entry+=k;const field=$('#entry');if(field)field.textContent=entry||'Voer score in';}
async function submitScore(dartsOverride=null){
  if(scoreSubmitting||entry===''){status('Voer eerst een score in.');return;}
  const score=Number(entry);if(score>180){status('Een beurt kan maximaal 180 punten zijn.');return;}
  const side=currentSide(),remainingBefore=remaining(side),doubleOut=match.double_out!==false;
  const predictedBust=manualBust||remainingBefore-score<0||(doubleOut&&(remainingBefore-score===1||(remainingBefore-score===0&&checkoutAttempts==='0')));
  if(!predictedBust&&remainingBefore-score===0&&dartsOverride===null){askCheckoutDarts(n=>submitScore(n));return;}
  scoreSubmitting=true;const dartsForVisit=dartsOverride??3;const wasManualBust=manualBust,attempts=checkoutAttempts==='Auto'?0:Number(checkoutAttempts);const matchId=match.id||match.match_id;
  try{
    const legsBefore1=Number(match.player1_legs||0),legsBefore2=Number(match.player2_legs||0);
    const d=await rpc('submit_darts_score',{p_device_token:token,p_match_id:matchId,p_score:score,p_expected_revision:revision,p_request_id:crypto.randomUUID(),p_darts_thrown:dartsForVisit,p_checkout_attempts:attempts,p_is_checkout:remainingBefore===score,p_manual_bust:wasManualBust});
    entry='';manualBust=false;checkoutAttempts='Auto';dartsThrown=3;revision=Number(d.revision||revision+1);match={...match,...d};
    let fresh=null;try{fresh=await rpc('get_board_match_state',{p_device_token:token,p_match_id:matchId});match={...match,...(fresh.match||fresh)};revision=Math.max(revision,Number(match.revision||fresh.revision||0));}catch(_){/* De scorepost is al aanvaard; gebruik de RPC-respons als fallback. */}
    const serverBust=d.bust===true||d.is_bust===true||predictedBust;
    const legWinner=Number(match.player1_legs||0)>legsBefore1?1:Number(match.player2_legs||0)>legsBefore2?2:null;
    recordMatchSummaryVisit(matchId,{side,score:serverBust?0:score,darts:dartsForVisit,bust:serverBust,checkout:!serverBust&&remainingBefore===score,checkoutValue:!serverBust&&remainingBefore===score?remainingBefore:null,legWinner,doubleOut});
    if(d.status==='awaiting_result_confirmation'||d.match_finished||match.status==='awaiting_result_confirmation'){await resultConfirm();return;}
    renderScore();if(serverBust)status('Bust – score blijft behouden.');
  }catch(e){status(e.message);}
  finally{scoreSubmitting=false;}
}
async function undo(){if(scoreUndoing)return;scoreUndoing=true;const button=$('#undo');if(button){button.disabled=true;button.setAttribute('aria-busy','true');}try{const id=match.id||match.match_id;const d=await rpc('undo_darts_score',{p_device_token:token,p_match_id:id,p_expected_revision:revision});revision=Number(d.revision||revision+1);const fresh=await rpc('get_board_match_state',{p_device_token:token,p_match_id:id});match=fresh.match||fresh;revision=Number(match.revision||revision);undoMatchSummaryVisit(id);entry='';renderScore();}catch(e){status(e.message||'Laatste beurt kon niet ongedaan worden gemaakt.');}finally{scoreUndoing=false;const current=$('#undo');if(current){current.disabled=false;current.removeAttribute('aria-busy');}}}
async function startConfirm(){
  const d=modal(`<h2>Wedstrijd starten</h2><div class="field"><label>Wie gooit de eerste pijl?</label><select id="starting-side"><option value="1">${esc(playerName(1))}</option><option value="2">${esc(playerName(2))}</option></select></div><p>Beide spelers moeten daarna hun persoonlijke PIN bevestigen.</p><div class="field"><label>PIN ${esc(playerName(1))}</label><input id="pin1" type="password" inputmode="numeric" maxlength="4" autocomplete="one-time-code"></div><div class="field"><label>PIN ${esc(playerName(2))}</label><input id="pin2" type="password" inputmode="numeric" maxlength="4" autocomplete="one-time-code"></div><div class="actions"><button id="cancel">Annuleren</button><button id="confirm">Bevestig start</button></div>`);
  const startingSelect=d.querySelector('#starting-side');
  startingSelect.value=String(Number(match.starting_side||1)===2?2:1);
  d.querySelector('#cancel').onclick=async()=>{d.remove();if(resumingSuspendedChallenge&&match?.competition==='challenge'){try{await rpc('suspend_board_challenge',{p_device_token:token,p_match_id:match.id||match.match_id,p_expected_revision:revision});}catch(e){alert(e.message||'De Challenge kon niet terug naar de lijst met onderbroken wedstrijden.');} }resumingSuspendedChallenge=false;activeMatchId=null;activeMatchInfo=null;match=null;await loadHome();};
  d.querySelector('#confirm').onclick=async()=>{
    const button=d.querySelector('#confirm'),pin1=d.querySelector('#pin1').value,pin2=d.querySelector('#pin2').value;
    if(!/^\d{4}$/.test(pin1)||!/^[0-9]{4}$/.test(pin2)){d.querySelector('h2').textContent='Vul voor beide spelers een PIN van 4 cijfers in.';return;}
    button.disabled=true;startingSelect.disabled=true;
    try{
      const id=match.id||match.match_id;
      const selectedSide=Number(startingSelect.value);
      const starter=await rpc('set_board_match_starting_side',{p_device_token:token,p_match_id:id,p_starting_side:selectedSide});
      if(starter?.success===false)throw Error(starter.message||starter.error||'De startspeler kon niet worden ingesteld.');
      match.starting_side=selectedSide;revision=Number(starter.revision||revision);
      const result=await rpc('confirm_board_match_start_pair',{p_device_token:token,p_match_id:id,p_player1_pin:pin1,p_player2_pin:pin2});
      if(result?.success===false)throw Error(result.message||result.error||'De startbevestiging is niet gelukt.');
      const fresh=await rpc('get_board_match_state',{p_device_token:token,p_match_id:id});
      match={...match,...(fresh.match||fresh)};revision=Math.max(revision,Number(match.revision||fresh.revision||result.revision||0));
      if(!['in_progress','paused'].includes(match.status))throw Error('De startbevestiging is verwerkt, maar de wedstrijd is nog niet gestart. Ververs het scorebord.');
      resumingSuspendedChallenge=false;d.remove();renderScore();
    }catch(e){d.querySelector('h2').textContent=e.message||'Wedstrijd starten is niet gelukt.';button.disabled=false;startingSelect.disabled=false;}
  };
}
async function resultConfirm(){
  const id=match.id||match.match_id;
  if(match.competition==='practice'&&(match.count_statistics===false||match.requires_confirmation===false)){
    const snapshot={...match};
    try{
      try{const state=await rpc('get_board_match_state',{p_device_token:token,p_match_id:id});const latest=state.match||state;Object.assign(snapshot,latest);revision=Math.max(revision,Number(latest.revision||state.revision||0));}catch(_){ }
      const fin=await rpc('finalize_board_match',{p_device_token:token,p_match_id:id,p_expected_revision:revision});
      showMatchSummary(snapshot,fin);
    }catch(e){status(e.message||'Wedstrijd afronden is niet gelukt.');}
    return;
  }
  const d=modal(`<h2>Resultaat bevestigen</h2><p>Beide spelers bevestigen de uitslag met hun PIN.</p><div class="field"><label>PIN ${esc(playerName(1))}</label><input id="pin1" type="password" inputmode="numeric" maxlength="4"></div><div class="field"><label>PIN ${esc(playerName(2))}</label><input id="pin2" type="password" inputmode="numeric" maxlength="4"></div><div class="actions"><button id="confirm">Beide bevestigen</button></div>`);
  d.querySelector('#confirm').onclick=async()=>{
    const button=d.querySelector('#confirm'),pin1=d.querySelector('#pin1').value,pin2=d.querySelector('#pin2').value;
    if(!/^\d{4}$/.test(pin1)||!/^\d{4}$/.test(pin2)){d.querySelector('h2').textContent='Vul voor beide spelers een PIN van 4 cijfers in.';return;}
    button.disabled=true;
    try{
      const result=await rpc('confirm_board_match_result_pair',{p_device_token:token,p_match_id:id,p_player1_pin:pin1,p_player2_pin:pin2});
      if(result?.success===false)throw Error(result.message||result.error||'De resultaatbevestiging is niet gelukt.');
      const state=result.match_state?.match||result.match_state||match;
      const finalResult=result.finalization||result;
      if(finalResult?.success===false)throw Error(finalResult.message||finalResult.error||'De uitslag kon niet definitief worden verwerkt.');
      const snapshot={...match,...state};
      d.remove();showMatchSummary(snapshot,finalResult);
    }catch(e){d.querySelector('h2').textContent=e.message||'Resultaat bevestigen is niet gelukt.';button.disabled=false;}
  };
}
async function pauseMatch(){try{const paused=match.status!=='paused';const d=await rpc('set_board_match_paused',{p_device_token:token,p_match_id:match.id||match.match_id,p_paused:paused,p_expected_revision:revision});revision=Number(d.revision||revision+1);const fresh=await rpc('get_board_match_state',{p_device_token:token,p_match_id:match.id||match.match_id});match=fresh.match||fresh;revision=Number(match.revision||revision);renderScore();status(paused?'Wedstrijd gepauzeerd.':'Wedstrijd hervat.');}catch(e){status(e.message);}}
function matchOptions(){const canSuspend=match.competition==='challenge'&&['in_progress','paused'].includes(match.status);const d=modal(`<h2>Wedstrijdopties</h2><p>Je kunt de wedstrijd pauzeren of beëindigen.</p><div class="actions"><button id="cancel">Verder spelen</button><button id="pause">${match.status==='paused'?'Hervatten':'Pauzeren'}</button>${canSuspend?'<button id="suspend">Onderbreken en bord vrijgeven</button>':''}<button id="stop" class="danger">Wedstrijd stoppen</button></div>`);d.querySelector('#cancel').onclick=()=>d.remove();d.querySelector('#pause').onclick=()=>{d.remove();pauseMatch();};if(canSuspend)d.querySelector('#suspend').onclick=async()=>{d.remove();await suspendChallengeMatch();};d.querySelector('#stop').onclick=()=>stopMatch(d);}
async function suspendChallengeMatch(){if(!match||match.competition!=='challenge')return;if(!confirm('Challenge tijdelijk onderbreken? De score en legs blijven bewaard en dit dartbord komt vrij voor een andere wedstrijd.'))return;try{await rpc('suspend_board_challenge',{p_device_token:token,p_match_id:match.id||match.match_id,p_expected_revision:revision});activeMatchId=null;activeMatchInfo=null;match=null;entry='';manualBust=false;checkoutAttempts='Auto';await loadHome();}catch(e){alert(e.message||'Challenge onderbreken is niet gelukt.');}}
async function stopMatch(parent){const isPractice=match.competition==='practice',isChallenge=match.competition==='challenge';const d=modal(`<h2>Wedstrijd beëindigen?</h2><p>${isPractice?'Deze vrije wedstrijd of training wordt beëindigd. Er wordt geen uitslag verwerkt.':isChallenge?'Deze Challenge Match wordt geannuleerd. Er wordt geen uitslag verwerkt.':'Deze competitiewedstrijd wordt afgebroken en teruggezet zodat ze later opnieuw gespeeld kan worden.'}</p>${isPractice||isChallenge?'':'<div class="field"><label>Reden (verplicht)</label><textarea id="stop-reason" maxlength=1000 placeholder="Waarom wordt de wedstrijd gestopt?"></textarea></div>'}<p class="notice">Het dartbord komt daarna opnieuw vrij.</p><div class="actions"><button id="keep">Verder spelen</button><button id="confirm-stop" class="danger">Bevestig stoppen</button></div>`);d.querySelector('#keep').onclick=()=>d.remove();d.querySelector('#confirm-stop').onclick=async()=>{const reason=(isPractice||isChallenge)?null:d.querySelector('#stop-reason').value.trim();if(!isPractice&&!isChallenge&&!reason){alert('Vul een reden in om deze competitiewedstrijd te stoppen.');return;}const b=d.querySelector('#confirm-stop');b.disabled=true;try{if(isChallenge)await rpc('reset_board_challenge',{p_device_token:token,p_match_id:match.id||match.match_id,p_expected_revision:revision});else await rpc('stop_board_match',{p_device_token:token,p_match_id:match.id||match.match_id,p_reason:reason,p_expected_revision:revision});d.remove();if(parent?.isConnected)parent.remove();entry='';manualBust=false;checkoutAttempts='Auto';await loadHome();}catch(e){b.disabled=false;alert(e.message||'Wedstrijd stoppen is niet gelukt.');}};}
async function stopHomeMatch(){if(activeMatchId&&isActiveMatchState(activeMatchInfo)){try{const state=await rpc('get_board_match_state',{p_device_token:token,p_match_id:activeMatchId});match=state.match||state;revision=Number(match.revision||state.revision||0);await stopMatch();return;}catch(e){alert(e.message||'Actieve wedstrijd kon niet worden geopend om te stoppen.');return;}}if(!(localFree||localGame||cricket))return;if(!confirm('De opgeslagen lokale wedstrijd definitief verwijderen? Score en voortgang gaan verloren.'))return;localFree=null;localFreeHistory=[];localGame=null;localGameHistory=[];cricket=null;cricketHistory=[];saveLocalFree();saveMiniGame();try{localStorage.removeItem(CRICKET_STORAGE_KEY);}catch(_){}home();}
async function adminExit(){
  const d=modal(`<h2>Beheerderstoegang</h2><p id="admin-access-info">Beheerder controleren…</p><div id="admin-access-fields"></div><div class="actions"><button id="cancel">Annuleren</button><button id="login">Doorgaan</button></div>`);
  const info=d.querySelector('#admin-access-info'),fields=d.querySelector('#admin-access-fields'),go=d.querySelector('#login');
  d.querySelector('#cancel').onclick=()=>d.remove();
  let currentUser=null,hasAdminSession=false;
  try{
    const userResult=await sb.auth.getUser();
    currentUser=userResult?.data?.user||null;
    if(currentUser){
      const adminCheck=await rpc('is_darts_admin');
      hasAdminSession=adminCheck===true;
    }
  }catch(_){currentUser=null;hasAdminSession=false;}
  if(hasAdminSession){
    info.textContent='Je bent al aangemeld als beheerder op deze tablet. Voer alleen je 6-cijferige PIN-code in.';
    fields.innerHTML=`<div class="field"><label>Beheerder-PIN</label><input id="pin" type="password" inputmode="numeric" autocomplete="one-time-code" maxlength="6" pattern="[0-9]{6}" placeholder="6 cijfers"></div>`;
  }else{
    info.textContent='Eenmalig aanmelden op deze tablet. Daarna blijft je beheerdersaccount aangemeld en volstaat bij volgende keren je PIN-code.';
    fields.innerHTML=`<div class="field"><label>E-mailadres beheerder</label><input id="email" type="email" autocomplete="username"></div><div class="field"><label>Wachtwoord</label><input id="password" type="password" autocomplete="current-password"></div><div class="field"><label>Beheerder-PIN</label><input id="pin" type="password" inputmode="numeric" autocomplete="one-time-code" maxlength="6" pattern="[0-9]{6}" placeholder="6 cijfers"></div>`;
  }
  go.onclick=async()=>{
    go.disabled=true;
    try{
      let user=currentUser;
      if(!hasAdminSession){
        const auth=await sb.auth.signInWithPassword({email:fields.querySelector('#email').value.trim(),password:fields.querySelector('#password').value});
        if(auth.error)throw auth.error;
        user=auth.data.user;
        const adminCheck=await rpc('is_darts_admin');
        if(adminCheck!==true)throw Error('Dit account heeft geen beheerdersrechten.');
      }
      if(!user?.id)throw Error('Beheerderssessie niet gevonden. Meld je opnieuw aan.');
      const admins=await rpc('get_tablet_admins',{p_device_token:token});
      const admin=(admins||[]).find(a=>a.admin_id===user.id);
      if(!admin)throw Error('Deze beheerder heeft geen tablettoegang of heeft nog geen beheerders-PIN ingesteld.');
      const pin=fields.querySelector('#pin')?.value||'';
      if(!/^\d{6}$/.test(pin))throw Error('Vul je volledige 6-cijferige beheerders-PIN in.');
      const session=await rpc('tablet_admin_login',{p_device_token:token,p_admin_id:user.id,p_pin:pin});
      if(!session?.success||!session.session_token)throw Error(session?.message||session?.code||'Beheerder-PIN niet aanvaard.');
      // De Supabase-beheerdersaanmelding blijft lokaal bewaard. Alleen de tijdelijke
      // tablettoegang wordt met PIN opnieuw geverifieerd bij elke uitgang naar beheer.
      d.remove();
      location.href='admin.html';
    }catch(e){
      info.textContent=e.message||String(e);
      const pinField=fields.querySelector('#pin');if(pinField){pinField.value='';pinField.focus();}
    }finally{go.disabled=false;}
  };
}
function setup(){shell(`${top('Tablet registreren')}<section class="match-panel"><h2>Dit dartbord koppelen</h2><p>Voer de eenmalige activatiecode in die een beheerder in het beheerderspaneel heeft aangemaakt.</p><label>Activatiecode</label><input id="code" type="text" inputmode="text" autocomplete="one-time-code" autocapitalize="characters" spellcheck="false" maxlength="64" placeholder="16 tekens (0–9, A–F)" aria-label="Activatiecode"><label>Naam van dit toestel</label><input id="device" value="${TEST_BOARD_MODE?'Bal Enzo Testbord 3 (laptop)':'Bal Enzo Dartbord'}"><button id="activate" style="width:100%;padding:16px;margin-top:12px">Dartbord activeren</button><p class="status" id="setup-status"></p></section>`);$('#code').addEventListener('input',e=>{e.target.value=e.target.value.toUpperCase().replace(/[^0-9A-F]/g,'');});$('#activate').onclick=async()=>{try{const code=$('#code').value.trim().toUpperCase();if(!/^[0-9A-F]{16}$/.test(code))throw Error(`De activatiecode moet exact 16 tekens bevatten. Je hebt er ${code.length} ingevuld.`);const d=await rpc('activate_dartboard',{p_code:code,p_device_name:$('#device').value.trim()});if(!d.device_token)throw Error(d.message||'Activatie mislukt.');token=d.device_token;localStorage.setItem(TOKEN_KEY,token);await loadHome();}catch(e){$('#setup-status').textContent=e.message;}};}
async function boot(){
  ['pointerdown','click','input','change','keydown'].forEach(type=>app.addEventListener(type,noteTabletInteraction,true));
  restoreLocalGames();
  token=localStorage.getItem(TOKEN_KEY);
  if(window.supabase){sb=window.supabase.createClient(SUPABASE_URL,SUPABASE_KEY);}else{sb=null;}
  if(!token){if(!sb){shell(`${top('Offline modus')}<section class="match-panel"><h2>Scorebord niet gekoppeld</h2><p>Open dit dartbord minstens één keer met internet en activeer het met de registratiecode. Daarna blijft Vrij spelen ook zonder internet beschikbaar.</p></section>`);return;}setup();return;}
  if(!sb){const cached=readCachedTabletHome();if(cached){board=cached.board;matches=cached.matches||[];players=cached.players||[];home();status('Offline modus: lokale spelletjes blijven beschikbaar.');}else shell(`${top('Offline modus')}<section class="match-panel"><h2>Geen opgeslagen scorebordgegevens</h2><p>Verbind één keer met internet om dit scorebord te laden. Daarna kun je Vrij spelen ook offline gebruiken.</p></section>`);return;}
  try{const b=await rpc('get_board_status',{p_device_token:token});if(!b||!b.board_id)throw Error('Tabletregistratie niet geldig.');if(TEST_BOARD_MODE&&Number(b.board_number)!==3){localStorage.removeItem(TOKEN_KEY);token=null;setup();const n=$('#setup-status');if(n)n.textContent='Deze laptoptestpagina moet gekoppeld zijn aan Testbord 3. Maak in Beheer een registratiecode voor Testbord 3.';return;}board=b;await loadHome();refreshTimer=setInterval(async()=>{if(canRefreshTabletHome())await loadHome();},30000);}catch(e){const msg=String(e?.message||e);if(/Ongeldige tabletregistratie|Tablet niet geregistreerd of gedeactiveerd|Dartbord niet beschikbaar/i.test(msg)){localStorage.removeItem(TOKEN_KEY);token=null;setup();return;}const cached=readCachedTabletHome();if(cached){board=cached.board;matches=cached.matches||[];players=cached.players||[];home();status('Offline modus: lokale spelletjes blijven beschikbaar.');}else{shell(`${top('Dartbord verbinden')}<section class="match-panel"><h2>Verbinding tijdelijk niet beschikbaar</h2><p>De permanente tabletregistratie is bewaard. Je hoeft geen nieuwe activatiecode aan te vragen.</p><p class="status">${esc(msg)}</p><button id="retry">Opnieuw proberen</button></section>`);$('#retry').onclick=boot;}}
}
function restoreLocalGames(){try{const f=JSON.parse(localStorage.getItem(LOCAL_FREE_STORAGE_KEY)||'null');if(f?.game){localFree=normalizeLocalFreeTurnState(f.game);localFreeHistory=Array.isArray(f.history)?f.history:[];}}catch(_){}try{const g=JSON.parse(localStorage.getItem(MINI_GAME_STORAGE_KEY)||'null');if(g?.game){localGame=g.game;localGameHistory=Array.isArray(g.history)?g.history:[];}}catch(_){}try{const c=JSON.parse(localStorage.getItem(CRICKET_STORAGE_KEY)||'null');if(c?.cricket){cricket=c.cricket;cricketHistory=Array.isArray(c.history)?c.history:[];}}catch(_){}}
window.addEventListener('online',()=>{if(token&&sb)loadHome();});
window.addEventListener('beforeunload',()=>clearInterval(refreshTimer));boot();
})();
