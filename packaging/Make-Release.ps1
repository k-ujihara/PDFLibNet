# Makes the zip file of a release from a tag. Example: Make-Release.cmd v2.1.0.0
# The tag is checked out to a new folder, built, and tested. Nothing is published.
param([Parameter(Mandatory = $true)][string]$Tag)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot; $results = "$PSScriptRoot\results"; $source = "$results\src"
function Stop-Release($message) { Write-Host "STOPPED: $message" -ForegroundColor Red; exit 1 }

if ($Tag -notmatch '^v(\d+\.\d+\.\d+\.\d+)$') { Stop-Release "The tag must look like v2.1.0.0: $Tag" }
$version = $Matches[1]; $zip = "$results\PDFLibNet-$version-x64.zip"
$commit = git -C $root rev-parse --verify --quiet "refs/tags/$Tag^{commit}"
if ($LASTEXITCODE) { Stop-Release "There is no tag $Tag. Make it first: git tag $Tag <commit>" }
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$msbuild = & $vswhere -latest -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
if (!$msbuild) { Stop-Release 'MSBuild was not found' }

Write-Host "Making $Tag from commit $commit"
if (Test-Path $results) { Remove-Item $results -Recurse -Force }
[void](New-Item -ItemType Directory $results)
git -c advice.detachedHead=false clone --quiet --no-checkout $root $source
if (!$LASTEXITCODE) { git -C $source -c advice.detachedHead=false checkout --quiet $commit }
if ($LASTEXITCODE) { Stop-Release 'git could not check out the tag' }

# Debug is only for the tests
Write-Host 'Building'
$builds = foreach ($c in 'Release', 'Debug') {
  $p = Start-Process $msbuild "`"$source\PDFLibNet.sln`" -m:3 -nologo -v:minimal -nodeReuse:false -p:Configuration=$c -p:Platform=x64" -PassThru -NoNewWindow -RedirectStandardOutput "$results\build-$c.log"
  [void]$p.Handle; @{ Name = $c; Process = $p }
}
$builds | ForEach-Object { $_.Process.WaitForExit() }
foreach ($b in $builds) { if ($b.Process.ExitCode) { Stop-Release "The $($b.Name) build failed. See $results\build-$($b.Name).log" } }

$dll = "$source\Release\x64\PDFLibNet.dll"; $info = (Get-Item $dll).VersionInfo
if ($info.FileVersion -ne $version -or $info.ProductVersion -ne $version) {
  Stop-Release "The tag is $Tag, but the version of the DLL is $($info.FileVersion) (product $($info.ProductVersion)). Change PDFLibNet\PDFLibNet.rc"
}

Write-Host 'Testing'
& "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "$source\tests\Run-Tests.ps1"
if ($LASTEXITCODE) { Stop-Release 'The tests failed' }

$files = [ordered]@{ 'PDFLibNet.dll' = $dll }
foreach ($f in 'README', 'COPYING', 'COPYING3') { $files["licenses/xpdf/$f"] = "$source\xpdf-4.06\$f" }
foreach ($f in 'LICENSE.TXT', 'docs\FTL.TXT', 'docs\GPLv2.TXT') { $files["licenses/freetype/$(Split-Path $f -Leaf)"] = "$source\freetype-2.15.0\$f" }
foreach ($f in 'LICENSE.md', 'README.ijg') { $files["licenses/libjpeg-turbo/$f"] = "$source\jpeg\$f" }
$readme = [IO.File]::ReadAllText("$source\packaging\README.txt").Replace('@VERSION@', $version).Replace('@TAG@', $Tag) -replace '\r?\n', "`r`n"
[IO.File]::WriteAllText("$results\README.txt", $readme, [Text.Encoding]::ASCII); $files['README.txt'] = "$results\README.txt"

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::Open($zip, 'Create')
try { foreach ($f in $files.Keys) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $files[$f], $f) } }
finally { $archive.Dispose() }
Remove-Item $source, "$results\README.txt" -Recurse -Force

$remote = @(git -C $root ls-remote origin "refs/tags/$Tag" "refs/tags/$Tag^{}") | Select-Object -Last 1
if (!$remote -or ($remote -split '\s')[0] -ne $commit) { Write-Host "NOTE: push the tag before publishing, because README.txt links to it: git push origin $Tag" -ForegroundColor Yellow }
Write-Host "Made $zip"
Write-Host "SHA-256 $((Get-FileHash $zip).Hash)"
