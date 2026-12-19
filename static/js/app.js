(() => {
  const audio = document.getElementById('audio-element');
  const songElement = document.getElementById('song-catalog');
  if (!audio || !songElement) return;

  let songs = JSON.parse(songElement.textContent || '[]');
  let playQueue = songs;
  let activeSongId = null;
  let searchTimer = null;
  let currentRequest = null;
  const byId = (id) => songs.find((song) => song.id === id);
  const $ = (selector) => document.querySelector(selector);

  const fmt = (value) => {
    if (!Number.isFinite(value) || value < 0) return '0:00';
    const seconds = Math.floor(value);
    return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`;
  };

  function toast(message, kind = 'info') {
    const region = $('#toast-region');
    if (!region) return;
    region.innerHTML = '';
    const item = document.createElement('div');
    item.className = `toast toast-${kind}`;
    item.textContent = message;
    region.append(item);
    window.setTimeout(() => item.remove(), 4000);
  }

  function refreshQueue(doc) {
    const node = doc.querySelector('#song-catalog');
    if (node) {
      try { songs = JSON.parse(node.textContent || '[]'); } catch { /* Keep the current queue. */ }
    }
  }

  function refreshChrome(doc) {
    const nextSidebar = doc.querySelector('.sidebar');
    if (nextSidebar) $('.sidebar').replaceWith(nextSidebar);
    const nextMobileNav = doc.querySelector('.mobile-nav');
    if (nextMobileNav) $('.mobile-nav').replaceWith(nextMobileNav);
    const nextTopAvatar = doc.querySelector('.top-avatar, .topbar .button-small');
    const oldTopAvatar = $('.top-avatar, .topbar .button-small');
    if (nextTopAvatar && oldTopAvatar) oldTopAvatar.replaceWith(nextTopAvatar);
    document.body.dataset.authenticated = doc.body.dataset.authenticated || '0';
    refreshQueue(doc);
    const heart = $('#player-favorite');
    if (heart && activeSongId) {
      const cardButton = document.querySelector(`[data-favorite-form][action$="/${activeSongId}/alternar"] button`);
      if (cardButton) { heart.setAttribute('aria-pressed', cardButton.getAttribute('aria-pressed')); heart.textContent = cardButton.getAttribute('aria-pressed') === 'true' ? '♥' : '♡'; }
      else if (document.body.dataset.authenticated !== '1') { heart.setAttribute('aria-pressed', 'false'); heart.textContent = '♡'; }
    }
  }

  function refreshTrackButtons() {
    const index = playQueue.findIndex((song) => song.id === activeSongId);
    $('#previous-track').disabled = index <= 0;
    $('#next-track').disabled = index < 0 || index >= playQueue.length - 1;
  }

  async function navigate(url, push = true) {
    const target = new URL(url, window.location.href);
    if (target.origin !== window.location.origin) return;
    if (currentRequest) currentRequest.abort();
    const requestController = new AbortController();
    currentRequest = requestController;
    try {
      const response = await fetch(target.href, { headers: { 'X-Ritmo-Navigation': '1' }, signal: requestController.signal });
      if (!response.ok) throw new Error('No se pudo cargar la página.');
      const html = await response.text();
      const doc = new DOMParser().parseFromString(html, 'text/html');
      const page = doc.querySelector('#page-content');
      if (!page) throw new Error('Respuesta no válida.');
      $('#page-content').replaceWith(page);
      $('#toast-region').replaceWith(doc.querySelector('#toast-region'));
      refreshChrome(doc);
      document.title = doc.title;
      const input = $('#search-input');
      if (input) input.value = target.searchParams.get('q') || '';
      if (push) history.pushState({}, '', target.pathname + target.search + target.hash);
      else history.replaceState({}, '', target.pathname + target.search + target.hash);
      $('#page-content').focus({ preventScroll: true });
      window.scrollTo({ top: 0, behavior: 'smooth' });
      $('.sidebar')?.classList.remove('sidebar-open');
    } catch (error) {
      if (error.name !== 'AbortError') window.location.assign(target.href);
    } finally {
      if (currentRequest === requestController) currentRequest = null;
    }
  }

  async function startSong(song, autoplay = true, queue = null) {
    if (!song) return;
    if (queue && queue.length) playQueue = queue;
    else if (!playQueue.some((entry) => entry.id === song.id)) playQueue = songs;
    activeSongId = song.id;
    audio.src = song.audio_url;
    audio.load();
    $('#player-title').textContent = song.title;
    $('#player-artist').textContent = song.artist;
    const cover = $('#player-cover');
    cover.className = `cover cover-small ${song.cover_style || 'cover-violet'}`;
    cover.innerHTML = '<span>♫</span>';
    $('#duration-time').textContent = fmt(song.duration_seconds);
    $('#elapsed-time').textContent = '0:00';
    $('#seek-bar').value = '0';
    ['#play-toggle', '#previous-track', '#next-track', '#seek-bar', '#mute-toggle'].forEach((id) => { $(id).disabled = false; });
    refreshTrackButtons();
    const playerHeart = $('#player-favorite');
    if (playerHeart) playerHeart.disabled = false;
    const songCard = document.querySelector(`[data-song-card] [data-play-song="${song.id}"]`)?.closest('[data-song-card]');
    const favorite = songCard?.querySelector('[data-favorite-form] button');
    if (playerHeart && favorite) playerHeart.setAttribute('aria-pressed', favorite.getAttribute('aria-pressed'));
    $('#play-toggle').textContent = 'Ⅱ';
    $('#play-toggle').setAttribute('aria-label', 'Pausar');
    if (autoplay) {
      try { await audio.play(); }
      catch { $('#play-toggle').textContent = '▶'; $('#play-toggle').setAttribute('aria-label', 'Reproducir'); toast('Toca reproducir para iniciar el audio.', 'info'); }
    }
  }

  function togglePlayback() {
    if (!activeSongId) {
      if (songs.length) startSong(songs[0]);
      return;
    }
    if (audio.paused) {
      audio.play().catch(() => toast('Este audio no se pudo iniciar. Prueba otra canción.', 'error'));
    } else audio.pause();
  }

  audio.addEventListener('play', () => { $('#play-toggle').textContent = 'Ⅱ'; $('#play-toggle').setAttribute('aria-label', 'Pausar'); });
  audio.addEventListener('pause', () => { $('#play-toggle').textContent = '▶'; $('#play-toggle').setAttribute('aria-label', 'Reproducir'); });
  audio.addEventListener('timeupdate', () => {
    $('#elapsed-time').textContent = fmt(audio.currentTime);
    if (Number.isFinite(audio.duration) && audio.duration > 0) $('#seek-bar').value = String(Math.round(audio.currentTime / audio.duration * 1000));
  });
  audio.addEventListener('loadedmetadata', () => { $('#duration-time').textContent = fmt(audio.duration); $('#seek-bar').disabled = !Number.isFinite(audio.duration); });
  audio.addEventListener('ended', () => { $('#play-toggle').textContent = '▶'; $('#play-toggle').setAttribute('aria-label', 'Reproducir'); });
  audio.addEventListener('error', () => { if (activeSongId) toast('No pudimos reproducir esta canción. Prueba otra pista.', 'error'); });

  $('#play-toggle').addEventListener('click', togglePlayback);
  $('#previous-track').addEventListener('click', () => {
    const index = playQueue.findIndex((song) => song.id === activeSongId);
    if (index > 0) startSong(playQueue[index - 1], true, playQueue);
  });
  $('#next-track').addEventListener('click', () => {
    const index = playQueue.findIndex((song) => song.id === activeSongId);
    if (index >= 0 && index < playQueue.length - 1) startSong(playQueue[index + 1], true, playQueue);
  });
  $('#seek-bar').addEventListener('input', (event) => {
    if (Number.isFinite(audio.duration)) audio.currentTime = Number(event.target.value) / 1000 * audio.duration;
  });
  $('#volume-bar').addEventListener('input', (event) => { audio.volume = Number(event.target.value); if (audio.volume > 0) audio.muted = false; });
  audio.volume = 0.8;
  $('#mute-toggle').addEventListener('click', () => { audio.muted = !audio.muted; $('#mute-toggle').setAttribute('aria-label', audio.muted ? 'Activar sonido' : 'Silenciar'); $('#mute-toggle').classList.toggle('is-muted', audio.muted); });

  document.addEventListener('click', async (event) => {
    const playButton = event.target.closest('[data-play-song]');
    if (playButton) {
      event.preventDefault();
      const grid = playButton.closest('[data-song-grid]');
      const queue = grid ? [...grid.querySelectorAll('[data-play-song]')].map((button) => byId(button.dataset.playSong)).filter(Boolean) : null;
      startSong(byId(playButton.dataset.playSong), true, queue);
      return;
    }
    const playFirst = event.target.closest('[data-play-first]');
    if (playFirst) {
      const firstId = document.querySelector('[data-song-card] [data-play-song]')?.dataset.playSong;
      const grid = playFirst.closest('section')?.querySelector('[data-song-grid]');
      const queue = grid ? [...grid.querySelectorAll('[data-play-song]')].map((button) => byId(button.dataset.playSong)).filter(Boolean) : null;
      if (firstId) startSong(byId(firstId), true, queue);
      return;
    }
    const link = event.target.closest('a[data-nav]');
    if (link && !event.metaKey && !event.ctrlKey && !event.shiftKey && !event.altKey && link.target !== '_blank') {
      const url = new URL(link.href, window.location.href);
      if (url.origin === window.location.origin && !url.hash) { event.preventDefault(); navigate(url.href); }
      else if (url.origin === window.location.origin && url.hash && url.pathname === window.location.pathname) { event.preventDefault(); document.querySelector(url.hash)?.scrollIntoView({ behavior: 'smooth' }); }
    }
    if (event.target.closest('#clear-search')) { event.preventDefault(); $('#search-input').value = ''; navigate('/buscar', false); }
  });

  document.addEventListener('submit', async (event) => {
    const form = event.target.closest('[data-favorite-form]');
    if (form) {
      event.preventDefault();
      const button = form.querySelector('button');
      button.disabled = true;
      try {
        const response = await fetch(form.action, { method: 'POST', body: new FormData(form), headers: { 'X-Ritmo-Async': '1' } });
        if (response.status === 401) { const result = await response.json(); navigate(result.login_url); return; }
        const result = await response.json();
        if (!result.ok) throw new Error();
        document.querySelectorAll(`[data-favorite-form]`).forEach((candidate) => {
          if (candidate.action.endsWith(`/${result.song_id}/alternar`)) {
            const candidateButton = candidate.querySelector('button');
            candidateButton.setAttribute('aria-pressed', String(result.saved));
            candidateButton.classList.toggle('is-saved', result.saved);
            candidateButton.innerHTML = `${result.saved ? '♥' : '♡'} Favorito`;
            candidateButton.setAttribute('aria-label', `${result.saved ? 'Quitar de' : 'Añadir a'} favoritos`);
          }
        });
        const heart = $('#player-favorite');
        if (heart && activeSongId === result.song_id) { heart.setAttribute('aria-pressed', String(result.saved)); heart.textContent = result.saved ? '♥' : '♡'; }
      } catch { toast('No se pudo actualizar favoritos.', 'error'); }
      finally { button.disabled = false; }
      return;
    }
    const asyncForm = event.target.closest('[data-async-form]');
    if (!asyncForm) return;
    event.preventDefault();
    if (asyncForm.dataset.confirm && !window.confirm(asyncForm.dataset.confirm)) return;
    const submitter = event.submitter;
    if (submitter) submitter.disabled = true;
    try {
      const body = submitter ? new FormData(asyncForm, submitter) : new FormData(asyncForm);
      const response = await fetch(asyncForm.action, { method: 'POST', body, headers: { 'X-Ritmo-Async': '1' } });
      const html = await response.text();
      const doc = new DOMParser().parseFromString(html, 'text/html');
      const page = doc.querySelector('#page-content');
      if (page) {
        $('#page-content').replaceWith(page);
        $('#toast-region').replaceWith(doc.querySelector('#toast-region'));
        document.title = doc.title;
        refreshChrome(doc);
        const finalUrl = new URL(response.url);
        history.pushState({}, '', finalUrl.pathname + finalUrl.search);
      }
    } catch { toast('No se pudo guardar el cambio. Revisa tu conexión e inténtalo de nuevo.', 'error'); }
    finally { if (submitter) submitter.disabled = false; }
  });

  $('#global-search').addEventListener('submit', (event) => { event.preventDefault(); navigate(`/buscar?q=${encodeURIComponent($('#search-input').value.trim())}`); });
  $('#search-input').addEventListener('input', () => {
    window.clearTimeout(searchTimer);
    searchTimer = window.setTimeout(() => navigate(`/buscar?q=${encodeURIComponent($('#search-input').value.trim())}`, false), 220);
  });
  $('#search-input').addEventListener('keydown', (event) => { if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') { event.preventDefault(); $('#search-input').focus(); } });
  $('#nav-back').addEventListener('click', () => history.back());
  $('#nav-forward').addEventListener('click', () => history.forward());
  $('#menu-toggle').addEventListener('click', () => $('.sidebar').classList.toggle('sidebar-open'));
  window.addEventListener('popstate', () => navigate(location.href, false));

  const playerFavorite = $('#player-favorite');
  if (playerFavorite) playerFavorite.addEventListener('click', async () => {
    if (!activeSongId) return;
    const form = document.querySelector(`[data-favorite-form][action$="/${activeSongId}/alternar"]`);
    if (form) form.requestSubmit();
    else if (document.body.dataset.authenticated !== '1') navigate('/iniciar-sesion');
  });

  if ('serviceWorker' in navigator && (location.protocol === 'https:' || location.hostname === 'localhost' || location.hostname === '127.0.0.1')) navigator.serviceWorker.register('/sw.js').catch(() => {});
})();
