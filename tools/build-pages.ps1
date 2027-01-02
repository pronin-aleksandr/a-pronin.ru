# Сборка страниц a-pronin.ru из одного исходника _src/site.html.
#
# Сайт — семь основных адресов и раздел «База знаний» (/consulting/baza/, статьи из _src/baza/*.md) (так поисковики видят консалтинг и дроны как разные страницы):
#   /                    заставка
#   /consulting/         профиль: консалтинг в обучении        /consulting/news/  /consulting/events/
#   /drone/              профиль: гонки дронов                 /drone/news/       /drone/events/
#
# Правки вёрстки, текстов и скриптов делаются ТОЛЬКО в _src/site.html, потом запускается этот скрипт:
#   powershell -ExecutionPolicy Bypass -File tools/build-pages.ps1
# Готовые index.html руками не править: следующая сборка их перезапишет.
#
# Устройство исходника:
#   <!--@HEAD-->                  сюда подставляются title, description, Open Graph, canonical и Schema.org (таблица $pages ниже);
#   <!--@region ИМЯ--> ... <!--@end-->  блок попадает только на страницу ИМЯ (home, consulting, news-consulting, ...).
# Картинки лежат в /img/, сканы документов — в /docs/scans/, новости и мероприятия грузятся из /data/*.json.

param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
$u8 = New-Object System.Text.UTF8Encoding($false)
$site = 'https://a-pronin.ru'
$src = [IO.File]::ReadAllText((Join-Path $Root '_src/site.html'), $u8).Replace("`r`n", "`n")

function Img-Of([string]$cls) {
  $m = [regex]::Match($src, '<img [^>]*class="' + $cls + '"[^>]*src="(/img/[^"]+)"')
  if (-not $m.Success) { $m = [regex]::Match($src, '<img [^>]*src="(/img/[^"]+)"[^>]*class="' + $cls + '"') }
  if ($m.Success) { return $site + $m.Groups[1].Value } else { return '' }
}
# картинки превью 1200×630 для соцсетей (делает tools/make-images.ps1)
$imgHome = "$site/img/og-home.jpg"
$imgC = "$site/img/og-consulting.jpg"
$imgD = "$site/img/og-drone.jpg"

# Яндекс Метрика: номер счётчика. Пусто — код не вставляется.
$metrikaId = '115024594'
$metrika = @"
<script type="text/javascript">
(function(m,e,t,r,i,k,a){m[i]=m[i]||function(){(m[i].a=m[i].a||[]).push(arguments)};
m[i].l=1*new Date();
for (var j = 0; j < document.scripts.length; j++) {if (document.scripts[j].src === r) { return; }}
k=e.createElement(t),a=e.getElementsByTagName(t)[0],k.async=1,k.src=r,a.parentNode.insertBefore(k,a)})
(window, document, "script", "https://mc.yandex.ru/metrika/tag.js", "ym");
ym(COUNTER_ID, "init", { clickmap: true, trackLinks: true, accurateTrackBounce: true, webvisor: true });
</script>
<noscript><div><img src="https://mc.yandex.ru/watch/COUNTER_ID" style="position:absolute; left:-9999px;" alt="" /></div></noscript>
"@

$pages = [ordered]@{
  'home' = @{
    path = '/'; out = 'index.html'; img = $imgHome; type = 'WebPage'; crumbs = @()
    title = 'Александр Пронин — консалтинг в корпоративном обучении и гонки дронов'
    metaDesc = 'Александр Пронин: развитие руководителей, стратегические сессии и корпоративное обучение. Спортивный директор Федерации гонок дронов СПб, FPV-пилот.'
    desc  = 'Александр Пронин: консалтинг в корпоративном обучении и развитии персонала (T&D, L&D), руководитель практики BITOBE. Спортивный директор Федерации гонок дронов Санкт-Петербурга, FPV-пилот Starwij.'
    keys  = 'Александр Пронин, корпоративное обучение, развитие персонала, T&D, L&D, консалтинг, BITOBE, гонки дронов, FPV, ФГД СПб, Санкт-Петербург'
  }
  'consulting' = @{
    path = '/consulting/'; out = 'consulting/index.html'; img = $imgC; type = 'ProfilePage'; crumbs = @(, @('Консалтинг', '/consulting/'))
    title = 'Консалтинг в корпоративном обучении, T&D и L&D — Александр Пронин'
    desc  = 'Консалтинг в корпоративном обучении: стратегия T&D и L&D, программы для руководителей, кадровый резерв, работа с HiPo, стратегические сессии.'
    keys  = 'консалтинг в обучении, корпоративное обучение, T&D консалтинг, L&D консалтинг, развитие персонала, обучение руководителей, управленческий резерв, HiPo, фасилитация, BITOBE, Александр Пронин'
  }
  'news-consulting' = @{
    path = '/consulting/news/'; out = 'consulting/news/index.html'; img = $imgC; type = 'CollectionPage'; crumbs = @(@('Консалтинг', '/consulting/'), @('Новости', '/consulting/news/'))
    title = 'Новости о корпоративном обучении и T&D консалтинге — Александр Пронин'
    desc  = 'Новости Александра Пронина о корпоративном обучении, развитии руководителей и L&D: выступления, проекты BITOBE, конкурсы и благодарности.'
    keys  = 'новости корпоративного обучения, T&D, L&D, развитие руководителей, BITOBE, Александр Пронин'
  }
  'events-consulting' = @{
    path = '/consulting/events/'; out = 'consulting/events/index.html'; img = $imgC; type = 'CollectionPage'; crumbs = @(@('Консалтинг', '/consulting/'), @('Мероприятия', '/consulting/events/'))
    title = 'Мероприятия по корпоративному обучению и развитию персонала'
    desc  = 'Форумы, конкурсы, стратегические сессии и лектории по корпоративному обучению и развитию персонала с участием Александра Пронина: предстоящие и прошедшие.'
    keys  = 'мероприятия корпоративное обучение, HR форум, стратегическая сессия, лекторий BITOBE, Александр Пронин'
  }
  'drone' = @{
    path = '/drone/'; out = 'drone/index.html'; img = $imgD; type = 'ProfilePage'; crumbs = @(, @('Гонки дронов', '/drone/'))
    title = 'Гонки дронов FPV в Санкт-Петербурге — Александр Пронин (Starwij)'
    desc  = 'Александр Пронин (Starwij) — спортивный директор и соучредитель Федерации гонок дронов Санкт-Петербурга, судья соревнований, FPV-пилот, капитан команды.'
    keys  = 'гонки дронов, FPV, гонки дронов Санкт-Петербург, ФГД СПб, Федерация гонок дронов Санкт-Петербурга, FPV пилот, Starwij, Александр Пронин'
  }
  'news-drone' = @{
    path = '/drone/news/'; out = 'drone/news/index.html'; img = $imgD; type = 'CollectionPage'; crumbs = @(@('Гонки дронов', '/drone/'), @('Новости', '/drone/news/'))
    title = 'Новости гонок дронов FPV в Санкт-Петербурге — Starwij, ФГД СПб'
    desc  = 'Новости гонок дронов и FPV-спорта: соревнования в Санкт-Петербурге и на Северо-Западе, результаты команды, жизнь Федерации гонок дронов Санкт-Петербурга.'
    keys  = 'новости гонки дронов, FPV новости, гонки дронов СПб, ФГД СПб, Starwij'
  }
  'events-drone' = @{
    path = '/drone/events/'; out = 'drone/events/index.html'; img = $imgD; type = 'CollectionPage'; crumbs = @(@('Гонки дронов', '/drone/'), @('Мероприятия', '/drone/events/'))
    title = 'Соревнования по гонкам дронов в Санкт-Петербурге: календарь'
    desc  = 'Соревнования по гонкам дронов в Санкт-Петербурге и регионах Северо-Запада: ближайшие старты и итоги прошедших.'
    keys  = 'соревнования гонки дронов, гонки дронов Санкт-Петербург, календарь соревнований FPV, ФГД СПб'
  }
}

