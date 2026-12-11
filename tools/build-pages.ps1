# Сборка страниц a-pronin.ru из одного исходника _src/site.html.
#
# Сайт — семь отдельных адресов (так поисковики видят консалтинг и дроны как разные страницы):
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
    desc  = 'Александр Пронин: консалтинг в корпоративном обучении и развитии персонала (T&D, L&D), руководитель практики BITOBE. Спортивный директор Федерации гонок дронов Санкт-Петербурга, FPV-пилот Starwij.'
    keys  = 'Александр Пронин, корпоративное обучение, развитие персонала, T&D, L&D, консалтинг, BITOBE, гонки дронов, FPV, ФГД СПб, Санкт-Петербург'
  }
  'consulting' = @{
    path = '/consulting/'; out = 'consulting/index.html'; img = $imgC; type = 'ProfilePage'; crumbs = @(@('Консалтинг', '/consulting/'))
    title = 'Консалтинг в корпоративном обучении, T&D и L&D — Александр Пронин, BITOBE'
    desc  = 'Консалтинг в корпоративном обучении и развитии персонала: стратегия T&D и L&D, программы для руководителей, управленческие резервы, работа с HiPo, фасилитация стратегических сессий. Александр Пронин, руководитель практики BITOBE, Санкт-Петербург.'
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
    title = 'Мероприятия по корпоративному обучению и развитию персонала — Александр Пронин'
    desc  = 'Форумы, конкурсы, стратегические сессии и лектории по корпоративному обучению и развитию персонала с участием Александра Пронина: предстоящие и прошедшие.'
    keys  = 'мероприятия корпоративное обучение, HR форум, стратегическая сессия, лекторий BITOBE, Александр Пронин'
  }
  'drone' = @{
    path = '/drone/'; out = 'drone/index.html'; img = $imgD; type = 'ProfilePage'; crumbs = @(@('Гонки дронов', '/drone/'))
    title = 'Гонки дронов FPV в Санкт-Петербурге — Александр Пронин (Starwij), ФГД СПб'
    desc  = 'Александр Пронин (Starwij) — спортивный директор и соучредитель Федерации гонок дронов Санкт-Петербурга, судья соревнований, FPV-пилот, капитан команды. Гонки дронов в СПб, Ленинградской и Псковской областях.'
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
    title = 'Соревнования по гонкам дронов в Санкт-Петербурге — календарь | Александр Пронин'
    desc  = 'Соревнования по гонкам дронов в Санкт-Петербурге и регионах Северо-Запада: ближайшие старты и итоги прошедших.'
    keys  = 'соревнования гонки дронов, гонки дронов Санкт-Петербург, календарь соревнований FPV, ФГД СПб'
  }
}

