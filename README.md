# Decommission the last on-prem Exchange server (hybrid, identity stays on-prem)

> **Use this when:** almost every mailbox is in Exchange Online, a single on-prem Exchange server remains only "for management", and AD remains the identity source (Entra Connect sync).
> **Platforms:** Exchange 2016/2019 on Windows Server, Exchange Online, Entra Connect Sync (current version)  ·  **Effort:** 1–3 days spread over ~1 week  ·  **Risk:** High if rushed

## Repository contents
| Path | What it is |
|---|---|
| [`scripts/Get-ExchangeDecomInventory.ps1`](scripts/Get-ExchangeDecomInventory.ps1) | Run in the on-prem Exchange Management Shell: mailboxes, remote mailboxes, groups, contacts, connectors, SCP, URLs, certificates → CSV |
| [`scripts/Get-SmtpRelayClients.ps1`](scripts/Get-SmtpRelayClients.ps1) | Parse receive-connector protocol logs and list every IP still sending mail through the server |
| [`scripts/Set-CloudManagedPilot.ps1`](scripts/Set-CloudManagedPilot.ps1) | Turn on `IsExchangeCloudManaged` for a pilot list or all synced mailboxes, with `-WhatIf` and a before/after report |
| [`docs/step-by-step-checklist.md`](docs/step-by-step-checklist.md) | Printable checklist of all 7 phases with sign-off boxes |
| [`docs/smtp-relay-options.md`](docs/smtp-relay-options.md) | Moving scanners and apps off the server: direct send, SMTP AUTH, connector relay |
| [`docs/operations-after-decom.md`](docs/operations-after-decom.md) | Help-desk guide: new user, leaver, alias, shared mailbox, DL after the server is gone |
| [`docs/alternative-management-tools.md`](docs/alternative-management-tools.md) | The older option: keep only the Exchange Management Tools (no server) and when you'd still choose it |


---

## 1. Overview & scope
Use **Exchange-attribute source of authority (SOA)**, `IsExchangeCloudManaged`. Exchange attributes for synced users then become editable in the cloud, and the last Exchange server can be removed **without** moving user identity SOA to the cloud.

**End state:** no Exchange servers on-prem; recipients managed in Exchange Online; AD still the source for identity.

---

## 2. Review / discovery
```powershell
# Remaining on-prem mailboxes
Get-Mailbox -ResultSize Unlimited | Select Name,PrimarySmtpAddress,Database

# Remote mailboxes (already in EXO)
Get-RemoteMailbox -ResultSize Unlimited | Measure-Object

# Hybrid config, connectors
Get-HybridConfiguration
Get-SendConnector; Get-ReceiveConnector
Get-IntraOrganizationConnector; Get-FederationTrust

# Who relays SMTP through this server?  (check receive connector protocol logs)
# Autodiscover SCP
Get-ClientAccessService | Select Name,AutoDiscoverServiceInternalUri
```
Also check: the Entra Connect **version** (it must support Exchange-attribute SOA), backups of AD and the Exchange server, the DNS records pointing at the server (mail, autodiscover, SMTP relay), and line-of-business apps or scanners using the server.

---

## 3. Planning
| Item | Decision |
|---|---|
| SOA model | **Exchange attributes only** (`IsExchangeCloudManaged`), not full user SOA, because AD remains the identity source |
| SMTP relay | Move devices and apps to Exchange Online (direct send / SMTP AUTH / connector), or keep a lightweight relay |
| Groups & contacts | No equivalent cloud-managed flag. Plan to recreate them cloud-only, or keep managing them in AD |
| Wait period | After the last migration: one sync cycle **+ 24 h** before flipping SOA |
| Pilot | 2–3 test users first |

---

## 4. Deployment / configuration (7 phases)

**Phase 1 — Pre-work.** Back up AD (system state) and the Exchange server, and snapshot it if virtual. Upgrade Entra Connect to the current version and record the configuration.

**Phase 2 — Migrate the remaining mailboxes.**
```powershell
New-MigrationBatch -Name Final -SourceEndpoint <hybrid-endpoint> -CSVData ([IO.File]::ReadAllBytes(".\final.csv")) -TargetDeliveryDomain contoso.mail.onmicrosoft.com -AutoStart -AutoComplete
Get-RemoteMailbox <user>     # confirm conversion on-prem
```

**Phase 3 — Wait.** Let at least one full sync cycle run, then wait 24 h. Flipping too early can overwrite the correct cloud values with stale on-prem ones.

**Phase 4 — Pilot `IsExchangeCloudManaged`.**
```powershell
Connect-ExchangeOnline
Set-Mailbox pilot1@contoso.com -IsExchangeCloudManaged $true
Get-Mailbox pilot1@contoso.com | fl IsExchangeCloudManaged
# Edit an alias in EXO; confirm it sticks after the next sync
```
Then roll out to everyone:
```powershell
Get-Mailbox -ResultSize Unlimited -Filter "IsDirSynced -eq `$true" | Set-Mailbox -IsExchangeCloudManaged $true
```

**Phase 5 — Groups, contacts, mail flow.** Handle DLs and contacts (recreate cloud-only, or keep in AD). Move SMTP relay clients. Clear the Autodiscover SCP:
```powershell
Set-ClientAccessService -Identity <server> -AutoDiscoverServiceInternalUri $null
```
Repoint any DNS that targets the server.

**Phase 6 — Remove hybrid.**
```powershell
# On-prem
Remove-HybridConfiguration
Get-IntraOrganizationConnector | Remove-IntraOrganizationConnector
Get-FederationTrust | Remove-FederationTrust
# EXO: remove inbound/outbound connectors that pointed to on-prem
```

**Phase 7 — Uninstall Exchange.**
```cmd
Setup.exe /mode:Uninstall /IAcceptExchangeServerLicenseTerms_DiagnosticDataOFF
```
Then in EXO: change accepted domains from *InternalRelay* to **Authoritative** where appropriate, and remove leftover connectors.

---

## 5. Validation & testing
| Test | Expected |
|---|---|
| Edit proxy address in EXO for a cloud-managed user | Persists after the sync cycle |
| New Outlook profile (internal and external) | Autodiscover → EXO, no cert prompts for the old server |
| Scanner / app relay | Delivers via the new path |
| Inbound/outbound external mail | Message trace clean; no on-prem hop |

---

## 6. Rollback
- Per user (before uninstall): `Set-Mailbox <user> -IsExchangeCloudManaged $false`, and AD becomes authoritative again at the next sync.
- Before Phase 7 everything is reversible. **After uninstall, rollback means a restore from backup.** That is the point of no return.

---

## 7. Findings & exceptions
Points identified while building the runbook (check each one in your environment):

| # | Finding | Action |
|---|---|---|
| F1 | DLs and mail contacts have no cloud-managed flag | Separate workstream; decide per group |
| F2 | Devices or apps may still relay SMTP through the server without being documented | Check receive-connector protocol logs before decommission |
| F3 | Flipping SOA immediately after migration risks overwriting values | Mandatory sync cycle + 24 h wait |

## 8. Lessons learned
1. The **wait period** is not optional.
2. The real blockers are the things using the server that nobody documented: relay, SCP, apps.
3. Write the operational guide for joiners and leavers **before** the server is gone. Recipient management changes for the help desk.

## 9. Handover
Operational guide (new user / leaver / alias change after decommission), DNS before/after, connector inventory, backup location.
