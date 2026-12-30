'use strict';
const db=window.supabase?.createClient('https://yqrmubeihisuasgnvahn.supabase.co','sb_publishable_vxx5T3477wTrysXB2P7Srg_AAgsCASD');
const $=s=>document.querySelector(s), detail=$('#detail'),tiles=$('#tiles'),statusEl=$('#status');
let current='',generation=0,admin;
function el(tag,text){const n=document.createElement(tag);if(text!=null)n.textContent=String(text);return n;}
async function requireAdmin(){if(!db)throw Error('Supabase niet beschikbaar');const {data,error}=await db.auth.getUser();if(error||!data.user)throw Error('Log eerst in via Mijn profiel.');const r=await db.rpc('is_darts_admin');if(r.error||r.data!==true)throw Error('Alleen beheerders hebben toegang.');return data.user;}
async function rpc(name,args={}){const {data,error}=await db.rpc(name,args);if(error)throw error;if(data?.success===false)throw Error(data.message||data.code||'Actie geweigerd');return data;}
async function read(table,cols='*',limit=200){const {data,error}=await db.from(table).select(cols).limit(limit);if(error)throw error;return data;}
function button(label,fn,parent=detail){const b=el('button',label);b.type='button';b.onclick=async()=>{b.disabled=true;try{await fn();}catch(e){statusEl.textContent=e.message||String(e);}finally{b.disabled=false;}};parent.append(b);return b;}
function heading(t,p=detail){p.append(el('h3',t));}
function show(data,p=detail){const pre=el('pre',JSON.stringify(data,null,2));p.append(pre);}
function table(rows,fields,p=detail){if(!rows?.length){p.append(el('p','Geen gegevens.'));return;}const wrap=el('div');wrap.className='table-wrap';const t=el('table'),h=el('tr');fields.forEach(([k,l])=>h.append(el('th',l||k)));t.append(h);for(const r of rows){const tr=el('tr');fields.forEach(([k])=>tr.append(el('td',typeof r[k]==='object'&&r[k]!==null?JSON.stringify(r[k]):r[k]??'—')));t.append(tr);}wrap.append(t);p.append(wrap);}
function form(title,fields,submit,p=detail){const f=el('form');f.className='panel';f.append(el('h3',title));for(const [key,label,type='text',value='',opts] of fields){const l=el('label',label);let i;if(opts){i=el('select');for(const [v,t] of opts){const o=el('option',t);o.value=v;i.append(o);}}else{i=el(type==='textarea'?'textarea':'input');if(type!=='textarea')i.type=type;}i.name=key;i.value=value??'';if(type==='password'){i.autocomplete='off';i.inputMode='numeric';i.pattern=key==='adminpin'?'[0-9]{6}':'[0-9]{4}';}l.append(i);f.append(l);}const b=el('button','Opslaan / uitvoeren');f.append(b);f.onsubmit=async e=>{e.preventDefault();b.disabled=true;try{await requireAdmin();await submit(Object.fromEntries(new FormData(f)));statusEl.textContent='Actie uitgevoerd.';}catch(e){statusEl.textContent=e.message||String(e);}finally{f.querySelectorAll('input[type=password]').forEach(i=>i.value='');b.disabled=false;}};p.append(f);return f;}
const bool=v=>v==='true', yes=[['true','Ja'],['false','Nee']], num=v=>v===''?null:Number(v), nullable=v=>v||null;
const playerRows=async()=> (await rpc('admin_get_club_players')).players;
const playerOpts=rows=>rows.map(p=>[p.player_id,p.display_name]);
const select=(key,label,opts,value='')=>[key,label,'select',value||opts[0]?.[0]||'',opts];
async function action(name,args,warning){if(warning&&!confirm(warning))return;await rpc(name,args);await open(current);}
const modules=[['players','Clubspelers','Toevoegen, wijzigen en importeren'],['accounts','Accounts','App-accounts en ADO-koppeling'],['pins','PIN-beheer','Spelers en beheerders'],['ladder','Dartsladder','Ranking en speelrondes'],['league','League','Divisies en seizoenen'],['payments','League-betalingen','€10 per speler · betaaldatum en filters'],['challenges','Challenges','Uitdagingen bekijken'],['matches','Wedstrijden','Planning en correcties'],['disputes','Betwistingen','Geschillen en forfaits'],['tablets','Tablets','Dartborden en activatiecodes'],['openinghours','Openingsuren','Bepaal wanneer de kalender tijdsloten toont'],['settings','Instellingen','Competitieregels'],['history','Historiek','Afgesloten seizoenen'],['stats','Statistieken','Spelersprestaties'],['audit','Auditlog','Administratieve wijzigingen']];
async function open(key){const ticket=++generation;current=key;tiles.hidden=true;detail.hidden=false;detail.replaceChildren();button('‹ Beheerdersdashboard',home);detail.append(el('h2',modules.find(m=>m[0]===key)?.[1]||key));const p=el('section');detail.append(p);try{await requireAdmin();if(ticket!==generation)return;await handlers[key](p);}catch(e){p.append(el('p',e.message||String(e)));}window.scrollTo(0,0);}
function home(){generation++;current='';detail.hidden=true;detail.replaceChildren();tiles.hidden=false;}
function showTabletCode(code,label,parent){const box=el('section');box.className='notice panel';box.append(el('strong',label));const value=el('p',String(code));value.style.cssText='font-size:1.35rem;font-weight:800;letter-spacing:.12em;word-break:break-all;user-select:all';box.append(value,el('p','Deze code is eenmalig en verloopt na 10 minuten. Voer hem meteen in op de tablet.'));button('Code kopiëren',async()=>{await navigator.clipboard.writeText(String(code));statusEl.textContent='Activatiecode gekopieerd.';},box);parent.append(box);}
async function leaguePayments(p){
 const data0=await rpc('admin_get_league_payment_data');
 const filters=el('form');filters.className='panel league-payment-filters';filters.append(el('h3','Betalingen per seizoen'));
 const field=(label,name,type='select')=>{const wrap=el('label',label);const input=el(type);input.name=name;wrap.append(input);filters.append(wrap);return input;};
 const season=field('Seizoen','season'),division=field('Reeks','division'),status=field('Betaalstatus','status');
 for(const row of data0.seasons||[]){const o=el('option',`${row.name} · ${row.status}`);o.value=row.id;season.append(o);}
 const allDivision=el('option','Alle reeksen');allDivision.value='';division.append(allDivision);
 for(const row of data0.divisions||[]){const o=el('option',row.name);o.value=row.id;division.append(o);}
 for(const [v,t] of [['all','Alle betalingen'],['unpaid','Nog te betalen'],['paid','Betaald']]){const o=el('option',t);o.value=v;status.append(o);}
 season.value=data0.selected_season_id||'';status.value='all';
 const searchWrap=el('label','Speler zoeken'),search=el('input');search.type='search';search.placeholder='Naam van speler';searchWrap.append(search);filters.append(searchWrap);
 const submit=el('button','Filters toepassen');submit.type='submit';filters.append(submit);p.append(filters);
 const summary=el('div');summary.className='league-payment-summary';p.append(summary);
 const results=el('section');results.className='league-payment-results';p.append(results);
 let latest=[];
 const money=v=>Number(v||0).toLocaleString('nl-BE',{style:'currency',currency:'EUR'});
 function drawRows(){
  results.replaceChildren();
  const term=search.value.trim().toLocaleLowerCase('nl-BE');
  const rows=latest.filter(r=>!term||String(r.player_name||'').toLocaleLowerCase('nl-BE').includes(term));
  if(!rows.length){results.append(el('p','Geen spelers gevonden voor deze filters.'));return;}
  for(const row of rows){
   const card=el('article');card.className='panel league-payment-card';
   const top=el('div');top.className='league-payment-card-head';
   const person=el('div');person.append(el('h3',row.player_name||'Speler'),el('p',`${row.division_name||'Geen reeks'}${row.active===false?' · Niet actief':''} · ${money(row.amount_eur)}`));
   const badge=el('strong',row.paid?'BETAALD':'OPENSTAAND');badge.className=row.paid?'payment-paid':'payment-unpaid';top.append(person,badge);card.append(top);
   const controls=el('div');controls.className='league-payment-controls';
   const paidLabel=el('label','Betaling ontvangen'),paid=el('input');paid.type='checkbox';paid.checked=!!row.paid;paidLabel.prepend(paid);
   const dateLabel=el('label','Betaaldatum'),date=el('input');date.type='date';date.value=row.paid_at||'';dateLabel.append(date);
   const notesLabel=el('label','Opmerking'),notes=el('input');notes.type='text';notes.maxLength=500;notes.value=row.notes||'';notes.placeholder='Optioneel';notesLabel.append(notes);
   controls.append(paidLabel,dateLabel,notesLabel);card.append(controls);
   button('Betaling opslaan',async()=>{
    await rpc('admin_set_league_payment',{p_season_id:season.value,p_player_id:row.player_id,p_paid:paid.checked,p_paid_at:paid.value||null,p_notes:notes.value||null});
    statusEl.textContent=`Betaling van ${row.player_name} opgeslagen.`;
    await load();
   },card);
   results.append(card);
  }
 }
 async function load(){
  const r=await rpc('admin_get_league_payment_data',{p_season_id:nullable(season.value),p_division_id:nullable(division.value),p_status:status.value||'all'});
  latest=r.payments||[];
  const s=r.summary||{};
  summary.innerHTML='';
  for(const [label,value] of [['Ingeschreven',s.total||0],['Betaald',s.paid||0],['Openstaand',s.unpaid||0],['Ontvangen',money(s.paid_amount_eur)]]){
   const item=el('div');item.className='league-payment-stat';item.append(el('small',label),el('b',value));summary.append(item);
  }
  drawRows();
 }
 season.onchange=async()=>{division.value='';const fresh=await rpc('admin_get_league_payment_data',{p_season_id:nullable(season.value),p_status:'all'});division.replaceChildren(allDivision.cloneNode(true));for(const row of fresh.divisions||[]){const o=el('option',row.name);o.value=row.id;division.append(o);}await load();};
 search.oninput=drawRows;
 filters.onsubmit=async e=>{e.preventDefault();submit.disabled=true;try{await load();}catch(err){statusEl.textContent=err.message||String(err);}finally{submit.disabled=false;}};
 await load();
}

