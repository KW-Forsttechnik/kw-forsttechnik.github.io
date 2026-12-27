// Nur auf der öffentlichen Startseite laden. Konfiguration per data-project und data-key.
// Ausschließlich einen öffentlichen Supabase-Publishable-Key verwenden.
(() => {
  const { project, key } = document.currentScript.dataset;
  if (location.origin !== 'https://kw-forsttechnik.github.io' ||
      !['/', '/index.html'].includes(location.pathname) ||
      window.top !== window || navigator.globalPrivacyControl ||
      navigator.doNotTrack === '1' ||
      !/^[a-z0-9]{20}$/.test(project || '') ||
      !/^sb_publishable_[A-Za-z0-9_-]+$/.test(key || '')) return;

  function countView() {
    if (document.visibilityState !== 'visible' || document.prerendering) return;
    document.removeEventListener('visibilitychange', countView);
    document.removeEventListener('prerenderingchange', countView);
    fetch('https://' + project + '.supabase.co/rest/v1/rpc/kw_aufruf', {
      method: 'POST',
      headers: { apikey: key, 'Content-Type': 'application/json' },
      body: '{}',
      credentials: 'omit',
      referrerPolicy: 'no-referrer',
      redirect: 'error',
      keepalive: true
    }).catch(() => {
      // Bei Netzfehlern keine Wiederholung, damit Aufrufe nicht doppelt zählen.
    });
  }

  document.addEventListener('visibilitychange', countView);
  document.addEventListener('prerenderingchange', countView);
  countView();
})();
