# Searching with different kinds of fonts
param($dll, $fonts, $out)
. $PSScriptRoot\common.ps1
$japanese = [string][char]0x65E5 + [char]0x672C
$files = @(@("$data\fonts\base14.pdf", 'Sphinx'), @("$data\fonts\cff.pdf", 'ABBA'), @("$fonts\truetype.pdf", 'Hamburgefonts'))
foreach ($f in $files) {
  $n = [IO.Path]::GetFileNameWithoutExtension($f[0]); $q = $f[1]; $w = Open-Pdf $f[0]
  $c = $w.FindText($q, 1, 'PDFSearchFromdBegin', $false, $false, $true, $true); $r = $w.SearchResults
  Write-Result "$n find" ($c -ge 1 -and $r.Count -eq $c -and $r[0].Page -eq 1) $c
  Write-Result "$n FindFirst" ($w.FindFirst($q, 'PDFSearchFromdBegin', $false, $true) -ge 1) $q
  Write-Result "$n part of a word" ((Find-Text $w $q.Substring(0, 3)) -ge 1) $q.Substring(0, 3)
  Test-Equal "$n part, whole word only" (Find-Text $w $q.Substring(0, 3) $false $true) 0
  Write-Result "$n ignore case" ((Find-Text $w $q.ToLower()) -ge 1) $q.ToLower()
  Test-Equal "$n missing word" (Find-Text $w 'zqxjv') 0
  Test-Equal "$n missing Japanese" (Find-Text $w $japanese) 0
  $w.Dispose()
}
if (Test-Path "$fonts\japanese.pdf") {
  $w = Open-Pdf "$fonts\japanese.pdf"
  Write-Result 'japanese find' ((Find-Text $w $japanese) -ge 1) ''
  Test-Equal 'japanese missing' (Find-Text $w ([string][char]0x6771 + [char]0x4EAC)) 0
  Write-Result 'japanese text' $w.Pages[1].Text.Contains($japanese) ''
  $w.Dispose()
} else { [Console]::Out.WriteLine('SKIP japanese (Yu Mincho is not installed)') }
$w = Open-Pdf "$data\pages40.pdf"
Test-Equal 'text of page 7' (($w.Pages[7].Text -split '\s+' | Where-Object { $_ }) -join ' ') 'Page 7'
Test-Equal 'start page out of range' $w.FindText('abc', 99, 'PDFSearchFromCurrent', $false, $false, $true, $true) 0
$w.Dispose()
Complete-Test
