// Ролики на «Из роликов» и на страницах инструментов.
// Серия лежит в <template data-from="…"> и появляется, когда вышла. Видео грузится только по нажатию на обложку.
(function () {
  'use strict';
  document.querySelectorAll('template[data-from]').forEach(function (t) {
    if (Date.parse(t.getAttribute('data-from')) <= Date.now()) t.replaceWith(t.content);
  });
  var empty = document.getElementById('roliki-pusto');
  if (empty && document.querySelector('.rolik')) empty.remove();
  // серий много: сверху список, чтобы человек из ролика сразу нашёл свою
  var all = document.querySelectorAll('.rolik');
  if (all.length > 2) {
    var nav = document.createElement('nav');
    nav.className = 'rolik-nav'; nav.setAttribute('aria-label', 'Серии');
    all.forEach(function (s) {
      var a = document.createElement('a'), n = document.createElement('span');
      a.href = '#' + s.id; n.textContent = s.id.replace('seriya-', '');
      a.append(n, s.querySelector('.rolik-name').textContent.replace(/^Ролик «|»$/g, ''));
      nav.appendChild(a);
    });
    all[0].before(nav);
  }
  document.addEventListener('click', function (e) {
    var a = e.target.closest('.rolik-play');
    if (!a || e.ctrlKey || e.metaKey || e.shiftKey) return;
    e.preventDefault();
    var v = document.createElement('video');
    v.src = a.href; v.poster = a.querySelector('img').src;
    v.controls = true; v.playsInline = true;
    document.querySelectorAll('.rolik-video video').forEach(function (x) { x.pause(); });
    a.replaceWith(v); v.focus();
    var p = v.play(); if (p) p.catch(function () {});
  });
  // ссылка вида #seriya-2: карточка появилась после разбора страницы, докручиваем сами
  var target = location.hash && document.getElementById(location.hash.slice(1));
  if (target) target.scrollIntoView();
})();
