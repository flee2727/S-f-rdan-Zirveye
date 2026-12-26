const frame = document.getElementById('game');
const status = document.getElementById('status');
const statusText = document.getElementById('status-text');
const retryWrap = document.getElementById('retry-wrap');
const retry = document.getElementById('retry');
let timeout;
let observer;

function stopWaiting() {
  clearTimeout(timeout);
  observer?.disconnect();
}

function fail() {
  stopWaiting();
  statusText.hidden = true;
  retryWrap.hidden = false;
  retry.focus();
}

function load() {
  stopWaiting();
  status.hidden = false;
  statusText.hidden = false;
  retryWrap.hidden = true;
  frame.src = new URL('./game/index.html', document.baseURI).href;
  timeout = setTimeout(fail, 45000);
}

frame.addEventListener('load', () => {
  const doc = frame.contentDocument;
  const loading = doc?.getElementById('loading');
  const progress = doc?.getElementById('progress');
  if (!loading || !progress) {
    if (doc?.URL !== 'about:blank') fail();
    return;
  }
  const update = () => {
    if (loading.hidden) {
      stopWaiting();
      status.hidden = true;
    } else if (progress.hidden) {
      fail();
    }
  };
  observer?.disconnect();
  observer = new MutationObserver(update);
  observer.observe(loading, { attributes: true, subtree: true, attributeFilter: ['hidden'] });
  update();
});

retry.addEventListener('click', load);
load();
