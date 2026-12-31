# Every font file has to show something, and too many operands must not change the drawing
param($dll, $fonts, $out)
. $PSScriptRoot\common.ps1
foreach ($f in @(Get-ChildItem "$data\fonts\*.pdf") + @(Get-ChildItem "$fonts\*.pdf")) {
  $w = Open-Pdf $f.FullName; $b = $w.Pages[1].GetBitmap([double]144, $true); $b.Save("$out\$($f.BaseName).png")
  $n = Get-DarkPixels $b
  # The font in badfont.pdf is broken on purpose: it only must not crash
  Write-Result "render $($f.BaseName)" ($f.BaseName -eq 'badfont' -or $n -gt 200) "$n dark pixels"
  $b.Dispose(); $w.Dispose()
}
$hashes = foreach ($n in 5, 32, 33, 40) {
  $w = Open-Pdf "$data\operands$n.pdf"; $w.CurrentPage = 1
  $ok = $w.RenderPage([IntPtr]::Zero, $true, $false); $x = $w.ExportJpg("$out\operands$n.jpg", 1, 1, 72, 80, -1); $w.Dispose()
  Write-Result "$n operands" ($ok -and $x -eq 0) "render $ok export $x"
  (Get-FileHash "$out\operands$n.jpg" -Algorithm SHA256).Hash
}
Test-Equal 'operands give the same picture' @($hashes | Select-Object -Unique).Count 1
Complete-Test
