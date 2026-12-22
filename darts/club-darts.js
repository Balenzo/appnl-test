'use strict';

const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));

const competitionNames = {ladder:'Dartsladder', league:'Bal Enzo League', challenge:'Challenge', practice:'Training'};
const statusNames = {
  scheduled:'Gepland', postponed:'Uitgesteld', pending:'In afwachting', accepted:'Aanvaard',
  declined:'Geweigerd', awaiting_start_confirmation:'Start bevestigen', in_progress:'Bezig',
  paused:'Gepauzeerd', awaiting_result_confirmation:'Uitslag bevestigen', completed:'Afgewerkt',
  forfeit:'Forfait', disputed:'Betwist', cancelled:'Geannuleerd', active:'Actief',
  finished:'Afgesloten', archived:'Archief'
};
const statusName = value => statusNames[value] || value;
const dateLabel = value => value ? new Date(value).toLocaleString('nl-BE', {dateStyle:'short', ...(value.includes('T') ? {timeStyle:'short'} : {})}) : '';
const options = rows => rows.map(([value, name]) => '<option value="' + esc(value) + '">' + esc(name) + '</option>').join('');
const pairs = (rows, key, label) => rows.map(row => [row[key], row[label]]);

async function dartsRpc(name, args={}, client=sb) {
  if (!client) throw Error('Verbinding met Supabase ontbreekt.');
  const {data, error} = await client.rpc(name, args);
  if (error) throw Error(error.message);
  if (data?.success === false) {
    const locked = data.locked_until ? ' Probeer opnieuw om ' + new Date(data.locked_until).toLocaleTimeString('nl-BE') + '.' : '';
    const messages = {INVALID_PIN:'Onjuiste PIN.', PIN_LOCKED:'PIN tijdelijk geblokkeerd.', DEVICE_PIN_LOCKED:'Tablet tijdelijk geblokkeerd voor PIN-pogingen.', PIN_NOT_SET:'Er is nog geen PIN ingesteld.'};
    throw Error((data.message || messages[data.code] || data.code || 'Actie geweigerd.') + locked);
  }
  return data;
}

function bindDartsAction(root, selector, action) {
  root.querySelectorAll(selector).forEach(control => {
    control.addEventListener(control.tagName === 'FORM' ? 'submit' : 'click', async event => {
      event.preventDefault();
      const controls = [...root.querySelectorAll('button, input, select')].filter(el => !el.disabled);
      const values = control.tagName === 'FORM' ? Object.fromEntries(new FormData(control)) : control.dataset;
      const status = root.querySelector('[data-message]');
      controls.forEach(el => el.disabled = true);
      if (status) status.textContent = '';
      try {
        await action(values);
      } catch (error) {
        if (status) status.textContent = error.message;
      } finally {
        controls.forEach(el => el.disabled = false);
        if (control.tagName === 'FORM') control.querySelectorAll('input[type=password]').forEach(input => input.value = '');
      }
    });
  });
}

function matchCards(rows) {
  return rows.map(match => `<article class="darts-card">
    <small>${esc(competitionNames[match.competition] || '')} · ${esc(statusName(match.status))}${match.board_name ? ' · ' + esc(match.board_name) : ''}</small>
    <div class="darts-versus"><span>${esc(match.player1_name)}</span><b>${match.player1_legs ?? 0}–${match.player2_legs ?? 0}</b><span>${esc(match.player2_name)}</span></div>
    ${match.leg_number ? `<div class="darts-versus"><span>${match.player1_remaining ?? '–'}</span><small>Leg ${match.leg_number}</small><span>${match.player2_remaining ?? '–'}</span></div>` : ''}
    ${match.scheduled_at ? `<small>Gepland ${esc(dateLabel(match.scheduled_at))}</small>` : ''}
    ${match.deadline_at ? `<small>Deadline ${esc(dateLabel(match.deadline_at))}</small>` : ''}
    </article>`).join('') || '<p>Geen wedstrijden.</p>';
}

async function renderClubDarts(route) {
  const section = main.querySelector('.content');
  section.insertAdjacentHTML('beforeend', '<div class="darts-area">Gegevens laden…</div>');
  const root = section.querySelector('.darts-area');
  const errorArea = root;
  const report = error => {
    if (errorArea.isConnected) errorArea.textContent = error.message;
  };
  try {
    if (!sb) throw Error('Verbinding met Supabase ontbreekt.');
    const {data:{session}, error} = await sb.auth.getSession();
    if (error) throw error;
    if (!root.isConnected) return;
    if (!session) {
      root.innerHTML = '<p>Log in voor de clubwedstrijden en je statistieken.</p><button class="auth-primary" data-go="profiel">Naar Mijn profiel</button>';
      return;
    }
    const views = {ladder:competitionView, league:competitionView, challenge:challengeView,
      score:matchView, live:liveView, statistieken:statisticsView};
    await views[route](root, route);
  } catch (error) {
    report(error);
  }
}

