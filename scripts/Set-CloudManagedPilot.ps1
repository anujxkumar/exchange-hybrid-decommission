<#
.SYNOPSIS
  Set IsExchangeCloudManaged on synced mailboxes in Exchange Online (pilot list or all), with a report.

.NOTES
  Connect-ExchangeOnline first. Only flip a user after their last migration + one sync cycle + 24 h.
  Rollback per user: Set-Mailbox <user> -IsExchangeCloudManaged $false

.EXAMPLE
  .\Set-CloudManagedPilot.ps1 -Identity pilot1@contoso.com,pilot2@contoso.com -WhatIf
  .\Set-CloudManagedPilot.ps1 -AllSynced -Report .\soa-report.csv
#>
[CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'List')]
param(
    [Parameter(ParameterSetName = 'List', Mandatory)] [string[]] $Identity,
    [Parameter(ParameterSetName = 'All', Mandatory)] [switch] $AllSynced,
    [string] $Report = '.\cloud-managed-report.csv'
)
$targets = if ($AllSynced) {
    Get-EXOMailbox -ResultSize Unlimited -Filter 'IsDirSynced -eq $true' -Properties IsExchangeCloudManaged, WhenChanged
} else {
    $Identity | ForEach-Object { Get-EXOMailbox -Identity $_ -Properties IsExchangeCloudManaged, IsDirSynced, WhenChanged }
}
$rows = foreach ($m in $targets) {
    $before = $m.IsExchangeCloudManaged
    $status = 'Unchanged'
    if (-not $before -and $PSCmdlet.ShouldProcess($m.PrimarySmtpAddress, 'Set IsExchangeCloudManaged = $true')) {
        try   { Set-Mailbox -Identity $m.PrimarySmtpAddress -IsExchangeCloudManaged $true -ErrorAction Stop; $status = 'Set' }
        catch { $status = "Error: $($_.Exception.Message)" }
    }
    $after = (Get-Mailbox -Identity $m.PrimarySmtpAddress).IsExchangeCloudManaged
    [pscustomobject]@{ Mailbox = $m.PrimarySmtpAddress; Before = $before; After = $after; Status = $status }
}
$rows | Export-Csv $Report -NoTypeInformation
$rows | Group-Object Status | Select-Object Name, Count | Format-Table -AutoSize
"Next: change an alias on one pilot user in EXO, wait for a sync cycle, confirm it was not overwritten."
