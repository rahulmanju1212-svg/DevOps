# Registers two Windows Task Scheduler jobs:
#  1. JobHuntAgent       - runs run-cycle.ps1 every 2 hours, starting in ~2 minutes, for 2 days.
#  2. JobHuntAgent-Stop  - at the end of the window, disables both jobs. No email is sent.
# Run once from PowerShell:  powershell -ExecutionPolicy Bypass -File scripts\install-scheduler.ps1

param([int]$EveryHours = 2, [int]$TotalDays = 2)

$root   = 'C:\Users\agraw\job-hunt-agent'
$script = Join-Path $root 'scripts\run-cycle.ps1'
$stop   = Join-Path $root 'scripts\stop-scheduler.ps1'

$runAction = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$script`"" -WorkingDirectory $root
$runTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(2) `
    -RepetitionInterval (New-TimeSpan -Hours $EveryHours) `
    -RepetitionDuration (New-TimeSpan -Days $TotalDays)
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 4) `
    -MultipleInstances IgnoreNew

Register-ScheduledTask -TaskName 'JobHuntAgent' -Action $runAction -Trigger $runTrigger `
    -Settings $settings -Description 'Job hunt agent cycles' -Force | Out-Null

$stopAction  = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$stop`"" -WorkingDirectory $root
$stopTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddDays($TotalDays).AddMinutes(5)
Register-ScheduledTask -TaskName 'JobHuntAgent-Stop' -Action $stopAction -Trigger $stopTrigger `
    -Settings $settings -Description 'Ends the job hunt window' -Force | Out-Null

Write-Output "Scheduled: every $EveryHours h for $TotalDays days, first run in ~2 minutes."
Write-Output "Stop job runs at $((Get-Date).AddDays($TotalDays).AddMinutes(5))."
