# Job Hunt Agent

A Claude Code agent team that finds the top companies hiring in a region, tailors your resume to each job description, scores the fit, finds LinkedIn referral contacts, and drafts outreach. It runs on a schedule and emails you a dashboard. It never sends or applies for anything itself.

## Agents (`.claude/agents/`)
- `job-hunt-orchestrator`: runs the pipeline and builds the dashboard
- `company-finder`: top 100 verified hiring companies for a region
- `jd-resume-tailor`: truthful resume tailoring per job description
- `resume-scorer`: 100-point fit score
- `referral-finder`: matches your LinkedIn connections to target companies
- `cold-email-writer`: cold emails, cover letters, follow-ups

## One-time setup
1. Fill in `input/config.json`: `region`, `region_slug` (for example `bengaluru`), and `resume_path`.
2. Export your LinkedIn connections: LinkedIn → Settings & Privacy → Data privacy → Get a copy of your data → Connections. Save the file as `input/Connections.csv`.
3. Create a Gmail app password (Google Account → Security → 2-Step Verification → App passwords). Store it for your user account:
   `[Environment]::SetEnvironmentVariable('GMAIL_APP_PASSWORD','<app-password>','User')`
   Then open a new terminal.
4. Test one run by hand: `powershell -ExecutionPolicy Bypass -File scripts\run-cycle.ps1`
5. Schedule it: `powershell -ExecutionPolicy Bypass -File scripts\install-scheduler.ps1`
   This runs a cycle every 12 hours for 2 days, then disables itself and emails you.

## Outputs
- `output/<region_slug>/dashboard.html`: open in a browser. It contains the apply-first list, scores, gaps, and referral messages.
- `output/<region_slug>/RUN_SUMMARY.txt`: the summary included in each email.
- `logs/`: one log per cycle.

## Notes
- The computer must be on, or awake, at run times. Scheduled runs that were missed start when the machine is available.
- Each cycle uses Claude Code, which counts against your plan's usage.
- `input/` and `output/` hold personal data and are git-ignored. Do not commit them.
