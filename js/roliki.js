// Ролики на «Из роликов» и на страницах инструментов.
// Серия лежит в <template data-from="…"> и появляется, когда вышла. Видео грузится только по нажатию на обложку.
(function () {
  'use strict';
  document.querySelectorAll('template[data-from]').forEach(function (t) {
    if (Date.parse(t.getAttribute('data-from')) <= Date.now()) t.replaceWith(t.content);
  });
  var empty = document.getElementById('roliki-pusto');
  if (empty && document.querySelector('.rolik')) empty.remove();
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