async function competitionView(root, competition) {
  if (competition === 'league') return competitionResults(root,competition);
  const signup = document.createElement('section');
  signup.className = 'darts-card';
  const results = document.createElement('div');
  root.replaceChildren(signup,results);
  await renderSeasonSignup(signup,competition,() => competitionResults(results,competition));
  await competitionResults(results,competition);
}

async function renderSeasonSignup(root,competition,onChange,notice='') {
  try {
    const data = await dartsRpc('app_get_signup_seasons',{p_competition:competition});
    if (!root.isConnected) return;
    root.innerHTML = '<h2>Mijn inschrijvingen</h2><p data-message role="status">'+esc(notice)+'</p>';
    if (!data.linked) {
      root.insertAdjacentHTML('beforeend','<p>Laat je account eenmalig koppelen aan je clubspelersprofiel.</p>');
      return;
    }
    const seasons = data.seasons.filter(season=>season.can_join || season.enrolled);
    root.insertAdjacentHTML('beforeend', seasons.map(season=>`<section class="signup-season">
      <div><b>${esc(season.name)}</b><small>${season.status === 'draft' ? 'Start ' + esc(dateLabel(season.start_date)) : 'Actief'}
      ${season.division ? ' · ' + esc(season.division) : ''}${season.enrolled ? ' · Ingeschreven' : ''}</small></div>
      <button data-signup="${esc(season.id)}" data-join="${!season.enrolled}">${season.enrolled ? 'Uitschrijven' : 'Inschrijven'}</button>
    </section>`).join('') || '<p>Er zijn momenteel geen open inschrijvingen.</p>');
    bindDartsAction(root,'[data-signup]',async value => {
      const joining = value.join === 'true';
      if (!joining && !confirm('Uitschrijven voor dit seizoen? Je geplande wedstrijden in dit seizoen worden geannuleerd.')) return;
      const result = await dartsRpc('app_set_my_season_signup',{p_season_id:value.signup,p_join:joining});
      const message = joining ? 'Je bent ingeschreven.' : 'Je bent uitgeschreven.' +
        (result.cancelled_matches ? ' Geannuleerde wedstrijden: '+result.cancelled_matches+'.' : '');
      await renderSeasonSignup(root,competition,onChange,message);
      await onChange();
    });
  } catch (error) {
    if (root.isConnected) root.textContent = error.message.includes('app_get_signup_seasons')
      ? 'Zelf inschrijven is nog niet geactiveerd.' : error.message;
  }
}

async function competitionResults(root, competition) {
  const {seasons} = await dartsRpc('app_get_competition_seasons');
  const relevant = seasons.filter(s => s.competition === competition);
  if (!relevant.length) {
    root.textContent = 'Er zijn nog geen seizoenen beschikbaar.';
    return;
  }
  root.innerHTML = `<label class="darts-field">Seizoen<select>${options(relevant.map(s => [s.id, s.name + ' · ' + statusName(s.status)]))}</select></label>
    <p data-message role="status"></p><div data-ranking></div><h2>Wedstrijden</h2><div data-matches></div>`;
  const select = root.querySelector('select');
  select.value = (relevant.find(s => s.status === 'active') || relevant[0]).id;
  let generation = 0;
  async function load() {
    const version = ++generation;
    const id = select.value;
    const ranking = root.querySelector('[data-ranking]');
    const matches = root.querySelector('[data-matches]');
    ranking.textContent = 'Klassement laden…';
    matches.replaceChildren();
    root.querySelector('[data-message]').textContent = '';
    try {
      const result = await dartsRpc(competition === 'ladder' ? 'app_get_ladder_ranking' : 'app_get_league_divisions', {p_season_id:id});
      if (version !== generation) return;
      ranking.innerHTML = competition === 'ladder'
        ? table(['Pos.', 'Speler'], result.ranking.filter(row => row.active || relevant.find(s => s.id === id).status !== 'active').map(row => [esc(row.position), esc(row.player_name)]))
        : result.divisions.map(d => `<h2>${esc(d.name)}</h2>` + table(['Pos.', 'Speler', 'M', 'W', 'Saldo', 'P'], d.standings.map(row => [
          row.position, row.player_name || row.display_name, row.matches_played, row.matches_won ?? row.wins, row.leg_difference, row.points
        ].map(esc)))).join('') || '<p>Geen reeksen.</p>';
      await pagedMatches(matches, 'app_get_competition_matches', {p_season_id:id}, () => version === generation);
    } catch (error) {
      if (version === generation) {
        ranking.replaceChildren();
        root.querySelector('[data-message]').textContent = error.message;
      }
    }
  }
  select.onchange = load;
  await load();
}

