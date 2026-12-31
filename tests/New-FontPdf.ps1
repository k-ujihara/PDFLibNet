# Makes test files with embedded Windows fonts. They are made on each run, because the fonts must not be redistributed
param([Parameter(Mandatory = $true)][string]$OutDir)
$ErrorActionPreference = 'Stop'
$latin1 = [Text.Encoding]::GetEncoding(28591)
function Get-Stream([byte[]]$bytes, $entries) { "<<$entries/Length $($bytes.Length)>>stream`n" + $latin1.GetString($bytes) + "`nendstream" }
function Write-Pdf($name, $text, [string[]]$fontObjects) {
  $content = "BT /F 9 Tf 20 270 Td $text Tj 0 -40 Td /F 14 Tf $text Tj 0 -60 Td /F 30 Tf $text Tj ET"
  $objects = @('<</Type/Catalog/Pages 2 0 R>>', '<</Type/Pages/Kids[3 0 R]/Count 1>>',
    '<</Type/Page/Parent 2 0 R/MediaBox[0 0 400 300]/Contents 4 0 R/Resources<</Font<</F 5 0 R>>>>>>',
    (Get-Stream $latin1.GetBytes($content) '')) + $fontObjects
  $s = New-Object Text.StringBuilder "%PDF-1.4`n"; $offsets = @()
  for ($i = 0; $i -lt $objects.Count; $i++) { $offsets += $s.Length; [void]$s.Append("$($i + 1) 0 obj`n").Append($objects[$i]).Append("`nendobj`n") }
  $x = $s.Length
  [void]$s.Append("xref`n0 $($objects.Count + 1)`n0000000000 65535 f `n")
  foreach ($o in $offsets) { [void]$s.Append($o.ToString('D10') + " 00000 n `n") }
  [void]$s.Append("trailer<</Size $($objects.Count + 1)/Root 1 0 R>>`nstartxref`n$x`n%%EOF`n")
  [IO.File]::WriteAllBytes("$OutDir\$name.pdf", $latin1.GetBytes($s.ToString()))
}
function Get-Descriptor($name, $flags, $file) {
  "<</Type/FontDescriptor/FontName/$name/Flags $flags/FontBBox[-200 -300 1200 1000]/ItalicAngle 0/Ascent 900/Descent -200/CapHeight 700/StemV 80/FontFile2 $file 0 R>>"
}
$fontDir = [Environment]::GetFolderPath('Fonts')

$arial = [IO.File]::ReadAllBytes("$fontDir\arial.ttf")
$font = "<</Type/Font/Subtype/TrueType/BaseFont/AAAAAA+T/FirstChar 0/LastChar 255/Widths[$('600 ' * 256)]/Encoding/WinAnsiEncoding/FontDescriptor 6 0 R>>"
Write-Pdf 'truetype' '(Hamburgefonts)' $font, (Get-Descriptor 'AAAAAA+T' 32 7), (Get-Stream $arial "/Length1 $($arial.Length)")
for ($i = 0; $i -lt 4000; $i++) { $arial[$i] = 0x55 }
Write-Pdf 'badfont' '(Hamburgefonts)' $font, (Get-Descriptor 'AAAAAA+T' 32 7), (Get-Stream $arial "/Length1 $($arial.Length)")

if (Test-Path "$fontDir\yumin.ttf") {
  $mincho = [IO.File]::ReadAllBytes("$fontDir\yumin.ttf")
  # The glyphs are arbitrary: ToUnicode says that they are U+65E5 U+672C U+8A9E
  $map = "/CIDInit /ProcSet findresource begin 12 dict begin begincmap /CMapName /T def /CMapType 2 def`n" +
    "1 begincodespacerange <0000> <FFFF> endcodespacerange`n3 beginbfchar <0514> <65E5> <07D0> <672C> <09C4> <8A9E> endbfchar`n" +
    "endcmap CMapName currentdict /CMap defineresource pop end end"
  $cid = '<</Type/Font/Subtype/CIDFontType2/BaseFont/AAAAAA+J/CIDSystemInfo<</Registry(Adobe)/Ordering(Identity)/Supplement 0>>/DW 1000/CIDToGIDMap/Identity/FontDescriptor 7 0 R>>'
  Write-Pdf 'japanese' '<051407D009C4>' '<</Type/Font/Subtype/Type0/BaseFont/AAAAAA+J/Encoding/Identity-H/DescendantFonts[6 0 R]/ToUnicode 9 0 R>>',
    $cid, (Get-Descriptor 'AAAAAA+J' 4 8), (Get-Stream $mincho "/Length1 $($mincho.Length)"), (Get-Stream $latin1.GetBytes($map) '')
}
