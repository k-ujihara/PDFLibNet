@echo off
setlocal
rem Windows PowerShell does not find its own modules with the PSModulePath of PowerShell 7
set "PSModulePath="
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Make-Release.ps1" %*
