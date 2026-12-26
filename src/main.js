import './style.css';
import features from './data/features.json';
import roadmap from './data/roadmap.json';
import gallery from './data/gallery.json';

const screenshots = import.meta.glob(
  '../docs/screenshots/{v2-setup,v2-dashboard,management,management_vehicles,street,driving}.png',
  { eager: true, query: '?url', import: 'default' },
);
const screenshotUrl = (item) => screenshots[`../${item.src}`];


const STATUS = {
  considering: ['Değerlendiriliyor', 's-considering'],
  planned: ['Planlandı', 's-planned'],
  progress: ['Devam ediyor', 's-progress'],
  done: ['Tamamlandı', 's-done'],
};

// Features
const featureList = document.getElementById('feature-list');
if (featureList) {
  featureList.innerHTML = features
    .map((f) => `<article class="card"><h3>${f.title}</h3><p>${f.text}</p></article>`)
    .join('');
}

// Roadmap board with filters
const board = document.getElementById('board');
const filterBtns = document.querySelectorAll('[data-filter-status]');
const areaSelect = document.getElementById('area-filter');
let statusFilter = 'all';

function renderBoard() {
  if (!board) return;
  const area = areaSelect ? areaSelect.value : 'all';
  const items = roadmap.filter(
    (r) => (statusFilter === 'all' || r.status === statusFilter) && (area === 'all' || r.area === area),
  );
  board.innerHTML = items.length
    ? items.map((r) => {
        const [label, cls] = STATUS[r.status];
        return `<article class="card"><span class="status-badge ${cls}">${label}</span><h3 style="margin-top:12px">${r.title}</h3><p>${r.text}</p><span class="tag">${r.area}</span></article>`;
      }).join('')
    : '<p>Bu filtreyle eşleşen madde yok.</p>';
}

filterBtns.forEach((btn) => {
  btn.addEventListener('click', () => {
    statusFilter = btn.dataset.filterStatus;
    filterBtns.forEach((b) => b.setAttribute('aria-pressed', String(b === btn)));
    renderBoard();
  });
});
areaSelect?.addEventListener('change', renderBoard);
renderBoard();

// Gallery + lightbox
const grid = document.getElementById('gallery-grid');
const lb = document.getElementById('lightbox');
let current = 0;
let lastShot = null;
if (grid) {
  grid.innerHTML = gallery
    .map((g, i) => `<figure style="margin:0"><button type="button" class="shot" data-i="${i}" aria-label="${g.alt} - büyüt"><img src="${screenshotUrl(g)}" alt="${g.alt}" loading="lazy"><span class="shot-caption"><span>${g.caption}</span>${g.era === 'previous3d' ? '<span class="tag prev">Önceki 3D sürüm</span>' : ''}</span></button></figure>`)
    .join('');
  grid.querySelectorAll('.shot').forEach((b) => b.addEventListener('click', () => open(Number(b.dataset.i))));
}

function show(i) {
  current = (i + gallery.length) % gallery.length;
  const g = gallery[current];
  lb.querySelector('img').src = screenshotUrl(g);
  lb.querySelector('img').alt = g.alt;
  lb.querySelector('.lb-caption').textContent = `${g.caption}${g.era === 'previous3d' ? ' · Önceki 3D sürüm' : ''}`;
}
function open(i) {
  lastShot = document.activeElement;
  show(i);
  lb.classList.add('open');
  lb.setAttribute('aria-hidden', 'false');
  lb.querySelector('.lb-close').focus();
}
function close() {
  lb.classList.remove('open');
  lb.setAttribute('aria-hidden', 'true');
  lastShot?.focus();
}
if (lb) {
  lb.querySelector('.lb-close').addEventListener('click', close);
  lb.querySelector('.lb-prev').addEventListener('click', () => show(current - 1));
  lb.querySelector('.lb-next').addEventListener('click', () => show(current + 1));
  lb.addEventListener('click', (e) => { if (e.target === lb) close(); });
  let sx = null;
  lb.addEventListener('touchstart', (e) => { sx = e.touches[0].clientX; }, { passive: true });
  lb.addEventListener('touchend', (e) => {
    if (sx === null) return;
    const dx = e.changedTouches[0].clientX - sx;
    if (Math.abs(dx) > 40) show(current + (dx < 0 ? 1 : -1));
    sx = null;
  });
  document.addEventListener('keydown', (e) => {
    if (!lb.classList.contains('open')) return;
    if (e.key === 'Escape') close();
    if (e.key === 'ArrowLeft') show(current - 1);
    if (e.key === 'ArrowRight') show(current + 1);
  });
}

// Mobile nav
const toggle = document.querySelector('.nav-toggle');
const links = document.querySelector('.nav-links');
if (toggle && links) {
  toggle.addEventListener('click', () => {
    const open = links.classList.toggle('open');
    toggle.setAttribute('aria-expanded', String(open));
  });
}
