# The older option: Exchange Management Tools only

Before cloud-managed Exchange attributes existed, the supported way to remove the last server was:

1. Install **Exchange Server 2019 CU12 or later Management Tools** on a domain-joined admin machine.
2. Use the **Exchange Recipient Management PowerShell** snap-in (`Add-PSSnapin *RecipientManagement`) to manage `RemoteMailbox`, mail users, contacts and groups in AD.
3. Shut down and uninstall the last Exchange server.

## When you'd still choose it
- You keep **many AD-synced groups and contacts** and want them managed on-prem.
- Your provisioning (HR feed, scripts) already writes Exchange attributes in AD and you don't want to rebuild it.

## Trade-offs
| | Management Tools | Cloud-managed attributes |
|---|---|---|
| Where help desk edits aliases | On-prem PowerShell | EXO admin center / PowerShell |
| Groups and contacts | Stay in AD | Recreate cloud-only or keep in AD |
| No GUI | Yes (PowerShell only) | GUI available |
| Extra machine | Admin workstation with tools | None |

## Common pitfalls (from documentation)
- Run `Add-PermissionForEMT.ps1` so non-domain-admins can use the snap-in.
- Don't confuse this with keeping a "management server": no Exchange server remains, so no auditing of recipient changes in the Exchange admin log.
