# Recipient management after the server is gone

Identity still comes from **AD** (synced). Exchange attributes are managed in **Exchange Online** for every mailbox with `IsExchangeCloudManaged = $true`.

## New user
1. Create the user in AD (ADUC or your provisioning script). **Don't** set mail attributes in AD.
2. Wait for sync (or run `Start-ADSyncSyncCycle -PolicyType Delta` on the Entra Connect server).
3. Assign an Exchange Online licence (group-based licensing preferred) → mailbox is created in EXO.
4. `Set-Mailbox <upn> -IsExchangeCloudManaged $true` (new users aren't flagged automatically), then set aliases in EXO.

## Add/remove an alias
~~~powershell
Set-Mailbox user@contoso.com -EmailAddresses @{ Add = 'smtp:alias@contoso.com' }
Set-Mailbox user@contoso.com -EmailAddresses @{ Remove = 'smtp:old@contoso.com' }
~~~

## Leaver
1. Block sign-in / disable in AD (follow your leaver policy).
2. Convert to shared in EXO if the mailbox must stay: `Set-Mailbox user@contoso.com -Type Shared`, then grant access and remove the licence.
3. Litigation hold / retention as your policy says **before** removing the licence.
4. Don't delete the AD account until the mailbox decision is done. Deleting it removes the cloud object at the next sync.

## Shared mailbox
Create in EXO directly (cloud-only): `New-Mailbox -Shared -Name 'Sales' -PrimarySmtpAddress sales@contoso.com`.

## Distribution lists
- **Cloud-only DLs:** manage in EXO admin center or `Set-DistributionGroup`.
- **AD-synced DLs** (if you kept them): edit membership in AD; mail attributes in AD with ADSI Edit / the Exchange Management Tools (see [alternative-management-tools.md](alternative-management-tools.md)).
