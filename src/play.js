const frame = document.getElementById('game');
const status = document.getElementById('status');
const statusText = document.getElementById('status-text');
const retryWrap = document.getElementById('retry-wrap');
const retry = document.getElementById('retry');

let loaded = false;
let timer = null;

function load() {
  loaded = false;
  status.hidden = false;
  statusText.hidden = false;
  retryWrap.hidden = true;
  statusText.textContent = 'Oyun yükleniyor…';
  frame.src = new URL('./game/index.html', document.baseURI).href;
  clearTimeout(timer);
  timer = setTimeout(() => {
    if (!loaded) {
      statusText.hidden = true;
      retryWrap.hidden = false;
    }
  }, 45000);
}

frame.addEventListener('load', () => {
  loaded = true;
  clearTimeout(timer);
  status.hidden = true;
});

retry.addEventListener('click', load);
load();