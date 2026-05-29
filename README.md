# m365-license-audit

Pulls all licensed M365 users and flags accounts that haven't signed in for 30+ days. Handy before license renewals to find seats that can be reclaimed.

```powershell
# default - flags inactive for 30+ days
.\Get-LicenseAudit.ps1

# custom threshold
.\Get-LicenseAudit.ps1 -InactiveDays 60
```

Outputs a CSV with every licensed user, their licenses, last sign-in, and whether they're flagged. Prints the flagged ones to screen too.

Needs MSOnline and Microsoft.Graph modules installed.
