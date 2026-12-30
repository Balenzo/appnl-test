(() => {
  'use strict';
  const STORAGE_KEY = 'balenzo-clubapp-whats-new-v1';
  const RELEASE_ID = 'v1';
  function ensureStyles() {
    if (document.getElementById('balenzo-whats-new-styles')) return;
    const style = document.createElement('style');
    style.id = 'balenzo-whats-new-styles';
    style.textContent = `
      .balenzo-whats-new-overlay{position:fixed;inset:0;z-index:300000;display:grid;place-items:center;overflow-y:auto;padding:14px;background:rgba(2,9,17,.86);backdrop-filter:blur(7px);-webkit-backdrop-filter:blur(7px)}
      .balenzo-whats-new-card{position:relative;width:min(560px,100%);max-height:calc(100dvh - 28px);overflow-y:auto;overscroll-behavior:contain;padding:22px;border:1px solid #795027;border-radius:20px;background:linear-gradient(155deg,#142438,#091522 72%);color:#eef3f8;box-shadow:0 24px 80px #000b;font-family:inherit}
      .balenzo-whats-new-kicker{margin-bottom:8px;color:#efa15c;font-size:10px;font-weight:900;letter-spacing:.18em}
      .balenzo-whats-new-card h2{margin:0 28px 8px 0;color:#ffbd7d;font-size:clamp(21px,5vw,27px);line-height:1.15}
      .balenzo-whats-new-intro{margin:0 0 16px;color:#c0ccda;font-size:13px;line-height:1.5}
      .balenzo-whats-new-section{margin:12px 0;padding:13px;border:1px solid #30445a;border-radius:13px;background:#0b1928}
      .balenzo-whats-new-section h3{margin:0 0 8px;color:#ffc184;font-size:14px;line-height:1.35}
      .balenzo-whats-new-section p{margin:0;color:#c8d3df;font-size:12px;line-height:1.55}
      .balenzo-whats-new-section ul{display:grid;gap:11px;margin:0;padding:0;list-style:none}
      .balenzo-whats-new-section li{display:grid;gap:3px;color:#f0f3f7;font-size:12px;line-height:1.4}
      .balenzo-whats-new-section li span{color:#bac7d5;font-size:11px;line-height:1.45}
      .balenzo-whats-new-signoff{margin:15px 0;color:#c8d3df;font-size:12px;line-height:1.55}
      .balenzo-whats-new-signoff b{color:#efa15c}
      .balenzo-whats-new-close{position:absolute;top:13px;right:13px;width:34px;height:34px;border:1px solid #33495f;border-radius:50%;background:#102236;color:#c4cfda;font-size:22px;cursor:pointer}
      .balenzo-whats-new-done{display:block;width:100%;margin-top:12px;padding:13px;border:0;border-radius:11px;background:#e9a363;color:#101923;font-size:15px;font-weight:900;cursor:pointer}
      @media(max-width:480px){.balenzo-whats-new-card{padding:18px;border-radius:16px}.balenzo-whats-new-section{padding:11px}}
    `;
    document.head.append(style);
  }

  function showBalEnzoClubUpdate() {
    try { if (localStorage.getItem(STORAGE_KEY) === RELEASE_ID) return false; } catch {}
    if (document.getElementById('balenzo-whats-new')) return false;
    ensureStyles();
    const overlay = document.createElement('div');
    overlay.id = 'balenzo-whats-new';
    overlay.className = 'balenzo-whats-new-overlay';
    overlay.innerHTML = `
      <section class="balenzo-whats-new-card" role="dialog" aria-modal="true" aria-labelledby="balenzo-whats-new-title">
        <button class="balenzo-whats-new-close" type="button" aria-label="Sluiten">×</button>
        <div class="balenzo-whats-new-kicker">BAL ENZO CLUB APP</div>
        <h2 id="balenzo-whats-new-title">Eén app. Twee sporten. Eén club.</h2>
        <p class="balenzo-whats-new-intro">Bal Enzo brengt Pool en Darts samen in één vernieuwde Club App. Zo vind je voortaan alles op één centrale plek.</p>
        <section class="balenzo-whats-new-section">
          <h3>🔐 Samengevoegde app voor Darts &amp; Pool</h3>
          <p>Inloggen is voortaan verplicht. Spelers die al een login hadden voor Sparring Matches (Pool) of de Darts-app, kunnen gewoon hun bestaande login blijven gebruiken. Je hoeft geen nieuw account aan te maken.</p>
        </section>
        <section class="balenzo-whats-new-section">
          <h3>🎱 Nieuw en vernieuwd voor Pool</h3>
          <ul>
            <li><b>Privéberichten</b><span>Spreek eenvoudig af met andere spelers, wissel berichten uit en vind gemakkelijker tegenstanders. Vooral handig voor Break &amp; Play.</span></li>
            <li><b>Meer Nederlandse competities</b><span>Meerdere Nederlandse competitiereeksen zijn nu beschikbaar in de app.</span></li>
            <li><b>Vernieuwd tabblad Tornooien</b><span>Een bijgewerkt overzicht om tornooien in België en Nederland gemakkelijker terug te vinden.</span></li>
            <li><b>Bijgewerkte competitieoverzichten</b><span>De tabbladen Brabant / Antwerpen en Break &amp; Play kregen een update met een vernieuwd aanbod en aangepaste links.</span></li>
          </ul>
        </section>
        <p class="balenzo-whats-new-signoff">Veel plezier met de vernieuwde Bal Enzo Club App!<br><b>Bal Enzo Billiards &amp; Darts</b></p>
        <button class="balenzo-whats-new-done" type="button">Begrepen</button>
      </section>`;
    const previousOverflow = document.body.style.overflow;
    const onKey = event => { if (event.key === 'Escape' && overlay.isConnected) close(); };
    const close = () => {
      try { localStorage.setItem(STORAGE_KEY, RELEASE_ID); } catch {}
      overlay.remove();
      document.body.classList.remove('balenzo-whats-new-open');
      document.body.style.overflow = previousOverflow;
      document.removeEventListener('keydown', onKey);
    };
    overlay.querySelector('.balenzo-whats-new-close').addEventListener('click', close);
    overlay.querySelector('.balenzo-whats-new-done').addEventListener('click', close);
    overlay.addEventListener('click', event => { if (event.target === overlay) close(); });
    document.addEventListener('keydown', onKey);
    document.body.append(overlay);
    document.body.classList.add('balenzo-whats-new-open');
    document.body.style.overflow = 'hidden';
    overlay.querySelector('.balenzo-whats-new-done').focus({ preventScroll: true });
    return true;
  }
  window.showBalEnzoClubUpdate = showBalEnzoClubUpdate;
})();
