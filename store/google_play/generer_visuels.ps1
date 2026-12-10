param([string]$Repo)
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$out = Join-Path $Repo 'store\google_play'
New-Item -ItemType Directory -Force $out | Out-Null

# 1) Captures : 1320x2868 (ratio 2,17) -> 1434x2868 (ratio 2,0, maximum Google Play).
#    On n'ampute rien : on élargit en prolongeant la couleur du bord de chaque ligne.
$i = 1
foreach ($f in Get-ChildItem (Join-Path $Repo 'store\screenshots') -Filter 'MyFakt_AppStore_*.png' | Sort-Object Name) {
  $src = [System.Drawing.Bitmap]::FromFile($f.FullName)
  $h = $src.Height; $w = [int][math]::Ceiling($h / 2.0); $pad = [int](($w - $src.Width) / 2)
  $dst = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $g = [System.Drawing.Graphics]::FromImage($dst)
  $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $pad, $h)), (New-Object System.Drawing.Rectangle(0, 0, 1, $h)), 'Pixel')
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle(($pad + $src.Width), 0, ($w - $pad - $src.Width), $h)), (New-Object System.Drawing.Rectangle(($src.Width - 1), 0, 1, $h)), 'Pixel')
  $g.DrawImageUnscaled($src, $pad, 0)
  $g.Dispose()
  $dst.Save((Join-Path $out ("capture_$i.png")), [System.Drawing.Imaging.ImageFormat]::Png)
  "capture_$i.png ${w}x$h"
  $dst.Dispose(); $src.Dispose(); $i++
}

# 2) Image de présentation 1024x500.
$W = 1024; $H = 500
$bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAliasGridFit'
$g.Clear([System.Drawing.Color]::FromArgb(0, 3, 2))
# Halo vert derrière la mascotte.
$path = New-Object System.Drawing.Drawing2D.GraphicsPath
$path.AddEllipse(560, -120, 560, 740)
$br = New-Object System.Drawing.Drawing2D.PathGradientBrush($path)
$br.CenterColor = [System.Drawing.Color]::FromArgb(150, 20, 140, 70)
$br.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 0, 3, 2))
$g.FillPath($br, $path)

$fonts = New-Object System.Drawing.Text.PrivateFontCollection
$fonts.AddFontFile((Join-Path $Repo 'app\assets\fonts\Sora.ttf'))
$fam = $fonts.Families[0]
$white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(240, 255, 248))
$green = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(40, 240, 140))
$grey  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(170, 200, 190))

# Logo + nom.
$logo = [System.Drawing.Image]::FromFile((Join-Path $Repo 'app\assets\icon\logo_mark.png'))
$g.DrawImage($logo, 52, 52, 64, 64)
$g.DrawString('MyFakt', (New-Object System.Drawing.Font($fam, 30, [System.Drawing.FontStyle]::Bold, 'Pixel')), $white, 122, 66)

# Accroche (mêmes mots que les captures).
$big = New-Object System.Drawing.Font($fam, 62, [System.Drawing.FontStyle]::Bold, 'Pixel')
$g.DrawString('Tu paies', $big, $white, 46, 150)
$g.DrawString('trop cher.', $big, $green, 46, 222)
$g.DrawString('On te le prouve.', $big, $white, 46, 294)
$g.DrawString('Scanne ta facture, découvre tes économies.', (New-Object System.Drawing.Font($fam, 24, [System.Drawing.FontStyle]::Regular, 'Pixel')), $grey, 50, 392)

# Mascotte.
$m = [System.Drawing.Image]::FromFile((Join-Path $Repo 'app\assets\mascot\fakto.png'))
$g.DrawImage($m, 640, 50, 400, 400)

$g.Dispose()
$bmp.Save((Join-Path $out 'image_presentation_1024x500.png'), [System.Drawing.Imaging.ImageFormat]::Png)
'image_presentation_1024x500.png'
$bmp.Dispose(); $logo.Dispose(); $m.Dispose()
