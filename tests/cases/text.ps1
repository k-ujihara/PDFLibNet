# Text extraction, PDFPage.ExtractText and PDFPage.HasText
param($dll, $fonts, $out)
. $PSScriptRoot\common.ps1
function Get-Rect($x, $y, $w, $h) { New-Object Drawing.Rectangle $x, $y, $w, $h }

# Soft hyphens and zero width spaces in ActualText must not get into the text
$w = Open-Pdf "$data\actualtext.pdf"
foreach ($word in 'search', 'beta', 'zero', 'Caps', 'exam-', 'plain') { Test-Equal "actualtext find $word" (Find-Text $w $word $true) 1 }
foreach ($word in 'search', 'zero', 'beta') { Test-Equal "actualtext whole word $word" (Find-Text $w $word $true $true) 1 }
foreach ($mode in 'layout', 'reading', 'raw') {
  [void]$w.ExportText("$out\$mode.txt", 1, 1, ($mode -eq 'layout'), ($mode -eq 'raw'))
  $t = [IO.File]::ReadAllText("$out\$mode.txt")
  Write-Result "actualtext export $mode" ($t.Contains('search') -and $t -notmatch "[$([char]0xAD)$([char]0x200B)]") $t.Length
}
$w.Dispose()

foreach ($dpi in 72, 150) {
  $w = Open-Pdf "$data\text-plain.pdf"; $w.RenderDPI = $dpi; $p = $w.Pages[1]
  Test-Equal "$dpi dpi top left" $p.ExtractText((Get-Rect 40 25 130 40)).Trim() 'TopLeft'
  Test-Equal "$dpi dpi top right" $p.ExtractText((Get-Rect 240 25 130 40)).Trim() 'TopRight'
  Test-Equal "$dpi dpi bottom" $p.ExtractText((Get-Rect 40 225 130 40)).Trim() 'Bottom'
  Test-Equal "$dpi dpi empty area" $p.ExtractText((Get-Rect 40 100 100 50)) ''
  Test-Equal "$dpi dpi outside" $p.ExtractText((Get-Rect 1000 1000 50 50)) ''
  Test-Equal "$dpi dpi zero size" $p.ExtractText((Get-Rect 0 0 0 0)) ''
  $w.Dispose()
  # name, rectangle around TopLeft, a point on it, a blank point
  foreach ($k in @('plain', 40, 25, 130, 40, 80, 45, 80, 130), @('crop', 10, 25, 130, 40, 50, 45, 50, 130), @('rot90', 235, 40, 40, 130, 255, 80, 150, 80)) {
    $w = Open-Pdf "$data\text-$($k[0]).pdf"; $w.RenderDPI = $dpi; $p = $w.Pages[1]
    Test-Equal "$dpi dpi $($k[0]) text" $p.ExtractText((Get-Rect $k[1] $k[2] $k[3] $k[4])).Trim() 'TopLeft'
    Test-Equal "$dpi dpi $($k[0]) HasText on text" $p.HasText($k[5], $k[6]) $true
    Test-Equal "$dpi dpi $($k[0]) HasText on blank" $p.HasText($k[7], $k[8]) $false
    Test-Equal "$dpi dpi $($k[0]) HasText outside" $p.HasText(5000, -5) $false
    $w.Dispose()
  }
}
Complete-Test
