# Decommission checklist

| # | Step | Owner | Done |
|---|---|---|---|
| **Phase 1: Pre-work** ||||
| 1.1 | AD system-state backup verified (restore test on one DC if possible) | | ☐ |
| 1.2 | Exchange server backup / VM snapshot | | ☐ |
| 1.3 | Entra Connect upgraded to current version; config exported | | ☐ |
| 1.4 | `Get-ExchangeDecomInventory.ps1` run; CSVs saved | | ☐ |
| 1.5 | Protocol logging Verbose on all receive connectors | | ☐ |
| **Phase 2: Last mailboxes** ||||
| 2.1 | Remaining user/shared mailboxes migrated | | ☐ |
| 2.2 | Public folders migrated or retired | | ☐ |
| **Phase 3: Wait** ||||
| 3.1 | Last migration completed on: ____ ; one sync + 24 h passed | | ☐ |
| **Phase 4: SOA** ||||
| 4.1 | Pilot 2–3 users; alias edit survives a sync cycle | | ☐ |
| 4.2 | All synced mailboxes flipped; report saved | | ☐ |
| **Phase 5: Groups, contacts, mail flow** ||||
| 5.1 | Decision per DL/contact (cloud-only or AD-managed) applied | | ☐ |
| 5.2 | `Get-SmtpRelayClients.ps1` after ≥7 days: every IP moved | | ☐ |
| 5.3 | Autodiscover SCP cleared; DNS no longer points at server | | ☐ |
| **Phase 6: Hybrid removal** ||||
| 6.1 | Hybrid config, IOC, federation trust removed | | ☐ |
| 6.2 | EXO connectors to on-prem removed or disabled | | ☐ |
| **Phase 7: Uninstall (point of no return)** ||||
| 7.1 | Change approved; server shut down for 1–2 weeks first (scream test) | | ☐ |
| 7.2 | Exchange uninstalled; accepted domains Authoritative | | ☐ |
| 7.3 | Firewall NAT/rules for 25/443 to the server removed | | ☐ |
| 7.4 | Help desk trained on [operations-after-decom.md](operations-after-decom.md) | | ☐ |

> **Tip:** shut the server down for a week or two before uninstalling. If nothing breaks, nothing undocumented was using it.
