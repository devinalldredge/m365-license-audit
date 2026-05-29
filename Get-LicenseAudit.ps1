# Get-LicenseAudit.ps1
# pulls all licensed M365 users and flags anyone who hasn't signed in for 30+ days
# useful for cleaning up unused licenses before renewal
#
# requires MSOnline and the MgGraph module for last sign-in data
#   Install-Module MSOnline
#   Install-Module Microsoft.Graph

param(
    [int]$InactiveDays = 30,
    [string]$OutputPath = ".\license-audit-$(Get-Date -Format 'yyyy-MM-dd').csv"
)

Connect-MsolService
Connect-MgGraph -Scopes 'AuditLog.Read.All','User.Read.All' -NoWelcome

Write-Host "Pulling licensed users..."

$users = Get-MsolUser -All | Where-Object { $_.IsLicensed -eq $true }

Write-Host "Found $($users.Count) licensed users, checking sign-in data..."

$cutoff  = (Get-Date).AddDays(-$InactiveDays)
$results = @()

foreach ($user in $users) {

    # get last sign-in from graph - MsolUser doesn't have this
    $graphUser = Get-MgUser -UserId $user.UserPrincipalName `
        -Property 'displayName,userPrincipalName,signInActivity,assignedLicenses,accountEnabled' `
        -ErrorAction SilentlyContinue

    $lastSignIn = $null
    $daysSince  = $null
    $flagged    = $false

    if ($graphUser.SignInActivity.LastSignInDateTime) {
        $lastSignIn = $graphUser.SignInActivity.LastSignInDateTime
        $daysSince  = [int]((Get-Date) - $lastSignIn).TotalDays
        $flagged    = $lastSignIn -lt $cutoff
    } else {
        # no sign-in on record - never logged in or data not available
        $flagged = $true
    }

    $licenses = ($user.Licenses.AccountSkuId -replace '.*:','') -join ', '

    $results += [PSCustomObject]@{
        DisplayName = $user.DisplayName
        UPN         = $user.UserPrincipalName
        Licenses    = $licenses
        LastSignIn  = $lastSignIn
        DaysSince   = $daysSince
        Flagged     = $flagged
        Department  = $user.Department
        Title       = $user.Title
    }
}

$flagged = $results | Where-Object { $_.Flagged }

Write-Host ""
Write-Host "Total licensed  : $($results.Count)"
Write-Host "Flagged inactive: $($flagged.Count) ($InactiveDays+ days)"
Write-Host ""

if ($flagged.Count -gt 0) {
    $flagged | Sort-Object DaysSince -Descending |
        Format-Table DisplayName, UPN, Licenses, LastSignIn, DaysSince -AutoSize
}

$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "CSV saved to $OutputPath"
