param([int]$ProcessId, [string]$Keys)
$shell = New-Object -ComObject WScript.Shell
if (-not $shell.AppActivate($ProcessId)) { exit 1 }
Start-Sleep -Milliseconds 300
$shell.SendKeys($Keys)
