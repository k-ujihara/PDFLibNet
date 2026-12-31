# Shared helpers. A test prints PASS/FAIL lines, and DONE when it gets to the end
$ErrorActionPreference = 'Stop'
[void][Reflection.Assembly]::LoadFrom($dll)
Add-Type -AssemblyName System.Drawing
$data = Join-Path $PSScriptRoot '..\data' | Resolve-Path | ForEach-Object ProviderPath

function Write-Result($name, [bool]$ok, $detail) {
  [Console]::Out.WriteLine("$(if ($ok) {'PASS'} else {'FAIL'}) $name [$detail]")
}
function Test-Equal($name, $got, $want) { Write-Result $name ($got -ceq $want) $got }
function Open-Pdf($path) {
  $w = New-Object PDFLibNet.PDFWrapper
  if (!$w.LoadPDF($path)) { throw "cannot load $path" }
  $w
}
function Find-Text($w, $text, $exactCase = $false, $wholeWord = $false) {
  $w.FindText($text, 1, 'PDFSearchFromdBegin', $exactCase, $false, $true, $true, $wholeWord)
}
# A grid of 40x40 pixels as R,G,B values
function Get-Samples($bitmap) {
  foreach ($y in 0..39) { foreach ($x in 0..39) {
    $c = $bitmap.GetPixel([int][Math]::Floor(($x + .5) * $bitmap.Width / 40), [int][Math]::Floor(($y + .5) * $bitmap.Height / 40))
    $c.R; $c.G; $c.B
  } }
}
function Get-DarkPixels($bitmap) {
  $n = 0
  for ($y = 0; $y -lt $bitmap.Height; $y += 2) { for ($x = 0; $x -lt $bitmap.Width; $x += 2) {
    if ($bitmap.GetPixel($x, $y).GetBrightness() -lt .5) { $n++ }
  } }
  $n
}
function Complete-Test { [Console]::Out.WriteLine('DONE') }
