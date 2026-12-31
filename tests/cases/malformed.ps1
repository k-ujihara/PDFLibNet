# Damaged and hostile files: every call may fail, but the process has to stay alive and still handle a good file
param($dll, $fonts, $out, $name)
. $PSScriptRoot\common.ps1
$pdf = "$data\malformed\$name.pdf"; $good = "$data\ok.pdf"; $begin = 'PDFSearchFromdBegin'
$w = New-Object PDFLibNet.PDFWrapper
function Invoke-Step($step, $block) {
  try { $r = & $block; [Console]::Out.WriteLine("  $step $r") }
  catch { $x = $_.Exception.GetBaseException(); [Console]::Out.WriteLine("  $step threw $($x.GetType().Name)") }
}
Invoke-Step 'load' { $w.LoadPDF($pdf) }
Invoke-Step 'page count' { $w.PageCount }
Invoke-Step 'setup' { $w.CurrentPage = 1; $w.RenderDPI = 72 }
Invoke-Step 'render' { $w.RenderPage([IntPtr]::Zero, $true, $false) }
Invoke-Step 'render again' { $w.RenderPage([IntPtr]::Zero, $true, $false) }
Invoke-Step 'export' { $w.ExportJpg("$out\a.jpg", 1, 1, 72, 80, -1) }
Invoke-Step 'render thread' { $w.RenderPageThread([IntPtr]::Zero, $true); Start-Sleep -Milliseconds 300 }
Invoke-Step 'export 1-99' { $w.ExportJpg("$out\a.jpg", 1, 99, 72, 80, -1) }
Invoke-Step 'export 0' { $w.ExportJpg("$out\a.jpg", 0, 0, 72, 80, -1) }
Invoke-Step 'find' { $w.FindText('abc', 1, $begin, $false, $false, $true, $true) }
Invoke-Step 'find from 99' { $w.FindText('abc', 99, 'PDFSearchFromCurrent', $false, $false, $true, $true) }
Invoke-Step 'find first' { $w.FindFirst('abc', $begin, $false, $false) }
Invoke-Step 'find next' { $w.FindNext('abc') }
Invoke-Step 'info' { "$($w.Title)$($w.Author) $($w.Outline.Count)" }
Invoke-Step 'coordinates' { $w.PointUserToDev((New-Object Drawing.PointF 1, 1)).X }
Invoke-Step 'text' { $w.ExportText("$out\a.txt", 1, 1, $true, $false) }
Invoke-Step 'text 1-99' { $w.ExportText("$out\a.txt", 1, 99, $true, $false) }
Invoke-Step 'print' { $w.PrintToFile("$out\a.ps", 1, 1) }
Invoke-Step 'print 1-99' { $w.PrintToFile("$out\a.ps", 1, 99) }
Invoke-Step 'links' { @($w.GetLinks(1)).Count }
Invoke-Step 'links 99' { @($w.GetLinks(99)).Count }
Invoke-Step 'fonts' { $w.NoEmbedFontExists() }
if ($w.PageCount -gt 0) {
  $p = $w.Pages[1]
  Invoke-Step 'page text' { $p.Text.Length }
  Invoke-Step 'page images' { $p.ImagesCount }
  Invoke-Step 'page size' { "$($p.Width)x$($p.Height)" }
  Invoke-Step 'page bitmap' { $null -ne $p.GetBitmap(100, 100) }
  Invoke-Step 'page area' { $p.ExtractText((New-Object Drawing.Rectangle 0, 0, 50, 50)).Length }
  Invoke-Step 'thumbnail' { $null -ne $p.LoadThumbnail(50, 50) }
}
$bad = New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($pdf)); $fine = New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($good))
Invoke-Step 'load from stream' { $w.LoadPDF([IO.Stream]$bad) }
Test-Equal 'good stream' $w.LoadPDF([IO.Stream]$fine) $true
$w.CurrentPage = 1; Test-Equal 'good stream renders' $w.RenderPage([IntPtr]::Zero, $true, $false) $true
Test-Equal 'good file' $w.LoadPDF($good) $true
$w.CurrentPage = 1; Test-Equal 'good file renders' $w.RenderPage([IntPtr]::Zero, $true, $false) $true
[void]$w.ExportJpg("$out\good.jpg", 1, 1, 72, 80, -1); Write-Result 'good file exports' ((Get-Item "$out\good.jpg").Length -gt 1000) ''
$w.Dispose()
Complete-Test
