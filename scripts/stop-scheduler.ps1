# Ends the job hunt window: disables the cycle task and emails a closing note.

$root = 'C:\Users\agraw\job-hunt-agent'
Disable-ScheduledTask -TaskName 'JobHuntAgent' -ErrorAction SilentlyContinue | Out-Null
Disable-ScheduledTask -TaskName 'JobHuntAgent-Stop' -ErrorAction SilentlyContinue | Out-Null

$cfg = Get-Content (Join-Path $root 'input\config.json') -Raw | ConvertFrom-Json
$pw  = $env:GMAIL_APP_PASSWORD
if ($pw) {
    $cred = New-Object System.Management.Automation.PSCredential ($cfg.notify_email, (ConvertTo-SecureString $pw -AsPlainText -Force))
    $body = "The 2-day job hunt window has ended and the scheduler is now disabled.`n`nLatest dashboard: output\$($cfg.region_slug)\dashboard.html`nLogs: $root\logs`n`nTo run again, execute scripts\install-scheduler.ps1."
    try {
        Send-MailMessage -From $cfg.notify_email -To $cfg.notify_email -Subject 'Job hunt: scheduler finished' `
            -Body $body -SmtpServer 'smtp.gmail.com' -Port 587 -UseSsl -Credential $cred
    } catch { }
}