async function pagedMatches(root, rpc, args={}, current=()=>true) {
  let offset = 0;
  const limit = 20;
  async function load(next) {
    const {matches} = await dartsRpc(rpc, {...args, p_limit:limit, p_offset:next});
    if (!current() || !root.isConnected) return;
    if (!matches.length && next > offset) {
      root.querySelector('[data-next]').hidden = true;
      return;
    }
    offset = next;
    root.innerHTML = matchCards(matches) + `<div class="darts-actions">
      <button data-prev ${offset ? '' : 'hidden'}>Vorige</button><button data-next ${matches.length < limit ? 'hidden' : ''}>Volgende</button></div><p data-message role="status"></p>`;
    bindDartsAction(root, '[data-prev]', () => load(offset - limit));
    bindDartsAction(root, '[data-next]', () => load(offset + limit));
  }
  await load(0);
}

async function challengeView(root) {
  const [{player}, {players}] = await Promise.all([dartsRpc('app_get_my_player'), dartsRpc('app_get_club_players')]);
  if (!player?.active) {
    root.textContent = 'Laat een beheerder je account koppelen aan een actieve clubspeler.';
    return;
  }
  const opponents = players.filter(p => p.player_id !== player.player_id);
  root.innerHTML = `<p data-message role="status"></p>${opponents.length ? `<form class="darts-card darts-form">
    <h2>Nieuwe challenge</h2><label>Tegenstander<select name="opponent">${options(pairs(opponents,'player_id','player_name'))}</select></label>
    <label>Startscore<select name="score"><option>501</option><option>301</option><option>701</option></select></label>
    <label>Best of<select name="legs">${options([1,3,5,7,9,11,13,15,17].map(n => [n,n]))}</select></label>
    <label><input type="checkbox" name="double" checked> Double out</label>
    <label>Voorgesteld moment<input type="datetime-local" name="date"></label>
    <label>Bericht<input maxlength="250" name="message"></label><button class="auth-primary">Verstuur uitdaging</button></form>` : ''}
    <h2>Mijn challenges</h2><div data-challenges></div>`;
  if (root.querySelector('[name=legs]')) root.querySelector('[name=legs]').value = '9';
  const list = root.querySelector('[data-challenges]');
  async function load(offset=0) {
    const {challenges} = await dartsRpc('app_get_my_challenges', {p_limit:20,p_offset:offset});
    const pending = c => c.status === 'pending';
    list.innerHTML = challenges.map(c => `<article class="darts-card">
      <b>${esc(c.challenger_name)} – ${esc(c.opponent_name)}</b><p>${esc(statusName(c.status))} · ${esc(c.starting_score)} · Best of ${esc(c.best_of)} · ${c.double_out ? 'Double out' : 'Single out'}</p>
      ${c.message ? `<p>${esc(c.message)}</p>` : ''}<small>${esc(dateLabel(c.scheduled_at || c.proposed_at))}</small>
      ${pending(c) ? c.opponent_id === player.player_id
        ? `<div class="darts-actions"><button data-response="yes" data-id="${esc(c.id)}">Aanvaarden</button><button data-response="no" data-id="${esc(c.id)}">Weigeren</button></div>`
        : `<button data-cancel data-id="${esc(c.id)}">Intrekken</button>` : ''}</article>`).join('') || '<p>Geen challenges.</p>';
    list.insertAdjacentHTML('beforeend', `<button data-previous ${offset ? '' : 'hidden'}>Vorige</button>
      <button data-more ${challenges.length < 20 ? 'hidden' : ''}>Volgende</button><p data-message role="status"></p>`);
    bindDartsAction(list,'[data-previous]',() => load(offset-20));
    bindDartsAction(list,'[data-more]',() => load(offset+20));
    bindDartsAction(list,'[data-response]',async v => {
      await dartsRpc('respond_to_challenge',{p_challenge_id:v.id,p_accept:v.response === 'yes'});
      await load(offset);
    });
    bindDartsAction(list,'[data-cancel]',async v => {
      if (!confirm('Deze uitdaging intrekken?')) return;
      await dartsRpc('cancel_challenge',{p_challenge_id:v.id});
      await load(offset);
    });
  }
  bindDartsAction(root,'form',async v => {
    await dartsRpc('create_challenge',{p_opponent_id:v.opponent,p_starting_score:Number(v.score),
      p_best_of:Number(v.legs),p_double_out:!!v.double,p_message:v.message || null,
      p_proposed_at:v.date ? new Date(v.date).toISOString() : null});
    root.querySelector('[data-message]').textContent = 'Uitdaging verstuurd.';
    root.querySelector('[name=message]').value = '';
    await load();
  });
  await load();
}

