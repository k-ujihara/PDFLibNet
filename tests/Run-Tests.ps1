# Runs all tests. Example: Run-Tests.cmd   or   Run-Tests.cmd -Configuration Release -Filter dispose*
param([string[]]$Configuration = @('Release', 'Debug'), [string]$Filter = '*', [int]$Parallel = [Math]::Max(1, [Math]::Min(10, [Environment]::ProcessorCount - 2)))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot; $results = "$PSScriptRoot\results"; $fonts = "$results\fonts"
$powershell = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"

# name, script, argument, time limit in seconds
$cases = @(@('text', 'text', '', 60), @('search', 'search', '', 60), @('render', 'render', '', 90), @('jpeg', 'jpeg', '', 60),
  @('numbering', 'export', 'numbering', 60), @('events', 'export', 'events', 60))
foreach ($m in 'early', 'slow', 'render', 'stream', 'progress', 'finished', 'ui') { $cases += , @("dispose-$m", 'export', $m, 60) }
foreach ($f in Get-ChildItem "$PSScriptRoot\data\malformed\*.pdf") {
  # The huge masks take long, so they get a shorter test, and start first
  if ($f.BaseName -in 'maskimghuge', 'emaskimghuge') { $cases = @(, @("hugemask-$($f.BaseName)", 'hugemask', $f.BaseName, 170)) + $cases }
  else { $cases += , @("malformed-$($f.BaseName)", 'malformed', $f.BaseName, 90) }
}
$cases = @($cases | Where-Object { $_[0] -like $Filter })
if (!$cases) { Write-Host "No test matches $Filter"; exit 2 }
foreach ($c in $Configuration) {
  if (!(Test-Path "$root\$c\x64\PDFLibNet.dll")) { Write-Host "Build $c|x64 first: $root\$c\x64\PDFLibNet.dll is missing"; exit 2 }
}
if (Test-Path $results) { Remove-Item $results -Recurse -Force }
[void](New-Item -ItemType Directory $fonts)
& "$PSScriptRoot\New-FontPdf.ps1" $fonts

$queue = New-Object Collections.Queue
foreach ($case in $cases) { foreach ($c in $Configuration) { $queue.Enqueue(@{ Config = $c; Case = $case }) } }
$running = @(); $failed = @(); $total = $queue.Count; $passed = 0; $clock = [Diagnostics.Stopwatch]::StartNew()
while ($queue.Count -or $running) {
  while ($queue.Count -and $running.Count -lt $Parallel) {
    $t = $queue.Dequeue(); $t.Out = "$results\$($t.Config)\$($t.Case[0])"; [void](New-Item -ItemType Directory $t.Out)
    $a = "-NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\cases\$($t.Case[1]).ps1`" `"$root\$($t.Config)\x64\PDFLibNet.dll`" `"$fonts`" `"$($t.Out)`" $($t.Case[2])"
    $t.Process = Start-Process $powershell $a -PassThru -NoNewWindow -RedirectStandardOutput "$($t.Out).log" -RedirectStandardError "$($t.Out).err.log"
    [void]$t.Process.Handle # keeps the exit code available
    $t.Clock = [Diagnostics.Stopwatch]::StartNew(); $running += $t
  }
  Start-Sleep -Milliseconds 50
  foreach ($t in @($running)) {
    $reason = $null
    if (!$t.Process.HasExited) {
      if ($t.Clock.Elapsed.TotalSeconds -lt $t.Case[3]) { continue }
      $t.Process.Kill(); $reason = "stopped after $($t.Case[3]) seconds"
    }
    $t.Process.WaitForExit(); $running = @($running | Where-Object { $_ -ne $t })
    $lines = @(Get-Content "$($t.Out).log"); $bad = @($lines -like 'FAIL *')
    $passed += @($lines -like 'PASS *').Count; $lines -like 'SKIP *' | ForEach-Object { Write-Host "$($t.Config) $_" }
    if (!$reason) {
      if ($bad) { $reason = "$($bad.Count) checks failed" }
      elseif ($t.Process.ExitCode -ne 0) { $reason = "exit code $($t.Process.ExitCode)" }
      elseif ($lines -notcontains 'DONE') { $reason = 'did not finish' }
    }
    if ($reason) {
      $failed += $t; Write-Host "FAIL $($t.Config) $($t.Case[0]): $reason (log: $($t.Out).log)" -ForegroundColor Red
      $bad | Select-Object -First 5 | ForEach-Object { Write-Host "     $_" }
    }
  }
}
Write-Host "$($total - $failed.Count) of $total tests passed, $passed checks, $([int]$clock.Elapsed.TotalSeconds) seconds"
exit [int]($failed.Count -gt 0)
