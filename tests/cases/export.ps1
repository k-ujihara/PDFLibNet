# Runs one of the C# tests: numbering, events, or a Dispose mode
param($dll, $fonts, $out, $name)
. $PSScriptRoot\common.ps1
Add-Type -Path "$PSScriptRoot\ExportTests.cs" -ReferencedAssemblies $dll, 'System.Drawing', 'System.Core', 'System.Windows.Forms' -IgnoreWarnings
switch ($name) {
  'numbering' { [NumberingTest]::Run("$data\pages40.pdf", "$data\pages1000.pdf", $out) }
  'events' { [EventTest]::Run("$data\pages40.pdf", $out) }
  default { [DisposeTest]::Run($name, "$data\pages40.pdf", $out) }
}
Complete-Test