async function matchView(root) {
  root.innerHTML = '<div data-matches></div><div class="darts-actions"><button data-go="statistieken">Statistieken en historiek</button><button data-go="live">Live scores</button></div><div data-tablet-link></div>';
  if (await dartsRpc('is_darts_admin')) root.querySelector('[data-tablet-link]').innerHTML = '<p><a class="admin-link" href="tablet.html">Scorebordtablet openen</a></p>';
  await pagedMatches(root.querySelector('[data-matches]'),'app_get_my_matches');
}

async function liveView(root) {
  root.innerHTML = '<p data-message role="status"></p><div data-live></div>';
  const list = root.querySelector('[data-live]');
  async function tick() {
    if (!root.isConnected) return;
    try {
      const {matches} = await dartsRpc('app_get_live_scores');
      root.querySelector('[data-message]').textContent = matches.length ? '' : 'Geen actieve competitiewedstrijden.';
      list.innerHTML = matches.length ? matchCards(matches) : '';
    } catch (error) {
      root.querySelector('[data-message]').textContent = error.message;
      list.replaceChildren();
    }
    if (root.isConnected) setTimeout(tick, 5000);
  }
  await tick();
}

async function statisticsView(root) {
  const {player} = await dartsRpc('app_get_my_player');
  if (!player) {
    root.textContent = 'Laat een beheerder je account aan een clubspeler koppelen.';
    return;
  }
  root.innerHTML = `<label class="darts-field">Competitie<select>${options([['','Alle competities'],...Object.entries(competitionNames)])}</select></label>
    <p data-message role="status"></p><div data-stats></div><h2>Wedstrijdhistoriek</h2><div data-history></div>`;
  const select = root.querySelector('select');
  let generation = 0;
  const labels = [['matches_played','Gespeeld'],['matches_won','Gewonnen'],['win_percentage','Winst %'],
    ['average_3_darts','Gemiddelde'],['average_first9','Eerste 9'],['highest_checkout','Hoogste finish'],
    ['checkout_percentage','Checkout %'],['scores_180','180’s'],['best_leg','Snelste leg']];
  async function load() {
    const request = ++generation;
    const stats = root.querySelector('[data-stats]');
    const history = root.querySelector('[data-history]');
    const message = root.querySelector('[data-message]');
    const args = {p_player_id:player.player_id,p_competition:select.value || null};
    stats.textContent = 'Statistieken laden…';
    history.replaceChildren();
    message.textContent = '';
    async function page(offset) {
      const data = await dartsRpc('get_player_match_history',{...args,p_limit:20,p_offset:offset});
      if (request !== generation || !root.isConnected) return;
      history.innerHTML = data.matches.length ? table(['Datum','Tegenstander','Uitslag','Competitie'],data.matches.map(m => [
        dateLabel(m.completed_at),m.opponent_name,`${m.legs_won}–${m.legs_lost}`,m.competition_name
      ].map(esc))) : '<p>Geen uitslagen.</p>';
      history.insertAdjacentHTML('beforeend',`<button data-previous ${offset ? '' : 'hidden'}>Vorige</button>
        <button data-next ${data.has_more ? '' : 'hidden'}>Volgende</button><p data-message role="status"></p>`);
      bindDartsAction(history,'[data-previous]',() => page(offset-20));
      bindDartsAction(history,'[data-next]',() => page(offset+20));
    }
    try {
      const {statistics} = await dartsRpc('get_player_darts_statistics',args);
      if (request !== generation) return;
      stats.innerHTML = '<div class="stat-grid">' + labels.filter(([key]) => Object.hasOwn(statistics,key))
        .map(([key,label]) => `<div><b>${esc(statistics[key] ?? '–')}</b>${label}</div>`).join('') + '</div>';
      await page(0);
    } catch (error) {
      if (request === generation) {
        stats.replaceChildren();
        message.textContent = error.message;
      }
    }
  }
  select.onchange = load;
  await load();
}

async function renderPlayerPin(root) {
  try {
    const {player} = await dartsRpc('app_get_my_player');
    if (!player?.active || !root.isConnected) return;
    root.innerHTML = `<details class="darts-card"><summary>${player.has_pin ? 'Scorebord-PIN wijzigen' : 'Scorebord-PIN instellen'}</summary>
      <form class="darts-form"><label>Persoonlijke PIN<input name="pin" type="password" required
        pattern="[0-9]{4}" maxlength="4" inputmode="numeric" autocomplete="off"></label>
      <button class="auth-primary">PIN opslaan</button></form><p data-message role="status"></p></details>`;
    bindDartsAction(root,'form',async value => {
      await dartsRpc('set_player_pin',{p_player_id:player.player_id,p_pin:value.pin});
      root.querySelector('[data-message]').textContent = 'PIN opgeslagen.';
    });
  } catch (error) {
    if (root.isConnected) root.textContent = error.message;
  }
}
