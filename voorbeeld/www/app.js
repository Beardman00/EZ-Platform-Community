(function () {
  'use strict';

  var TZ = 'Europe/Amsterdam';
  var MAX_LEEFTIJD = 150; // seconden
  var INTERVAL = 30000;
  var KEYS = ['ha', 'dns', 'platform'];
  var TEKST = { ok: 'In orde', bad: 'Storing', unk: 'Onbekend' };
  var TOTAAL = { ok: 'Alles in orde', bad: 'Storing gemeld', unk: 'Status onbekend' };

  function $(id) { return document.getElementById(id); }
  function zet(el, tekst) { if (el && el.textContent !== tekst) el.textContent = tekst; }

  var fTijd = new Intl.DateTimeFormat('nl-NL', { timeZone: TZ, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' });
  var fDatum = new Intl.DateTimeFormat('nl-NL', { timeZone: TZ, weekday: 'long', day: 'numeric', month: 'long' });

  function tik() {
    var nu = new Date();
    var t = fTijd.format(nu);
    var uur = parseInt(t, 10);
    zet($('klok'), t);
    zet($('datum'), fDatum.format(nu));
    zet($('groet'), uur < 6 ? 'Goedenacht' : uur < 12 ? 'Goedemorgen' : uur < 18 ? 'Goedemiddag' : 'Goedenavond');
  }

  // Alleen een verse, geldige meting mag groen of rood tonen; al het andere is onbekend.
  function toon(d) {
    var vers = !!d && typeof d === 'object' && typeof d.at === 'number' && isFinite(d.at) &&
      Math.abs(Date.now() / 1000 - d.at) <= MAX_LEEFTIJD;
    var totaal = 'ok';
    KEYS.forEach(function (k) {
      var s = !vers ? 'unk' : d[k] === true ? 'ok' : d[k] === false ? 'bad' : 'unk';
      var li = $('s-' + k);
      if (li) {
        li.dataset.s = s;
        zet(li.querySelector('.st'), TEKST[s]);
      }
      if (s === 'bad') totaal = 'bad';
      else if (s === 'unk' && totaal !== 'bad') totaal = 'unk';
    });
    var kop = $('totaal');
    if (kop) { kop.dataset.s = totaal; zet(kop, TOTAAL[totaal]); }
    zet($('gemeten'), vers
      ? 'Laatste meting om ' + fTijd.format(new Date(d.at * 1000)) + '.'
      : 'Geen recente meting. Zonder verse meting tonen we ‘onbekend’.');
  }

  var bezig = false;
  function haal() {
    if (bezig) return;
    bezig = true;
    var ctl = new AbortController();
    var timer = setTimeout(function () { ctl.abort(); }, 8000);
    fetch('status.json', { cache: 'no-store', credentials: 'omit', signal: ctl.signal })
      .then(function (r) {
        if (!r.ok) throw new Error('status ' + r.status);
        return r.json();
      })
      .then(toon)
      .catch(function () { toon(null); })
      .then(function () { clearTimeout(timer); bezig = false; });
  }

  tik();
  setInterval(tik, 5000);
  haal();
  setInterval(haal, INTERVAL);
  document.addEventListener('visibilitychange', function () {
    if (!document.hidden) { tik(); haal(); }
  });
})();
