# Оповещение поисковиков (Яндекс, Bing и др.) об изменённых страницах через IndexNow.
# Запуск после выкладки на GitHub Pages (дождаться, пока сайт обновится):
#   powershell -ExecutionPolicy Bypass -File tools/indexnow.ps1                 — все адреса из sitemap.xml
#   powershell -ExecutionPolicy Bypass -File tools/indexnow.ps1 -Urls https://a-pronin.ru/consulting/uslugi/   — выборочно
# Ключ публичный по протоколу IndexNow (не секрет): файл https://a-pronin.ru/1930c9cbfdbde30515061773d06af40f.txt лежит в корне репозитория.
# Ответ 200 или 202 — адреса приняты. Не отправлять одни и те же адреса много раз в день.
param([string[]]$Urls)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
$hostName = 'a-pronin.ru'
$key = '1930c9cbfdbde30515061773d06af40f'
if (-not $Urls) {
  $sm = Join-Path (Split-Path -Parent $PSScriptRoot) 'sitemap.xml'
  $Urls = @([regex]::Matches([IO.File]::ReadAllText($sm), '<loc>([^<]+)</loc>') | ForEach-Object { $_.Groups[1].Value })
}
$body = @{ host = $hostName; key = $key; keyLocation = "https://$hostName/$key.txt"; urlList = @($Urls) } | ConvertTo-Json -Depth 3
$r = Invoke-WebRequest 'https://api.indexnow.org/indexnow' -Method Post -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType 'application/json; charset=utf-8' -UseBasicParsing
Write-Output "IndexNow: $($r.StatusCode), адресов: $($Urls.Count)"