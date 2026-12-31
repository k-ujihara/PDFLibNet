# JPEG images in a PDF, and exporting to JPEG
param($dll, $fonts, $out)
. $PSScriptRoot\common.ps1
$want = $null
foreach ($n in 'rgb444', 'rgb420', 'rgb422rst', 'progressive', 'cmyk', 'gray', 'arithmetic', 'bits12', 'truncated', 'corrupt') {
  $w = Open-Pdf "$data\jpeg\$n.pdf"; $b = $w.Pages[1].GetBitmap([double]72, $true); $b.Save("$out\$n.png")
  $s = @(Get-Samples $b); $b.Dispose()
  if (!$want) { $want = $s }
  if ($n -in 'arithmetic', 'bits12', 'truncated', 'corrupt') { Write-Result "$n does not crash" $true '' }
  else {
    $d = 0
    for ($i = 0; $i -lt $s.Count; $i += 3) {
      if ($n -eq 'gray') { $d += 3 * [Math]::Abs($s[$i] - (.299 * $want[$i] + .587 * $want[$i + 1] + .114 * $want[$i + 2])) }
      else { foreach ($k in 0..2) { $d += [Math]::Abs($s[$i + $k] - $want[$i + $k]) } }
    }
    $d /= $s.Count
    $limit = if ($n -eq 'cmyk') { 25 } else { 12 } # DeviceCMYK colors are duller than RGB
    $spread = ($s | Measure-Object -Minimum -Maximum); Write-Result "$n picture" ($d -lt $limit -and $spread.Maximum - $spread.Minimum -gt 150) "difference $([Math]::Round($d, 1))"
  }
  $w.CurrentPage = 1; $w.RenderDPI = 72; $r = $w.RenderPage([IntPtr]::Zero, $true, $false)
  $b = New-Object Drawing.Bitmap 300, 200; $g = [Drawing.Graphics]::FromImage($b); $h = $g.GetHdc()
  $w.ClientBounds = New-Object Drawing.Rectangle 0, 0, 300, 200; $draw = $w.DrawPageHDC($h)
  $g.ReleaseHdc($h); $g.Dispose(); $b.Dispose(); $w.Dispose()
  Write-Result "$n draw" ($r -and $draw) "render $r draw $draw"
}
$size = foreach ($q in 30, 90) {
  $w = Open-Pdf "$data\jpeg\rgb444.pdf"; $x = $w.ExportJpg("$out\q$q.jpg", 1, 1, 144, $q, -1); $w.Dispose()
  Test-Equal "export quality $q" $x 0
  (Get-Item "$out\q$q.jpg").Length
}
Write-Result 'quality changes the size' ($size[0] -lt $size[1]) "$($size -join ' ')"
Complete-Test