function Esc([string]$t) { return $t.Replace('&', '&amp;').Replace('"', '&quot;').Replace('<', '&lt;') }
function JStr([string]$t) { return '"' + $t.Replace('\', '\\').Replace('"', '\"') + '"' }

# Person — общий для всех страниц
$personC = '"knowsAbout": ["Корпоративное обучение", "Развитие персонала", "T&D консалтинг", "L&D консалтинг", "Обучение руководителей", "Управленческий резерв", "HiPo", "Фасилитация"]'
$personD = '"knowsAbout": ["Гонки дронов", "FPV", "Судейство соревнований по гонкам дронов", "Организация спортивных соревнований"]'
$personAll = '"knowsAbout": ["Корпоративное обучение", "Развитие персонала", "T&D", "L&D консалтинг", "Гонки дронов", "FPV"]'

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

foreach ($key in $pages.Keys) {
  $p = $pages[$key]
  $url = $site + $p.path
  $know = if ($key -like '*consulting') { $personC } elseif ($key -like '*drone') { $personD } else { $personAll }
  $crumbs = @('{"@type": "ListItem", "position": 1, "name": "Александр Пронин", "item": "' + $site + '/"}')
  $pos = 2
  foreach ($c in $p.crumbs) { $crumbs += '{"@type": "ListItem", "position": ' + $pos + ', "name": ' + (JStr $c[0]) + ', "item": "' + $site + $c[1] + '"}'; $pos++ }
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
      "image": "$($p.img)",
      "jobTitle": ["Руководитель практики обучения и развития персонала BITOBE", "Спортивный директор Федерации гонок дронов Санкт-Петербурга"],
      "worksFor": [
        { "@type": "Organization", "name": "BITOBE", "url": "https://bitobe.ru" },
        { "@type": "SportsOrganization", "name": "Федерация гонок дронов Санкт-Петербурга", "url": "https://fgd.spb.ru" }
      ],
      "address": { "@type": "PostalAddress", "addressLocality": "Санкт-Петербург", "addressCountry": "RU" },
      "sameAs": ["https://companies.rbc.ru/experts/25902/aleksandr-pronin/", "https://bitobe.ru/team/4573/", "https://vk.com/sansei4", "https://t.me/Pronin_A_S"],
      $know
    },
    {
      "@type": "$($p.type)",
      "@id": "$url",
      "url": "$url",
      "name": $(JStr $p.title),
      "description": $(JStr $p.desc),
      "inLanguage": "ru",
      "about": { "@id": "$site/#person" }$(if ($p.type -eq 'ProfilePage') { ",`n      `"mainEntity`": { `"@id`": `"$site/#person`" }" })
    },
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
<meta name="description" content="$(Esc $p.desc)"/>
<meta name="keywords" content="$(Esc $p.keys)"/>
<meta name="author" content="Александр Пронин"/>
<link rel="canonical" href="$url"/>
<link rel="icon" href="/favicon.ico" sizes="any"/>
<link rel="icon" type="image/svg+xml" href="/favicon.svg"/>
<link rel="icon" type="image/png" sizes="120x120" href="/favicon-120.png"/>
<link rel="apple-touch-icon" href="/apple-touch-icon.png"/>
<meta property="og:type" content="profile"/>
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
  if ($key -eq 'home') { $head = $head + "`n" + $hashRedirect.TrimEnd("`n") }
  if ($metrikaId) { $head = $head + "`n" + $metrika.Replace("`r`n", "`n").Replace('COUNTER_ID', $metrikaId).TrimEnd("`n") }

  $s = $src.Replace('<!--@HEAD-->', $head.TrimEnd("`n"))
  # блоки других страниц убираем
  $s = [regex]::Replace($s, '<!--@region (\S+)-->\n?([\s\S]*?)<!--@end-->\n?', {
      param($m) if ($m.Groups[1].Value -eq $key) { $m.Groups[2].Value } else { '' } })
  # своя страница сразу открыта, без JS
  if ($key -ne 'home') {
    $s = [regex]::Replace($s, '(<div class="page-section[^"]*)(" id="' + [regex]::Escape($key) + '")', '$1 active$2')
    $s = [regex]::Replace($s, '(class="back-btn)(" id="back-' + [regex]::Escape($key) + '")', '$1 visible$2')
    $s = [regex]::Replace($s, '(class="mobile-bnav [^"]*)(" id="bnav-' + [regex]::Escape($key) + '")', '$1 active$2')
  }
  $s = $s.Replace("<!DOCTYPE html>`n", "<!DOCTYPE html>`n<!-- Сгенерировано скриптом tools/build-pages.ps1 из _src/site.html. Руками не править: правки делать в _src/site.html и пересобрать. -->`n")
  if ($s.Contains('<!--@')) { throw "В $key остались метки сборки" }
  $out = Join-Path $Root $p.out
  New-Item -ItemType Directory -Force (Split-Path -Parent $out) | Out-Null
  [IO.File]::WriteAllText($out, $s, $u8)
  Write-Output ("{0,-18} {1,-22} {2,7:N0} байт" -f $key, $p.path, $u8.GetByteCount($s))
}

# sitemap.xml
$today = (Get-Date).ToString('yyyy-MM-dd')
$sm = "<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<urlset xmlns=`"http://www.sitemaps.org/schemas/sitemap/0.9`">`n"
foreach ($key in $pages.Keys) {
  $pr = if ($key -eq 'home') { '1.0' } elseif ($key -in 'consulting', 'drone') { '0.9' } else { '0.7' }
  $cf = if ($key -like 'news-*' -or $key -like 'events-*') { 'weekly' } else { 'monthly' }
  $sm += "  <url>`n    <loc>$site$($pages[$key].path)</loc>`n    <lastmod>$today</lastmod>`n    <changefreq>$cf</changefreq>`n    <priority>$pr</priority>`n  </url>`n"
}
$sm += "</urlset>`n"
[IO.File]::WriteAllText((Join-Path $Root 'sitemap.xml'), $sm, $u8)
Write-Output 'sitemap.xml обновлён'
