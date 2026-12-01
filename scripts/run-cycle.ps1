# One scheduled cycle: runs the job-hunt orchestrator headlessly, then emails the summary.
# Called by Task Scheduler (see install-scheduler.ps1). Can also be run by hand.

$ErrorActionPreference = 'Continue'
$root    = 'C:\Users\agraw\job-hunt-agent'
$cfgPath = Join-Path $root 'input\config.json'
$logDir  = Join-Path $root 'logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$stamp   = Get-Date -Format 'yyyyMMdd-HHmm'
$logFile = Join-Path $logDir "run-$stamp.log"

Set-Location $root

function Send-Note {
    param([string]$Subject, [string]$Body, [string[]]$Attachments = @())
    $cfg  = Get-Content $cfgPath -Raw | ConvertFrom-Json
    $pw   = $env:GMAIL_APP_PASSWORD
    if (-not $pw) {
        Add-Content $logFile "Email skipped: GMAIL_APP_PASSWORD is not set."
        return
    }
    $secure = ConvertTo-SecureString $pw -AsPlainText -Force
    $cred   = New-Object System.Management.Automation.PSCredential ($cfg.notify_email, $secure)
    $params = @{
        From       = $cfg.notify_email
        To         = $cfg.notify_email
        Subject    = $Subject
        Body       = $Body
        SmtpServer = 'smtp.gmail.com'
        Port       = 587
        UseSsl     = $true
        Credential = $cred
    }
    if ($Attachments.Count -gt 0) { $params.Attachments = $Attachments }
    try {
        Send-MailMessage @params
        Add-Content $logFile "Email sent: $Subject"
    } catch {
        Add-Content $logFile "Email failed: $($_.Exception.Message)"
    }
}

if (-not (Test-Path $cfgPath)) {
    Send-Note 'Job hunt: config missing' "input\config.json was not found in $root."
    exit 1
}

$cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json
if (-not $cfg.region -or -not $cfg.resume_path) {
    $msg = "Fill in 'region' and 'resume_path' in $cfgPath, then the next scheduled run will proceed."
    Send-Note 'Job hunt: action needed (config incomplete)' $msg
    Add-Content $logFile $msg
    exit 1
}

$slug = if ($cfg.region_slug) { $cfg.region_slug } else { ($cfg.region.ToLower() -replace '[^a-z0-9]+','-').Trim('-') }
$outDir = Join-Path $root "output\$slug"

$prompt = @"
Run the full job-hunt pipeline now in unattended mode.
Read input\config.json for the region, resume path, LinkedIn profile, and top_n.
Region slug: $slug. Output folder: output\$slug\.
Finish by writing dashboard.html and RUN_SUMMARY.txt in that folder, then reply with the RUN_SUMMARY text.
"@

$allowed = 'Agent Read Write Edit Glob Grep WebSearch WebFetch'
"[$(Get-Date)] Starting cycle for region '$($cfg.region)'" | Out-File $logFile -Encoding utf8

$output = & claude -p $prompt --agent job-hunt-orchestrator --permission-mode acceptEdits --allowedTools $allowed 2>&1 | Out-String
$output | Add-Content $logFile -Encoding utf8
$exit = $LASTEXITCODE

$summaryPath = Join-Path $outDir 'RUN_SUMMARY.txt'
$dashPath    = Join-Path $outDir 'dashboard.html'
$summary = if (Test-Path $summaryPath) { Get-Content $summaryPath -Raw } else { "The run did not produce RUN_SUMMARY.txt.`n`nLast output:`n" + ($output.Substring([Math]::Max(0,$output.Length-1500))) }

$subject = if ($exit -eq 0 -and (Test-Path $dashPath)) { "Job hunt update: $($cfg.region) ($stamp)" } else { "Job hunt: run had problems ($stamp)" }
$atts = @()
if (Test-Path $dashPath) { $atts += $dashPath }
$body = "$summary`n`nDashboard attached (open dashboard.html in a browser).`nLocal folder: $outDir`nLog: $logFile"
Send-Note $subject $body $atts
