# Moving SMTP relay off the server

| Option | Use when | Settings | Limits |
|---|---|---|---|
| **SMTP AUTH client submission** | Device/app supports TLS + login; can use a licensed mailbox | `smtp.office365.com` : 587, STARTTLS, mailbox credentials | SMTP AUTH must be enabled for that mailbox; Microsoft is retiring Basic auth for SMTP AUTH, so check the current status and prefer OAuth-capable apps |
| **Direct send** | Device only sends to **internal** recipients | MX endpoint `<domain>.mail.protection.outlook.com` : 25, no auth | No external recipients; add the public IP to SPF; consider an inbound connector so it isn't spoof-flagged |
| **Connector relay** | Device must send externally, no auth | Same MX endpoint : 25; EXO **inbound connector** from "Your organization's email server", identified by **static public IP** or certificate | Needs a static public IP; sender must use an accepted domain |
| **Local relay (IIS SMTP / Postfix)** | Many legacy devices; can't change them all | Small relay VM that forwards to EXO via connector | Another server to patch |

## Steps per device
1. Take it from the relay-clients CSV (IP, sender address).
2. Pick the option; change the device's SMTP settings.
3. Send a test → check **message trace** in EXO.
4. Remove its IP from the on-prem receive connector's RemoteIPRanges. If it breaks, you'll know straight away rather than on uninstall day.
