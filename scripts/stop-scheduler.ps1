# Ends the job hunt window: disables the cycle task and the stop task. No email is sent.

Disable-ScheduledTask -TaskName 'JobHuntAgent' -ErrorAction SilentlyContinue | Out-Null
Disable-ScheduledTask -TaskName 'JobHuntAgent-Stop' -ErrorAction SilentlyContinue | Out-Null
Write-Output "Job hunt scheduler disabled. Dashboards are in output\<region_slug>\dashboard.html."
