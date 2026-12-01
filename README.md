# Job Hunt Agent

A Claude Code agent team that finds the top companies hiring in each region, tailors your resume to each job description, scores the fit, reviews your LinkedIn connections for referrals, and drafts outreach. It runs on a schedule and writes a dashboard for each region. It never sends or applies for anything itself.

## Agents (`.claude/agents/`)
- `job-hunt-orchestrator`: runs the pipeline for one region and builds the dashboard
- `company-finder`: top 100 verified hiring companies for a region
- `jd-resume-tailor`: truthful resume tailoring per job description
- `resume-scorer`: 100-point fit score
- `referral-finder`: reviews your LinkedIn connections through Claude's browser (read-only)
- `cold-email-writer`: cold emails, cover letters, follow-ups

## Setup
1. Set `resume_path` in `input/config.json` to your resume file. Regions (Hyderabad, Bengaluru) are already set.
2. Test one cycle by hand: `powershell -ExecutionPolicy Bypass -File scripts\run-cycle.ps1`
3. Schedule it: `powershell -ExecutionPolicy Bypass -File scripts\install-scheduler.ps1`
   This runs every 2 hours for 2 days, then disables itself. Stop early with `scripts\stop-scheduler.ps1`.

## Outputs
- `output/<region_slug>/dashboard.html`: open in a browser. Apply-first list, scores, gaps, referrals, and an "Applied?" column.
- `output/<region_slug>/RUN_SUMMARY.txt`: short summary of the latest run.
- `logs/`: one log per cycle.

## LinkedIn referrals
The referral agent uses Claude's browser to read your own logged-in connections list. It is read-only and does not send anything. It needs a browser tool available in the run. Without one, it records the skip in the dashboard and the rest of the pipeline still completes.

## Notes
- Each cycle runs both regions, so one scheduled window is 24 cycles × 2 regions. That uses a lot of Claude usage. Change `schedule_every_hours` or the scheduler interval if that is too much.
- The computer must be on at run times. Missed runs start when it is available again.
- `input/` and `output/` hold personal data and are git-ignored.
