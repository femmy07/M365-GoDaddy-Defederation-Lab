# Microsoft 365 GoDaddy Defederation Lab

**Barry Akintade · Microsoft 365 and hybrid identity · v1.0.0-rc.1**

A PowerShell assessment for organisations moving an existing Microsoft 365 tenant from GoDaddy to Microsoft or another reseller. The lab compares domain snapshots and checks handover evidence before and after a provider-assisted move. It never changes domain authentication, licences, mailboxes, passwords, DNS or partner relationships.

**What the demo shows.** The example organisation has two domains. Its first review stops because the mail lead has not confirmed Proofpoint routing. The separate after-move example illustrates a managed-domain outcome and completed acceptance record. Both are fictional exercises. An after report cannot clear a before report.

## Run locally

Extract the full archive. Use PowerShell 7.2 or later from the folder containing Assess.ps1. Review the code first. No cloud connection or additional modules are required for the demo.

```powershell
$before = ./Assess.ps1
$before
Invoke-Item $before.Report
$after = ./Assess.ps1 -Before ./sample/before.json -After ./sample/after.json -Checks ./sample/checks.csv
$after
Invoke-Item $after.Report
./tests/Test.ps1
```

The first result is HOLD with one outstanding item. The second is READY FOR HUMAN REVIEW. A HOLD is a valid assessment result, not a script error. Automation must explicitly check the Decision property. Invalid snapshots and different tenant IDs stop execution. Each run creates Review.html and Review.csv under a unique reports folder.

## Collect authorised evidence

Read the [transition runbook](docs/RUNBOOK.md) first. If the provider restricts Graph consent or access, request a verified inventory through the provider. Do not change authentication to make the collector work.

The optional collector uses the global Microsoft Graph v1.0 domains endpoint, delegated Domain.Read.All and a process-scoped sign-in. Use an approved administrator workstation, a clean session, and an access-controlled path outside the repository. Follow organisational consent requirements. Never upload actual snapshots, tenant identifiers, reports, support tickets or credentials here.

```powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser -Repository PSGallery
$tenant = [guid](Read-Host 'Verified original Microsoft 365 tenant GUID')
$work = Read-Host 'Full path to an existing private evidence folder'
Copy-Item ./checklist-template.csv "$work/checks.csv" -ErrorAction Stop -Confirm
./Export-Domains.ps1 -TenantId $tenant -Destination "$work/before.json"
# Complete the Before rows in the private copy before running this check.
./Assess.ps1 -Before "$work/before.json" -Checks "$work/checks.csv" -OutputRoot $work
```

Use a new evidence folder for each case. Complete the After rows only after the authorised move and service tests. Keep the original tenant GUID.

```powershell
./Export-Domains.ps1 -TenantId $tenant -Destination "$work/after.json"
./Assess.ps1 -Before "$work/before.json" -After "$work/after.json" -Checks "$work/checks.csv" -OutputRoot $work
```

## Interpret evidence

Keep Phase and Check unchanged. Use one row per check, an accountable owner and a non-sensitive evidence reference. Pass requires both fields. Pending, Fail, missing and duplicate entries hold the review. NA requires a reason and is accepted only for ProofpointMX and ArchiveDisposition. For a tenant without archives, document the retention review in ArchiveAndRetention.

This lab expects verified domains and a managed target for every domain. Intentional external federation, a new domain or a removed domain requires manual review. Managed alone cannot identify a reseller or prove sign-in. The tool checks supplied records, not evidence authenticity, snapshot age, the identity provider behind federation or actual workload health. Validate those separately. Never treat the report as approval to proceed.

## Project contents

- [Runbook](docs/RUNBOOK.md) covers preparation, support, recovery and acceptance.
- [Communication templates](docs/MESSAGES.md) cover the support request and staff notices.
- [Checklist](checklist-template.csv) contains 17 checks with role assignments.
- [Tests](tests/Test.ps1) use synthetic data and mock Graph calls. No authentication or paid service is needed.
- [Release notes](docs/RELEASE.md) record scope and validation limits.

Independent educational project. No Microsoft or GoDaddy endorsement is implied.