const handlers={
players:async p=>{
 const rows=await playerRows();
 if(rows.length){
  const removeBox=el('section');removeBox.className='panel';
  removeBox.append(el('h3','Clubspelersprofiel verwijderen'),el('p','Verwijdert of anonimiseert alleen het clubspelersprofiel. Het app-account, de afzonderlijke League-deelnemer, League-inschrijvingen, League-resultaten en League-PIN blijven behouden. Eventuele Ladder- en Challenge-activiteiten van dit clubprofiel worden stopgezet.'));
  const label=el('label','Selecteer clubspeler'),choice=el('select');
  for(const player of rows){const o=el('option',`${player.display_name||'Onbekende speler'}${player.profile_id?' · gekoppeld account':''}`);o.value=player.player_id;choice.append(o);}
  label.append(choice);removeBox.append(label);
  button('Clubspelersprofiel verwijderen',async()=>{
   const player=rows.find(x=>x.player_id===choice.value);if(!player)throw Error('Selecteer eerst een speler.');
   if(!confirm(`Het clubspelersprofiel van ${player.display_name||'deze speler'} verwijderen?\n\nHet app-account blijft bestaan. Een bestaande League-inschrijving, League-historiek en League-PIN blijven behouden. Eventuele Ladder-/Challenge-activiteiten van dit clubprofiel worden stopgezet.`))return;
   const result=await rpc('admin_delete_club_player',{p_player_id:choice.value});
   statusEl.textContent=`Clubspelersprofiel verwijderd/ontkoppeld. League-identiteit behouden: ${result.league_identity_preserved?'ja':'niet van toepassing'}. League-PIN behouden: ${result.league_pin_preserved?'ja':'niet van toepassing'}. Geannuleerde niet-League-wedstrijden: ${result.cancelled_matches||0}.`;
   await open('players');
  },removeBox);
  p.append(removeBox);
 }
 table(rows,[['display_name','Naam'],['active','Actief'],['ado_player_id','ADO'],['profile_id','Account']],p);
 button('ADO-spelers importeren',()=>action('admin_import_ado_players',{},'ADO-spelers importeren?'),p);
 button('31 League-spelers automatisch aanmaken / aanvullen',async()=>{if(!confirm('De 31 spelers uit de Sportconnexions-startlijst toevoegen. Bestaande spelers en accountkoppelingen blijven behouden. Doorgaan?'))return;const r=await rpc('admin_import_league_seed_players');statusEl.textContent=`League-startlijst gecontroleerd: ${r.added} toegevoegd, ${r.already_existing} bestonden al.`;await open('players');},p);
 form('Nieuwe speler',[['first','Voornaam'],['last','Achternaam']],v=>action('admin_save_club_player',{p_first_name:v.first,p_last_name:v.last}),p);
 if(rows.length)form('Speler wijzigen',[select('id','Speler',playerOpts(rows)),['first','Voornaam'],['last','Achternaam'],select('active','Actief',yes)],v=>action('admin_save_club_player',{p_player_id:v.id,p_first_name:v.first,p_last_name:v.last,p_active:bool(v.active)},'Speler wijzigen?'),p);
},
accounts:async p=>{
 p.append(el('p','Hier staan de Darts-accounts en de centrale beheerdersaccounts. Poolspelers worden apart verwerkt en verschijnen niet in deze lijst.'));
 const allProfiles=await read('profiles','display_name,first_name,last_name,role,ado_player_id,preferred_sport');
 const dartsProfiles=allProfiles.filter(profile=>profile.preferred_sport==='darts'||profile.role==='admin');
 table(dartsProfiles,[['display_name','Naam'],['role','Rol'],['ado_player_id','ADO']],p);
 const mailPanel=el('section');mailPanel.className='panel';
 mailPanel.append(el('h3','MailBlue – Poolspelers'),el('p','Synchroniseer alle bestaande Pool-accounts uit Supabase naar de MailBlue-lijst Poolspelers. Dit gebruikt de voorkeursport uit het profiel en is onafhankelijk van de zichtbare Darts-accountlijst.'));
 button('Synchroniseer bestaande Poolspelers',async()=>{
  await requireAdmin();
  if(!confirm('Alle bestaande Pool-spelers met een e-mailadres synchroniseren naar de MailBlue-lijst Poolspelers? Contacten die al bestaan worden bijgewerkt.'))return;
  statusEl.textContent='Poolspelers worden met MailBlue gesynchroniseerd…';
  const {data,error}=await db.functions.invoke('mailblue_sync',{body:{action:'backfill_pool'}});
  if(error){
   let message=error.message||'MailBlue-synchronisatie is mislukt.';
   try{if(error.context instanceof Response){const body=await error.context.clone().json();if(body?.error)message=body.error;}}catch{}
   throw new Error(message);
  }
  if(!data?.success)throw new Error(data?.error||'MailBlue heeft de synchronisatie niet bevestigd.');
  statusEl.textContent=`MailBlue-synchronisatie voltooid: ${data.synced} van ${data.found} Pool-profielen gesynchroniseerd; ${data.missingEmail} zonder e-mailadres; ${data.failed} mislukt.`;
 },mailPanel);
 p.append(mailPanel);
},
pins:async p=>{p.append(el('p','PIN-codes zijn niet uitleesbaar. Je kunt ze opnieuw instellen.'));form('Eigen beheerders-PIN',[['adminpin','Nieuwe 6-cijferige PIN','password']],v=>action('set_admin_pin',{p_pin:v.adminpin},'Eigen PIN vervangen?'),p);const rows=await playerRows();if(rows.length)form('Spelers-PIN',[select('id','Speler',playerOpts(rows)),['pin','Nieuwe 4-cijferige PIN','password']],v=>action('set_player_pin',{p_player_id:v.id,p_pin:v.pin},'Spelers-PIN vervangen?'),p);},
ladder:p=>seasonModule(p,'ladder'),league:p=>seasonModule(p,'league'),
payments:async p=>leaguePayments(p),
challenges:async p=>{table(await read('challenges'),[['id','ID'],['challenger_id','Uitdager'],['opponent_id','Tegenstander'],['status','Status'],['scheduled_at','Planning']],p);button('Wedstrijdbeheer openen',()=>open('matches'),p);},
matches:async p=>{let offset=0;const result=el('section');const filter=form('Wedstrijden zoeken',[select('competition','Competitie',[['','Alle'],['ladder','Ladder'],['league','League'],['challenge','Challenge'],['practice','Training']]),['search','Speler zoeken'],['status','Status (optioneel)']],async v=>{offset=0;await load(v);},p);p.append(result);async function load(v){const r=await rpc('admin_get_darts_matches',{p_competition:nullable(v.competition),p_search:nullable(v.search),p_status:nullable(v.status),p_limit:50,p_offset:offset});result.replaceChildren();for(const m of r.matches){const box=el('section');box.className='panel';box.append(el('h3',`${m.player1_name||'Speler 1'} – ${m.player2_name||'Speler 2'}`),el('p',`${m.status} · ${m.player1_legs??0}–${m.player2_legs??0}`));button('Beheren',()=>matchActions(box,m),box);result.append(box);}if(offset)button('Vorige pagina',async()=>{offset-=50;await load(v);},result);if(r.has_more)button('Volgende pagina',async()=>{offset+=50;await load(v);},result);}await load({});},
disputes:async p=>{const r=await rpc('admin_get_match_disputes');show(r.disputes,p);button('Wedstrijdbeheer openen',()=>open('matches'),p);},
tablets:async p=>{p.append(el('p','Registreer elk dartbord één keer. Het derde item is het testscorebord voor je laptop: open daarvoor tablet.html?test=3. De testregistratie gebruikt een aparte browseropslag en heeft geen invloed op Dartbord 1 of 2. Na activatie blijft de toestelregistratie bewaard; bij normaal gebruik is geen nieuwe code nodig. Een lopende wedstrijd verhindert vervanging niet: gebruik dan de vervangingscode, die de wedstrijd veilig mee overdraagt.'));const boards=await read('dartboards');table(boards,[['board_number','Bord'],['name','Naam'],['active','Actief']],p);for(const b of boards.filter(b=>b.active)){const panel=el('section');panel.className='panel';panel.append(el('h3',`${b.name} · Dartbord ${b.board_number}`));button('Eerste registratiecode maken',async()=>{await requireAdmin();if(!confirm(`Een eerste registratiecode voor ${b.name} maken?`))return;const code=await rpc('create_board_pairing_code',{p_board_id:b.id});showTabletCode(code,'Eerste registratiecode',panel);},panel);button('Tablet vervangen / opnieuw koppelen',async()=>{await requireAdmin();if(!confirm(`Een vervangingscode voor ${b.name} maken? Een bestaande tabletregistratie wordt bij activering ingetrokken en een eventuele lopende wedstrijd wordt overgezet.`))return;const code=await rpc('create_board_replacement_code',{p_board_id:b.id});showTabletCode(code,'Vervangingscode (neemt een lopende wedstrijd mee)',panel);},panel);p.append(panel);}},
openinghours:async p=>{
 const result=await rpc('admin_get_club_opening_hours'),days=['Zondag','Maandag','Dinsdag','Woensdag','Donderdag','Vrijdag','Zaterdag'];
 p.append(el('p','Stel per weekdag de openingsuren van Bal Enzo in. De bordkalender toont uitsluitend tijdsloten binnen deze uren. Is de sluiting vroeger dan de opening (bijvoorbeeld 01:00 na een opening om 13:00), dan wordt de sluiting als de volgende dag geïnterpreteerd.'));
 const f=el('form');f.className='panel opening-hours-editor';f.append(el('h3','Openingsuren per weekdag'));
 const rows=[];
 for(const day of days){
  const row=(result.hours||[]).find(x=>Number(x.day_of_week)===days.indexOf(day))||{day_of_week:days.indexOf(day),is_open:false,opens_at:'08:00',closes_at:'01:00'};
  const card=el('div');card.className='opening-hours-row';
  const head=el('div');head.className='opening-hours-head';
  const title=el('strong',day);const enabledLabel=el('label');enabledLabel.className='opening-hours-toggle';const enabled=el('input');enabled.type='checkbox';enabled.checked=!!row.is_open;enabledLabel.append(enabled,el('span','Open'));
  head.append(title,enabledLabel);card.append(head);
  const times=el('div');times.className='opening-hours-times';
  const fromLabel=el('label','Opening');const from=el('input');from.type='time';from.step='3600';from.value=String(row.opens_at||'08:00').slice(0,5);fromLabel.append(from);
  const toLabel=el('label','Sluiting');const to=el('input');to.type='time';to.step='3600';to.value=String(row.closes_at||'01:00').slice(0,5);toLabel.append(to);
  times.append(fromLabel,toLabel);card.append(times);f.append(card);
  const toggle=()=>{from.disabled=to.disabled=!enabled.checked;card.classList.toggle('is-closed',!enabled.checked);};enabled.onchange=toggle;toggle();
  rows.push({day_of_week:row.day_of_week,enabled,from,to});
 }
 const note=el('p','Tip: sluit je om 01:00 na middernacht, geef dan bijvoorbeeld opening 13:00 en sluiting 01:00. De uren na middernacht worden bij die openingsdag meegeteld.');note.className='opening-hours-note';f.append(note);
 const save=el('button','Openingsuren opslaan');save.type='submit';f.append(save);f.onsubmit=async e=>{e.preventDefault();save.disabled=true;try{await requireAdmin();const hours=rows.map(r=>({day_of_week:r.day_of_week,is_open:r.enabled.checked,opens_at:r.from.value||'08:00',closes_at:r.to.value||'01:00'}));await rpc('admin_save_club_opening_hours',{p_hours:hours});statusEl.textContent='Openingsuren opgeslagen. De bordkalender toont voortaan alleen deze tijdsloten.';}catch(err){statusEl.textContent=err.message||String(err);}finally{save.disabled=false;}};
 p.append(f);
},
settings:async p=>{const r=await rpc('admin_get_competition_settings');for(const c of r.competitions){form(c.competition,[['settings','Instellingen (JSON)','textarea',JSON.stringify(c.settings,null,2)],select('enabled','Ingeschakeld',yes,String(c.enabled??true))],v=>{const settings=JSON.parse(v.settings);if(c.competition==='ladder'&&'max_players' in settings)throw Error('De ladder heeft geen deelnemerslimiet.');return action('admin_update_competition_settings',{p_competition:c.competition,p_settings:settings,p_enabled:bool(v.enabled)},'Competitie-instellingen wijzigen?');},p);}},
history:async p=>{const r=await rpc('admin_get_darts_seasons');const rows=r.seasons.filter(s=>s.status==='finished');table(rows,[['name','Seizoen'],['competition','Competitie'],['start_date','Start'],['end_date','Einde']],p);for(const s of rows)button(s.name,async()=>show(await rpc('admin_get_season_management',{p_season_id:s.id}),p),p);},
stats:async p=>{const rows=await playerRows();if(rows.length)form('Spelerstatistieken',[select('id','Speler',playerOpts(rows)),select('competition','Competitie',[['','Alle'],['ladder','Ladder'],['league','League'],['challenge','Challenge'],['practice','Training']])],async v=>{const old=p.querySelector('pre');old?.remove();show(await rpc('get_player_darts_statistics',{p_player_id:v.id,p_competition:nullable(v.competition)}),p);},p);},
audit:async p=>{const {data,error}=await db.from('darts_admin_audit').select('created_at,action,reason,admin_id,match_id,player_id,details').order('created_at',{ascending:false}).limit(100);if(error)throw error;table(data,[['created_at','Datum'],['action','Actie'],['reason','Reden'],['admin_id','Beheerder'],['details','Details']],p);}
};
async function seasonModule(p,competition){const r=await rpc('admin_get_darts_seasons',{p_competition:competition}),players=await playerRows();form('Nieuw seizoen',[['name','Naam','text','Bal Enzo League 2027'],['start','Startdatum','date','2027-01-11'],['end','Einddatum (optioneel)','date']],v=>action(competition==='league'?'admin_create_signup_season':'admin_create_darts_season',{p_competition:competition,p_name:v.name,p_start_date:v.start,p_end_date:nullable(v.end)}),p);const area=el('section');for(const s of r.seasons)button(`${s.name} · ${s.status}`,async()=>{area.replaceChildren();await seasonDetail(area,s,players);},p);p.append(area);}
async function seasonDetail(p,s,players){
 const base={p_season_id:s.id},draft=s.status==='draft',active=s.status==='active';
 heading(s.name,p);
 if(draft){form('Seizoen wijzigen',[['name','Naam','text',s.name],['start','Start','date',s.start_date],['end','Einde','date',s.end_date]],v=>action('admin_update_darts_season',{...base,p_name:v.name,p_start_date:v.start,p_end_date:nullable(v.end),p_settings:{}}),p);button('Seizoen activeren',()=>action('admin_activate_darts_season',base,'Seizoen activeren?'),p);}
 if(s.competition==='ladder'){
  const r=await rpc('admin_get_season_management',{p_season_id:s.id}),entries=r.ladder_entries||[];
  table(entries,[['position','Positie'],['display_name','Speler'],['active','Actief'],['skip_next_round','Overslaan'],['unavailable_until','Afwezig tot']],p);
  if(draft||active){if(players.length)form('Inschrijving wijzigen',[select('id','Speler',playerOpts(players)),select('active','Ingeschreven',yes)],v=>action('admin_save_ladder_entry',{...base,p_player_id:v.id,p_active:bool(v.active)}),p);const opts=entries.filter(e=>e.active).map(e=>[e.player_id,e.display_name]);if(opts.length){form('Ranking verplaatsen',[select('id','Speler',opts),['position','Nieuwe positie','number'],['reason','Reden']],v=>action('admin_move_ladder_player',{...base,p_player_id:v.id,p_new_position:num(v.position),p_reason:v.reason}),p);form('Beschikbaarheid',[select('id','Speler',opts),select('skip','Volgende ronde overslaan',yes,'false'),['until','Afwezig tot','date']],v=>action('admin_set_ladder_availability',{...base,p_player_id:v.id,p_skip_next_round:bool(v.skip),p_unavailable_until:nullable(v.until)}),p);if(draft){const list=el('ol');const order=entries.filter(e=>e.active).map(e=>({...e}));function draw(){list.replaceChildren();order.forEach((e,i)=>{const li=el('li',e.display_name+' ');button('↑',()=>{if(i){[order[i-1],order[i]]=[order[i],order[i-1]];draw();}},li);button('↓',()=>{if(i<order.length-1){[order[i+1],order[i]]=[order[i],order[i+1]];draw();}},li);list.append(li);});}heading('Initiële ranking',p);p.append(list);draw();button('Ranking opslaan',()=>action('admin_set_initial_ladder_ranking',{...base,p_player_ids:order.map(e=>e.player_id)}),p);}}}
  if(active){form('Nieuwe ronde',[['start','Startdatum','date']],v=>action('admin_generate_ladder_round',{...base,p_start_date:v.start},'Nieuwe ronde genereren?'),p);button('Seizoen afsluiten',()=>action('admin_finish_ladder_season',base,'Seizoen definitief afsluiten?'),p);}
  return;
 }
 const [r,accountData]=await Promise.all([rpc('admin_get_league_management',base),rpc('admin_get_league_account_players')]);
 const accountPlayers=accountData.players||[],divisions=r.league_divisions||[],entries=r.league_entries||[];
 table(divisions,[['division_number','Divisie'],['name','Naam'],['max_players','Capaciteit']],p);
 table(entries,[['display_name','App-account'],['division_id','Divisie-ID'],['active','Actief'],['seed_position','Startpositie']],p);
 for(const d of divisions)button(`Klassement ${d.name}`,async()=>show(await rpc('get_league_standings',{p_division_id:d.id}),p),p);
 if(draft){
  form('Divisie instellen',[['number','Divisienummer','number'],['name','Naam'],['max','Capaciteit','number','8']],v=>action('admin_save_league_division',{...base,p_division_number:num(v.number),p_name:v.name,p_max_players:num(v.max)}),p);
  if(accountPlayers.length&&divisions.length)form('App-account indelen',[select('id','App-account',playerOpts(accountPlayers)),select('division','Divisie',divisions.map(d=>[d.id,d.name])),select('active','Actief',yes),['seed','Startpositie (optioneel)','number']],v=>action('admin_save_league_entry',{...base,p_player_id:v.id,p_division_id:v.division,p_active:bool(v.active),p_seed_position:num(v.seed)}),p);
  await leagueSeedEditor(p,s,accountPlayers,r);await leagueSignupManagement(p,s);
  button('League-draft verwijderen',()=>action('admin_delete_league_draft',base,`Ben je zeker dat je de volledige League-draft "${s.name}" wilt verwijderen? Alle inschrijvingen en de voorlopige indeling van dit concept worden verwijderd. App-accounts blijven behouden.`),p);
 }
 if(active){button('Wedstrijdschema genereren',()=>action('admin_generate_league_schedule',base,'Schema genereren?'),p);form('Seizoen afsluiten',[['name','Naam volgend seizoen'],['start','Start volgend seizoen','date']],v=>action('admin_finish_league_season',{...base,p_new_season_name:v.name,p_new_start_date:nullable(v.start)},'Seizoen afsluiten en nieuw concept maken?'),p);}
}
async function leagueSignupManagement(parent,season){
 const box=el('section');box.className='panel';box.append(el('h3','Ingeschreven spelers beheren'));
 box.append(el('p','Verwijderen haalt een speler alleen uit deze League-draft. Het app-account blijft behouden. Alleen de League-inschrijving wordt verwijderd.'));
 const list=el('div');box.append(list);parent.append(box);
 async function load(){
  list.replaceChildren(el('p','Inschrijvingen laden…'));
  const data=await rpc('admin_get_league_signup_players',{p_season_id:season.id});
  list.replaceChildren();const rows=data.players||[];
  if(!rows.length){list.append(el('p','Er zijn momenteel geen spelers ingeschreven.'));return;}
  for(const player of rows){
   const row=el('div');row.className='league-admin-player';
   const name=el('strong',player.display_name||'Speler');
   const meta=el('small',player.source==='self_signup'?'Zelf ingeschreven':'Handmatig ingedeeld');
   const remove=el('button','Verwijderen uit League');remove.type='button';
   remove.onclick=async()=>{
    if(!confirm(`${player.display_name} verwijderen uit deze League-draft? Het app-account blijft behouden.`))return;
    remove.disabled=true;
    try{await rpc('admin_remove_league_signup_player',{p_season_id:season.id,p_player_id:player.player_id});statusEl.textContent=`${player.display_name} is uit de League verwijderd. Het app-account blijft behouden.`;await load();}
    catch(e){statusEl.textContent=e.message||String(e);remove.disabled=false;}
   };
   row.append(name,meta,remove);list.append(row);
  }
 }
 await load();
}

