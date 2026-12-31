# A huge mask must be drawn in a reasonable time (the runner stops it otherwise)
param($dll, $fonts, $out, $name)
. $PSScriptRoot\common.ps1
$w = Open-Pdf "$data\malformed\$name.pdf"; $w.CurrentPage = 1; $w.RenderDPI = 72
$t = [Diagnostics.Stopwatch]::StartNew(); $r = $w.RenderPage([IntPtr]::Zero, $true, $false)
Write-Result $name $r "$($t.ElapsedMilliseconds)ms"
$w.Dispose()
Complete-Test