function Esc([string]$t) { return $t.Replace('&', '&amp;').Replace('"', '&quot;').Replace('<', '&lt;') }
function JStr([string]$t) { return '"' + $t.Replace('\', '\\').Replace('"', '\"') + '"' }

# Person — общий для всех страниц
$personC = '"knowsAbout": ["Корпоративное обучение", "Развитие персонала", "T&D консалтинг", "L&D консалтинг", "Обучение руководителей", "Управленческий резерв", "HiPo", "Фасилитация"]'
$personD = '"knowsAbout": ["Гонки дронов", "FPV", "Судейство соревнований по гонкам дронов", "Организация спортивных соревнований"]'
# услуги и база знаний (p.kb): Person без BITOBE и без привязки к Петербургу; профиль, новости, мероприятия, главная и дроны — как было
$personKb = '"knowsAbout": ["Корпоративное обучение", "Развитие персонала", "T&D консалтинг", "L&D консалтинг", "Обучение руководителей", "Управленческий резерв", "HiPo", "Фасилитация", "Программы развития руководителей", "Стратегические сессии", "Оценка эффективности обучения", "Модерация деловых мероприятий"]'
$personBodyMain = @'
"description": "Эксперт по корпоративному обучению и развитию персонала (T&D, L&D), руководитель практики обучения и развития персонала в BITOBE. Спортивный директор и соучредитель Федерации гонок дронов Санкт-Петербурга, FPV-пилот (Starwij).",
      "jobTitle": ["Руководитель практики обучения и развития персонала BITOBE", "Спортивный директор Федерации гонок дронов Санкт-Петербурга"],
      "worksFor": [
        { "@type": "Organization", "name": "BITOBE", "url": "https://bitobe.ru" },
        { "@type": "SportsOrganization", "name": "Федерация гонок дронов Санкт-Петербурга", "url": "https://fgd.spb.ru" }
      ],
      "address": { "@type": "PostalAddress", "addressLocality": "Санкт-Петербург", "addressCountry": "RU" },
      "sameAs": ["https://companies.rbc.ru/experts/25902/aleksandr-pronin/", "https://bitobe.ru/komanda/pronin-aleksandr/", "https://vk.com/sansei4", "https://t.me/Pronin_A_S", "https://www.youtube.com/channel/UCJf9T-sZh_rYmAJoL2oz5uw", "https://rutube.ru/channel/25186757"]
'@.Trim().Replace("`r`n", "`n")
$personBodyKb = @'
"description": "Консультант по развитию руководителей и корпоративному обучению: программы развития руководителей, стратегические сессии, система обучения и оценка его эффективности, модерация деловых мероприятий. Работает с компаниями по всей России, очно и онлайн. Спортивный директор и соучредитель Федерации гонок дронов Санкт-Петербурга, FPV-пилот (Starwij).",
      "jobTitle": ["Консультант по развитию руководителей и корпоративному обучению", "Спортивный директор Федерации гонок дронов Санкт-Петербурга"],
      "worksFor": [
        { "@type": "SportsOrganization", "name": "Федерация гонок дронов Санкт-Петербурга", "url": "https://fgd.spb.ru" }
      ],
      "sameAs": ["https://companies.rbc.ru/experts/25902/aleksandr-pronin/", "https://vk.com/sansei4", "https://t.me/Pronin_A_S"]
'@.Trim().Replace("`r`n", "`n")
$personAll ='"knowsAbout": ["Корпоративное обучение", "Развитие персонала", "T&D", "L&D консалтинг", "Гонки дронов", "FPV"]'

# Старые адреса вида /#drone, /#news-consulting, /#c-awards ведут на новые страницы
$hashRedirect = @'
<script>
(function () {
  var h = location.hash.slice(1), R = {
    'consulting': '/consulting/', 'news-consulting': '/consulting/news/', 'events-consulting': '/consulting/events/',
    'drone': '/drone/', 'news-drone': '/drone/news/', 'events-drone': '/drone/events/' };
  if (R[h]) location.replace(R[h]);
  else if (/^c-/.test(h)) location.replace('/consulting/#' + h);
  else if (/^d-/.test(h)) location.replace('/drone/#' + h);
})();
</script>
'@.Replace("`r`n", "`n")

# ── База знаний: /consulting/baza/ ─────────────────────────────────────────────
# Статьи лежат в _src/baza/<тема>/NN-<адрес>.md. В начале файла: «# Заголовок» и абзац «**Для выкладки.** Адрес: … Title: «…». Description: «…».»
# Этот абзац на сайт не выводится. Все страницы базы собираются из одного блока <!--@region baza--> в _src/site.html.
$kbPublished = '2026-12-12'
# статьи, дописанные позже: последняя часть адреса → дата изменения (dateModified в JSON-LD)
$kbModified = @{}
$kbModified['plan-adaptacii-30-60-90'] = '2026-12-28'
foreach ($s in 'model-kirkpatrika', 'model-fillipsa-roi', 'kak-vybrat-model', 'karkas-programmy', 'trening-ili-programma', 'do-vo-vremya-posle', 'takticheskaya-sessiya', 'model-grow', 'konveyer-liderstva') { $kbModified[$s] = '2026-12-21' }
foreach ($s in 'ocenka-metakompetenciy', 'zony-zadach-dlya-ii', 'ot-pilota-k-praktike', 'obuchenie-rukovoditeley-rabote-s-ii', 'arhitektor-raboty', 'nerovnaya-granica-ii') { $kbModified[$s] = '2026-12-25' }
$kbPublishedRu = '12 декабря 2026'
# статьи, выложенные позже: последняя часть адреса → дата публикации и она же словами
$kbPublishedAt = @{ 'spravedlivost-rukovoditelya' = @('2027-01-02', '2 января 2027'); 'shest-pravil-leventalya' = @('2027-01-02', '2 января 2027'); 'isklyucheniya-iz-pravil' = @('2027-01-02', '2 января 2027'); 'kak-soobshchit-plohuyu-novost' = @('2027-01-02', '2 января 2027'); 'teoriya-postanovki-celey' = @('2026-12-30', '30 декабря 2026'); 'woop' = @('2026-12-30', '30 декабря 2026'); 'chetyre-discipliny-ispolneniya' = @('2026-12-30', '30 декабря 2026'); 'hoshin-kanri' = @('2026-12-30', '30 декабря 2026'); 'derevo-celey' = @('2026-12-30', '30 декабря 2026'); 'piramida-diltsa' = @('2026-12-30', '30 декабря 2026'); 'teoriya-pokoleniy' = @('2026-12-30', '30 декабря 2026'); 'spiralnaya-dinamika' = @('2026-12-30', '30 декабря 2026'); 'mentalnye-karty' = @('2026-12-30', '30 декабря 2026'); 'teoriya-ogranicheniy' = @('2026-12-30', '30 декабря 2026'); 'metod-analiza-ierarhiy' = @('2026-12-30', '30 декабря 2026'); 'zhestkie-peregovory' = @('2026-12-30', '30 декабря 2026'); 'spor-po-delu' = @('2026-12-30', '30 декабря 2026'); 'metod-pomidora' = @('2026-12-30', '30 декабря 2026'); 'dyhanie-pri-stresse' = @('2026-12-30', '30 декабря 2026'); 'sbalansirovannaya-sistema-pokazateley' = @('2026-12-30', '30 декабря 2026'); 'stili-bleyka-mouton' = @('2026-12-30', '30 декабря 2026'); 'norma-upravlyaemosti' = @('2026-12-30', '30 декабря 2026'); 'motivy-makklellanda' = @('2026-12-30', '30 декабря 2026'); 'prodat-ideyu-rukovodstvu' = @('2026-12-30', '30 декабря 2026'); 'vybor-kanala-soobshcheniya' = @('2026-12-30', '30 декабря 2026'); 'istochniki-vlasti' = @('2026-12-30', '30 декабря 2026'); 'vybor-diagrammy' = @('2026-12-30', '30 декабря 2026'); 'istoriya-dlya-dela' = @('2026-12-30', '30 декабря 2026'); 'profil-dolzhnosti' = @('2026-12-30', '30 декабря 2026'); 'scrum' = @('2026-12-30', '30 декабря 2026'); 'diagramma-ganta' = @('2026-12-30', '30 декабря 2026'); 'chetyre-rychaga-kontrolya' = @('2026-12-30', '30 декабря 2026'); 'komanda-ili-rabochaya-gruppa' = @('2026-12-30', '30 декабря 2026'); 'delegirovanie' = @('2026-12-30', '30 декабря 2026'); 'dvuhfaktornaya-teoriya-gercberga' = @('2026-12-30', '30 декабря 2026'); 'tipologiya-motivacii-gerchikova' = @('2026-12-30', '30 декабря 2026'); 'model-grpi' = @('2026-12-30', '30 декабря 2026'); 'effekt-ringelmana' = @('2026-12-30', '30 декабря 2026'); 'princip-oz' = @('2026-12-30', '30 декабря 2026'); 'cennostnoe-predlozhenie-rabotodatelya' = @('2026-12-30', '30 декабря 2026'); 'ustav-proekta' = @('2026-12-30', '30 декабря 2026'); 'kognitivnye-iskazheniya' = @('2026-12-30', '30 декабря 2026'); 'dizayn-myshlenie' = @('2026-12-30', '30 декабря 2026'); 'triz' = @('2026-12-30', '30 декабря 2026'); 'galstuk-babochka' = @('2026-12-30', '30 декабря 2026'); 'karta-puti-klienta' = @('2026-12-30', '30 декабря 2026'); 'situacionnaya-osvedomlennost' = @('2026-12-30', '30 декабря 2026'); 'spin-prodazhi' = @('2026-12-30', '30 декабря 2026'); 'principy-vliyaniya-chaldini' = @('2026-12-30', '30 декабря 2026'); 'emocionalnyy-intellekt' = @('2026-12-30', '30 декабря 2026'); 'vygoranie-shest-oblastey' = @('2026-12-30', '30 декабря 2026'); 'pyat-sil-portera' = @('2026-12-30', '30 декабря 2026'); 'pestel' = @('2026-12-30', '30 декабря 2026'); 'biznes-model-kanvas' = @('2026-12-30', '30 декабря 2026'); 'krivaya-peremen' = @('2026-12-30', '30 декабря 2026'); 'ocenka-360' = @('2026-12-30', '30 декабря 2026'); 'obratnaya-svyaz-boff' = @('2026-12-30', '30 декабря 2026'); 'derevo-resheniy' = @('2026-12-30', '30 декабря 2026'); 'metod-delfi' = @('2026-12-30', '30 декабря 2026'); 'pyat-pochemu' = @('2026-12-30', '30 декабря 2026'); 'cikl-pdca' = @('2026-12-30', '30 декабря 2026'); 'shest-shlyap-myshleniya' = @('2026-12-30', '30 декабря 2026'); 'scamper' = @('2026-12-30', '30 декабря 2026'); 'swot-analiz' = @('2026-12-30', '30 декабря 2026'); 'principialnye-peregovory' = @('2026-12-30', '30 декабря 2026'); 'strategii-v-konflikte' = @('2026-12-30', '30 декабря 2026'); 'aktivnoe-slushanie' = @('2026-12-30', '30 декабря 2026'); 'rukovoditel-posrednik' = @('2026-12-30', '30 декабря 2026'); 'assertivnost-desc' = @('2026-12-30', '30 декабря 2026'); 'treugolnik-karpmana' = @('2026-12-30', '30 декабря 2026'); 'gtd' = @('2026-12-30', '30 декабря 2026'); 'smart-celi' = @('2026-12-30', '30 декабря 2026'); 'individualnyy-plan-razvitiya' = @('2026-12-30', '30 декабря 2026'); 'okno-dzhohari' = @('2026-12-30', '30 декабря 2026'); 'dnevnik-nablyudeniy' = @('2026-12-30', '30 декабря 2026'); 'kak-prinimat-obratnuyu-svyaz' = @('2026-12-30', '30 декабря 2026'); 'matrica-raci' = @('2026-12-30', '30 декабря 2026'); 'model-drekslera-sibbeta' = @('2026-12-30', '30 декабря 2026'); 'strukturirovannoe-intervyu-star' = @('2026-12-30', '30 декабря 2026'); 'scenarnoe-planirovanie' = @('2026-12-30', '30 декабря 2026'); 'karta-zainteresovannyh-storon' = @('2026-12-30', '30 декабря 2026'); 'analiz-silovogo-polya' = @('2026-12-30', '30 декабря 2026'); 'vybor-provaydera-obucheniya' = @('2026-12-30', '30 декабря 2026'); 'byudzhet-na-obuchenie' = @('2026-12-30', '30 декабря 2026'); 'vnutrennie-trenery' = @('2026-12-30', '30 декабря 2026'); 'nablyudenie-za-zanyatiem' = @('2026-12-30', '30 декабря 2026'); 'zapusk-nastavnichestva' = @('2026-12-30', '30 декабря 2026'); 'proverka-nastavnichestva' = @('2026-12-30', '30 декабря 2026'); 'sovet-po-obucheniyu' = @('2026-12-30', '30 декабря 2026'); 'samoocenka-komandy-obucheniya' = @('2026-12-30', '30 декабря 2026'); 'obuchenie-klientov' = @('2026-12-30', '30 декабря 2026'); 'programma-s-vuzom' = @('2026-12-30', '30 декабря 2026'); 'raznyy-uroven-v-gruppe' = @('2026-12-30', '30 декабря 2026'); 'pochemu-brosayut-kursy' = @('2026-12-30', '30 декабря 2026'); 'mnogourovnevaya-proverka' = @('2026-12-30', '30 декабря 2026'); 'pravilo-chatem-haus' = @('2026-12-30', '30 декабря 2026'); 'chetyre-roli-korporativnogo-universiteta' = @('2026-12-30', '30 декабря 2026'); 'desyat-modeley-korporativnogo-universiteta' = @('2026-12-30', '30 декабря 2026'); 'shest-blokov-korporativnogo-universiteta' = @('2026-12-30', '30 декабря 2026'); 'sem-usloviy-korporativnogo-universiteta' = @('2026-12-30', '30 декабря 2026'); 'zashchita-proekta-pered-rukovodstvom' = @('2026-12-29', '29 декабря 2026'); 'princip-piramidy-minto' = @('2026-12-29', '29 декабря 2026'); 'zagolovok-slayda' = @('2026-12-29', '29 декабря 2026'); 'voprosy-heylmeyera' = @('2026-12-29', '29 декабря 2026'); 'model-argumenta-tulmina' = @('2026-12-29', '29 декабря 2026'); 'trudnye-voprosy-na-zashchite' = @('2026-12-29', '29 декабря 2026'); 'volnenie-pered-vystupleniem' = @('2026-12-29', '29 декабря 2026'); 'razbor-povestki-rukovodstva' = @('2026-12-29', '29 декабря 2026'); 'pauza-pered-ii' = @('2026-12-25', '25 декабря 2026'); 'matrica-eyzenhauera' = @('2026-12-26', '26 декабря 2026'); 'hard-i-soft-skills' = @('2026-12-27', '27 декабря 2026'); 'karta-podderzhki' = @('2026-12-27', '27 декабря 2026'); 'otkrytye-i-zakrytye-navyki' = @('2026-12-27', '27 декабря 2026'); 'razbor-po-itogam-aar' = @('2026-12-27', '27 декабря 2026'); 'effektivnye-soveshchaniya' = @('2026-12-27', '27 декабря 2026'); 'povestka-iz-voprosov' = @('2026-12-27', '27 декабря 2026'); 'protokol-soveshchaniya' = @('2026-12-27', '27 декабря 2026'); 'reviziya-kalendarya' = @('2026-12-27', '27 декабря 2026'); 'molchalivoe-chtenie' = @('2026-12-27', '27 декабря 2026'); 'breynrayting-635' = @('2026-12-27', '27 декабря 2026'); 'daci' = @('2026-12-27', '27 декабря 2026'); 'vstrecha-odin-na-odin' = @('2026-12-27', '27 декабря 2026'); 'korotkaya-planerka' = @('2026-12-27', '27 декабря 2026'); 'krossfunkcionalnoe-vzaimodeystvie' = @('2026-12-27', '27 декабря 2026'); 'kartochka-obshchego-rezultata' = @('2026-12-28', '28 декабря 2026'); 'proverka-kpi-otdelov' = @('2026-12-28', '28 декабря 2026'); 'obeshchaniya-mezhdu-otdelami' = @('2026-12-28', '28 декабря 2026'); 'kto-chto-znaet' = @('2026-12-28', '28 декабря 2026'); 'koordinaciya-otnosheniy' = @('2026-12-28', '28 декабря 2026'); 'obshchie-okr' = @('2026-12-28', '28 декабря 2026'); 'adaptaciya-novyh-sotrudnikov' = @('2026-12-28', '28 декабря 2026'); 'chetyre-c-adaptacii' = @('2026-12-28', '28 декабря 2026'); 'chek-list-pered-vyhodom-novichka' = @('2026-12-28', '28 декабря 2026'); 'baddi-dlya-novichka' = @('2026-12-28', '28 декабря 2026'); 'pervyy-den-novichka' = @('2026-12-28', '28 декабря 2026'); 'pyat-razgovorov-s-nachalnikom' = @('2026-12-28', '28 декабря 2026'); 'karta-znakomstv-novichka' = @('2026-12-28', '28 декабря 2026'); 'chetyre-shaga-instruktazha' = @('2026-12-28', '28 декабря 2026'); 'vstrecha-s-novym-rukovoditelem' = @('2026-12-28', '28 декабря 2026'); 'chestnyy-rasskaz-o-rabote' = @('2026-12-28', '28 декабря 2026'); 'razgovor-pochemu-vy-ostaetes' = @('2026-12-28', '28 декабря 2026'); 'audit-nagruzki-komandy' = @('2026-12-28', '28 декабря 2026'); 'karta-vliyaniya' = @('2026-12-28', '28 декабря 2026'); 'fidforvard' = @('2026-12-28', '28 декабря 2026'); 'potencial-sotrudnika' = @('2026-12-28', '28 декабря 2026'); 'neyroplastichnost' = @('2026-12-28', '28 декабря 2026'); 'slabye-signaly' = @('2026-12-28', '28 декабря 2026'); 'forsayt-v-chetyre-voprosa' = @('2026-12-28', '28 декабря 2026'); 'diagnostika-gotovnosti-k-budushchemu' = @('2026-12-28', '28 декабря 2026'); 'sistemnoe-myshlenie' = @('2026-12-28', '28 декабря 2026'); 'otuchenie' = @('2026-12-28', '28 декабря 2026'); 'beta-eksperiment' = @('2026-12-28', '28 декабря 2026'); 'vnutrennee-predprinimatelstvo' = @('2026-12-28', '28 декабря 2026'); 'krugi-obucheniya-s-klientami' = @('2026-12-28', '28 декабря 2026'); 'procvetanie-na-rabote' = @('2026-12-28', '28 декабря 2026'); 'osoznannyy-dosug' = @('2026-12-28', '28 декабря 2026') }
$kbTopics = [ordered]@{
  'ocenka-obucheniya' = @{
    h1 = 'Оценка эффективности обучения'
    lead = 'Пять моделей оценки обучения и способ выбрать подходящую под задачу: от четырёх уровней Киркпатрика до расчёта ROI.'
    title = 'Оценка эффективности обучения: Киркпатрик, Филлипс, Бринкерхофф'
    desc = 'Модели оценки эффективности обучения персонала и выбор подходящей: уровни Киркпатрика, ROI по Филлипсу, метод Бринкерхоффа, Кауфман, Андерсон.'
    keys = 'оценка эффективности обучения, модель Киркпатрика, ROI обучения, модель Филлипса, метод Бринкерхоффа, модель Кауфмана, модель Андерсона'
    tableLinks = $true
    # слово в тексте ссылки → адрес статьи (для «Связанных инструментов» и первой колонки таблиц)
    links = [ordered]@{ 'Киркпатрик' = 'model-kirkpatrika'; 'Филлипс' = 'model-fillipsa-roi'; 'Бринкерхофф' = 'model-brinkerhoffa'; 'Кауфман' = 'model-kaufmana'; 'Андерсон' = 'model-andersona'; 'выбрать' = 'kak-vybrat-model' }
  }
  'rukovoditel-i-komanda' = @{
    h1 = 'Руководитель и команда'
    lead = 'Инструменты для руководителя, который работает с людьми вместе с HR: подбор и адаптация, обратная связь, вовлечение и мотивация команды.'
    title = 'Руководитель и команда: инструменты для работы с людьми вместе с HR'
    desc = 'Инструменты руководителя, который развивает команду: HR-компетенции, адаптация 30–60–90, лид-ревью, карта мотивации, обратная связь, коучинг.'
    keys = 'HR-компетенции руководителя, адаптация 30-60-90, обратная связь руководителю, лид-ревью, вовлечение сотрудников, мотивация команды, Александр Пронин'
    # группы карточек на странице темы: номера файлов
    groups = [ordered]@{
      'Адаптация новичка' = @(46, 2, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56)
      'Обратная связь и разговоры' = @(4, 7, 13, 15, 16, 17, 26, 59, 72, 84, 93)
      'Команда' = @(5, 14, 19, 20, 21, 22, 23, 24, 69, 71, 75, 76, 77, 92)
      'Совещания и встречи' = @(30, 31, 32, 33, 34, 35, 36, 37, 38)
      'Презентация и защита проекта' = @(61, 62, 63, 64, 65, 66, 67, 83, 86, 87)
      'Проекты: план и порядок работы' = @(79, 89, 90)
      'Работа между отделами' = @(39, 40, 41, 42, 43, 44, 45, 68)
      'Справедливые решения' = @(95, 96, 97, 98)
      'Мотивация' = @(6, 8, 25, 27, 28, 60, 73, 74, 78, 82, 94)
      'Руководитель и HR' = @(1, 3, 9, 10, 11, 12, 18, 29, 57, 58, 70, 80, 81, 88, 85, 91)
    }
    links = [ordered]@{ 'HR-компетенции' = 'hr-kompetencii-rukovoditelya'; 'адаптации' = 'plan-adaptacii-30-60-90'; 'сессия' = 'sessiya-rukovoditeli-hr'; 'Лид-ревью' = 'lid-revyu'; 'соавторства' = 'arhitektura-soavtorstva'; 'мотивации' = 'karta-motivacii'; 'смысла' = 'dialogi-smysla'; 'RQ' = 'zerkalo-realnosti-rq' }
  }
  'razvitie-rukovoditeley' = @{
    h1 = 'Развитие руководителей'
    lead = 'Как спроектировать программу развития руководителей, удержать мотивацию на длинной дистанции и закрепить инструменты в работе.'
    title = 'Развитие руководителей: как спроектировать программу'
    desc = 'Каркас программы развития руководителей, источники содержания, закрепление по 10–20–70, учебные проекты, управленческий клуб и action learning.'
    keys = 'программа развития руководителей, обучение руководителей, 10-20-70, action learning, управленческий клуб, учебные проекты, Александр Пронин'
    links = [ordered]@{}
  }
  'strategiya-obucheniya' = @{
    h1 = 'Стратегия обучения и способности компании'
    lead = 'Как связать обучение со стратегией: снять запрос, выбрать стратегические способности компании и построить вокруг них систему развития.'
    title = 'Стратегия обучения и способности компании: от запроса к системе'
    desc = 'Обучение как продукт, capability и competency, выбор стратегических способностей, Capability Academy, академия против каталога курсов, экосистема развития.'
    keys = 'стратегия обучения, capability, competency, стратегические способности компании, корпоративная академия, корпоративный университет, экосистема развития, Александр Пронин'
    links = [ordered]@{}
  }
  'liderstvo-i-ii' = @{
    h1 = 'Лидерство и ИИ'
    lead = 'Что меняется в работе руководителя, когда ИИ становится частью работы команды: метакомпетенции, выбор задач для ИИ, перевод пилота в практику, обучение руководителей.'
    title = 'Лидерство и ИИ: метакомпетенции руководителя и внедрение ИИ в команде'
    desc = 'Оценка метакомпетенций руководителя, зоны задач для ИИ, перевод пилота в закреплённую практику и обучение руководителей работе с ИИ.'
    keys = 'лидерство и ИИ, руководитель и искусственный интеллект, метакомпетенции, внедрение ИИ, обучение руководителей ИИ, Александр Пронин'
    links = [ordered]@{}
  }
  'strategicheskie-sessii' = @{
    h1 = 'Стратегические сессии'
    lead = 'Как подготовить и провести стратегическую сессию, перевести решения в действия и работать с ИИ, не теряя авторства команды. Материалы коллег-практиков в изложении Александра Пронина.'
    title = 'Стратегические сессии: подготовка, проведение и работа с ИИ'
    desc = 'Подготовка и проведение стратегической сессии, тактическая сессия, командный коучинг, ретроспектива стратегии, ИИ на сессии, операционная модель.'
    keys = 'стратегическая сессия, тактическая сессия, командный коучинг, фасилитация стратегии, ИИ на стратегической сессии, операционная модель, пять сил Портера, PESTEL, бизнес-модель Остервальдера, Александр Пронин'
    links = [ordered]@{}
  }
  'kadrovyy-rezerv' = @{
    h1 = 'Кадровый резерв и таланты'
    lead = 'Как сформировать и подготовить кадровый резерв, отличить HiPo от HiPro, оценить потенциал и выстроить внутреннюю мобильность. Материалы коллег-практиков в изложении Александра Пронина.'
    title = 'Кадровый резерв и управление талантами: HiPo, 9 box, преемственность'
    desc = 'Кадровый резерв: подготовка и формирование, HiPo и HiPro, оценка потенциала, матрица 9 box, карьерные карты, маркетплейс талантов, преемственность.'
    keys = 'кадровый резерв, управленческий резерв, HiPo, HiPro, матрица 9 box, оценка потенциала, карьерные карты, преемственность, управление талантами, Александр Пронин'
    links = [ordered]@{}
  }
  'cennosti' = @{
    h1 = 'Ценности и культура'
    lead = 'Инструменты для руководителя и HR, которые формулируют, внедряют и проверяют корпоративные ценности.'
    title = 'Корпоративные ценности и культура: оценка и внедрение'
    desc = 'Тест ситуационных суждений для оценки ценностей сотрудников и семь ошибок при внедрении корпоративных ценностей.'
    keys = 'корпоративные ценности, корпоративная культура, оценка ценностей, тест ситуационных суждений, внедрение ценностей, Александр Пронин'
    links = [ordered]@{}
  }
  'diagnostika-potrebnostey' = @{
    h1 = 'Диагностика потребностей в обучении'
    lead = 'Классические зарубежные методики, которые помогают понять, нужно ли обучение, кому и чему, до того как заказан тренинг.'
    title = 'Диагностика потребностей в обучении: модели и методы'
    desc = 'Методики анализа потребностей в обучении: блок-схема Мейджера и Пайпа, модель Гилберта, карта действий, DACUM, когнитивный анализ задач.'
    keys = 'диагностика потребностей в обучении, анализ потребностей, training needs analysis, модель Гилберта, карта действий, DACUM, метод критических инцидентов, модель айсберга, Александр Пронин'
    links = [ordered]@{}
  }
  'dizayn-obucheniya' = @{
    h1 = 'Дизайн обучения'
    lead = 'Модели и принципы, по которым проектируют курсы и программы: от классических ADDIE и Ганье до сценарного обучения.'
    title = 'Дизайн обучения: ADDIE, SAM, Меррилл, Ганье, ARCS, таксономия Блума'
    desc = 'Модели проектирования обучения: ADDIE, SAM, принципы Меррилла, события Ганье, ARCS, 4C/ID, обратный дизайн, таксономия Блума, цикл Колба.'
    keys = 'дизайн обучения, instructional design, ADDIE, SAM, принципы Меррилла, события Ганье, ARCS, 4C/ID, таксономия Блума, андрагогика, цикл Колба, Александр Пронин'
    links = [ordered]@{}
  }
  'nauka-obucheniya' = @{
    h1 = 'Наука обучения'
    lead = 'Что исследования говорят о том, как люди запоминают и осваивают навыки, и как использовать это в корпоративных программах.'
    title = 'Наука обучения: интервальное повторение, практика извлечения'
    desc = 'Интервальное повторение, практика извлечения, желательные трудности, целенаправленная практика: что говорят исследования и как применять в компании.'
    keys = 'наука обучения, интервальное повторение, практика извлечения, желательные трудности, целенаправленная практика, моделирование поведения, Александр Пронин'
    links = [ordered]@{}
  }
  'perenos-obucheniya' = @{
    h1 = 'Перенос обучения'
    lead = 'Как сделать так, чтобы освоенное на обучении применялось в работе: модели переноса, роли руководителя и участника, приёмы закрепления.'
    title = 'Перенос обучения в работу: модель Болдуина и Форда, LTSI, 6D'
    desc = 'Как перенести обучение в работу: модель Болдуина и Форда, опросник LTSI, матрица Брода и Ньюстрома, 6D, планы «если — то», рабочие подсказки.'
    keys = 'перенос обучения, transfer of training, модель Болдуина и Форда, LTSI, 6D, намерения реализации, модель Фогга, рабочие подсказки, Александр Пронин'
    links = [ordered]@{}
  }
  'izmeneniya' = @{
    h1 = 'Изменения и оргдиагностика'
    lead = 'Модели, по которым ведут организационные изменения и диагностируют организацию, и подходы к работе внутреннего консультанта.'
    title = 'Организационные изменения: Коттер, ADKAR, Бриджес, 7S, Бёрк — Литвин'
    desc = 'Модели изменений и оргдиагностики: восемь шагов Коттера, ADKAR, переходы Бриджеса, 7S, модель Бёрка — Литвина, консалтинг Блока и Шейна.'
    keys = 'управление изменениями, организационная диагностика, восемь шагов Коттера, ADKAR, модель Бриджеса, модель 7S, модель Бёрка — Литвина, процессное консультирование, Александр Пронин'
    links = [ordered]@{}
  }
  'resheniya-i-problemy' = @{
    h1 = 'Решения и проблемы'
    lead = 'Как найти причину, придумать варианты и выбрать между ними: дерево решений, метод Дельфи, пять почему, PDCA, шесть шляп, SWOT, ТРИЗ, дизайн-мышление, разбор риска.'
    title = 'Методы принятия решений и решения проблем для руководителя'
    desc = 'Методы принятия решений и решения проблем по шагам: дерево решений, Дельфи, 5 почему и диаграмма Исикавы, PDCA, шесть шляп, SCAMPER, SWOT.'
    keys = 'методы принятия решений, решение проблем, дерево решений, метод Дельфи, 5 почему, диаграмма Исикавы, цикл Деминга, шесть шляп мышления, SCAMPER, SWOT-анализ, ТРИЗ, дизайн-мышление, когнитивные искажения, карта пути клиента, Александр Пронин'
    links = [ordered]@{}
  }
  'celi' = @{
    h1 = 'Цели: поставить и дойти'
    lead = 'Как поставить цель, довести её до отделов и людей и не бросить на полпути: теория Локка и Лэтэма, WOOP, 4 дисциплины исполнения, хосин канри, дерево целей.'
    title = 'Постановка и достижение целей: инструменты для руководителя'
    desc = 'Целеполагание и достижение целей в компании: теория Локка и Лэтэма, WOOP, 4 дисциплины исполнения, хосин канри, дерево целей, SMART и OKR.'
    keys = 'целеполагание, постановка целей, достижение целей, WOOP, 4DX, 4 дисциплины исполнения, хосин канри, дерево целей, теория Локка, SMART, OKR, Александр Пронин'
    links = [ordered]@{}
  }
  'peregovory-i-konflikty' = @{
    h1 = 'Переговоры и конфликты'
    lead = 'Как договориться, услышать другого, сказать прямо и помирить двух сотрудников: приёмы с готовыми фразами и заданием на неделю.'
    title = 'Переговоры и конфликты на работе: приёмы для руководителя'
    desc = 'Гарвардский метод переговоров, стратегии Томаса и Килманна, активное слушание, медиация, формула DESC, треугольник Карпмана: порядок и фразы.'
    keys = 'управление конфликтами, переговоры, стратегии поведения в конфликте, активное слушание, медиация, ассертивность, треугольник Карпмана, СПИН-продажи, принципы Чалдини, Александр Пронин'
    links = [ordered]@{}
  }
  'lichnaya-effektivnost' = @{
    h1 = 'Личная эффективность и саморазвитие'
    lead = 'Инструменты, с которыми человек развивается сам: порядок в делах, цели, индивидуальный план развития, дневник и честный взгляд на себя.'
    title = 'Личная эффективность и саморазвитие: инструменты с заданиями'
    desc = 'GTD, метод помидора, SMART-цели, индивидуальный план развития, окно Джохари, рабочий дневник, приём обратной связи: порядок, примеры и задание на неделю.'
    keys = 'личная эффективность, саморазвитие, GTD, SMART, индивидуальный план развития, ИПР, окно Джохари, дневник рефлексии, обратная связь, эмоциональный интеллект, выгорание, Александр Пронин'
    links = [ordered]@{}
  }
}
$kbCcl = @('Organization', 'Центр творческого лидерства', 'Center for Creative Leadership')
$kbContribManual = @{
  'spravedlivost-rukovoditelya' = @(, @('Person', 'Джейсон Колкитт', 'Jason A. Colquitt'))
  'shest-pravil-leventalya' = @(, @('Person', 'Джеральд Левенталь', 'Gerald S. Leventhal'))
  'isklyucheniya-iz-pravil' = @(@('Person', 'Чи Хун Сон', 'Ji Hoon Song'), @('Person', 'Дениз Руссо', 'Denise M. Rousseau'))
  'kak-soobshchit-plohuyu-novost' = @(, @('Person', 'Джеральд Гринберг', 'Jerald Greenberg'))
  'teoriya-postanovki-celey' = @(@('Person', 'Эдвин Локк', 'Edwin Locke'), @('Person', 'Гэри Лэтэм', 'Gary Latham'))
  'woop' = @(, @('Person', 'Габриэле Эттинген', 'Gabriele Oettingen'))
  'chetyre-discipliny-ispolneniya' = @(@('Person', 'Крис Макчесни', 'Chris McChesney'), @('Person', 'Шон Кови', 'Sean Covey'), @('Person', 'Джим Хьюлинг', 'Jim Huling'))
  'hoshin-kanri' = @(, @('Person', 'Ёдзи Акао', 'Yoji Akao'))
  'derevo-celey' = @(, @('Person', 'Ральф Кини', 'Ralph Keeney'))
  'delegirovanie' = @(@('Person', 'Роберт Танненбаум', 'Robert Tannenbaum'), @('Person', 'Уоррен Шмидт', 'Warren H. Schmidt'))
  'dvuhfaktornaya-teoriya-gercberga' = @(, @('Person', 'Фредерик Герцберг', 'Frederick Herzberg'))
  'tipologiya-motivacii-gerchikova' = @(, @('Person', 'Владимир Герчиков', 'Vladimir Gerchikov'))
  'model-grpi' = @(@('Person', 'Ирвин Рубин', 'Irwin Rubin'), @('Person', 'Марк Пловник', 'Mark Plovnick'), @('Person', 'Рональд Фрай', 'Ronald Fry'), @('Person', 'Ричард Бекхард', 'Richard Beckhard'))
  'effekt-ringelmana' = @(, @('Person', 'Максимилиан Рингельман', 'Maximilien Ringelmann'))
  'princip-oz' = @(@('Person', 'Роджер Коннорс', 'Roger Connors'), @('Person', 'Том Смит', 'Tom Smith'), @('Person', 'Крейг Хикман', 'Craig Hickman'))
  'cennostnoe-predlozhenie-rabotodatelya' = @(@('Person', 'Марк Мортенсен', 'Mark Mortensen'), @('Person', 'Эми Эдмондсон', 'Amy C. Edmondson'))
  'ustav-proekta' = @(, @('Organization', 'Институт управления проектами', 'Project Management Institute'))
  'kognitivnye-iskazheniya' = @(@('Person', 'Даниэль Канеман', 'Daniel Kahneman'), @('Person', 'Дэн Ловалло', 'Dan Lovallo'), @('Person', 'Оливье Сибони', 'Olivier Sibony'))
  'dizayn-myshlenie' = @(, @('Organization', 'Стэнфордская школа дизайна', 'Stanford d.school'))
  'triz' = @(, @('Person', 'Генрих Альтшуллер', 'Genrich Altshuller'))
  'galstuk-babochka' = @(, @('Organization', 'Wolters Kluwer', ''))
  'karta-puti-klienta' = @(, @('Organization', 'Фонд дизайна взаимодействия', 'Interaction Design Foundation'))
  'situacionnaya-osvedomlennost' = @(, @('Person', 'Мика Эндсли', 'Mica R. Endsley'))
  'spin-prodazhi' = @(, @('Person', 'Нил Рекхэм', 'Neil Rackham'))
  'principy-vliyaniya-chaldini' = @(, @('Person', 'Роберт Чалдини', 'Robert B. Cialdini'))
  'emocionalnyy-intellekt' = @(@('Person', 'Питер Сэловей', 'Peter Salovey'), @('Person', 'Джон Майер', 'John D. Mayer'))
  'vygoranie-shest-oblastey' = @(@('Person', 'Кристина Маслач', 'Christina Maslach'), @('Person', 'Майкл Лейтер', 'Michael P. Leiter'))
  'pyat-sil-portera' = @(, @('Person', 'Майкл Портер', 'Michael E. Porter'))
  'pestel' = @(, @('Organization', 'Институт персонала и развития', 'CIPD'))
  'biznes-model-kanvas' = @(@('Person', 'Александр Остервальдер', 'Alexander Osterwalder'), @('Person', 'Ив Пинье', 'Yves Pigneur'))
  'krivaya-peremen' = @(@('Person', 'Элизабет Кюблер-Росс', 'Elisabeth Kübler-Ross'), @('Person', 'Тодд Бриджмен', 'Todd Bridgman'))
  'ocenka-360' = @(@('Person', 'Джеймс Смизер', 'James W. Smither'), @('Person', 'Мануэль Лондон', 'Manuel London'), @('Person', 'Ричард Рейли', 'Richard R. Reilly'))
  'metod-delfi' = @(@('Person', 'Норман Далки', 'Norman Dalkey'), @('Person', 'Олаф Хелмер', 'Olaf Helmer'))
  'derevo-resheniy' = @(, @('Person', 'Джон Маги', 'John F. Magee'))
  'pyat-pochemu' = @(@('Person', 'Тайити Оно', 'Taiichi Ohno'), @('Person', 'Каору Исикава', 'Kaoru Ishikawa'))
  'cikl-pdca' = @(@('Person', 'Уолтер Шухарт', 'Walter Shewhart'), @('Person', 'Эдвардс Деминг', 'W. Edwards Deming'))
  'shest-shlyap-myshleniya' = @(, @('Person', 'Эдвард де Боно', 'Edward de Bono'))
  'mentalnye-karty' = @(, @('Person', 'Тони Бьюзен', 'Tony Buzan'))
  'teoriya-ogranicheniy' = @(, @('Person', 'Элияху Голдратт', 'Eliyahu Goldratt'))
  'metod-analiza-ierarhiy' = @(, @('Person', 'Томас Саати', 'Thomas L. Saaty'))
  'zhestkie-peregovory' = @(, @('Organization', 'Гарвардская программа переговоров', 'Program on Negotiation, Harvard Law School'))
  'spor-po-delu' = @(@('Person', 'Кэтлин Эйзенхардт', 'Kathleen Eisenhardt'), @('Person', 'Джин Кахваджи', 'Jean Kahwajy'), @('Person', 'Эл Джей Буржуа', 'L. J. Bourgeois'))
  'metod-pomidora' = @(, @('Person', 'Франческо Чирилло', 'Francesco Cirillo'))
  'dyhanie-pri-stresse' = @(@('Person', 'Мелис Йылмаз Балбан', 'Melis Yilmaz Balban'), @('Person', 'Эндрю Хуберман', 'Andrew Huberman'), @('Person', 'Дэвид Шпигель', 'David Spiegel'))
  'sbalansirovannaya-sistema-pokazateley' = @(@('Person', 'Роберт Каплан', 'Robert Kaplan'), @('Person', 'Дэвид Нортон', 'David Norton'))
  'stili-bleyka-mouton' = @(@('Person', 'Роберт Блейк', 'Robert Blake'), @('Person', 'Джейн Моутон', 'Jane Mouton'))
  'norma-upravlyaemosti' = @(@('Person', 'Ашвин Ачарья', 'Ashwin Acharya'), @('Person', 'Рони Либер', 'Roni Lieber'), @('Person', 'Элизабет Сим', 'Elizabeth Seem'), @('Person', 'Том Уэлчман', 'Tom Welchman'))
  'motivy-makklellanda' = @(@('Person', 'Дэвид Макклелланд', 'David McClelland'), @('Person', 'Дэвид Бёрнем', 'David Burnham'))
  'prodat-ideyu-rukovodstvu' = @(@('Person', 'Сьюзан Эшфорд', 'Susan Ashford'), @('Person', 'Джеймс Детерт', 'James Detert'))
  'vybor-kanala-soobshcheniya' = @(@('Person', 'Ричард Дафт', 'Richard Daft'), @('Person', 'Роберт Ленгел', 'Robert Lengel'))
  'istochniki-vlasti' = @(@('Person', 'Джон Френч', 'John French'), @('Person', 'Бертрам Рейвен', 'Bertram Raven'))
  'vybor-diagrammy' = @(, @('Person', 'Джин Желязны', 'Gene Zelazny'))
  'istoriya-dlya-dela' = @(, @('Person', 'Стивен Деннинг', 'Stephen Denning'))
  'profil-dolzhnosti' = @(, @('Organization', 'Управление кадровой службы США', 'U.S. Office of Personnel Management'))
  'scrum' = @(@('Person', 'Кен Швабер', 'Ken Schwaber'), @('Person', 'Джефф Сазерленд', 'Jeff Sutherland'))
  'diagramma-ganta' = @(@('Person', 'Генри Гант', 'Henry Gantt'), @('Person', 'Жоана Джеральди', 'Joana Geraldi'), @('Person', 'Томас Лехтер', 'Thomas Lechter'))
  'chetyre-rychaga-kontrolya' = @(, @('Person', 'Роберт Саймонс', 'Robert Simons'))
  'komanda-ili-rabochaya-gruppa' = @(@('Person', 'Джон Катценбах', 'Jon Katzenbach'), @('Person', 'Дуглас Смит', 'Douglas Smith'))
  'piramida-diltsa' = @(, @('Person', 'Роберт Дилтс', 'Robert Dilts'))
  'teoriya-pokoleniy' = @(@('Person', 'Нил Хоу', 'Neil Howe'), @('Person', 'Уильям Штраус', 'William Strauss'))
  'spiralnaya-dinamika' = @(@('Person', 'Клэр Грейвз', 'Clare W. Graves'), @('Person', 'Дон Бек', 'Don Beck'), @('Person', 'Крис Кован', 'Christopher Cowan'))
  'scamper' = @(, @('Person', 'Боб Эберле', 'Bob Eberle'))
  'swot-analiz' = @(, @('Person', 'Хайнц Вайрих', 'Heinz Weihrich'))
  'principialnye-peregovory' = @(@('Person', 'Роджер Фишер', 'Roger Fisher'), @('Person', 'Уильям Юри', 'William Ury'))
  'strategii-v-konflikte' = @(@('Person', 'Кеннет Томас', 'Kenneth Thomas'), @('Person', 'Ральф Килманн', 'Ralph Kilmann'))
  'aktivnoe-slushanie' = @(@('Person', 'Карл Роджерс', 'Carl Rogers'), @('Person', 'Ричард Фарсон', 'Richard Farson'))
  'rukovoditel-posrednik' = @(, @('Organization', 'Acas', 'Advisory, Conciliation and Arbitration Service'))
  'assertivnost-desc' = @(@('Person', 'Шэрон Бауэр', 'Sharon Bower'), @('Person', 'Гордон Бауэр', 'Gordon Bower'))
  'treugolnik-karpmana' = @(@('Person', 'Стивен Карпман', 'Stephen Karpman'), @('Person', 'Эйси Чой', 'Acey Choy'))
  'gtd' = @(, @('Person', 'Дэвид Аллен', 'David Allen'))
  'smart-celi' = @(, @('Person', 'Джордж Доран', 'George T. Doran'))
  'individualnyy-plan-razvitiya' = @(@('Person', 'Симон Босарт', 'Simon Beausaert'), @('Person', 'Миен Сегерс', 'Mien Segers'), @('Person', 'Вим Гейселарс', 'Wim Gijselaers'))
  'okno-dzhohari' = @(@('Person', 'Джозеф Лафт', 'Joseph Luft'), @('Person', 'Харрингтон Ингем', 'Harrington Ingham'))
  'dnevnik-nablyudeniy' = @(@('Person', 'Джада Ди Стефано', 'Giada Di Stefano'), @('Person', 'Франческа Джино', 'Francesca Gino'), @('Person', 'Гэри Пизано', 'Gary Pisano'), @('Person', 'Брэдли Стаатс', 'Bradley Staats'))
  'kak-prinimat-obratnuyu-svyaz' = @(@('Person', 'Шейла Хин', 'Sheila Heen'), @('Person', 'Дуглас Стоун', 'Douglas Stone'))
  'matrica-raci' = @(, @('Person', 'Ройстон Морган', 'Royston Morgan'))
  'model-drekslera-sibbeta' = @(@('Person', 'Аллан Дрекслер', 'Allan Drexler'), @('Person', 'Дэвид Сиббет', 'David Sibbet'))
  'strukturirovannoe-intervyu-star' = @(, @('Organization', 'Управление кадровой службы США', 'U.S. Office of Personnel Management'))
  'scenarnoe-planirovanie' = @(@('Person', 'Пьер Вак', 'Pierre Wack'), @('Person', 'Пол Шумейкер', 'Paul Schoemaker'))
  'karta-zainteresovannyh-storon' = @(@('Person', 'Колин Иден', 'Colin Eden'), @('Person', 'Фрэн Акерманн', 'Fran Ackermann'), @('Person', 'Джон Брайсон', 'John Bryson'))
  'analiz-silovogo-polya' = @(, @('Person', 'Курт Левин', 'Kurt Lewin'))
  'vybor-provaydera-obucheniya' = @(@('Person', 'Патрик Каталдо', 'Patrick Cataldo'), @('Person', 'Келли Бин', 'Kelly Bean'))
  'vnutrennie-trenery' = @(@('Person', 'Памела Хайндс', 'Pamela J. Hinds'), @('Person', 'Майкл Паттерсон', 'Michael Patterson'), @('Person', 'Джеффри Пфеффер', 'Jeffrey Pfeffer'))
  'nablyudenie-za-zanyatiem' = @(@('Person', 'Мэтью Крафт', 'Matthew A. Kraft'), @('Person', 'Дэвид Блазар', 'David Blazar'), @('Person', 'Дилан Хоган', 'Dylan Hogan'))
  'zapusk-nastavnichestva' = @(@('Person', 'Тэмми Аллен', 'Tammy D. Allen'), @('Person', 'Лиллиан Иби', 'Lillian T. Eby'), @('Person', 'Элизабет Ленц', 'Elizabeth Lentz'))
  'proverka-nastavnichestva' = @(@('Person', 'Лиллиан Иби', 'Lillian T. Eby'), @('Person', 'Майкл Флеминг', 'Michael Fleming'))
  'sovet-po-obucheniyu' = @(@('Person', 'Винс Юджинио', 'Vince Eugenio'), @('Person', 'Бутч Кинси', 'Butch Kinsey'))
  'samoocenka-komandy-obucheniya' = @(, @('Organization', 'Ассоциация развития талантов ATD', 'Association for Talent Development'))
  'obuchenie-klientov' = @(@('Person', 'Саймон Белл', 'Simon J. Bell'), @('Person', 'Андреас Айзингерих', 'Andreas B. Eisingerich'), @('Person', 'Сейгён Ау', 'Seigyoung Auh'))
  'programma-s-vuzom' = @(@('Person', 'Гударз Пуршариф', 'Goudarz Poursharif'), @('Person', 'Тамер Досс', 'Tamer Panagiotis Doss'), @('Person', 'Дэвид Стейнберг', 'David Steinberg'))
  'raznyy-uroven-v-gruppe' = @(, @('Person', 'Слава Калюга', 'Slava Kalyuga'))
  'pochemu-brosayut-kursy' = @(, @('Person', 'Рене Кизилчек', 'René F. Kizilcec'))
  'mnogourovnevaya-proverka' = @(, @('Organization', 'AIAG', 'Automotive Industry Action Group'))
  'pravilo-chatem-haus' = @(, @('Organization', 'Королевский институт международных отношений', 'Chatham House'))
  'chetyre-roli-korporativnogo-universiteta' = @(@('Person', 'Филипп Коло', 'Philipp Kolo'), @('Person', 'Райнер Штрак', 'Rainer Strack'), @('Person', 'Филипп Кава', 'Philippe Cavat'), @('Person', 'Розелинда Торрес', 'Roselinde Torres'), @('Person', 'Викрам Бхалла', 'Vikram Bhalla'))
  'desyat-modeley-korporativnogo-universiteta' = @(, @('Person', 'Роланд Дайзер', 'Roland Deiser'))
  'shest-blokov-korporativnogo-universiteta' = @(@('Person', 'Филипп Коло', 'Philipp Kolo'), @('Person', 'Райнер Штрак', 'Rainer Strack'), @('Person', 'Филипп Кава', 'Philippe Cavat'), @('Person', 'Розелинда Торрес', 'Roselinde Torres'), @('Person', 'Викрам Бхалла', 'Vikram Bhalla'))
  'sem-usloviy-korporativnogo-universiteta' = @(@('Person', 'Филипп Коло', 'Philipp Kolo'), @('Person', 'Райнер Штрак', 'Rainer Strack'), @('Person', 'Филипп Кава', 'Philippe Cavat'), @('Person', 'Розелинда Торрес', 'Roselinde Torres'), @('Person', 'Викрам Бхалла', 'Vikram Bhalla'))
  'zashchita-proekta-pered-rukovodstvom' = @(@('Person', 'Джордж Хейлмейер', 'George H. Heilmeier'), @('Person', 'Барбара Минто', 'Barbara Minto'), @('Person', 'Майкл Элли', 'Michael Alley'), @('Person', 'Стивен Тулмин', 'Stephen Toulmin'), @('Person', 'Джерри Вайсман', 'Jerry Weissman'), @('Person', 'Элисон Вуд Брукс', 'Alison Wood Brooks'))
  'princip-piramidy-minto' = @(, @('Person', 'Барбара Минто', 'Barbara Minto'))
  'zagolovok-slayda' = @(, @('Person', 'Майкл Элли', 'Michael Alley'))
  'voprosy-heylmeyera' = @(, @('Person', 'Джордж Хейлмейер', 'George H. Heilmeier'))
  'model-argumenta-tulmina' = @(, @('Person', 'Стивен Тулмин', 'Stephen Toulmin'))
  'trudnye-voprosy-na-zashchite' = @(@('Person', 'Джерри Вайсман', 'Jerry Weissman'), @('Person', 'Ларри Трейси', 'Larry Tracy'))
  'volnenie-pered-vystupleniem' = @(, @('Person', 'Элисон Вуд Брукс', 'Alison Wood Brooks'))
  'razbor-povestki-rukovodstva' = @(, @('Person', 'Билл Флинн', 'Bill Flynn'))
  'pauza-pered-ii' = @(, @('Person', 'Чи Хун Сон', 'Ji Hoon Song'))
  'hard-i-soft-skills' = @(@('Person', 'Деннис Лейкер', 'Dennis R. Laker'), @('Person', 'Джимми Пауэлл', 'Jimmy L. Powell'))
  'otkrytye-i-zakrytye-navyki' = @(@('Person', 'Стивен Йелон', 'Stephen Yelon'), @('Person', 'Кевин Форд', 'J. Kevin Ford'))
  'effektivnye-soveshchaniya' = @(@('Person', 'Джозеф Мроз', 'Joseph E. Mroz'), @('Person', 'Джозеф Аллен', 'Joseph A. Allen'))
  'povestka-iz-voprosov' = @(, @('Person', 'Стивен Рогельберг', 'Steven G. Rogelberg'))
  'vstrecha-odin-na-odin' = @(, @('Person', 'Стивен Рогельберг', 'Steven G. Rogelberg'))
  'reviziya-kalendarya' = @(@('Person', 'Ребекка Хайндс', 'Rebecca Hinds'), @('Person', 'Роберт Саттон', 'Robert I. Sutton'))
  'molchalivoe-chtenie' = @(, @('Person', 'Джефф Безос', 'Jeff Bezos'))
  'breynrayting-635' = @(, @('Person', 'Бернд Рорбах', 'Bernd Rohrbach'))
  'daci' = @(, @('Organization', 'Atlassian', ''))
  'korotkaya-planerka' = @(@('Person', 'Виктория Стрей', 'Viktoria Stray'), @('Person', 'Аллен Блюдорн', 'Allen C. Bluedorn'))
  'krossfunkcionalnoe-vzaimodeystvie' = @(@('Person', 'Ад Клейнгельд', 'Ad Kleingeld'), @('Person', 'Хелен ван Мирло', 'Heleen van Mierlo'), @('Person', 'Лидия Арендс', 'Lidia Arends'))
  'obeshchaniya-mezhdu-otdelami' = @(@('Person', 'Дональд Салл', 'Donald Sull'), @('Person', 'Чарльз Спиноза', 'Charles Spinosa'))
  'kto-chto-znaet' = @(@('Person', 'Гарольд Стассер', 'Garold Stasser'), @('Person', 'Уильям Титус', 'William Titus'))
  'koordinaciya-otnosheniy' = @(, @('Person', 'Джоди Хоффер Гиттелл', 'Jody Hoffer Gittell'))
  'proverka-kpi-otdelov' = @(@('Person', 'Ад Клейнгельд', 'Ad Kleingeld'), @('Person', 'Хелен ван Мирло', 'Heleen van Mierlo'), @('Person', 'Лидия Арендс', 'Lidia Arends'))
  'obshchie-okr' = @(, @('Organization', 'Google', ''))
  'adaptaciya-novyh-sotrudnikov' = @(, @('Person', 'Талия Бауэр', 'Talya Bauer'))
  'chetyre-c-adaptacii' = @(, @('Person', 'Талия Бауэр', 'Talya Bauer'))
  'chek-list-pered-vyhodom-novichka' = @(, @('Person', 'Ласло Бок', 'Laszlo Bock'))
  'baddi-dlya-novichka' = @(@('Person', 'Дон Клингхоффер', 'Dawn Klinghoffer'), @('Person', 'Кэндис Янг', 'Candice Young'), @('Person', 'Дейв Хаспас', 'Dave Haspas'))
  'pervyy-den-novichka' = @(@('Person', 'Дэниел Кейбл', 'Daniel Cable'), @('Person', 'Франческа Джино', 'Francesca Gino'), @('Person', 'Брэдли Стаатс', 'Bradley Staats'))
  'pyat-razgovorov-s-nachalnikom' = @(, @('Person', 'Майкл Уоткинс', 'Michael Watkins'))
  'karta-znakomstv-novichka' = @(@('Person', 'Кит Роллаг', 'Keith Rollag'), @('Person', 'Сальваторе Паризе', 'Salvatore Parise'), @('Person', 'Роб Кросс', 'Rob Cross'))
  'chetyre-shaga-instruktazha' = @(, @('Organization', 'Training Within Industry', 'TWI'))
  'vstrecha-s-novym-rukovoditelem' = @(@('Person', 'Стив Кадиган', 'Steve Cadigan'), @('Person', 'Стивен Мандершайд', 'Steven Manderscheid'), @('Person', 'Александр Ардичвили', 'Alexandre Ardichvili'))
  'chestnyy-rasskaz-o-rabote' = @(@('Person', 'Джин Филлипс', 'Jean Phillips'), @('Person', 'Дэвид Эрнест', 'David Earnest'), @('Person', 'Дэвид Аллен', 'David Allen'), @('Person', 'Рональд Лэндис', 'Ronald Landis'))
  'razgovor-pochemu-vy-ostaetes' = @(, @('Person', 'Ричард Финнеган', 'Richard Finnegan'))
  'audit-nagruzki-komandy' = @(@('Person', 'Селина Нери', 'Selina Neri'), @('Person', 'Роб Кросс', 'Rob Cross'), @('Person', 'Реб Ребел', 'Reb Rebele'), @('Person', 'Адам Грант', 'Adam Grant'))
  'karta-vliyaniya' = @(@('Person', 'Дэвид Кракхардт', 'David Krackhardt'), @('Person', 'Джеффри Хансон', 'Jeffrey Hanson'), @('Person', 'Селина Нери', 'Selina Neri'))
  'fidforvard' = @(, @('Person', 'Маршалл Голдсмит', 'Marshall Goldsmith'))
  'potencial-sotrudnika' = @(, @('Person', 'Селина Нери', 'Selina Neri'))
  'neyroplastichnost' = @(, @('Person', 'Элинор Магуайр', 'Eleanor Maguire'))
  'slabye-signaly' = @(@('Person', 'Джордж Дэй', 'George Day'), @('Person', 'Пол Шумейкер', 'Paul Schoemaker'))
  'forsayt-v-chetyre-voprosa' = @(, @('Person', 'Селина Нери', 'Selina Neri'))
  'diagnostika-gotovnosti-k-budushchemu' = @(, @('Person', 'Селина Нери', 'Selina Neri'))
  'sistemnoe-myshlenie' = @(, @('Person', 'Майкл Гудман', 'Michael Goodman'))
  'otuchenie' = @(@('Person', 'Анни Пешкам', 'Annie Peshkam'), @('Person', 'Давид Дюбуа', 'David Dubois'))
  'beta-eksperiment' = @(@('Person', 'Селина Нери', 'Selina Neri'), @('Person', 'Стефан Томке', 'Stefan Thomke'), @('Person', 'Джим Манзи', 'Jim Manzi'))
  'vnutrennee-predprinimatelstvo' = @(@('Person', 'Гиффорд Пинчот', 'Gifford Pinchot'), @('Person', 'Дональд Куратко', 'Donald Kuratko'), @('Person', 'Джеффри Хорнсби', 'Jeffrey Hornsby'), @('Person', 'Джеффри Ковин', 'Jeffrey Covin'))
  'krugi-obucheniya-s-klientami' = @(@('Person', 'Селина Нери', 'Selina Neri'), @('Person', 'Джеффри Дайер', 'Jeffrey Dyer'), @('Person', 'Кентаро Нобеока', 'Kentaro Nobeoka'))
  'procvetanie-na-rabote' = @(@('Person', 'Гретхен Спрейтцер', 'Gretchen Spreitzer'), @('Person', 'Кристин Порат', 'Christine Porath'))
  'osoznannyy-dosug' = @(@('Person', 'Параскевас Петру', 'Paraskevas Petrou'), @('Person', 'Лаура ден Дюлк', 'Laura den Dulk'), @('Person', 'Джордж Михаэлидис', 'George Michaelides'), @('Person', 'Селина Нери', 'Selina Neri'))
  'dacum' = @(, @('Organization', 'Центр образования и обучения для занятости Университета штата Огайо', 'Center on Education and Training for Employment, Ohio State University'))
  'razvivayushchie-zadaniya' = @(, $kbCcl)
  'ocenka-vyzov-podderzhka' = @(, $kbCcl)
  'obratnaya-svyaz-sbi' = @(, $kbCcl)
  'standart-assessment-centra' = @(, @('Organization', 'Международная рабочая группа по ассессмент-центрам', 'International Taskforce on Assessment Center Guidelines'))
  'addie' = @(, @('Organization', 'Университет штата Флорида', 'Florida State University'))
  'logicheskaya-model' = @(, @('Organization', 'Фонд Келлогга', 'W.K. Kellogg Foundation'))
  'organizaciya-na-osnove-navykov' = @(, @('Organization', 'Deloitte', ''))
  'obratnoe-nastavnichestvo' = @(, @('Organization', 'Harvard Business School', ''))
  '4c-id' = @(, @('Person', 'Йерун ван Мерриенбур', 'Jeroen van Merriënboer'))
  'rukovoditel-svyazuyushchiy' = @(@('Person', 'Джейми Рока', 'Jaime Roca'), @('Person', 'Салли Уайлд', 'Sari Wilde'))
}
$kbIndex = @{  h1 = 'База знаний'
  lead = 'Инструменты корпоративного обучения и развития: модели, методики и чек-листы, разобранные по шагам. Каждая страница — один инструмент: когда применять, как работает, типичные ошибки.'
  title = 'База знаний по корпоративному обучению и развитию персонала'
  desc = 'Инструменты корпоративного обучения и развития: модели, методики и чек-листы, разобранные по шагам. Когда применять, как работает, типичные ошибки.'
  keys = 'база знаний, корпоративное обучение, T&D, L&D, оценка эффективности обучения, модели обучения, Александр Пронин'
}


function Html-Esc([string]$t) { return $t.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;') }
function Md-Inline([string]$t) {
  $t = Html-Esc $t
  $t = [regex]::Replace($t, '\*\*(.+?)\*\*', '<strong>$1</strong>')
  $t = [regex]::Replace($t, '(?<![\*\w])\*(?![\s\*])(.+?)(?<![\s\*])\*(?![\*\w])', '<em>$1</em>')
  $t = [regex]::Replace($t, '\[([^\]]+)\]\((https?://[^)\s]+)\)', '<a href="$2" rel="noopener" target="_blank">$1</a>')
  # внутренние ссылки вида [текст](/consulting/...)
  $t = [regex]::Replace($t, '\[([^\]]+)\]\((/[^)\s]*)\)', '<a href="$2">$1</a>')
  return $t
}
# «## Частые вопросы»: каждый абзац вида «**Вопрос?** Ответ.» — вопрос с ответом; идут на страницу и в FAQPage
function Kb-Faq([string[]]$lines) {
  $sec = ''; $qa = @()
  foreach ($l in $lines) {
    if ($l -match '^## (.+)$') { $sec = $Matches[1].Trim(); continue }
    if ($sec -eq 'Частые вопросы' -and $l -match '^\*\*(.+?)\*\*\s+(.+)$') {
      $q = $Matches[1].Trim(); $a = ([regex]::Replace($Matches[2].Trim(), '\[([^\]]+)\]\([^)\s]*\)', '$1') -replace '\*\*', '')
      $qa += '{"@type": "Question", "name": ' + (JStr $q) + ', "acceptedAnswer": {"@type": "Answer", "text": ' + (JStr $a) + '}}'
    }
  }
  return ($qa -join ', ')
}
function Kb-FaqNode([string]$url, [string]$name, [string]$qa) {
  if (-not $qa) { return '' }
  return ",`n    {`n      `"@type`": `"FAQPage`",`n      `"@id`": `"$url#faq`",`n      `"url`": `"$url`",`n      `"name`": $(JStr $name),`n      `"inLanguage`": `"ru`",`n      `"mainEntity`": [$qa]`n    }"
}
function Kb-Slug([string]$text, [string]$topic) {
  $lw = $kbTopics[$topic].links
  foreach ($w in $lw.Keys) { if ($text -match [regex]::Escape($w)) { return "/consulting/baza/$topic/$($lw[$w])/" } }
  return $null
}
function Md-Formula([string]$tex) {
  # поддерживается вид «X = \frac{A}{B} \times 100\%» — выводится дробью на HTML, без сырого LaTeX
  $t = [regex]::Replace($tex.Trim(), '\\text\{([^}]*)\}', '$1')
  $m = [regex]::Match($t, '^(.*?)=\s*\\frac\{([^{}]*)\}\{([^{}]*)\}\s*(.*)$')
  if (-not $m.Success) { throw "Формула не распознана: $tex" }
  $tail = $m.Groups[4].Value.Replace('\times', '×').Replace('\%', '%').Trim()
  return '<div class="kb-formula" role="math" aria-label="' + (Html-Esc ($m.Groups[1].Value.Trim() + ' = (' + $m.Groups[2].Value.Trim() + ') / (' + $m.Groups[3].Value.Trim() + ') ' + $tail)) + '">' +
    '<span>' + (Html-Esc $m.Groups[1].Value.Trim()) + ' =</span><span class="kb-frac"><span>' + (Html-Esc $m.Groups[2].Value.Trim().Replace(' - ', ' − ')) + '</span><span>' + (Html-Esc $m.Groups[3].Value.Trim()) + '</span></span><span>' + (Html-Esc $tail) + '</span></div>'
}
function Kb-Para([string]$txt, [ref]$related, $o) {
  if ($script:kbSec -eq 'Частые вопросы' -and $txt -match '^\*\*(.+?)\*\*\s+(.+)$') {
    $fq = $Matches[1].Trim(); $fa = $Matches[2].Trim()
    return '<div class="svc-faq"><h3>' + (Md-Inline $fq) + '</h3><p>' + (Md-Inline $fa) + '</p></div>'
  }
  # абзац-источник («Источник: …», «Подробнее … в статье …») закрывает блок «Связанные инструменты»; строка курсивом целиком — подпись об авторе инструмента
  $src = $txt -match '^(Источник|Подробнее)' -and $txt -match '\]\(https?://'
  # статья ещё не вышла на bitobe.ru: вместо ссылки на источник строка о происхождении материала
  if (-not $src -and $txt -match '^(Материал из цикла|Подход разработан)') { $src = $true }
  if ($src -and $related.Value) { $o.Add('</div>'); $related.Value = $false }
  $cls = if ($src) { ' class="kb-source"' } elseif ($txt -match '^\*[^*].*[^*]\*$') { ' class="kb-author"' } else { '' }
  return "<p$cls>" + (Md-Inline $txt) + '</p>'
}
function Md-Html([string[]]$lines, [string]$topic) {
  $o = New-Object System.Collections.Generic.List[string]
  $para = @(); $list = $null; $items = @(); $related = $false; $i = 0; $script:kbSec = ''
  while ($i -lt $lines.Count) {
    $l = $lines[$i].TrimEnd()
    if ($list -and -not ($l -match '^(\s*- |\d+\. )')) { $o.Add("<$list>" + ($items -join '') + "</$list>"); $list = $null; $items = @() }
    if ($l -eq '') { if ($para.Count) { $o.Add((Kb-Para ($para -join ' ') ([ref]$related) $o)); $para = @() }; $i++; continue }
    if ($l -match '^## (.+)$') {
      if ($related) { $o.Add('</div>'); $related = $false }
      $script:kbSec = $Matches[1].Trim()
      if ($Matches[1] -eq 'Связанные инструменты') { $o.Add('<div class="kb-related">'); $related = $true }
      $o.Add('<h2>' + (Md-Inline $Matches[1]) + '</h2>'); $i++; continue }
    if ($l -match '^```') {
      $buf = @(); $i++; while ($i -lt $lines.Count -and -not ($lines[$i] -match '^```')) { $buf += $lines[$i]; $i++ }; $i++
      $o.Add((Md-Formula ($buf -join ' '))); continue }
    if ($l -match '^\|') {
      $rows = @(); while ($i -lt $lines.Count -and $lines[$i] -match '^\|') { $rows += $lines[$i].Trim(); $i++ }
      $cells = { param($r) ($r.Trim('|').Split('|') | % { $_.Trim() }) }
      $t = '<div class="kb-table"><table><thead><tr>' + ((& $cells $rows[0] | % { '<th>' + (Md-Inline $_) + '</th>' }) -join '') + '</tr></thead><tbody>'
      foreach ($r in $rows[2..($rows.Count - 1)]) {
        $c = @(& $cells $r); $first = Md-Inline $c[0]
        $href = if ($kbTopics[$topic].tableLinks -and $c[0] -match '^[А-ЯЁ][а-яё]+$') { Kb-Slug $c[0] $topic } else { $null }
        if ($href) { $first = '<a href="' + $href + '">' + $first + '</a>' }
        $t += '<tr><td>' + $first + '</td>' + (($c[1..($c.Count - 1)] | % { '<td>' + (Md-Inline $_) + '</td>' }) -join '') + '</tr>'
      }
      $o.Add($t + '</tbody></table></div>'); continue }
    if ($list -and $items.Count -and $l -match '^\s{2,}- (.+)$') {
      # вложенный список: строки с отступом добавляются к последнему пункту
      $sub = @(); while ($i -lt $lines.Count -and $lines[$i] -match '^\s{2,}- (.+)$') { $sub += '<li>' + (Md-Inline $Matches[1].TrimEnd()) + '</li>'; $i++ }
      $last = $items[-1]; $items[-1] = $last.Substring(0, $last.Length - 5) + '<ul>' + ($sub -join '') + '</ul></li>'; continue }
    if ($l -match '^- (.+)$' -or $l -match '^\d+\. (.+)$') {
      $txt = $Matches[1]; $kind = if ($l.StartsWith('- ')) { 'ul' } else { 'ol' }
      if ($list -and $list -ne $kind) { $o.Add("<$list>" + ($items -join '') + "</$list>"); $items = @() }
      $list = $kind
      if ($related) { $href = Kb-Related $txt $topic; if (-not $href) { Write-Host "  без ссылки (страницы пока нет): $txt"; $items += '<li>' + (Html-Esc $txt) + '</li>' } else { $items += '<li><a href="' + $href + '">' + (Html-Esc $txt) + '</a></li>' } }
      else { $items += '<li>' + (Md-Inline $txt) + '</li>' }
      $i++; continue }
    $para += $l; $i++
  }
  if ($list) { $o.Add("<$list>" + ($items -join '') + "</$list>") }
  if ($para.Count) { $o.Add((Kb-Para ($para -join ' ') ([ref]$related) $o)) }
  if ($related) { $o.Add('</div>') }
  return ($o -join "`n")
}
# все статьи базы: заголовок → адрес (для «Связанных инструментов», в том числе между темами)
$kbTitles = @()
foreach ($tdir in $kbTopics.Keys) {
  foreach ($f in (Get-ChildItem (Join-Path $Root "_src/baza/$tdir") -Filter '*.md')) {
    $md = [IO.File]::ReadAllText($f.FullName, $u8).Replace("`r`n", "`n").Split("`n")
    $ml = $md | Where-Object { $_ -like '`*`*Для выкладки.`*`**' } | Select-Object -First 1
    $kbTitles += @{ h1 = ($md[0] -replace '^#\s+', '').Trim(); path = [regex]::Match($ml, 'Адрес:\s*(\S+?)\.?\s+Title').Groups[1].Value; topic = $tdir }
  }
}
function Kb-Norm([string]$t) { return ($t.ToLower() -replace '[«»"]', '').Trim() }
function Kb-Related([string]$text, [string]$topic) {
  $n = Kb-Norm $text
  foreach ($k in $kbTitles) { if ((Kb-Norm $k.h1) -eq $n) { return $k.path } }
  foreach ($k in $kbTitles) { if ((Kb-Norm $k.h1).StartsWith($n)) { return $k.path } }
  if ($n.Length -gt 15) { foreach ($k in $kbTitles) { if ((Kb-Norm $k.h1).Contains($n)) { return $k.path } } }
  $pre = ($n -split ':')[0].Trim()
  foreach ($k in $kbTitles) { if ((Kb-Norm $k.h1).Split(':')[0].Trim() -eq $pre) { return $k.path } }
  # ссылка начинается с части заголовка до двоеточия (не короче двух слов)
  foreach ($k in $kbTitles) { $kp = (Kb-Norm $k.h1).Split(':')[0].Trim(); if ($k.h1.Contains(':') -and $kp.Contains(' ') -and $n.StartsWith($kp)) { return $k.path } }
  # почти совпадающий заголовок: доля общих слов не меньше 0,7 от слов ссылки
  $w = @($n -split '[^\p{L}\d]+' | Where-Object { $_.Length -gt 2 }); $best = $null; $bs = 0
  foreach ($k in $kbTitles) { $kw = @((Kb-Norm $k.h1) -split '[^\p{L}\d]+'); $hit = @($w | Where-Object { $kw -contains $_ }).Count; $sc = if ($w.Count) { $hit / $w.Count } else { 0 }; if ($sc -gt $bs) { $bs = $sc; $best = $k.path } }
  if ($bs -ge 0.7) { return $best }  $s = Kb-Slug $text $topic; if ($s) { return $s }
  foreach ($t2 in $kbTopics.Keys) { $s = Kb-Slug $text $t2; if ($s) { return $s } }
  return $null
}
function Kb-Crumbs($list) {
  $parts = @('<a href="/">Александр Пронин</a>', '<a href="/consulting/">Консалтинг</a>')
  for ($j = 0; $j -lt $list.Count; $j++) { $parts += $(if ($j -eq $list.Count - 1) { Html-Esc $list[$j][0] } else { '<a href="' + $list[$j][1] + '">' + (Html-Esc $list[$j][0]) + '</a>' }) }
  return '<nav class="kb-crumbs" aria-label="Хлебные крошки">' + ($parts -join '<span>/</span>') + '</nav>'
}
function Kb-Card([int]$n, [string]$href, [string]$title, [string]$desc) {
  return '<a class="kb-card" href="' + $href + '"><div class="kb-card-num">' + $n.ToString('00') + '</div><div class="kb-card-title">' + (Html-Esc $title) + '</div><div class="kb-card-desc">' + (Html-Esc $desc) + '</div><div class="kb-card-more">Читать →</div></a>'
}
function Kb-Node([string]$type, [string]$url, [string]$name, [string]$desc, [string]$extra) {
  return "{`n      `"@type`": `"$type`",`n      `"@id`": `"$url`",`n      `"url`": `"$url`",`n      `"name`": $(JStr $name),`n      `"description`": $(JStr $desc),`n      `"inLanguage`": `"ru`"$extra`n    }"
}

# строка «Эта тема — часть услуги …» в конце каждой статьи базы, перед «Связанными инструментами» (или перед строкой-источником)
$kbSvc = @{}
foreach ($t in 'razvitie-rukovoditeley', 'rukovoditel-i-komanda', 'kadrovyy-rezerv', 'liderstvo-i-ii', 'resheniya-i-problemy', 'peregovory-i-konflikty', 'lichnaya-effektivnost', 'celi') { $kbSvc[$t] = @('Программа развития руководителей', '/consulting/razvitie-rukovoditeley/') }
foreach ($t in 'strategicheskie-sessii', 'izmeneniya', 'cennosti') { $kbSvc[$t] = @('Проведение стратегических сессий', '/consulting/strategicheskie-sessii/') }
foreach ($t in 'ocenka-obucheniya', 'strategiya-obucheniya', 'diagnostika-potrebnostey', 'dizayn-obucheniya', 'nauka-obucheniya', 'perenos-obucheniya') { $kbSvc[$t] = @('Система корпоративного обучения', '/consulting/sistema-obucheniya/') }
function Kb-SvcLine([string]$bh, [string]$topic) {
  $s = $kbSvc[$topic]; if (-not $s) { Write-Host "  тема без услуги, ссылка на /consulting/uslugi/: $topic"; $s = @('Услуги', '/consulting/uslugi/') }
  $line = '<p>Эта тема — часть услуги «<a href="' + $s[1] + '">' + (Html-Esc $s[0]) + '</a>».</p>'
  $k = $bh.IndexOf('<div class="kb-related">')
  if ($k -lt 0) { $k = $bh.LastIndexOf('<p class="kb-source">'); if ($k -ge 0 -and $bh.Substring($k).TrimEnd() -notmatch '^<p class="kb-source">[\s\S]*?</p>$') { $k = -1 } }
  if ($k -lt 0) { return $bh + "`n" + $line }
  return $bh.Substring(0, $k) + $line + "`n" + $bh.Substring($k)
}
$crBaza = @('База знаний', '/consulting/baza/')

# ── Поиск: /js/poisk.js ищет по /js/poisk-index.json, индекс собирается здесь ──
# Правила отсечения окончаний попадают в индекс, браузер применяет к запросу те же самые.
$psStem = @(
  '^(.{3,})(?:ся|сь)$',
  '^(.{3,}?)(?:ениями|аниями|ениях|аниях|ением|анием|ениям|аниям|ение|ания|ение|ании|ения|ению|анию|ание|ений|аний|ении|остями|остью|ости|ость|остей|циями|циях|циям|цией|ция|ции|цию|ций|ировать|ируйте|ирует|ируют|ируем|ывать|ивать|ывает|ивает|ывают|ивают|ываем|иваем|ующий|ующая|ующие|ующих|ующего|ающий|ающие|ающих|иями|ями|ами|ыми|ими|ого|его|ому|ему|ией|иям|иях|ать|ять|ить|еть|уть|ает|яет|ают|яют|аем|яем|ите|йте|ишь|ешь|ала|яла|ила|ела|али|яли|или|ели|ало|ило|ая|яя|ое|ее|ие|ые|ый|ий|ой|ей|ом|ем|ам|ям|ах|ях|ую|юю|ых|их|ым|им|ов|ев|ия|ья|ию|ью|ии|ет|ут|ют|ит|ат|ят|ал|ял|ил|ел|а|я|о|е|и|ы|у|ю|ь|й)$',
  '^(.{4,}?)(?:иров|ирова|ива|ыва)$'
)
$psStop = 'а без бы был была были быть в вам вас ваш весь во вот все всё вы где да для до его ее её если есть еще ещё же за и из или им их к как какие какой когда кто ли мне может можно мой мы на над надо найти не нет нее неё них но о об он она они оно от по под после потом при про с сам свой себя со так также такое такой там то того тоже только том тот ты у уже чего чем что чтобы это этого этот эта эти я нужно нужен инструмент инструменты модели'
$psStopSet = @{}; foreach ($w in $psStop.Replace('ё', 'е').Split(' ')) { $psStopSet[$w] = 1 }
$psRe = @($psStem | ForEach-Object { New-Object regex($_) }); $psCache = @{}
$psWord = New-Object regex('[a-zа-я0-9]+'); $psCyr = New-Object regex('^[а-я]+$')
function Ps-Stems([string]$t) {
  $r = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($m in $psWord.Matches($t.ToLowerInvariant().Replace('ё', 'е').Replace('&', ''))) {
    $w = $m.Value; if ($psStopSet[$w]) { continue }
    if (-not $psCache.ContainsKey($w)) { $x = $w; if ($psCyr.IsMatch($x)) { foreach ($re in $psRe) { $x = $re.Replace($x, '$1') } }; $psCache[$w] = $x }
    [void]$r.Add($psCache[$w])
  }
  return , $r
}
$psPages = New-Object System.Collections.Generic.List[string]
$psHeads = New-Object 'System.Collections.Generic.SortedDictionary[string,object]' ([StringComparer]::Ordinal)
$psBody = New-Object 'System.Collections.Generic.SortedDictionary[string,object]' ([StringComparer]::Ordinal)
$psTopics = @($kbTopics.Keys | ForEach-Object { $kbTopics[$_].h1 })
# $cat — раздел в выдаче (список разделов в js/poisk.js); новости и мероприятия браузер берёт сам из /data/*.json, их пополняет бот.
# $topicNo — номер темы базы или -1, тогда вместо темы подпись $label; $from — время выхода, до него страница в поиске не видна
function Ps-Add([string]$path, [string]$h1, [string]$desc, [int]$topicNo, [string]$label, [string[]]$lines, [string]$keys = '', [string]$from = '', [string]$cat = 'baza') {
  $id = $psPages.Count
  $psPages.Add('{"c":"' + $cat + '","u":' + (JStr $path) + ',"t":' + (JStr $h1) + ',"d":' + (JStr $desc) + $(if ($topicNo -ge 0) { ',"s":' + $topicNo } else { ',"g":' + (JStr $label) }) + $(if ($keys) { ',"k":' + (JStr $keys) }) + $(if ($from) { ',"f":"' + $from + '"' }) + '}')
  $clean = $lines | ForEach-Object { [regex]::Replace($_, '\]\([^)]*\)', ']') }
  foreach ($part in @(@($psHeads, ($clean | Where-Object { $_ -match '^#' })), @($psBody, ($clean | Where-Object { $_ -notmatch '^#' })))) {
    foreach ($s in (Ps-Stems ($part[1] -join ' '))) { if (-not $part[0].ContainsKey($s)) { $part[0][$s] = New-Object System.Collections.Generic.List[int] }; $part[0][$s].Add($id) }
  }
}
function Ps-B36([int]$n) { $d = '0123456789abcdefghijklmnopqrstuvwxyz'; $r = ''; do { $r = $d[$n % 36] + $r; $n = [int][math]::Floor($n / 36) } while ($n); return $r }
# «основа:номера страниц»; номера — разности в системе по основанию 36; слова, которые есть почти везде, в индекс не идут
function Ps-Pack($dict) {
  $recs = foreach ($e in $dict.GetEnumerator()) { if ($e.Value.Count -le $psPages.Count * 0.4) { $prev = 0; $e.Key + ':' + (($e.Value | ForEach-Object { Ps-B36 ($_ - $prev); $prev = $_ }) -join ',') } }
  return ($recs -join ';')
}
# $first — раздел, находки из которого идут первыми; $live — поле с выдачей на этой же странице
function Ps-Form([bool]$live, [string]$ver, [string]$first = 'baza') {
  $ex = @('Обратная связь', 'Оценка обучения', 'Кадровый резерв', 'Нейросети', 'Мотивация') | ForEach-Object { '<a href="/poisk/?q=' + [uri]::EscapeDataString($_.ToLower()) + '" data-q="' + $_.ToLower() + '">' + $_ + '</a>' }
  return '<form class="poisk" role="search" action="/poisk/" method="get" data-first="' + $first + '"' + $(if ($live) { ' data-live data-index="/js/poisk-index.json?v=' + $ver + '"' } else { '' }) + '>' + "`n" +
    '<label class="sr-only" for="poisk">Поиск по сайту</label>' + "`n" +
    '<div class="poisk-row"><input id="poisk" name="q" type="search" placeholder="Что ищете?" autocomplete="off" enterkeyhint="search"/><button type="submit">Найти</button></div>' + "`n" +
    '<p class="poisk-ex">Часто нужно: ' + ($ex -join ' ') + "</p>`n</form>"
}
$llmsKb = @(); $llmsTopics = @()
$topicCards = @()
$tn = 0
foreach ($topic in $kbTopics.Keys) {
  $T = $kbTopics[$topic]; $tn++
  $tpath = "/consulting/baza/$topic/"
  $crTopic = @($T.h1, $tpath)
  $cards = @(); $cardByNum = @{}; $listLd = @(); $n = 0
  foreach ($f in (Get-ChildItem (Join-Path $Root "_src/baza/$topic") -Filter '*.md' | Sort-Object Name)) {
    $md = [IO.File]::ReadAllText($f.FullName, $u8).Replace("`r`n", "`n").Split("`n")
    $h1 = ($md[0] -replace '^#\s+', '').Trim()
    $metaLine = ($md | Where-Object { $_ -like '`*`*Для выкладки.`*`**' } | Select-Object -First 1)
    if (-not $metaLine) { throw "$($f.Name): нет блока «Для выкладки»" }
    $path = [regex]::Match($metaLine, 'Адрес:\s*(\S+?)\.?\s+Title').Groups[1].Value
    $title = [regex]::Match($metaLine, 'Title:\s*«(.+?)»\.\s*Description').Groups[1].Value
    $desc = [regex]::Match($metaLine, 'Description:\s*«(.+)»').Groups[1].Value
    if (-not ($path -and $title -and $desc)) { throw "$($f.Name): не разобран блок «Для выкладки»" }
    if (-not $path.StartsWith($tpath)) { throw "$($f.Name): адрес $path вне темы $tpath" }
    $body = $md | Select-Object -Skip 1 | Where-Object { $_ -ne $metaLine -and $_.Trim() -ne '---' }
    $n++
    $url = $site + $path
    $slug = $path.TrimEnd('/').Split('/')[-1]
    $pub = if ($kbPublishedAt[$slug]) { $kbPublishedAt[$slug] } else { @($kbPublished, $kbPublishedRu) }
    $html = (Kb-Crumbs @($crBaza, $crTopic, @($h1, $path))) + "`n<article>`n<h1>" + (Html-Esc $h1) + "</h1>`n" +
      '<div class="kb-meta">Александр Пронин · <time datetime="' + $pub[0] + '">' + $pub[1] + '</time></div>' + "`n" +
      '<div class="kb-body">' + "`n" + (Kb-SvcLine (Md-Html $body $topic) $topic) + "`n</div>`n</article>"
    # автор материала из строки курсивом после H1 → contributor в Article
    $contrib = ''; $names = @()
    $al = $body | Where-Object { $_ -match '^\*Автор[а-яё]*(?: [^—]+?)? — ' } | Select-Object -First 1
    $al2 = $body | Where-Object { $_ -match '^\*(Изложение — .+ по материалам |Основа — )' } | Select-Object -First 1
    if ($al) {
      # «Авторы модели — Татьяна Сайханова, Ольга Базылева и Нарек Степанян.»; должность после запятой отсекается: имя — два слова с заглавной
      # латинские имена в скобках убираем; «Лайл и Сигне Спенсер» → фамилия переносится на первое имя; допускаем три слова («Дана Гейнс Робинсон»)
      $parts = @(([regex]::Match(($al -replace '\s*\([^)]*\)', ''), '^\*Автор[а-яё]*(?: [^—]+?)? — ([^.]+)').Groups[1].Value -replace ' с коллегами', '' -split ',|;| и ') | ForEach-Object { $_.Trim() })
      $names = @(); for ($q = 0; $q -lt $parts.Count; $q++) {
        $pt = $parts[$q]
        if ($pt -cmatch '^[А-ЯЁ][а-яё]+$' -and $q + 1 -lt $parts.Count -and $parts[$q + 1] -cmatch '^[А-ЯЁ][а-яё]+ ([А-ЯЁ][а-яё]+)$') { $pt = "$pt $($Matches[1])" }
        if ($pt -cmatch "^[А-ЯЁ][а-яё]+( [А-ЯЁ][а-яё]+([-'][А-ЯЁ][а-яё]+)?){1,2}$") { $names += $pt }
      }
    }
    elseif ($al2) {
      # «Изложение — … по материалам консультанта Ольги Базылевой»: имя в родительном падеже, приводим по словарю
      $gen = [ordered]@{ 'Ольги Базылевой' = 'Ольга Базылева'; 'Николаса Сепеды' = 'Николас Сепеда'; 'Пола Тейлора' = 'Пол Тейлор'; 'Дарлин Расс-Эфт' = 'Дарлин Расс-Эфт'; 'Дэниела Чана' = 'Дэниел Чан' }
      $names = @($gen.Keys | Where-Object { $al2.Contains($_) } | ForEach-Object { $gen[$_] })
    }
    $names = @($names | ForEach-Object { $_ -replace 'Дрейфусы$', 'Дрейфус' } | Select-Object -Unique)
    if ($names.Count) { $contrib = ",`n      `"contributor`": [" + (($names | ForEach-Object { '{"@type": "Person", "name": ' + (JStr $_) + '}' }) -join ', ') + "]" }
    # авторы, которых не разобрать из строки курсивом: организации и латинские имена (ключ — последняя часть адреса)
    $slug = $path.TrimEnd('/').Split('/')[-1]
    if ($kbContribManual.ContainsKey($slug)) {
      $contrib = ",`n      `"contributor`": [" + (($kbContribManual[$slug] | ForEach-Object { '{"@type": "' + $_[0] + '", "name": ' + (JStr $_[1]) + $(if ($_[2]) { ', "alternateName": ' + (JStr $_[2]) } else { '' }) + '}' }) -join ', ') + "]"
    }    $extra = ",`n      `"headline`": $(JStr $h1),$($contrib.TrimStart(','))" + $(if ($contrib) { ',' } else { '' }) + "`n      `"author`": { `"@id`": `"$site/#person`" },`n      `"publisher`": { `"@id`": `"$site/#person`" },`n      `"datePublished`": `"$($pub[0])`",`n      `"dateModified`": `"$(if ($kbModified[$slug]) { $kbModified[$slug] } else { $pub[0] })`",`n      `"image`": `"$imgC`",`n      `"mainEntityOfPage`": `"$url`",`n      `"isPartOf`": { `"@id`": `"$site$tpath`" },`n      `"about`": { `"@type`": `"Thing`", `"name`": $(JStr $T.h1) }"
    $pages["kb-$topic-$($path.TrimEnd('/').Split('/')[-1])"] = @{
      path = $path; out = $path.Trim('/') + '/index.html'; img = $imgC; region = 'baza'; ogtype = 'article'; kb = $true
      crumbs = @(@('Консалтинг', '/consulting/'), $crBaza, $crTopic, @($h1, $path))
      title = $title; desc = $desc; keys = ''; content = $html; node = ((Kb-Node 'Article' $url $title $desc $extra) + (Kb-FaqNode $url $h1 (Kb-Faq $body)))
    }
    $cards += Kb-Card $n $path $h1 $desc; $cardByNum[$n] = $cards[-1]
    $llmsKb += "- [$h1]($url): $desc"
    Ps-Add $path $h1 $desc ($tn - 1) '' $body
    $listLd += '{"@type": "ListItem", "position": ' + $n + ', "url": "' + $url + '", "name": ' + (JStr $h1) + '}'
  }
  if ($T.groups) {
    # тема с подзаголовками: каждая карточка должна попасть ровно в одну группу
    $used = @($T.groups.Values | ForEach-Object { $_ }); if (($used | Sort-Object -Unique).Count -ne $used.Count -or $used.Count -ne $cards.Count -or @($used | Where-Object { -not $cardByNum.ContainsKey($_) }).Count) { throw "Группы темы $topic не совпадают с карточками ($($used.Count) из $($cards.Count))" }
    $body = ''; foreach ($g in $T.groups.Keys) { $body += '<h2 class="kb-group">' + (Html-Esc $g) + "</h2>`n" + '<div class="kb-cards">' + "`n" + (($T.groups[$g] | ForEach-Object { $cardByNum[$_] }) -join "`n") + "`n</div>`n" }
    $html = (Kb-Crumbs @($crBaza, $crTopic)) + "`n<h1>" + (Html-Esc $T.h1) + "</h1>`n" + '<p class="kb-lead">' + (Html-Esc $T.lead) + "</p>`n" + $body.TrimEnd()
  } else {
  $html = (Kb-Crumbs @($crBaza, $crTopic)) + "`n<h1>" + (Html-Esc $T.h1) + "</h1>`n" + '<p class="kb-lead">' + (Html-Esc $T.lead) + "</p>`n" + '<div class="kb-cards">' + "`n" + ($cards -join "`n") + "`n</div>"
  }
  # в конце хаба темы — ссылка на услугу
  $svcHub = @{
    'razvitie-rukovoditeley' = @('/consulting/razvitie-rukovoditeley/', 'Программа развития руководителей под задачи вашей компании')
    'kadrovyy-rezerv' = @('/consulting/razvitie-rukovoditeley/', 'Программа развития руководителей и кадрового резерва под задачи вашей компании')
    'strategicheskie-sessii' = @('/consulting/strategicheskie-sessii/', 'Проведение стратегической сессии для вашей управленческой команды')
    'ocenka-obucheniya' = @('/consulting/sistema-obucheniya/', 'Система обучения и оценка его эффективности в вашей компании')
    'strategiya-obucheniya' = @('/consulting/sistema-obucheniya/', 'Система корпоративного обучения, которая работает на стратегию')
    'diagnostika-potrebnostey' = @('/consulting/sistema-obucheniya/', 'Аудит и построение системы обучения в вашей компании')
    'perenos-obucheniya' = @('/consulting/sistema-obucheniya/', 'Система обучения, в которой знания доходят до работы')
    'resheniya-i-problemy' = @('/consulting/razvitie-rukovoditeley/', 'Программа развития руководителей под задачи вашей компании')
    'peregovory-i-konflikty' = @('/consulting/razvitie-rukovoditeley/', 'Программа развития руководителей под задачи вашей компании')
    'lichnaya-effektivnost' = @('/consulting/razvitie-rukovoditeley/', 'Программа развития руководителей под задачи вашей компании')
    'celi' = @('/consulting/razvitie-rukovoditeley/', 'Программа развития руководителей под задачи вашей компании')
  }
  # текст хаба: _src/baza-hubs/<тема>.md; часть до строки <!--cards--> идёт перед карточками, после неё — под карточками
  $hubFaq = ''
  $hubMd = Join-Path $Root "_src/baza-hubs/$topic.md"
  if (Test-Path $hubMd) {
    $hl = [IO.File]::ReadAllText($hubMd, $u8).Replace("`r`n", "`n").Split("`n")
    $cut = [array]::IndexOf($hl, '<!--cards-->'); if ($cut -lt 0) { throw "$topic.md: нет строки <!--cards-->" }
    $pre = if ($cut -gt 0) { $hl[0..($cut - 1)] } else { @() }; $post = $hl[($cut + 1)..($hl.Count - 1)]
    $k = $html.IndexOf('<h2 class="kb-group">'); if ($k -lt 0) { $k = $html.IndexOf('<div class="kb-cards">') }
    if (@($pre | Where-Object { $_.Trim() }).Count) { $html = $html.Substring(0, $k) + '<div class="kb-body kb-hub">' + "`n" + (Md-Html $pre $topic) + "`n</div>`n" + $html.Substring($k) }
    $html += "`n" + '<div class="kb-body kb-hub">' + "`n" + (Md-Html $post $topic) + "`n</div>"
    $hubFaq = Kb-FaqNode ($site + $tpath) $T.h1 (Kb-Faq $hl)
  }
  if ($svcHub[$topic]) { $html += "`n" + '<p class="kb-service">Услуга: <a href="' + $svcHub[$topic][0] + '">' + (Html-Esc $svcHub[$topic][1]) + '</a></p>' }
  $extra = ",`n      `"isPartOf`": { `"@id`": `"$site/consulting/baza/`" },`n      `"author`": { `"@id`": `"$site/#person`" },`n      `"mainEntity`": { `"@type`": `"ItemList`", `"itemListElement`": [$($listLd -join ', ')] }"
  $pages["kb-$topic"] = @{
    path = $tpath; out = $tpath.Trim('/') + '/index.html'; img = $imgC; region = 'baza'; kb = $true
    crumbs = @(@('Консалтинг', '/consulting/'), $crBaza, $crTopic)
    title = $T.title; desc = $T.desc; keys = $T.keys; content = $html; node = ((Kb-Node 'CollectionPage' ($site + $tpath) $T.title $T.desc $extra) + $hubFaq)
  }
  $topicCards += Kb-Card $tn $tpath $T.h1 $T.lead
  Ps-Add $tpath $T.h1 $T.desc -1 'Тема базы знаний' @()
  $llmsKb += ""; $llmsTopics += @{ h = $T.h1; url = $site + $tpath; lead = $T.lead; items = $llmsKb }; $llmsKb = @()
}
$html = (Kb-Crumbs @(, $crBaza)) + "`n<h1>" + (Html-Esc $kbIndex.h1) + "</h1>`n" + '<p class="kb-lead">' + (Html-Esc $kbIndex.lead) + "</p>`n<!--@POISK-->`n" + '<div id="poisk-out" aria-live="polite"></div>' + "`n" + '<div class="kb-cards" id="poisk-rest">' + "`n" + ($topicCards -join "`n") + "`n</div>`n" + '<script defer src="/js/poisk.js"></script>'
$pages['kb'] = @{
  path = '/consulting/baza/'; out = 'consulting/baza/index.html'; img = $imgC; region = 'baza'; kb = $true
  crumbs = @(@('Консалтинг', '/consulting/'), $crBaza)
  title = $kbIndex.title; desc = $kbIndex.desc; keys = $kbIndex.keys; content = $html
  node = (Kb-Node 'CollectionPage' "$site/consulting/baza/" $kbIndex.title $kbIndex.desc ",`n      `"author`": { `"@id`": `"$site/#person`" },`n      `"about`": { `"@id`": `"$site/#person`" }")
}

# ── Страницы услуг: /consulting/<адрес>/ ──────────────────────────────────────
# Тексты лежат в _src/uslugi/NN-*.md. Шапка до первой строки «---» (URL, Title, Description, Keywords, запросы) и блок после последней «---»
# на сайт не выводятся. «## H1: …» — заголовок, первый абзац после него — лид, «[Кнопка: Текст → …]» — кнопка в Telegram.
# Страницы собираются из того же блока <!--@region baza-->, что и база знаний.
$svcTg = 'https://t.me/Pronin_A_S'
function Svc-Inline([string]$t) {
  $t = Md-Inline $t
  $t = [regex]::Replace($t, '\[([^\]]+)\]\((/[^)\s]*)\)', '<a href="$2">$1</a>')
  $t = $t.Replace('Telegram: @Pronin_A_S', 'Telegram: <a href="' + $svcTg + '" rel="noopener" target="_blank">@Pronin_A_S</a>')
  $t = $t.Replace('ВКонтакте: vk.com/sansei4', 'ВКонтакте: <a href="https://vk.com/sansei4" rel="noopener" target="_blank">vk.com/sansei4</a>')
  return $t
}
function Svc-Btn([string]$label) { return '<p class="svc-cta"><a class="svc-btn" href="' + $svcTg + '" rel="noopener" target="_blank">' + (Html-Esc $label) + '</a></p>' }
$svcList = @()
foreach ($f in (Get-ChildItem (Join-Path $Root '_src/uslugi') -Filter '*.md' | Sort-Object Name)) {
  $lines = [IO.File]::ReadAllText($f.FullName, $u8).Replace("`r`n", "`n").Split("`n")
  $meta = @{}
  foreach ($l in $lines) { if ($l -match '^\*\*(URL|Title|Description|Keywords):\*\*\s*(.+)$') { $meta[$Matches[1]] = $Matches[2].Trim() } }
  foreach ($k in 'URL', 'Title', 'Description') { if (-not $meta[$k]) { throw "$($f.Name): нет поля $k" } }
  $seps = @(); for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -eq '---') { $seps += $i } }
  if ($seps.Count -lt 2) { throw "$($f.Name): нужны две строки «---»" }
  $body = $lines[($seps[0] + 1)..($seps[-1] - 1)]
  $h1 = ''; $lead = ''; $btn = 'Обсудить задачу'; $out = @(); $faq = @(); $sec = ''
  $i = 0
  while ($i -lt $body.Count) {
    $l = $body[$i]
    if ($l.Trim() -eq '') { $i++; continue }
    if ($l -match '^## H1:\s*(.+)$') { $h1 = $Matches[1].Trim(); $i++; continue }
    if ($l -match '^\[Кнопка:\s*(.+?)\s*→') { $btn = $Matches[1]; $out += Svc-Btn $btn; $i++; continue }
    if ($l -match '^## (.+)$') { $sec = $Matches[1].Trim(); $out += '<h2>' + (Html-Esc $sec) + '</h2>'; $i++; continue }
    # группа строк до пустой строки
    $g = @(); while ($i -lt $body.Count -and $body[$i].Trim() -ne '' -and $body[$i] -notmatch '^## ') { $g += $body[$i]; $i++ }
    if ($h1 -and -not $lead -and $out.Count -eq 0) { $lead = ($g -join ' '); $out += '<p class="kb-lead">' + (Svc-Inline $lead) + '</p>'; continue }
    if ($g[0] -match '^- ') { $out += '<ul>' + (($g | ForEach-Object { '<li>' + (Svc-Inline ($_ -replace '^- ', '')) + '</li>' }) -join '') + '</ul>'; continue }
    if ($g[0] -match '^\d+\. ') { $out += '<ol>' + (($g | ForEach-Object { '<li>' + (Svc-Inline ($_ -replace '^\d+\. ', '')) + '</li>' }) -join '') + '</ol>'; continue }
    if ($g[0] -match '^> ') {
      $q = $g | ForEach-Object { $_ -replace '^>\s?', '' }
      $out += '<blockquote class="svc-quote"><p>' + (Svc-Inline $q[0]) + '</p>' + $(if ($q.Count -gt 1) { '<cite>' + (Svc-Inline (($q[1..($q.Count - 1)]) -join ' ')) + '</cite>' } else { '' }) + '</blockquote>'
      continue
    }
    if ($sec -eq 'Частые вопросы') {
      foreach ($x in $g) {
        if ($x -notmatch '^\*\*(.+?)\*\*\s*(.+)$') { throw "$($f.Name): вопрос без ответа: $x" }
        $faq += , @($Matches[1].Trim(), $Matches[2].Trim())
        $out += '<div class="svc-faq"><h3>' + (Html-Esc $Matches[1].Trim()) + '</h3><p>' + (Svc-Inline $Matches[2].Trim()) + '</p></div>'
      }
      continue
    }
    # строки вида «**Задача:** …» идут отдельными абзацами, остальное склеивается в абзац
    if (($g | Where-Object { $_ -notmatch '^\*\*' }).Count -eq 0 -or $sec -eq 'Контакты') { foreach ($x in $g) { $out += '<p>' + (Svc-Inline $x) + '</p>' } }
    else { $out += '<p>' + (Svc-Inline ($g -join ' ')) + '</p>' }
  }
  if (-not $h1 -or -not $lead) { throw "$($f.Name): нет H1 или лида" }
  $out += Svc-Btn $btn
  $path = $meta.URL; $url = $site + $path
  $html = (Kb-Crumbs @(@('Услуги', '/consulting/uslugi/'), @($h1, $path))) + "`n<h1>" + (Html-Esc $h1) + "</h1>`n" + '<div class="kb-body svc">' + "`n" + ($out -join "`n") + "`n</div>"
  # в FAQPage — тот же текст, что виден на странице: ссылки заменяются их текстом, без markdown
  $qa = ($faq | ForEach-Object { '{"@type": "Question", "name": ' + (JStr $_[0]) + ', "acceptedAnswer": {"@type": "Answer", "text": ' + (JStr (([regex]::Replace($_[1], '\[([^\]]+)\]\([^)\s]*\)', '$1')) -replace '\*\*', '')) + '}}' }) -join ', '
  $node = "{`n      `"@type`": `"Service`",`n      `"@id`": `"$url#service`",`n      `"url`": `"$url`",`n      `"name`": $(JStr $h1),`n      `"description`": $(JStr $meta.Description),`n      `"provider`": { `"@id`": `"$site/#person`" },`n      `"areaServed`": { `"@type`": `"Country`", `"name`": `"Россия`" },`n      `"availableChannel`": { `"@type`": `"ServiceChannel`", `"serviceUrl`": `"$svcTg`" }`n    }"
  if ($faq.Count) { $node += ",`n    {`n      `"@type`": `"FAQPage`",`n      `"@id`": `"$url`",`n      `"url`": `"$url`",`n      `"name`": $(JStr $meta.Title),`n      `"inLanguage`": `"ru`",`n      `"mainEntity`": [$qa]`n    }" }
  $key = 'svc-' + ($path.Trim('/').Split('/')[-1])
  $pages[$key] = @{
    path = $path; out = $path.Trim('/') + '/index.html'; img = $imgC; region = 'baza'; kb = $true; ogtype = 'website'
    crumbs = @(@('Консалтинг', '/consulting/'), @('Услуги', '/consulting/uslugi/'), @($h1, $path))
    title = $meta.Title; desc = $meta.Description; keys = $meta.Keywords; content = $html; node = $node
  }
  $svcList += @{ h1 = $h1; path = $path; desc = $meta.Description; url = $url }
  Ps-Add $path $h1 $meta.Description -1 'Услуга' $body '' '' 'uslugi'
}
# компактный блок «Услуги» на /consulting/ (метка <!--@SERVICES--> в _src/site.html)
$n = 0; $svcMini = ($svcList | ForEach-Object { $n++; '<a class="svc-mini" href="' + $_.path + '"><span>' + $n.ToString('00') + '</span>' + (Html-Esc $_.h1) + '</a>' }) -join "`n"
$src = $src.Replace('<!--@SERVICES-->', $svcMini)
# страница /consulting/uslugi/ — все услуги
$n = 0; $svcCards = ($svcList | ForEach-Object { $n++; (Kb-Card $n $_.path $_.h1 $_.desc).Replace('Читать →', 'Подробнее →') }) -join "`n"
$svcHubTitle = 'Услуги: программы для руководителей, стратсессии, система обучения'
$svcHubDesc = 'Программы развития руководителей, проведение стратегических сессий, построение системы обучения и оценка его эффективности, модерация деловых мероприятий.'
$svcHubKeys = 'программы развития руководителей, проведение стратегической сессии, система обучения персонала, оценка эффективности обучения, модератор мероприятия, Александр Пронин'
$svcHubH1 = 'Услуги в корпоративном обучении и развитии руководителей'
$html = (Kb-Crumbs @(, @('Услуги', '/consulting/uslugi/'))) + "`n<h1>" + (Html-Esc $svcHubH1) + "</h1>`n" + '<div class="kb-body svc">' + "`n" +
  '<p class="kb-lead">Проектирую и провожу программы развития руководителей, готовлю и веду стратегические сессии, помогаю выстроить систему корпоративного обучения и оценку его эффективности, веду и модерирую деловые мероприятия. Работаю с первыми лицами, HR- и L&amp;D-командами.</p>' + "`n" +
  (Svc-Btn 'Обсудить задачу') + "`n</div>`n" + '<div class="kb-cards">' + "`n" + $svcCards + "`n</div>`n" + '<div class="kb-body svc">' + "`n" +
  "<h2>Как я работаю</h2>`n<ol><li><strong>Постановка задачи.</strong> Встреча с заказчиком: какой результат нужен и по каким признакам он будет виден.</li><li><strong>Диагностика и подготовка.</strong> Интервью с участниками, сбор данных, сценарий, программа или план мероприятия.</li><li><strong>Проведение.</strong> Модули программы, сессия или мероприятие.</li><li><strong>Результат.</strong> Отчёт, протокол решений, план действий с ответственными, сопровождение внедрения.</li></ol>`n" +
  "<h2>Форматы и география</h2>`n<p>Очно в Санкт-Петербурге и Москве, выезд в другие города, онлайн.</p>`n" +
  "<h2>Контакты</h2>`n" + '<p>Telegram: <a href="' + $svcTg + '" rel="noopener" target="_blank">@Pronin_A_S</a> · ВКонтакте: <a href="https://vk.com/sansei4" rel="noopener" target="_blank">vk.com/sansei4</a></p>' + "`n" + (Svc-Btn 'Обсудить задачу') + "`n</div>"
$items = @(); $n = 0; foreach ($x in $svcList) { $n++; $items += '{"@type": "ListItem", "position": ' + $n + ', "item": {"@id": "' + $x.url + '#service"}}' }
$pages['svc-hub'] = @{
  path = '/consulting/uslugi/'; out = 'consulting/uslugi/index.html'; img = $imgC; region = 'baza'; kb = $true; ogtype = 'website'
  crumbs = @(@('Консалтинг', '/consulting/'), @('Услуги', '/consulting/uslugi/'))
  title = $svcHubTitle; desc = $svcHubDesc; keys = $svcHubKeys; content = $html
  node = (Kb-Node 'CollectionPage' "$site/consulting/uslugi/" $svcHubTitle $svcHubDesc (",`n      `"author`": { `"@id`": `"$site/#person`" },`n      `"mainEntity`": { `"@type`": `"ItemList`", `"itemListElement`": [" + ($items -join ', ') + "] }"))
}

# ── Страница «Из роликов»: /consulting/roliki/ ────────────────────────────────
# Серии лежат в _src/roliki/NN.json (поля описаны в _src/roliki/README.md). Вышедшие попадают в страницу сразу,
# будущие — в <template>, их открывает js/roliki.js, когда наступит время выхода.
$rolH1 = 'Из роликов'
$rolLead = 'Здесь инструменты из мультиков «Корпоративное обучение, а не успешный успех». Найдите свою серию: рядом коротко, как пользоваться, и ссылка на подробный разбор.'
$rolTitle = 'Из роликов: инструменты из серии «Корпоративное обучение»'
$rolDesc = 'Инструменты из мультиков Александра Пронина «Корпоративное обучение, а не успешный успех»: по каждой серии коротко, как применить, и ссылка на разбор.'
$rolCards = @(); $rolFirst = ''
foreach ($f in (Get-ChildItem (Join-Path $Root '_src/roliki') -Filter '*.json' | Sort-Object Name)) {
  $r = [IO.File]::ReadAllText($f.FullName, $u8) | ConvertFrom-Json
  $no = [int]$f.BaseName
  $day = [datetime]::ParseExact($r.vyhod, 'yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture)
  $from = $day.ToString("yyyy-MM-dd'T'HH:mm':00+03:00'")
  $dayRu = $day.ToString('d MMMM yyyy', [Globalization.CultureInfo]::GetCultureInfo('ru-RU'))
  foreach ($l in $r.ssylki) { if (-not (Test-Path (Join-Path $Root $l[1].Trim('/'))) -and -not ($pages.Values | Where-Object { $_.path -eq $l[1] })) { throw "$($f.Name): нет страницы $($l[1])" } }
  $links = @($r.ssylki | ForEach-Object { '<li><a href="' + $_[1] + '">' + (Html-Esc $_[0]) + '</a></li>' })
  # ролик грузится только по нажатию: до этого на странице одна обложка (js/roliki.js меняет её на <video>)
  if (-not (Test-Path (Join-Path $Root "video/roliki/seriya-$no.mp4"))) { throw "Серия ${no}: нет файла video/roliki/seriya-$no.mp4" }
  $video = '<div class="rolik-video"><a class="rolik-play" href="/video/roliki/seriya-' + $no + '.mp4"><img src="/img/roliki/seriya-' + $no + '.webp" width="540" height="960" loading="lazy" alt="Смотреть серию ' + $no + ' «' + (Esc $r.nazvanie) + '»"/></a>' +
    $(if ($r.youtube) { '<a class="rolik-yt" href="' + (Esc $r.youtube) + '" rel="noopener" target="_blank">Смотреть на YouTube</a>' } else { '' }) + '</div>'
  $card = '<section class="rolik" id="seriya-' + $no + '">' + "`n" +
    $video + "`n" +
    '<div class="kb-body">' + "`n" + '<p class="rolik-num">Серия ' + $no + ' · <time datetime="' + $from + '">' + $dayRu + "</time></p>`n" +
    '<h2>' + (Html-Esc $r.instrument) + "</h2>`n" + '<p class="rolik-name">Ролик «' + (Html-Esc $r.nazvanie) + "»</p>`n" + (Md-Html $r.tekst 'liderstvo-i-ii') + "`n" +
    $(if ($links.Count) { '<ul class="rolik-links">' + ($links -join '') + "</ul>`n" } else { '' }) +
    "</div>`n</section>"
  $mini = '<section class="rolik-mini"><h2>Ролик об этом</h2>' + "`n$video`n</section>"
  if ([DateTimeOffset]::Parse($from) -gt [DateTimeOffset]::Now) {
    $card = '<template data-from="' + $from + '">' + "`n$card`n</template>"
    $mini = '<template data-from="' + $from + '">' + "`n$mini`n</template>"
  }
  if ($r.stranica) {
    $tp = $pages.Values | Where-Object { $_.path -eq $r.stranica } | Select-Object -First 1
    $at = if ($tp) { $tp.content.IndexOf('<p>Эта тема — часть услуги') } else { -1 }
    if ($at -lt 0) { throw "$($f.Name): некуда поставить ролик, $($r.stranica)" }
    $tp.content = $tp.content.Insert($at, "$mini`n") + "`n" + '<script defer src="/js/roliki.js"></script>'
  }
  $rolCards += $card; if (-not $rolFirst -or $from -lt $rolFirst) { $rolFirst = $from }
  Ps-Add "/consulting/roliki/#seriya-$no" $r.instrument "Серия $no, ролик «$($r.nazvanie)». Коротко, как пользоваться." -1 'Из роликов' $r.tekst "$($r.nazvanie) $($r.slova)" $from 'roliki'
}
# профили: публикации, СМИ, видео, благодарности и достижения берутся из вёрстки _src/site.html
function Ps-Text([string]$h) { return ([regex]::Replace([Net.WebUtility]::HtmlDecode([regex]::Replace($h, '<[^>]+>', ' ')), '\s+', ' ')).Trim() }
# у карточки без своей ссылки появляется id, и находка ведёт прямо на неё ($page#mesto-…); страница сама раскроет «Показать все» (showListItem в _src/site.html)
$psIds = @{}
function Ps-Cards([string]$open, [string]$cls, [string]$page, [string]$label, [string]$cat, [string]$srcCls = '', [string]$descCls = '') {
  $ids = @()
  foreach ($m in [regex]::Matches($src, $open)) {
    $end = $src.IndexOf($(if ($m.Value.StartsWith('<a')) { '</a>' } else { '<!--' }), $m.Index); $chunk = $src.Substring($m.Index, [math]::Min(2500, $src.Length - $m.Index))
    if ($m.Value.StartsWith('<a') -and $end -gt 0) { $chunk = $src.Substring($m.Index, $end - $m.Index) }
    $t = [regex]::Match($chunk, '<(\w+) class="' + $cls + '"[^>]*>([\s\S]*?)</\1>'); if (-not $t.Success) { throw "Поиск: карточка без $cls ($($m.Value))" }
    $title = Ps-Text $t.Groups[2].Value
    $desc = if ($descCls) { Ps-Text ([regex]::Match($chunk, '<(\w+) class="' + $descCls + '"[^>]*>([\s\S]*?)</\1>').Groups[2].Value) } else { '' }
    $href = [regex]::Match($m.Value, 'href="([^"]+)"').Groups[1].Value
    if (-not $href -or $href -match 'instagram\.com') {
      $id = 'mesto-' + [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($u8.GetBytes("$title $desc"))).Replace('-', '').Substring(0, 8).ToLower()
      if ($psIds[$id]) { throw "Поиск: две одинаковые карточки «$title»" }
      $psIds[$id] = 1; $ids += , @(($m.Index + $m.Value.IndexOf(' ')), " id=`"$id`""); $href = "$page#$id"
    }
    $from = if ($srcCls) { Ps-Text ([regex]::Match($chunk, 'class="' + $srcCls + '"[^>]*>([\s\S]*?)</').Groups[1].Value) } else { '' }
    if ($from -match 'bitobe') { $from = '' }
    Ps-Add ([Net.WebUtility]::HtmlDecode($href)) $title $desc -1 $(if ($from) { "$label, $from" } else { $label }) @() '' '' $cat
  }
  for ($i = $ids.Count - 1; $i -ge 0; $i--) { $script:src = $script:src.Insert($ids[$i][0], $ids[$i][1]) }
}
Ps-Add '/consulting/' 'Александр Пронин: консалтинг в корпоративном обучении' $pages['consulting'].desc -1 'Профиль' @() 'контакты телеграм' '' 'profil'
Ps-Add '/consulting/#c-comp' 'Ключевые компетенции' 'Чем занимается Александр Пронин в корпоративном обучении.' -1 'Профиль' @() '' '' 'profil'
Ps-Cards '<div class="comp-card[^>]*>' 'comp-text' '/consulting/' 'Компетенция' 'profil'
Ps-Add '/consulting/#c-edu' 'Образование' 'Где учился Александр Пронин.' -1 'Профиль' @() '' '' 'profil'
Ps-Cards '<div class="edu-item[^>]*>' 'edu-org' '/consulting/' 'Образование' 'profil' '' 'edu-prog'
Ps-Cards '<a class="article-item[^>]*>' 'art-title' '' 'Публикация' 'profil'
Ps-Cards '<a class="press-card[^>]*>' 'press-title' '' 'СМИ' 'profil' 'press-outlet'
Ps-Cards '<(?:a|div) class="video-card[^>]*>' 'vid-title' '/consulting/' 'Видео' 'profil' 'vid-platform'
Ps-Cards '<div class="award-card[^>]*>' 'award-text' '/consulting/' 'Благодарность' 'profil'
Ps-Add '/drone/' 'Александр Пронин (Starwij): гонки дронов FPV' $pages['drone'].desc -1 'Профиль пилота' @() 'дрон коптер федерация' '' 'drony'
Ps-Add '/drone/#d-cred' 'Статус и роли в гонках дронов' 'Федерация, категория, разряды, команда.' -1 'Профиль пилота' @() '' '' 'drony'
Ps-Cards '<div class="cred-card[^>]*>' 'cred-n' '/drone/' 'Статус и роли' 'drony' '' 'cred-text'
Ps-Cards '<div class="d-award-card[^>]*>' 'd-award-text' '/drone/' 'Достижение' 'drony' 'd-award-year'
Ps-Cards '<a class="d-press-card[^>]*>' 'd-press-title' '' 'СМИ о гонках' 'drony' 'd-press-outlet'
Ps-Cards '<a class="d-video-card[^>]*>' 'd-vid-title' '/drone/' 'Видео гонок' 'drony' 'd-vid-platform'
$psSyn = [IO.File]::ReadAllText((Join-Path $Root '_src/poisk-sinonimy.txt'), $u8).Replace("`r`n", "`n").Split("`n") | Where-Object { $_.Trim() -and $_ -notmatch '^#' } |
  ForEach-Object { '[' + (($_.Split(',') | ForEach-Object { JStr $_.Trim() }) -join ',') + ']' }
$psJson = '{"stem":[' + (($psStem | ForEach-Object { JStr $_ }) -join ',') + '],"stop":' + (JStr $psStop) + ',"syn":[' + ($psSyn -join ',') + '],"topics":[' + (($psTopics | ForEach-Object { JStr $_ }) -join ',') +
  "],`n`"pages`":[`n" + ($psPages -join ",`n") + "`n],`n`"heads`":" + (JStr (Ps-Pack $psHeads)) + ",`n`"body`":" + (JStr (Ps-Pack $psBody)) + "}`n"
[IO.File]::WriteAllText((Join-Path $Root 'js/poisk-index.json'), $psJson, $u8)
$psVer = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($u8.GetBytes($psJson))).Replace('-', '').Substring(0, 8).ToLower()
$pages['kb'].content = $pages['kb'].content.Replace('<!--@POISK-->', (Ps-Form $true $psVer))
# ── /poisk/ — поиск по всему сайту. Ссылки «Поиск» в меню передают раздел, откуда пришёл человек: ?iz=novosti ──
$psDesc = 'Поиск по сайту Александра Пронина: база знаний, услуги, новости, мероприятия, публикации и гонки дронов.'
$psSections = @(@('/consulting/baza/', 'База знаний'), @('/consulting/uslugi/', 'Услуги'), @('/consulting/news/', 'Новости'), @('/consulting/events/', 'Мероприятия'), @('/consulting/', 'Профиль: консалтинг'), @('/drone/', 'Гонки дронов'))
$html = '<nav class="kb-crumbs" aria-label="Хлебные крошки"><a href="/">Александр Пронин</a><span>/</span>Поиск</nav>' + "`n<h1>Поиск по сайту</h1>`n" + (Ps-Form $true $psVer) + "`n" + '<div id="poisk-out" aria-live="polite"></div>' + "`n" +
  '<div class="kb-related" id="poisk-rest"><h2>Разделы сайта</h2><ul>' + (($psSections | ForEach-Object { '<li><a href="' + $_[0] + '">' + $_[1] + '</a></li>' }) -join '') + "</ul></div>`n" + '<script defer src="/js/poisk.js"></script>'
$pages['poisk'] = @{
  path = '/poisk/'; out = 'poisk/index.html'; img = $imgHome; region = 'baza'; kb = $true; ogtype = 'website'; noindex = $true
  crumbs = @(, @('Поиск', '/poisk/'))
  title = 'Поиск по сайту — Александр Пронин'; desc = $psDesc; keys = ''; content = $html
  node = (Kb-Node 'WebPage' "$site/poisk/" 'Поиск по сайту' $psDesc '')
}
$html = (Kb-Crumbs @(, @($rolH1, '/consulting/roliki/'))) + "`n<h1>$rolH1</h1>`n" + '<p class="kb-lead">' + (Html-Esc $rolLead) + "</p>`n" +
  '<p class="kb-lead" id="roliki-pusto">Первая серия скоро выйдет. А пока можно поискать инструмент на сайте.</p>' + "`n" + ($rolCards -join "`n") + "`n" +
  '<h2 class="kb-group">Не нашли? Поищите по сайту</h2>' + "`n" + (Ps-Form $false '') + "`n" + '<script src="/js/roliki.js"></script>'
# пока ни одной серии нет, нет и страницы, и ссылок на неё (метки <!--@ROLIKI--> … <!--@/ROLIKI--> в _src/site.html)
$src = if ($rolCards.Count) { $src.Replace('<!--@ROLIKI-->', '').Replace('<!--@/ROLIKI-->', '').Replace('ROLIKI_FROM', $rolFirst) } else { [regex]::Replace($src, '<!--@ROLIKI-->[\s\S]*?<!--@/ROLIKI-->', '') }
if ($rolCards.Count) { $pages['roliki'] = @{
  path = '/consulting/roliki/'; out = 'consulting/roliki/index.html'; img = $imgC; region = 'baza'; kb = $true; ogtype = 'website'
  crumbs = @(@('Консалтинг', '/consulting/'), @($rolH1, '/consulting/roliki/'))
  title = $rolTitle; desc = $rolDesc; keys = ''; content = $html
  node = (Kb-Node 'CollectionPage' "$site/consulting/roliki/" $rolTitle $rolDesc ",`n      `"author`": { `"@id`": `"$site/#person`" }")
} }

foreach ($key in $pages.Keys) {
  $p = $pages[$key]
  $url = $site + $p.path
  $rk = if ($p.region) { $p.region } else { $key }
  $know = if ($p.kb) { $personKb } elseif ($key -like '*consulting') { $personC } elseif ($key -like '*drone') { $personD } else { $personAll }
  $personBody = if ($p.kb) { $personBodyKb } else { $personBodyMain }
  $crumbs = @('{"@type": "ListItem", "position": 1, "name": "Александр Пронин", "item": "' + $site + '/"}')
  $pos = 2
  foreach ($c in $p.crumbs) { $crumbs += '{"@type": "ListItem", "position": ' + $pos + ', "name": ' + (JStr $c[0]) + ', "item": "' + $site + $c[1] + '"}'; $pos++ }
  $node = if ($p.node) { $p.node } else {
    $mainEnt = if ($p.type -eq 'ProfilePage') { ",`n      `"mainEntity`": { `"@id`": `"$site/#person`" }" } else { '' }
    Kb-Node $p.type $url $p.title $p.desc (",`n      `"about`": { `"@id`": `"$site/#person`" }" + $mainEnt)
  }
  $ld = @"
<script type="application/ld+json">
{
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "Person",
      "@id": "$site/#person",
      "name": "Александр Пронин",
      "alternateName": "Starwij",
      "url": "$site/",
      "image": "$site/img/02f31c072f5a.jpg",
      $personBody,
      $know
    },
    $node,
    {
      "@type": "BreadcrumbList",
      "itemListElement": [$($crumbs -join ', ')]
    }
  ]
}
</script>
"@
  $head = @"
<title>$(Esc $p.title)</title>
<meta name="description" content="$(Esc $(if ($p.metaDesc) { $p.metaDesc } else { $p.desc }))"/>
$(if ($p['keys']) { "<meta name=`"keywords`" content=`"$(Esc $p['keys'])`"/>" } else { "<!-- -->" })
<meta name="author" content="Александр Пронин"/>$(if ($p.noindex) { "`n<meta name=`"robots`" content=`"noindex, follow`"/>" })
<link rel="canonical" href="$url"/>
<link rel="icon" href="/favicon.ico" sizes="any"/>
<link rel="icon" type="image/svg+xml" href="/favicon.svg"/>
<link rel="icon" type="image/png" sizes="120x120" href="/favicon-120.png"/>
<link rel="apple-touch-icon" href="/apple-touch-icon.png"/>
<meta property="og:type" content="$(if ($p.ogtype) { $p.ogtype } else { 'profile' })"/>
<meta property="og:locale" content="ru_RU"/>
<meta property="og:site_name" content="Александр Пронин"/>
<meta property="og:title" content="$(Esc $p.title)"/>
<meta property="og:description" content="$(Esc $p.desc)"/>
<meta property="og:url" content="$url"/>
<meta property="og:image" content="$($p.img)"/>
<meta property="og:image:width" content="1200"/>
<meta property="og:image:height" content="630"/>
<meta name="twitter:card" content="summary_large_image"/>
$ld
"@.Replace("`r`n", "`n")
  $head = $head.Replace("<!-- -->`n", "")
  if ($key -eq 'home') { $head = $head + "`n" + $hashRedirect.TrimEnd("`n") }
  if ($metrikaId) { $head = $head + "`n" + $metrika.Replace("`r`n", "`n").Replace('COUNTER_ID', $metrikaId).TrimEnd("`n") }

  $s = $src.Replace('<!--@HEAD-->', $head.TrimEnd("`n"))
  # блоки других страниц убираем
  $s = [regex]::Replace($s, '<!--@region (\S+)-->\n?([\s\S]*?)<!--@end-->\n?', {
      param($m) if ($m.Groups[1].Value -eq $rk) { $m.Groups[2].Value } else { '' } })
  # своя страница сразу открыта, без JS
  if ($key -ne 'home') {
    $s = [regex]::Replace($s, '(<div class="page-section[^"]*)(" id="' + [regex]::Escape($rk) + '")', '$1 active$2')
    $s = [regex]::Replace($s, '(class="back-btn)(" id="back-' + [regex]::Escape($rk) + '")', '$1 visible$2')
    $s = [regex]::Replace($s, '(class="mobile-bnav [^"]*)(" id="bnav-' + [regex]::Escape($rk) + '")', '$1 active$2')
  }
  $s = $s.Replace('POISK_IZ', $(if ($key -like 'svc-*') { 'uslugi' } else { 'baza' }))
  if ($p.content) { $s = $s.Replace('<!--@BAZA-->', $p.content) }
  $s = $s.Replace("<!DOCTYPE html>`n", "<!DOCTYPE html>`n<!-- Сгенерировано скриптом tools/build-pages.ps1 из _src/site.html. Руками не править: правки делать в _src/site.html и пересобрать. -->`n")
  if ($s.Contains('<!--@')) { throw "В $key остались метки сборки" }
  $out = Join-Path $Root $p.out
  New-Item -ItemType Directory -Force (Split-Path -Parent $out) | Out-Null
  [IO.File]::WriteAllText($out, $s, $u8)
  Write-Output ("{0,-18} {1,-50} {2,7:N0} байт" -f $key, $p.path, $u8.GetByteCount($s))
}

# sitemap.xml
$today = (Get-Date).ToString('yyyy-MM-dd')
$sm = "<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<urlset xmlns=`"http://www.sitemaps.org/schemas/sitemap/0.9`">`n"
foreach ($key in $pages.Keys) {
  if ($pages[$key].noindex) { continue }
  $pr = if ($key -eq 'home') { '1.0' } elseif ($key -in 'consulting', 'drone') { '0.9' } elseif ($pages[$key].kb) { '0.8' } else { '0.7' }
  $cf = if ($key -like 'news-*' -or $key -like 'events-*') { 'weekly' } else { 'monthly' }
  $sm += "  <url>`n    <loc>$site$($pages[$key].path)</loc>`n    <lastmod>$today</lastmod>`n    <changefreq>$cf</changefreq>`n    <priority>$pr</priority>`n  </url>`n"
}
$sm += "</urlset>`n"
[IO.File]::WriteAllText((Join-Path $Root 'sitemap.xml'), $sm, $u8)
Write-Output 'sitemap.xml обновлён'

# llms.txt — краткая карта сайта для нейросетей (формат llmstxt.org)
$L = @("# Александр Пронин", "",
  "> Личный сайт Александра Пронина. Два направления: консалтинг в корпоративном обучении и развитии персонала (T&D, L&D) и гонки дронов FPV. Александр Пронин — руководитель практики обучения и развития персонала в BITOBE (Санкт-Петербург), спортивный директор и соучредитель Федерации гонок дронов Санкт-Петербурга, FPV-пилот под ником Starwij.", "",
  "Сайт на русском языке. Материалы базы знаний можно цитировать со ссылкой на страницу.", "",
  "## Консалтинг в корпоративном обучении",
  "- [Профиль: консалтинг, T&D и L&D]($site/consulting/): $($pages['consulting'].desc)",
  "- [Новости]($site/consulting/news/): $($pages['news-consulting'].desc)",
  "- [Мероприятия]($site/consulting/events/): $($pages['events-consulting'].desc)",
  "- [База знаний]($site/consulting/baza/): $($kbIndex.lead)", "")
$L = $L[0..($L.Count - 2)] + $(if ($rolCards.Count) { @("- [Из роликов]($site/consulting/roliki/): $rolDesc") } else { @() }) + @("- [Услуги]($site/consulting/uslugi/): $svcHubDesc") + @($svcList | ForEach-Object { "- [Услуга: $($_.h1)]($($_.url)): $($_.desc)" }) + @("")
foreach ($t in $llmsTopics) { $L += "## База знаний: $($t.h)"; $L += "$($t.lead) Оглавление темы: $($t.url)"; $L += ""; $L += $t.items }
$L += @("## Гонки дронов",
  "- [Профиль: гонки дронов FPV]($site/drone/): $($pages['drone'].desc)",
  "- [Новости]($site/drone/news/): $($pages['news-drone'].desc)",
  "- [Соревнования]($site/drone/events/): $($pages['events-drone'].desc)", "",
  "## Профили",
  "- [Страница эксперта в BITOBE](https://bitobe.ru/komanda/pronin-aleksandr/)",
  "- [Эксперт РБК Компании](https://companies.rbc.ru/experts/25902/aleksandr-pronin/)",
  "- [Telegram](https://t.me/Pronin_A_S)",
  "- [ВКонтакте](https://vk.com/sansei4)",
  "- [Федерация гонок дронов Санкт-Петербурга](https://fgd.spb.ru)", "")
[IO.File]::WriteAllText((Join-Path $Root 'llms.txt'), (($L -join "`n").TrimEnd() + "`n"), $u8)
Write-Output 'llms.txt обновлён'