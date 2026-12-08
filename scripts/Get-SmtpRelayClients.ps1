<#
.SYNOPSIS
  List remote IPs that sent mail through this server, from SMTP receive protocol logs.

.DESCRIPTION
  Protocol logging must be on for the receive connectors you care about, for at least a week
  (cover monthly jobs if you can):
    Get-ReceiveConnector | Set-ReceiveConnector -ProtocolLoggingLevel Verbose

  Default log folders (Exchange 2016/2019):
    <ExchangeInstallPath>TransportRoles\Logs\FrontEnd\ProtocolLog\SmtpReceive
    <ExchangeInstallPath>TransportRoles\Logs\Hub\ProtocolLog\SmtpReceive

.EXAMPLE
  .\Get-SmtpRelayClients.ps1 -Days 14 | Export-Csv relay-clients.csv -NoTypeInformation
#>
[CmdletBinding()]
param(
    [int] $Days = 7,
    [string[]] $LogPath = @(
        (Join-Path $env:ExchangeInstallPath 'TransportRoles\Logs\FrontEnd\ProtocolLog\SmtpReceive'),
        (Join-Path $env:ExchangeInstallPath 'TransportRoles\Logs\Hub\ProtocolLog\SmtpReceive')
    ),
    [string[]] $ExcludeIp = @('127.0.0.1', '::1')
)
$since = (Get-Date).AddDays(-$Days)
$header = 'date-time','connector-id','session-id','sequence-number','local-endpoint','remote-endpoint','event','data','context'
$sessions = @{}

foreach ($p in $LogPath | Where-Object { Test-Path $_ }) {
    foreach ($f in Get-ChildItem $p -Filter *.log | Where-Object LastWriteTime -ge $since) {
        Get-Content $f.FullName | Where-Object { $_ -notmatch '^#' } |
            ConvertFrom-Csv -Header $header | ForEach-Object {
                $ip = ($_.'remote-endpoint' -replace ':\d+$','').Trim('[',']')
                if ($ExcludeIp -contains $ip) { return }
                $key = "$($_.'connector-id')|$ip"
                if (-not $sessions[$key]) {
                    $sessions[$key] = [pscustomobject]@{ Connector = $_.'connector-id'; RemoteIP = $ip; Sessions = 0; MailFrom = @{}; LastSeen = $null }
                }
                $s = $sessions[$key]
                if ($_.event -eq '+') { $s.Sessions++ }
                if ($_.data -match '^MAIL FROM:\s*<([^>]*)>') { $s.MailFrom[$Matches[1]] = 1 }
                $s.LastSeen = $_.'date-time'
            }
    }
}
$sessions.Values | Sort-Object Sessions -Descending | ForEach-Object {
    $name = try { [System.Net.Dns]::GetHostEntry($_.RemoteIP).HostName } catch { '' }
    [pscustomobject]@{
        Connector = $_.Connector; RemoteIP = $_.RemoteIP; HostName = $name; Sessions = $_.Sessions
        Senders = ($_.MailFrom.Keys | Select-Object -First 5) -join ';'; LastSeen = $_.LastSeen
    }
}
