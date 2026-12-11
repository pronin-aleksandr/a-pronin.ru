// След за курсором для a-pronin.ru.
// Консалтинг: схема процесса (старт-сообщение, этапы проекта обучения, решения-шлюзы, конец).
// Дроны: плавная трасса из фишек, ворота-арки и FPV-дрон, который летит за курсором с отставанием.
// Рисует только на пустом поле: над текстом, карточками и ссылками следа нет, дрон там ныряет под текст.
// Только на устройствах с мышью; при «уменьшить движение» выключен. Рисует, только пока есть след.
(function () {
  'use strict';

  // ---------- настройки ----------
  var CELL = 14;         // шаг сетки, px
  var TURN = 3;          // через сколько клеток вбок путь поворачивает
  var LIFE = 1300;       // мс, сколько живёт клетка следа
  var PAUSE = 500;       // мс без движения — следующий след с нуля
  var JUMP = 40;         // клеток: дальний скачок — тоже новый след
  var TASK_EVERY = 13;   // клеток прямого участка без поворота, после которых появляется «задача»
  // цикл проекта обучения; \n — перенос строки в плашке
  var TASKS = ['Запрос\nзаказчика', 'Диагностика\nкомпетенций', 'Анализ\nразрывов', 'Дизайн\nпрограммы', 'Пилот', 'Масштабирование', 'Оценка\nэффекта'];
  // над этими элементами след не рисуется целиком
  var SKIP = 'a,button,img,video,iframe,input,textarea,select,label,svg,nav,.c-nav,.d-nav,.back-btn,.mobile-bnav,.scan-modal-overlay,[class*=card],[onclick]';
  var range = document.createRange();

  var THEMES = {
    consulting: { line: '200,168,75', node: '#0f1b2d', label: '#c8a84b', labelBg: 'rgba(15,27,45,.92)',
                  font: '600 11px Inter, system-ui, sans-serif', width: 1.5, glow: 0 },
    drone:      { line: '255,85,0', node: '#111118', label: '#ff5500', labelBg: 'rgba(17,17,24,.9)',
                  font: '700 11px "JetBrains Mono", Consolas, ui-monospace, monospace', width: 2, glow: 10 }
  };
  var theme = 'consulting';

  // профиль берём из открытой страницы сайта: консалтинг или дроны; на заставке эффекта нет
  function currentTheme() {
    var s = document.querySelector('.page-section.active');
    if (!s) return null;
    return /drone/.test(s.id) ? 'drone' : 'consulting';
  }

  // ---------- где эффект не нужен ----------
  var fine = window.matchMedia && matchMedia('(hover: hover) and (pointer: fine)').matches;
  var calm = window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (!fine || calm) {
    return;
  }

  // ---------- холст ----------
  var cv = document.createElement('canvas');
  cv.className = 'trail';
  cv.setAttribute('aria-hidden', 'true');
  cv.style.cssText = 'position:fixed;left:0;top:0;z-index:50;pointer-events:none;';
  document.body.appendChild(cv);
  var ctx = cv.getContext('2d');
  var W = 0, H = 0, DPR = 1;
  function fit() {
    W = document.documentElement.clientWidth; H = window.innerHeight;
    DPR = Math.min(2, window.devicePixelRatio || 1);
    cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR);
    cv.style.width = W + 'px'; cv.style.height = H + 'px';
  }
  fit();
  window.addEventListener('resize', fit);
  // при прокрутке след привязан к экрану, а не к странице — начинаем заново
  window.addEventListener('scroll', function () { trails = []; resetDrone(); }, { passive: true });

  // ---------- след ----------
  // trail = { pts: [{c, r, t, turn}], axis: 'h'|'v'|null, last: время, start: время, turns: n }
  var trails = [];
  var running = false;

  // курсор над буквами? Берём текстовый узел под точкой и проверяем, попадает ли точка в его строки
  function overText(x, y) {
    var node = null;
    if (document.caretRangeFromPoint) { var cr = document.caretRangeFromPoint(x, y); node = cr && cr.startContainer; }
    else if (document.caretPositionFromPoint) { var cp = document.caretPositionFromPoint(x, y); node = cp && cp.offsetNode; }
    if (!node || node.nodeType !== 3 || !node.textContent.trim()) return false;
    range.selectNodeContents(node);
    var rects = range.getClientRects(), pad = 6;
    for (var i = 0; i < rects.length; i++) {
      var q = rects[i];
      if (x > q.left - pad && x < q.right + pad && y > q.top - pad && y < q.bottom + pad) return true;
    }
    return false;
  }

  function isFree(x, y) {
    if (x < 2 || y < 2 || x > W - 2 || y > H - 2) return false;
    var el = document.elementFromPoint(x, y);
    if (!el || el === cv || el.closest(SKIP)) return false;
    return !overText(x, y);
  }
  // плашке этапа нужно место: проверяем углы и середины сторон прямоугольника ~110×40
  function boxFree(x, y) {
    var dx = 56, dy = 20;
    var probe = [[0, 0], [-dx, -dy], [dx, -dy], [-dx, dy], [dx, dy], [0, -dy], [0, dy], [-dx, 0], [dx, 0]];
    for (var i = 0; i < probe.length; i++) if (!isFree(x + probe[i][0], y + probe[i][1])) return false;
    return true;
  }

  function push(tr, c, r, now, turn) {
    // клетка над текстом, карточкой или ссылкой: линию не рисуем, после неё будет разрыв
    if (tr.pts.length && !isFree(c * CELL + CELL / 2, r * CELL + CELL / 2)) { tr.gapNext = true; tr.skipped = { c: c, r: r }; return; }
    var pt = { c: c, r: r, t: now, turn: !!turn, task: null, gap: !!tr.gapNext };
    tr.gapNext = false; tr.skipped = null;
    tr.pts.push(pt);
    tr.total = (tr.total || 0) + 1;
    // каждые TASK_EVERY клеток прямого участка — «задача» (для нотации процессов)
    tr.run = (tr.run || 0) + 1;
    if (tr.total > 2 && tr.run >= TASK_EVERY && boxFree(c * CELL + CELL / 2, r * CELL + CELL / 2)) {
      tr.run = 0;
      pt.task = TASKS[(tr.tasks || 0) % TASKS.length];
      tr.tasks = (tr.tasks || 0) + 1;
    }
  }

  function markTurn(tr) {
    if (tr.skipped || !tr.pts.length) return; // поворот пришёлся на текст — шлюз не ставим
    var p = tr.pts[tr.pts.length - 1];
    p.turn = true; tr.turns++; tr.run = 0;
    // задача вплотную к шлюзу не нужна: убираем, если стоит ближе 5 клеток
    for (var i = Math.max(0, tr.pts.length - 6); i < tr.pts.length; i++) {
      if (tr.pts[i].task) { tr.pts[i].task = null; tr.tasks--; }
    }
  }

  function walk(tr, toC, toR, now) {
    // идём по клеткам по одной оси, поворот — только после ухода вбок на TURN клеток
    var p = tr.skipped || tr.pts[tr.pts.length - 1];
    var dc = toC - p.c, dr = toR - p.r;
    if (!dc && !dr) return;
    if (!tr.axis) tr.axis = Math.abs(dc) >= Math.abs(dr) ? 'h' : 'v';
    var side = tr.axis === 'h' ? dr : dc;
    var c = p.c, r = p.r;
    if (Math.abs(side) >= TURN) {
      // дотянуть по своей оси, повернуть, дойти до курсора
      if (tr.axis === 'h') {
        while (c !== toC) { c += Math.sign(toC - c); push(tr, c, r, now); }
        markTurn(tr);
        while (r !== toR) { r += Math.sign(toR - r); push(tr, c, r, now); }
        tr.axis = 'v';
      } else {
        while (r !== toR) { r += Math.sign(toR - r); push(tr, c, r, now); }
        markTurn(tr);
        while (c !== toC) { c += Math.sign(toC - c); push(tr, c, r, now); }
        tr.axis = 'h';
      }
    } else {
      // мелкое смещение вбок игнорируем: тянем только по своей оси
      if (tr.axis === 'h') { while (c !== toC) { c += Math.sign(toC - c); push(tr, c, r, now); } }
      else { while (r !== toR) { r += Math.sign(toR - r); push(tr, c, r, now); } }
    }
    if (tr.pts.length > 400) tr.pts.splice(0, tr.pts.length - 400);
  }

  window.addEventListener('mousemove', function (e) {
    var now = performance.now();
    var th = currentTheme();
    if (!th) { var t0 = trails[trails.length - 1]; if (t0) t0.closed = true; return; }
    if (th !== theme) { theme = th; trails = []; resetDrone(); }
    if (theme === 'drone') { droneMove(e.clientX, e.clientY, now); if (!running) { running = true; prev = now; requestAnimationFrame(frame); } return; }
    var c = Math.floor(e.clientX / CELL), r = Math.floor(e.clientY / CELL);
    var tr = trails[trails.length - 1];
    var last = tr && tr.pts[tr.pts.length - 1];
    if ((!tr || tr.closed || now - tr.last > PAUSE) && !isFree(e.clientX, e.clientY)) return; // новый след над текстом не начинаем
    if (!tr || tr.closed || now - tr.last > PAUSE || Math.abs(c - last.c) + Math.abs(r - last.r) > JUMP) {
      tr = { pts: [], axis: null, last: now, start: now, turns: 0, closed: false };
      push(tr, c, r, now);
      tr.pts[0].start = true;
      trails.push(tr);
      if (trails.length > 6) trails.shift();
    } else {
      walk(tr, c, r, now);
      tr.last = now;
    }
    if (!running) { running = true; prev = now; requestAnimationFrame(frame); }
  }, { passive: true });

  document.addEventListener('mouseleave', function () {
    var tr = trails[trails.length - 1]; if (tr) tr.closed = true;
  });

  // ---------- отрисовка ----------
  function cx(p) { return p.c * CELL + CELL / 2; }
  function cy(p) { return p.r * CELL + CELL / 2; }

  function label(text, x, y, th) {
    ctx.font = th.font;
    var w = ctx.measureText(text).width + 12;
    var lx = Math.min(x + 12, W - w - 4), ly = Math.max(y - 26, 4);
    ctx.fillStyle = th.labelBg;
    ctx.fillRect(lx, ly, w, 18);
    ctx.fillStyle = th.label;
    ctx.textBaseline = 'middle';
    ctx.fillText(text, lx + 6, ly + 9.5);
  }

  function fmtLap(ms) {
    var s = ms / 1000;
    return '0:' + (s < 10 ? '0' : '') + s.toFixed(1);
  }

  function fade(p, now) { return Math.max(0, 1 - (now - p.t) / LIFE); }
  function gold(a) { return 'rgba(200,168,75,' + a.toFixed(3) + ')'; }
  var SHAPE_FILL = '251,248,241';   // светлая заливка фигур нотации
  var SHAPE_INK = '15,27,45';       // тёмно-синий текст в задачах

  // ---- консалтинг: нотация процессов (старт, задачи, шлюзы, поток, конец) ----
  function drawProcess(tr, now, th, isHead) {
    var pts = tr.pts;
    // старт — тонкий кружок, пока первая клетка следа не погасла
    if (pts[0].start) {
      var a0 = fade(pts[0], now);
      ctx.beginPath(); ctx.arc(cx(pts[0]), cy(pts[0]), 9, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(' + SHAPE_FILL + ',' + a0.toFixed(3) + ')'; ctx.fill();
      ctx.strokeStyle = gold(a0); ctx.lineWidth = 1.5; ctx.stroke();
      // конверт внутри: старт по сообщению — «запрос заказчика»
      var sx = cx(pts[0]), sy = cy(pts[0]);
      ctx.strokeRect(sx - 4, sy - 3, 8, 6);
      ctx.beginPath(); ctx.moveTo(sx - 4, sy - 3); ctx.lineTo(sx, sy); ctx.lineTo(sx + 4, sy - 3);
      ctx.lineWidth = 1; ctx.stroke();
    }
    for (var j = 0; j < pts.length; j++) {
      var p = pts[j], a = fade(p, now), x = cx(p), y = cy(p);
      if (p.turn) {
        // шлюз — ромб с «×»
        var d = 9;
        ctx.beginPath(); ctx.moveTo(x, y - d); ctx.lineTo(x + d, y); ctx.lineTo(x, y + d); ctx.lineTo(x - d, y); ctx.closePath();
        ctx.fillStyle = 'rgba(' + SHAPE_FILL + ',' + a.toFixed(3) + ')'; ctx.fill();
        ctx.strokeStyle = gold(a); ctx.lineWidth = 1.5; ctx.stroke();
        ctx.beginPath(); ctx.moveTo(x - 3, y - 3); ctx.lineTo(x + 3, y + 3); ctx.moveTo(x + 3, y - 3); ctx.lineTo(x - 3, y + 3);
        ctx.lineWidth = 1.2; ctx.stroke();
      } else if (p.task) {
        // задача — прямоугольник со скруглёнными углами и подписью
        ctx.font = '500 10.5px Inter, system-ui, sans-serif';
        var lines = p.task.split('\n'), lw = 0;
        for (var q = 0; q < lines.length; q++) lw = Math.max(lw, ctx.measureText(lines[q]).width);
        var w = Math.max(84, lw + 18), hgt = lines.length > 1 ? 36 : 26;
        // стрелка потока, входящая в задачу
        if (j > 0) {
          var pv = pts[j - 1], dx = Math.sign(p.c - pv.c), dy = Math.sign(p.r - pv.r);
          var tx = x - dx * w / 2, ty = y - dy * hgt / 2;
          ctx.save(); ctx.translate(tx, ty); ctx.rotate(Math.atan2(dy, dx));
          ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(-7, -4); ctx.lineTo(-7, 4); ctx.closePath();
          ctx.fillStyle = gold(a); ctx.fill(); ctx.restore();
        }
        roundRect(x - w / 2, y - hgt / 2, w, hgt, 6);
        ctx.fillStyle = 'rgba(' + SHAPE_FILL + ',' + a.toFixed(3) + ')'; ctx.fill();
        ctx.strokeStyle = gold(a); ctx.lineWidth = 1.3; ctx.stroke();
        ctx.fillStyle = 'rgba(' + SHAPE_INK + ',' + a.toFixed(3) + ')';
        ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
        for (var q2 = 0; q2 < lines.length; q2++) ctx.fillText(lines[q2], x, y + 0.5 + (q2 - (lines.length - 1) / 2) * 13);
        ctx.textAlign = 'left';
      }
    }
    var h = pts[pts.length - 1];
    if (pts.length > 1 && isHead) {
      var pr = pts[pts.length - 2], hx = cx(h), hy = cy(h);
      if (now - tr.last > 250) {
        // мышь остановилась — конечное событие (жирный кружок)
        ctx.beginPath(); ctx.arc(hx, hy, 7, 0, Math.PI * 2);
        ctx.fillStyle = 'rgb(' + SHAPE_FILL + ')'; ctx.fill();
        ctx.strokeStyle = gold(1); ctx.lineWidth = 3; ctx.stroke();
      } else {
        // в движении — стрелка потока
        var ang = Math.atan2(hy - cy(pr), hx - cx(pr));
        ctx.save(); ctx.translate(hx, hy); ctx.rotate(ang);
        ctx.beginPath(); ctx.moveTo(4, 0); ctx.lineTo(-6, -5); ctx.lineTo(-6, 5); ctx.closePath();
        ctx.fillStyle = gold(1); ctx.fill(); ctx.restore();
      }
    }
    if (isHead) {
      var stage = tr.tasks ? ((tr.tasks - 1) % TASKS.length) + 1 : 1;
      label('ЭТАП ' + stage + ' ИЗ ' + TASKS.length + ' · РЕШЕНИЙ ' + tr.turns, cx(h), cy(h), th);
    }
  }

  function roundRect(x, y, w, h, r) {
    ctx.beginPath();
    ctx.moveTo(x + r, y); ctx.lineTo(x + w - r, y); ctx.quadraticCurveTo(x + w, y, x + w, y + r);
    ctx.lineTo(x + w, y + h - r); ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
    ctx.lineTo(x + r, y + h); ctx.quadraticCurveTo(x, y + h, x, y + h - r);
    ctx.lineTo(x, y + r); ctx.quadraticCurveTo(x, y, x + r, y); ctx.closePath();
  }

  // ---- дроны: трасса из фишек, ворота и дрон ----
  var LAG = 220;          // мс, на сколько дрон отстаёт от курсора
  var STEP = 6;           // px, минимальный шаг записи трассы
  var MARK = 26;          // px между фишками трассы
  var GS = 0.62;          // масштаб ворот
  var DS = 0.78;          // масштаб дрона (около 50 px от винта до винта)
  var DLIFE = 1600;       // мс, сколько видна фишка
  var GATE_LIFE = 2600;   // мс, сколько стоят ворота
  var GATE_EVERY = 320;   // px трассы между воротами
  var DPAUSE = 600;       // мс без движения — новая трасса
  var ORANGE = '255,85,0';
  var dpts = [];        // путь курсора: {x, y, t} — по нему летит дрон
  var marks = [];      // фишки трассы: {x, y, t}, только на пустом поле
  var sinceMark = 0;
  var gates = [];      // ворота: {x, y, ang, t, passed}
  var sinceGate = 0;   // px трассы после последних ворот
  var lapStart = 0, gatesTotal = 0, lastMove = 0;
  var drone = { x: -100, y: -100, ang: 0, vis: 0, spin: 0 };
  function resetDrone() { dpts = []; marks = []; gates = []; drone.vis = 0; }

  function areaFree(x, y, probes) {
    for (var i = 0; i < probes.length; i++) if (!isFree(x + probes[i][0], y + probes[i][1])) return false;
    return true;
  }
  var DRONE_PROBES = [[0, 0], [-16, -16], [16, -16], [-16, 16], [16, 16]];
  var GATE_PROBES = [[0, 0], [-22, -40], [22, -40], [-22, 8], [22, 8], [0, -40], [-22, -16], [22, -16]];

  function droneMove(x, y, now) {
    var last = dpts[dpts.length - 1];
    if (!last || now - lastMove > DPAUSE) {
      // новая трасса: дрон появляется в точке курсора
      lapStart = now; gatesTotal = 0; sinceGate = GATE_EVERY * 0.5; sinceMark = MARK;
      if (drone.vis < 0.05) { drone.x = x; drone.y = y; }
      dpts.push({ x: x, y: y, t: now });
    } else {
      var d = Math.hypot(x - last.x, y - last.y);
      if (d < STEP) return;
      dpts.push({ x: x, y: y, t: now });
      sinceGate += d; sinceMark += d;
      if (sinceMark >= MARK && isFree(x, y)) { sinceMark = 0; marks.push({ x: x, y: y, t: now }); }
      if (sinceGate >= GATE_EVERY && dpts.length > 4 && areaFree(x, y, GATE_PROBES)) {
        sinceGate = 0;
        var a = dpts[dpts.length - 4];
        gates.push({ x: x, y: y, ang: Math.atan2(y - a.y, x - a.x), t: now, passed: false });
        gatesTotal++;
        if (gates.length > 8) gates.shift();
      }
    }
    lastMove = now;
  }

  // ---------- геометрия ----------
  // точка трассы в момент времени t (линейно между записанными точками)
  function sampleAt(t) {
    if (!dpts.length) return null;
    if (t <= dpts[0].t) return dpts[0];
    for (var i = dpts.length - 1; i > 0; i--) {
      if (dpts[i - 1].t <= t) {
        var a = dpts[i - 1], b = dpts[i], k = (t - a.t) / Math.max(1, b.t - a.t);
        k = Math.min(1, Math.max(0, k));
        return { x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k };
      }
    }
    return dpts[dpts.length - 1];
  }

  // трасса из фишек: низкие белые конусы-тарелки, вид сверху
  function drawTrail(now) {
    for (var i = 0; i < marks.length; i++) {
      var m = marks[i], al = Math.max(0, 1 - (now - m.t) / DLIFE);
      if (al <= 0.01) continue;
      var pop = Math.min(1, (now - m.t) / 140);          // фишка «ставится» с лёгким появлением
      var r = 3.2 + 0.8 * pop;
      ctx.globalAlpha = al;
      ctx.fillStyle = 'rgba(0,0,0,.45)';
      ctx.beginPath(); ctx.ellipse(m.x + 1.5, m.y + 2, r + 0.5, r * 0.8, 0, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = '#f4f4f6';
      ctx.beginPath(); ctx.arc(m.x, m.y, r, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = '#c9c9d0';
      ctx.beginPath(); ctx.arc(m.x, m.y, r * 0.5, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = '#7d7d88';
      ctx.beginPath(); ctx.arc(m.x, m.y, r * 0.22, 0, Math.PI * 2); ctx.fill();
    }
    ctx.globalAlpha = 1;
  }
  // ---------- ворота-арка: две стойки и баннер сверху, трасса проходит через проём ----------
  function drawGate(g, now) {
    var age = now - g.t;
    var al = Math.max(0, 1 - age / GATE_LIFE);
    if (al <= 0) return;
    var grow = Math.min(1, age / 260);                 // ворота «вырастают» снизу
    var e = 1 - Math.pow(1 - grow, 3);
    var flash = g.passed ? Math.max(0, 1 - (now - g.passedAt) / 600) : 0;
    ctx.save();
    ctx.globalAlpha = al;
    ctx.translate(g.x, g.y + 12);                      // низ стоек чуть ниже трассы
    ctx.scale(GS, GS * e);
    var half = 30, postW = 9, postH = 52, bannerH = 15;
    // тень на земле
    ctx.fillStyle = 'rgba(0,0,0,.35)';
    ctx.beginPath(); ctx.ellipse(0, 2, half + 10, 4, 0, 0, Math.PI * 2); ctx.fill();
    // стойки: белые, с клетчатой полосой
    [-half - postW, half].forEach(function (x0) {
      ctx.fillStyle = '#f1f1f4';
      ctx.fillRect(x0, -postH, postW, postH);
      for (var k = 0; k < 4; k++) for (var m = 0; m < 2; m++) {
        if ((k + m) % 2) continue;
        ctx.fillStyle = '#16161c';
        ctx.fillRect(x0 + m * 4.5, -20 + k * 4.5, 4.5, 4.5);
      }
      ctx.fillStyle = 'rgb(' + ORANGE + ')';
      ctx.fillRect(x0 + 2, -postH + 22, postW - 4, 12);
    });
    // баннер сверху
    var by = -postH - bannerH + 2;
    ctx.fillStyle = flash ? 'rgb(' + ORANGE + ')' : '#1f2f7a';
    ctx.fillRect(-half - postW - 3, by, (half + postW) * 2 + 6, bannerH);
    for (var c = 0; c < 6; c++) for (var r = 0; r < 3; r++) {
      ctx.fillStyle = (c + r) % 2 ? '#ffffff' : '#0e0e14';
      ctx.fillRect(-half + c * 4, by + 2 + r * 3.7, 4, 3.7);
    }
    ctx.fillStyle = 'rgba(255,255,255,.9)';
    ctx.fillRect(-half + 30, by + 5, 26, 2);
    ctx.fillRect(-half + 30, by + 9, 18, 2);
    ctx.restore();
  }
  // ---------- дрон (вид сверху): X-рама, 4 мотора, трёхлопастные пропеллеры ----------
  function drawDrone(d) {
    var S = DS;
    ctx.save();
    ctx.globalAlpha = d.vis;
    ctx.translate(d.x, d.y);
    // тень
    ctx.fillStyle = 'rgba(0,0,0,.35)';
    ctx.beginPath(); ctx.ellipse(4, 6, 22 * DS, 18 * DS, d.ang, 0, Math.PI * 2); ctx.fill();
    ctx.rotate(d.ang + Math.PI / 2);   // нос дрона — вверх по направлению полёта
    ctx.scale(S, S);
    var arm = 21;
    var motors = [[-arm, -arm * 0.95], [arm, -arm * 0.95], [-arm, arm * 0.95], [arm, arm * 0.95]];
    // лучи рамы — карбон
    ctx.lineCap = 'round';
    motors.forEach(function (m) {
      ctx.strokeStyle = '#3b3b46'; ctx.lineWidth = 6;
      ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(m[0], m[1]); ctx.stroke();
      ctx.strokeStyle = '#6a6a78'; ctx.lineWidth = 1;
      ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(m[0], m[1]); ctx.stroke();
    });
    // корпус
    ctx.fillStyle = '#1c1c22';
    roundRect(-7, -15, 14, 30, 4); ctx.fill();
    ctx.strokeStyle = '#3a3a44'; ctx.lineWidth = 1; ctx.stroke();
    // карбоновая штриховка
    ctx.save(); roundRect(-7, -15, 14, 30, 4); ctx.clip();
    ctx.strokeStyle = 'rgba(255,255,255,.07)';
    for (var k = -30; k < 30; k += 3) { ctx.beginPath(); ctx.moveTo(-8, k); ctx.lineTo(8, k + 8); ctx.stroke(); }
    ctx.restore();
    // камера спереди и провод аккумулятора сзади
    ctx.fillStyle = '#0d0d10'; roundRect(-5, -20, 10, 7, 2); ctx.fill();
    ctx.fillStyle = 'rgb(' + ORANGE + ')'; ctx.beginPath(); ctx.arc(0, -18, 2, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = '#e8a23a'; ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(0, 15); ctx.quadraticCurveTo(2, 20, 0, 24); ctx.stroke();
    // моторы и пропеллеры
    motors.forEach(function (m, idx) {
      var dir = (idx === 0 || idx === 3) ? 1 : -1;  // соседние винты крутятся в разные стороны
      ctx.save(); ctx.translate(m[0], m[1]);
      // размытый диск вращения
      ctx.fillStyle = 'rgba(210,210,225,.13)';
      ctx.beginPath(); ctx.arc(0, 0, 15, 0, Math.PI * 2); ctx.fill();
      // три лопасти
      ctx.rotate(d.spin * dir + idx);
      for (var b = 0; b < 3; b++) {
        ctx.rotate(Math.PI * 2 / 3);
        ctx.fillStyle = 'rgba(185,185,200,.6)';
        ctx.beginPath();
        ctx.moveTo(0, -1.5);
        ctx.quadraticCurveTo(8, -4.5, 15, -1);
        ctx.quadraticCurveTo(9, 1.5, 0, 1.5);
        ctx.closePath(); ctx.fill();
      }
      ctx.restore();
      // мотор
      ctx.fillStyle = '#26262d'; ctx.beginPath(); ctx.arc(m[0], m[1], 4.5, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = 'rgb(' + ORANGE + ')'; ctx.lineWidth = 1.2; ctx.stroke();
      ctx.fillStyle = '#bbb'; ctx.beginPath(); ctx.arc(m[0], m[1], 1.3, 0, Math.PI * 2); ctx.fill();
    });
    ctx.restore();
  }

  function osd(now) {
    var s = (now - lapStart) / 1000;
    var text = 'LAP 0:' + (s < 10 ? '0' : '') + s.toFixed(1) + ' · GATES ' + gatesTotal;
    ctx.font = '700 11px "JetBrains Mono", Consolas, ui-monospace, monospace';
    var w = ctx.measureText(text).width + 12;
    var x = Math.min(drone.x + 30, W - w - 4), y = Math.max(drone.y - 40, 4);
    ctx.globalAlpha = drone.vis;
    ctx.fillStyle = 'rgba(17,17,24,.9)'; ctx.fillRect(x, y, w, 18);
    ctx.fillStyle = 'rgb(' + ORANGE + ')'; ctx.textBaseline = 'middle'; ctx.fillText(text, x + 6, y + 9.5);
    ctx.globalAlpha = 1;
  }

  // угол поворачиваем плавно и по короткой дуге
  function turnTo(a, b, k) {
    var d = Math.atan2(Math.sin(b - a), Math.cos(b - a));
    return a + d * k;
  }

  function droneFrame(now, dt) {

    while (dpts.length > 1 && now - dpts[0].t > DLIFE) dpts.shift();
    while (marks.length && now - marks[0].t > DLIFE) marks.shift();
    gates = gates.filter(function (g) { return now - g.t < GATE_LIFE; });

    // дрон летит в точку трассы, где курсор был LAG мс назад
    var target = sampleAt(now - LAG);
    var moving = now - lastMove < DPAUSE;
    if (target) {
      var dx = target.x - drone.x, dy = target.y - drone.y, dist = Math.hypot(dx, dy);
      var k = 1 - Math.pow(0.001, dt / 1000 * 4);   // плавное догоняние, не зависит от частоты кадров
      drone.x += dx * k; drone.y += dy * k;
      if (dist > 0.8) drone.ang = turnTo(drone.ang, Math.atan2(dy, dx), Math.min(1, dt / 90));
    }
    // над текстом и карточками дрон «ныряет»: прячется и выныривает на пустом поле
    var show = (moving || dist > 2) && areaFree(drone.x, drone.y, DRONE_PROBES);
    drone.vis += (show ? 1 - drone.vis : -drone.vis) * Math.min(1, dt / 120);
    drone.spin += dt * 0.09;

    // пролёт через ворота
    gates.forEach(function (g) {
      if (!g.passed && Math.hypot(drone.x - g.x, drone.y - g.y) < 14) { g.passed = true; g.passedAt = now; }
    });

    drawTrail(now);
    gates.forEach(function (g) { drawGate(g, now); });
    if (drone.vis > 0.01) { drawDrone(drone); osd(now); }

    return dpts.length > 1 || marks.length || gates.length || drone.vis > 0.01 || moving;
  }
  var prev = 0;
  function frame(now) {
    var th = THEMES[theme];
    var dt = Math.min(50, now - prev); prev = now;
    ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
    ctx.clearRect(0, 0, W, H);
    var alive = false;
    if (theme === 'drone') {
      alive = droneFrame(now, dt);
      if (alive) requestAnimationFrame(frame);
      else { ctx.clearRect(0, 0, W, H); running = false; }
      return;
    }

    for (var i = 0; i < trails.length; i++) {
      var tr = trails[i];
      // отбрасываем погасшие клетки
      while (tr.pts.length && now - tr.pts[0].t > LIFE) tr.pts.shift();
      if (!tr.pts.length) continue;
      alive = true;

      ctx.lineCap = 'butt';
      // у дронов под линией — широкое полупрозрачное «свечение»
      var passes = th.glow ? [[th.width * 4, 0.18], [th.width, 1]] : [[th.width, 1]];
      for (var ps = 0; ps < passes.length; ps++) {
        ctx.lineWidth = passes[ps][0];
        for (var k = 1; k < tr.pts.length; k++) {
          var a = tr.pts[k - 1], b = tr.pts[k];
          if (b.gap) continue;
          var al = Math.max(0, 1 - (now - b.t) / LIFE) * passes[ps][1];
          ctx.strokeStyle = 'rgba(' + th.line + ',' + al.toFixed(3) + ')';
          ctx.beginPath(); ctx.moveTo(cx(a), cy(a)); ctx.lineTo(cx(b), cy(b)); ctx.stroke();
        }
      }

      var isHead = i === trails.length - 1 && !tr.closed && now - tr.last < PAUSE + 200;
      drawProcess(tr, now, th, isHead);
    }

    trails = trails.filter(function (t) { return t.pts.length; });
    if (alive) requestAnimationFrame(frame);
    else { ctx.clearRect(0, 0, W, H); running = false; }
  }
})();
