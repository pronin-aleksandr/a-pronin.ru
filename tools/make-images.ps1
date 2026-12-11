param([string]$Root)
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
function C($h) { [Drawing.ColorTranslator]::FromHtml($h) }
function RoundRect($g, $brush, $x, $y, $w, $h, $r) {
  $p = New-Object Drawing.Drawing2D.GraphicsPath
  $p.AddArc($x, $y, 2*$r, 2*$r, 180, 90); $p.AddArc($x+$w-2*$r, $y, 2*$r, 2*$r, 270, 90)
  $p.AddArc($x+$w-2*$r, $y+$h-2*$r, 2*$r, 2*$r, 0, 90); $p.AddArc($x, $y+$h-2*$r, 2*$r, 2*$r, 90, 90); $p.CloseFigure()
  $g.FillPath($brush, $p)
}
function NewG($bmp) { $g = [Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'; $g.InterpolationMode = 'HighQualityBicubic'; $g }
function SaveJpg($bmp, $path) {
  $enc = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | ? MimeType -eq 'image/jpeg'
  $ps = New-Object Drawing.Imaging.EncoderParameters(1); $ps.Param[0] = New-Object Drawing.Imaging.EncoderParameter([Drawing.Imaging.Encoder]::Quality, [long]86)
  $bmp.Save($path, $enc, $ps)
}

# ---- фавикон 120×120 (как apple-touch-icon: тёмно-синий, «АП», золотая точка) ----
$n = 120; $b = New-Object Drawing.Bitmap $n, $n; $g = NewG $b; $g.Clear([Drawing.Color]::Transparent)
RoundRect $g (New-Object Drawing.SolidBrush (C '#0E1A2B')) 0 0 $n $n 26
$f = New-Object Drawing.Font('Georgia', 42, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
$sf = New-Object Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
$g.DrawString('АП', $f, [Drawing.Brushes]::White, (New-Object Drawing.RectangleF(0, 4, $n, $n)), $sf)
$g.FillEllipse((New-Object Drawing.SolidBrush (C '#C7A76C')), 86, 22, 12, 12)
$b.Save((Join-Path $Root 'favicon-120.png'), [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $b.Dispose()

# ---- превью для соцсетей 1200×630 ----
function Og($out, $photos, $bg, $accent, $kicker, $title, $sub, $url) {
  $W = 1200; $H = 630; $b = New-Object Drawing.Bitmap $W, $H; $g = NewG $b
  $g.Clear((C $bg))
  # фото справа (одно или два), обрезка по высоте
  $pw = if ($photos.Count -eq 1) { 470 } else { 300 }
  $x0 = $W - $pw * $photos.Count
  for ($i = 0; $i -lt $photos.Count; $i++) {
    $im = [Drawing.Image]::FromFile($photos[$i])
    $scale = [Math]::Max($pw / $im.Width, $H / $im.Height)
    $sw = $pw / $scale; $sh = $H / $scale; $sx = ($im.Width - $sw) / 2; $sy = [Math]::Max(0, ($im.Height - $sh) * 0.15)
    $g.DrawImage($im, (New-Object Drawing.RectangleF(($x0 + $i * $pw), 0, $pw, $H)), (New-Object Drawing.RectangleF($sx, $sy, $sw, $sh)), [Drawing.GraphicsUnit]::Pixel)
    $im.Dispose()
  }
  # мягкий переход от фона к фото
  $grad = New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.Point(($x0 - 1), 0)), (New-Object Drawing.Point(($x0 + 160), 0)), (C $bg), [Drawing.Color]::FromArgb(0, (C $bg)))
  $grad.WrapMode = 'TileFlipX'; $g.FillRectangle($grad, $x0, 0, 158, $H)
  $ac = New-Object Drawing.SolidBrush (C $accent)
  $fk = New-Object Drawing.Font('Segoe UI', 20, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
  $ft = New-Object Drawing.Font('Georgia', 66, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
  $fs = New-Object Drawing.Font('Georgia', 28, [Drawing.FontStyle]::Italic, [Drawing.GraphicsUnit]::Pixel)
  $fu = New-Object Drawing.Font('Segoe UI', 20, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
  $L = 72; $tw = $x0 - $L - 40
  $g.DrawString($kicker.ToUpper(), $fk, $ac, $L, 120)
  $g.FillRectangle($ac, $L, 166, 64, 3)
  $g.DrawString($title, $ft, [Drawing.Brushes]::White, (New-Object Drawing.RectangleF($L, 196, $tw, 170)))
  $g.DrawString($sub, $fs, (New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(205, 255, 255, 255))), (New-Object Drawing.RectangleF($L, 372, $tw, 130)))
  $g.DrawString($url, $fu, $ac, $L, 540)
  SaveJpg $b $out; $g.Dispose(); $b.Dispose()
}
$img = Join-Path $Root 'img'
Og (Join-Path $img 'og-consulting.jpg') @("$img\02f31c072f5a.jpg") '#0F1B2D' '#C8A84B' 'T&D · L&D · консалтинг' "Александр`nПронин" 'Консалтинг в корпоративном обучении и развитии руководителей' 'a-pronin.ru/consulting'
Og (Join-Path $img 'og-drone.jpg') @("$img\e03e9dfe056c.jpg") '#111118' '#FF5500' 'Starwij · FPV · ФГД СПб' "Гонки`nдронов" 'Спортивный директор Федерации гонок дронов Санкт-Петербурга' 'a-pronin.ru/drone'
Og (Join-Path $img 'og-home.jpg') @("$img\02f31c072f5a.jpg", "$img\e03e9dfe056c.jpg") '#0F1B2D' '#C8A84B' 'Консалтинг · гонки дронов' "Александр`nПронин" 'Обучение и развитие персонала. Гонки дронов FPV' 'a-pronin.ru'
'ok'
