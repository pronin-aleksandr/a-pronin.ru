// Поиск по базе знаний a-pronin.ru. Работает целиком в браузере: индекс /js/poisk-index.json собирает tools/build-pages.ps1.
// Правила отсечения окончаний лежат в самом индексе (stem), чтобы сборка и браузер резали слова одинаково.
(function () {
  'use strict';
  var form = document.querySelector('form.poisk[data-live]');
  if (!form || !window.fetch) return;
  var input = form.querySelector('input'), out = document.getElementById('poisk-out'), rest = document.getElementById('poisk-rest');
  var MAX = 12, idx = null, loading = null, showAll = false;

  function norm(s) { return s.toLowerCase().replace(/ё/g, 'е').replace(/&/g, ''); }
  function words(s) { return norm(s).match(/[a-zа-я0-9]+/g) || []; }
  function stem(w) {
    if (/^[а-я]+$/.test(w)) idx.stem.forEach(function (re) { w = w.replace(re, '$1'); });
    return w;
  }
  function stems(s) { return words(s).map(stem); }

  // расстояние с учётом перестановки соседних букв; больше max считать незачем
  function dist(a, b, max) {
    if (Math.abs(a.length - b.length) > max) return max + 1;
    var pp, p = [], c, i, j;
    for (j = 0; j <= b.length; j++) p[j] = j;
    for (i = 1; i <= a.length; i++) {
      c = [i]; var low = i;
      for (j = 1; j <= b.length; j++) {
        c[j] = Math.min(p[j] + 1, c[j - 1] + 1, p[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
        if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) c[j] = Math.min(c[j], pp[j - 2] + 1);
        if (c[j] < low) low = c[j];
      }
      if (low > max) return max + 1;
      pp = p; p = c;
    }
    return p[b.length];
  }

  // английская раскладка вместо русской: rjexbyu → коучинг
  var EN = "`qwertyuiop[]asdfghjkl;'zxcvbnm,.", RU = 'ёйцукенгшщзхъфывапролджэячсмитьбю';
  function layout(s) {
    return s.toLowerCase().split('').map(function (ch) { var k = EN.indexOf(ch); return k < 0 ? ch : RU[k]; }).join('');
  }

  // словарь: основа → { номер страницы: вес }
  function prepare(raw) {
    var now = Date.now(), v = Object.create(null);
    idx = { stem: raw.stem.map(function (r) { return new RegExp(r); }), pages: raw.pages, topics: raw.topics };
    function add(st, p, w) { var e = v[st] || (v[st] = {}); if (!(e[p] >= w)) e[p] = w; }
    raw.pages.forEach(function (p, i) {
      p.off = p.f && Date.parse(p.f) > now;
      if (p.off) return;
      stems(p.d).forEach(function (s) { add(s, i, 3); });
      if (p.k) stems(p.k).forEach(function (s) { add(s, i, 9); });
      if (p.s != null) stems(raw.topics[p.s]).forEach(function (s) { add(s, i, 3); });
      var ts = stems(p.t); // чем короче заголовок, тем точнее попадание
      ts.forEach(function (s) { add(s, i, 8 + 8 / ts.length); });
    });
    [[raw.heads, 2.5], [raw.body, 1]].forEach(function (part) {
      part[0].split(';').forEach(function (rec) {
        var k = rec.indexOf(':'), st = rec.slice(0, k), id = 0;
        rec.slice(k + 1).split(',').forEach(function (d) { id += parseInt(d, 36); if (!raw.pages[id].off) add(st, id, part[1]); });
      });
    });
    idx.vocab = v; idx.list = Object.keys(v);
    idx.stop = {}; words(raw.stop).forEach(function (w) { idx.stop[w] = 1; });
    idx.syn = raw.syn.map(function (g) { return g.map(function (x) { return stems(x); }); });
  }

  // одна основа из запроса → { страница: балл }
  function lookup(st, fuzzy) {
    var res = {}, found = false;
    function merge(term, q) {
      var e = idx.vocab[term], n = Object.keys(e).length, idf = 0.5 + Math.log(idx.pages.length / n);
      for (var p in e) { var s = e[p] * q * idf; if (!(res[p] >= s)) res[p] = s; }
      found = true;
    }
    idx.list.forEach(function (t) {
      if (t === st) merge(t, 1);
      else if (st.length >= 3 && t.indexOf(st) === 0) merge(t, t.length - st.length <= 2 ? 0.8 : 0.5);
      else if (t.length >= 5 && st.indexOf(t) === 0 && st.length - t.length <= 2) merge(t, 0.7);
    });
    if (!found && fuzzy && st.length >= 4) {
      var max = st.length >= 7 ? 2 : 1, best = max + 1, near = [];
      idx.list.forEach(function (t) {
        // слово могло быть недописано: сравниваем и с началом более длинного
        var d = dist(st, t, max);
        if (t.length > st.length + 1 && st.length >= 5) d = Math.min(d, dist(st, t.slice(0, st.length), max) + 0.5);
        if (d < best) { best = d; near = []; }
        if (d === best && d <= max) near.push(t);
      });
      near.forEach(function (t) { merge(t, 0.6 / (1 + best * 0.3)); });
    }
    return found ? res : null;
  }

  function both(list) { // страницы, где есть все слова выражения
    var r = null;
    list.forEach(function (st) {
      var x = lookup(st, false) || {}, n = {};
      for (var p in x) if (!r || r[p]) n[p] = (r ? r[p] : 0) + x[p];
      r = n;
    });
    for (var p in r) r[p] /= list.length;
    return r || {};
  }

  function search(q) {
    var ws = words(q), st = ws.filter(function (w) { return !idx.stop[w]; }).map(stem), score = {}, hit = {};
    if (!st.length) st = ws.map(stem);
    if (!st.length) return [];
    // запрос делим на части: выражения из списка синонимов и отдельные слова
    var parts = [], used = {};
    idx.syn.forEach(function (g) {
      g.forEach(function (ph) {
        for (var i = 0; i + ph.length <= st.length; i++) {
          if (ph.every(function (s, k) { return st[i + k] === s && !used[i + k]; })) {
            ph.forEach(function (s, k) { used[i + k] = 1; });
            parts.push({ w: ph, alt: g.filter(function (x) { return x !== ph; }) });
          }
        }
      });
    });
    st.forEach(function (s, i) { if (!used[i]) parts.push({ w: [s], alt: [] }); });
    var weight = 0;
    parts.forEach(function (part) {
      var r = part.w.length > 1 ? both(part.w) : lookup(part.w[0], !part.alt.length) || {};
      part.alt.forEach(function (a) {
        var x = both(a);
        for (var p in x) if (!(r[p] >= x[p] * 0.5)) r[p] = x[p] * 0.5;
      });
      weight += part.w.length;
      for (var p in r) { score[p] = (score[p] || 0) + r[p] * part.w.length; hit[p] = (hit[p] || 0) + part.w.length; }
    });
    var ids = Object.keys(score), top = 0;
    ids.forEach(function (p) { if (hit[p] > top) top = hit[p]; });
    ids = ids.filter(function (p) { return hit[p] === top; });
    ids.sort(function (a, b) { return score[b] - score[a] || a - b; });
    var best = ids.length ? score[ids[0]] : 0;
    // хвост из страниц, где слово лишь мелькнуло, не показываем
    var list = ids.filter(function (p) { return score[p] >= best * 0.12; }).map(function (p) { return idx.pages[p]; });
    list.partial = top < weight;
    return list;
  }

  function el(tag, cls, text) { var e = document.createElement(tag); if (cls) e.className = cls; if (text) e.textContent = text; return e; }
  function plural(n, a, b, c) { var t = n % 100, o = n % 10; return t > 10 && t < 15 ? c : o === 1 ? a : o > 1 && o < 5 ? b : c; }

  function render() {
    var q = input.value.trim();
    var url = location.pathname + (q ? '?q=' + encodeURIComponent(q) : '');
    if (url !== location.pathname + location.search) history.replaceState(null, '', url);
    form.classList.toggle('busy', !!q);
    out.textContent = '';
    if (!words(q).length) { rest.hidden = false; return; }
    if (!idx) return;
    var list = search(q);
    // не та раскладка: пробуем, только если как есть ничего не нашлось
    if (!list.length && /[a-z]/i.test(q)) list = search(layout(q));
    rest.hidden = list.length > 0;
    if (!list.length) {
      out.appendChild(el('p', 'poisk-count', 'По запросу «' + q + '» ничего не нашлось. Попробуйте одно слово или выберите тему ниже.'));
      return;
    }
    out.appendChild(el('p', 'poisk-count', list.partial ? 'Страницы со всеми словами нет. Похожее:' : plural(list.length, 'Нашлась ', 'Нашлись ', 'Нашлось ') + list.length + plural(list.length, ' страница', ' страницы', ' страниц')));
    (showAll ? list : list.slice(0, MAX)).forEach(function (p) {
      var a = el('a', 'poisk-item');
      a.href = p.u;
      a.appendChild(el('span', 'poisk-topic', p.s != null ? idx.topics[p.s] : p.g));
      a.appendChild(el('span', 'poisk-title', p.t));
      a.appendChild(el('span', 'poisk-desc', p.d));
      out.appendChild(a);
    });
    if (!showAll && list.length > MAX) {
      var b = el('button', 'poisk-more', 'Показать ещё ' + (list.length - MAX));
      b.type = 'button';
      b.onclick = function () { showAll = true; render(); };
      out.appendChild(b);
    }
  }

  function load() {
    if (!loading) loading = fetch(form.getAttribute('data-index')).then(function (r) {
      if (!r.ok) throw new Error(r.status);
      return r.json();
    }).then(function (raw) { prepare(raw); render(); }).catch(function () {
      loading = null;
      if (words(input.value).length) out.textContent = 'Поиск не загрузился. Проверьте связь или выберите тему ниже.';
    });
    return loading;
  }

  var timer;
  input.addEventListener('input', function () {
    showAll = false; clearTimeout(timer);
    timer = setTimeout(function () { if (idx) render(); else load(); }, 120);
  });
  form.addEventListener('submit', function (e) { e.preventDefault(); input.blur(); if (idx) render(); else load(); });
  form.addEventListener('click', function (e) {
    var b = e.target.closest('[data-q]');
    if (!b) return;
    e.preventDefault(); showAll = false; input.value = b.getAttribute('data-q');
    if (idx) render(); else load();
  });
  // на телефоне поднимаем поле к верху экрана, чтобы результаты не закрыла клавиатура
  input.addEventListener('focus', function () { if (window.innerWidth <= 700) form.scrollIntoView(); });
  var q = new URLSearchParams(location.search).get('q');
  if (q) input.value = q;
  if (location.hash === '#poisk') input.focus();
  window.addEventListener('hashchange', function () { if (location.hash === '#poisk') input.focus(); });
  load();
})();
