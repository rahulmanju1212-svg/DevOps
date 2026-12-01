# One scheduled cycle: runs the job-hunt orchestrator headlessly for each region in config.json.
# Dashboards are written to output\<region_slug>\dashboard.html for you to open manually. No email is sent.
# Called by Task Scheduler (see install-scheduler.ps1). Can also be run by hand.

$ErrorActionPreference = 'Continue'
$root    = 'C:\Users\agraw\job-hunt-agent'
$cfgPath = Join-Path $root 'input\config.json'
$logDir  = Join-Path $root 'logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$stamp   = Get-Date -Format 'yyyyMMdd-HHmm'
$logFile = Join-Path $logDir "run-$stamp.log"

Set-Location $root

# Let background subagents finish instead of being stopped 10 minutes after the last turn.
$env:CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS = '0'

# Find the Claude Code executable. Scheduled tasks often lack the user's PATH, so try the known install location first.
$claudeExe = 'C:\Users\agraw\.local\bin\claude.exe'
if (-not (Test-Path $claudeExe)) {
    $found = Get-Command claude -ErrorAction SilentlyContinue
    if ($found) { $claudeExe = $found.Source } else { "claude executable not found" | Add-Content (Join-Path $logDir "run-$stamp.log") -Encoding utf8; exit 1 }
}

function Write-Log([string]$Text) {
    "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $Text" | Add-Content $logFile -Encoding utf8
}

if (-not (Test-Path $cfgPath)) { Write-Log "config.json not found at $cfgPath"; exit 1 }
$cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json

if (-not $cfg.resume_path) {
    Write-Log "Config incomplete: set 'resume_path' in input\config.json. Nothing was run."
    exit 1
}
if (-not $cfg.regions -or $cfg.regions.Count -eq 0) {
    Write-Log "Config incomplete: 'regions' is empty. Nothing was run."
    exit 1
}

$allowed = 'Agent Read Write Edit Glob Grep WebSearch WebFetch'

foreach ($r in $cfg.regions) {
    $slug = if ($r.region_slug) { $r.region_slug } else { ($r.region.ToLower() -replace '[^a-z0-9]+','-').Trim('-') }
    Write-Log "Starting cycle for region '$($r.region)' (slug: $slug)"

    $prompt = @"
Run the full job-hunt pipeline now in unattended mode.
Read input\config.json for the resume path, LinkedIn profile, and top_n.
Region: $($r.region). Region slug: $slug. Output folder: output\$slug\.
Do not ask any questions. If a step cannot run (for example the LinkedIn browser is unavailable), record it in the dashboard and continue.
Finish by writing dashboard.html and RUN_SUMMARY.txt in that folder.
"@

    $output = & $claudeExe -p $prompt --agent job-hunt-orchestrator --permission-mode acceptEdits --allowedTools $allowed 2>&1 | Out-String
    $output | Add-Content $logFile -Encoding utf8
    Write-Log "Finished region '$($r.region)' with exit code $LASTEXITCODE. Dashboard: output\$slug\dashboard.html"
}

Write-Log "Cycle complete."
