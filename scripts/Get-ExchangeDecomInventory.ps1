<#
.SYNOPSIS
  Inventory everything that still depends on the on-prem Exchange server, before decommission.
  Run in the Exchange Management Shell on the server (read-only).
.EXAMPLE
  .\Get-ExchangeDecomInventory.ps1 -OutDir C:\Temp\ExDecom
#>
[CmdletBinding()]
param([string] $OutDir = 'C:\Temp\ExDecom')
New-Item $OutDir -ItemType Directory -Force | Out-Null
function Save($obj, $name) { $obj | Export-Csv (Join-Path $OutDir "$name.csv") -NoTypeInformation; "{0,-28} {1}" -f $name, @($obj).Count }

Save (Get-Mailbox -ResultSize Unlimited | Select-Object Name, PrimarySmtpAddress, RecipientTypeDetails, Database) 'onprem-mailboxes'
Save (Get-Mailbox -Arbitration | Select-Object Name, Database) 'arbitration-mailboxes'
Save (Get-RemoteMailbox -ResultSize Unlimited | Select-Object Name, PrimarySmtpAddress, RemoteRoutingAddress, RecipientTypeDetails) 'remote-mailboxes'
Save (Get-DistributionGroup -ResultSize Unlimited | Select-Object Name, PrimarySmtpAddress, GroupType, ManagedBy) 'distribution-groups'
Save (Get-DynamicDistributionGroup -ResultSize Unlimited | Select-Object Name, PrimarySmtpAddress, RecipientFilter) 'dynamic-groups'
Save (Get-MailContact -ResultSize Unlimited | Select-Object Name, PrimarySmtpAddress, ExternalEmailAddress) 'mail-contacts'
Save (Get-MailUser -ResultSize Unlimited | Select-Object Name, PrimarySmtpAddress, ExternalEmailAddress) 'mail-users'
Save (Get-PublicFolder -Recurse -ResultSize Unlimited -ErrorAction SilentlyContinue | Select-Object Identity, MailEnabled) 'public-folders'

Save (Get-AcceptedDomain | Select-Object DomainName, DomainType, Default) 'accepted-domains'
Save (Get-SendConnector | Select-Object Name, AddressSpaces, SmartHosts, Enabled) 'send-connectors'
Save (Get-ReceiveConnector | Select-Object Identity, Bindings, @{n='RemoteIPRanges';e={$_.RemoteIPRanges -join ';'}}, PermissionGroups, AuthMechanism, ProtocolLoggingLevel) 'receive-connectors'
Save (Get-HybridConfiguration | Select-Object Domains, Features, OnPremisesSmartHost, TlsCertificateName) 'hybrid-config'
Save (Get-IntraOrganizationConnector | Select-Object Name, TargetAddressDomains, Enabled) 'intra-org-connectors'
Save (Get-FederationTrust | Select-Object Name, ApplicationUri) 'federation-trust'
Save (Get-ClientAccessService | Select-Object Name, AutoDiscoverServiceInternalUri) 'autodiscover-scp'
Save (Get-OwaVirtualDirectory -ADPropertiesOnly | Select-Object Server, InternalUrl, ExternalUrl) 'owa-urls'
Save (Get-WebServicesVirtualDirectory -ADPropertiesOnly | Select-Object Server, InternalUrl, ExternalUrl) 'ews-urls'
Save (Get-ExchangeCertificate | Select-Object Thumbprint, Subject, NotAfter, Services) 'certificates'
Save (Get-TransportRule | Select-Object Name, State, Priority) 'transport-rules'
Save (Get-JournalRule -ErrorAction SilentlyContinue | Select-Object Name, Recipient, JournalEmailAddress) 'journal-rules'

"Done. Blockers to clear before uninstall: onprem-mailboxes (except system), public-folders, any receive-connector with relay clients (run Get-SmtpRelayClients.ps1)."