const initialLeagueRanking=[
'Ronny De Backer','Lander Diels','Jaimie Vranckx','Yannick DS','Johan De Cleyn','Tio Van Ginneken','Steve Vanroosbroek','Angelo Plettinckx',
'Johan van der Kinderen','Jason Vanrijkel','Peter Helsen','David Klinckaert','Mathias Robeyns','Anthony Patrick','Ken Weber','Thijs Staubach',
'Marco Meersman','Thierry Vanhoucke','Iwan Verbraeken','Enzo Kats','Kurt Alpaerts','Sten Verbraeken','Erik Deckers','Stefan Peeters',
'Nico Weuts','Christian Swolfs','Bart Loyson','Michel Borgers','Andreas Telser','Marc Vermeiren','Nasja Segal'
];
async function leagueSeedEditor(p,s,players,r){
 const signupData=await rpc('admin_get_league_signup_players',{p_season_id:s.id});
 const selfSignups=(signupData.players||[]).filter(x=>x.source==='self_signup');
 const box=el('section');box.className='panel';box.append(el('h3','Voorlopige startindeling · Bal Enzo League'));
 box.append(el('p','De Sportconnexions-volgorde is de voorlopige ranking. Plaats 28 is niet zichtbaar en wordt niet verzonnen. Nieuwe zelfinschrijvers worden automatisch onderaan toegevoegd; je kunt de volgorde aanpassen. Pas na opslaan worden ze definitief aan een reeks toegewezen. Een clubspelersprofiel is niet nodig.'));
 const byName=new Map(players.map(x=>[String(x.display_name||`${x.first_name||''} ${x.last_name||''}`).trim().toLocaleLowerCase('nl-BE'),x]));
 const saved=(r.league_entries||[]).filter(x=>x.active!==false).slice().sort((a,b)=>{const da=(r.league_divisions||[]).find(d=>d.id===a.division_id)?.division_number||99,db=(r.league_divisions||[]).find(d=>d.id===b.division_id)?.division_number||99;return da-db||((a.seed_position||999)-(b.seed_position||999));});let order=(saved.length?saved.map(x=>byName.get(String(x.display_name||'').toLocaleLowerCase('nl-BE'))).filter(Boolean):initialLeagueRanking.map(n=>byName.get(n.toLocaleLowerCase('nl-BE'))).filter(Boolean)).map(x=>({id:x.id||x.player_id,name:x.display_name||`${x.first_name||''} ${x.last_name||''}`}));
 const included=new Set(order.map(x=>x.id));for(const signup of selfSignups){const account=players.find(x=>(x.id||x.player_id)===signup.player_id);if(account&&!included.has(account.id||account.player_id)){const id=account.id||account.player_id;order.push({id,name:account.display_name||`${account.first_name||''} ${account.last_name||''}`});included.add(id);}}
 const missing=initialLeagueRanking.filter(n=>!byName.has(n.toLocaleLowerCase('nl-BE')));
 const list=el('ol');list.className='league-seed-list';
 const draw=()=>{list.replaceChildren();order.forEach((x,i)=>{const li=el('li',`${i+1}. ${x.name} `);button('↑',()=>{if(i){[order[i-1],order[i]]=[order[i],order[i-1]];draw();}},li);button('↓',()=>{if(i<order.length-1){[order[i+1],order[i]]=[order[i],order[i+1]];draw();}},li);list.append(li);});};
 draw();box.append(list);
 if(missing.length){const warning=el('p',`Nog geen app-account gevonden voor: ${missing.join(', ')}. Deze namen kunnen later worden toegevoegd zodra hun app-account bestaat.`);warning.className='notice';box.append(warning);}
 const extras=players.filter(x=>!order.some(o=>o.id===(x.id||x.player_id)));
 if(extras.length){const f=el('form');f.className='inline-add';const sel=el('select');for(const x of extras){const o=el('option',x.display_name||`${x.first_name||''} ${x.last_name||''}`);o.value=x.id||x.player_id;sel.append(o);}const add=el('button','Speler toevoegen');f.append(sel,add);f.onsubmit=e=>{e.preventDefault();const x=extras.find(z=>(z.id||z.player_id)===sel.value);if(x){order.push({id:x.id||x.player_id,name:x.display_name||`${x.first_name||''} ${x.last_name||''}`});extras.splice(extras.indexOf(x),1);draw();}};box.append(f);}
 button('Opslaan als voorlopige League-indeling',async()=>{
  if(order.length<2)throw Error('Er zijn minstens twee app-accounts nodig om een League-indeling te maken. Alle aanmeldingen blijven wel bewaard.');
  const divisionCount=Math.ceil(order.length/8);
  const baseSize=Math.floor(order.length/divisionCount);
  const remainder=order.length%divisionCount;
  const divisionSizes=Array.from({length:divisionCount},(_,i)=>baseSize+(i<remainder?1:0));
  if(divisionSizes.some(n=>n<2||n>8))throw Error('De deelnemers kunnen niet veilig over reeksen van 2 tot 8 spelers verdeeld worden.');
  const summary=divisionSizes.map((n,i)=>`Reeks ${i+1}: ${n}`).join(' · ');
  if(!confirm(`De voorlopige ranking met ${order.length} spelers opslaan?\n\n${summary}\n\nIedere reeks bevat 2 tot 8 spelers. Het aantal reeksen groeit automatisch mee.`))return;
  await rpc('admin_sync_league_divisions',{p_season_id:s.id,p_player_ids:order.map(x=>x.id),p_division_sizes:divisionSizes});
  statusEl.textContent=`Voorlopige League-indeling opgeslagen: ${order.length} spelers verdeeld over ${divisionCount} reeksen.`;
  await open('league');
 },box);
 p.append(box);
}
function matchActions(p,m){if(p.querySelector('.match-actions'))return;const a=el('section');a.className='match-actions';p.append(a);const base={p_match_id:m.match_id||m.id};form('Planning',[select('action','Actie',[['postpone','Uitstellen'],['cancel','Annuleren']]),['reason','Reden'],['deadline','Nieuwe deadline','datetime-local']],v=>action('admin_change_match_schedule',{...base,p_action:v.action,p_reason:v.reason,p_new_deadline:v.deadline?new Date(v.deadline).toISOString():null},'Planning wijzigen?'),a);form('Uitslag corrigeren',[['one','Legs speler 1','number',m.player1_legs],['two','Legs speler 2','number',m.player2_legs],['reason','Reden']],v=>action('admin_correct_darts_result',{...base,p_player1_legs:num(v.one),p_player2_legs:num(v.two),p_reason:v.reason,p_expected_revision:m.revision},'Uitslag corrigeren?'),a);form('Forfait of betwisting',[select('action','Actie',[['forfeit','Forfait'],['approve_dispute','Betwisting goedkeuren']]),select('winner','Winnaar',[['1','Speler 1'],['2','Speler 2']]),['reason','Reden']],v=>action('admin_finalize_darts_match',{...base,p_action:v.action,p_winner_side:num(v.winner),p_reason:v.reason,p_expected_revision:m.revision},'Resultaat administratief verwerken?'),a);form('Wedstrijd resetten',[['reason','Reden']],v=>action('admin_reset_darts_match',{...base,p_reason:v.reason},'Wedstrijd resetten?'),a);button('Correctiehistoriek',async()=>show(await rpc('admin_get_match_corrections',base),a),a);}
(async()=>{try{admin=await requireAdmin();statusEl.textContent='Ingelogd als beheerder · V7.10.14';for(const [key,name,desc] of modules){const b=button('',()=>open(key),tiles);b.append(el('strong',name),el('span',desc));}$('#dashboard').hidden=false;home();db.auth.onAuthStateChange(event=>{if(event==='SIGNED_OUT'){generation++;$('#dashboard').hidden=true;detail.replaceChildren();statusEl.textContent='Je bent uitgelogd.';}});}catch(e){statusEl.textContent=e.message;}})();
