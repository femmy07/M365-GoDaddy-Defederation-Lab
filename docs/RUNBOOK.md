# Provider-assisted transition runbook

## 1 · Establish scope

Record the authorised customer, existing tenant GUID, all associated domains, GoDaddy account owner, change lead, support case and service window in the private change record. Identify which domains use a different identity provider. A federated domain alone does not establish GoDaddy ownership. A tenant merger, domain extraction or move to a different tenant needs a separate plan.

## 2 · Before opening the move request

| Check | Evidence to retain privately |
| --- | --- |
| AccountValidated | Account owner can complete GoDaddy verification. |
| IndependentContact | GoDaddy account email is accessible outside every domain in the moving tenant. Verify it can receive mail. |
| PlansActiveBeyondFiveBusinessDays | Billing is current, every account is active and no plan expires within the next five business days. Confirm holiday dates with the provider. |
| AllDomainsReviewed | Compare the before snapshot to the provider inventory. Record mailboxes, aliases, groups, shared access, workloads, dependencies and exceptions across all domains. |
| AdminSignInAndMFA | Authorised administrators tested sign-in and can use their registered MFA methods. Agree a secure private handover channel. |
| ProofpointMX | If Advanced Email Security is in use, agree the correct destination with GoDaddy and complete the required MX update before the move. Record prior DNS, TTL and successful mail tests. Avoid generic MX values. |
| ArchiveDisposition | Confirm whether Barracuda archives need export or a separate migration. Record the request, retention owner and evidence of recoverability. |
| LicenceMapping | Map users and service requirements to replacement plans. Include Teams, mailbox features and add-ons. Prepare procurement approval. Do not purchase replacement mailboxes ahead of the move. |
| RecoveryAndCommunications | Agree service tests, escalation contacts, independent communication channel, decision owner and pause criteria. Verify recovery arrangements and record current configuration. |

Resolve outstanding items before requesting cutover. Secure change approval outside the tool. Do not delete mailboxes, cancel plans early, release domains, revoke partner access or create another tenant.

## 3 · Provider handover

1. Ask a GoDaddy Guide to open the whole-tenant move. Confirm scope, prerequisites, support case and timing. Do not independently convert domains during the provider process.
2. GoDaddy describes a temporary administrator credential sent to the account contact. Multiple administrators may share that temporary value. Keep it out of reports, chats, tickets and source control. Existing MFA remains relevant. Coordinate prompt rotation to unique credentials and verify access independently.
3. Sign in to the original tenant at Microsoft. Compare the GUID to the approved baseline. Stop if it differs. Confirm completion with the provider.
4. After the move, obtain replacement subscriptions from Microsoft or the chosen reseller within the existing tenant. GoDaddy subscriptions do not transfer. For a different product type, follow the provider's current assignment sequence with the new entitlement ready. Pilot, verify service plans and resolve exceptions before wider changes.

## 4 · After-move acceptance

| Check | Acceptance test |
| --- | --- |
| ProviderCompletion | Confirm case status, tenant GUID and domain inventory. Compare both snapshots and investigate remaining federation. |
| AdminAccessAndCredentialRotation | Verify independent administrator access, MFA and replacement of temporary credentials. |
| UserSignInAndMFA | Pilot users from affected domains sign in through a fresh browser session and complete expected MFA. |
| ReplacementLicences | Reconcile assigned plans, enabled services and exceptions against the original mapping. |
| MailFlowAndDelegation | Send controlled internal and external mail both ways. Check aliases, shared mailbox access, delegation, message trace and unexpected filtering. |
| CollaborationAndFiles | Test Teams, SharePoint and OneDrive with approved sample accounts and known files. Check permissions alongside file availability. |
| ArchiveAndRetention | Confirm archive retrieval or documented non-use and check retention obligations with the records owner. |
| CustomerAcceptance | Capture customer approval, outstanding actions, support ownership and the next service review. |

Only after confirmation should the billing owner review old plan removal or reuse with GoDaddy. The reseller association may remain until subscriptions expire. Do not infer failure solely from its continued appearance.

## 5 · Stop and recover

- **Before handover** — Pause if identity access, independent contact, billing, backup or routing is uncertain. Keep existing services intact and contact the provider.
- **Admin lockout or wrong tenant** — Freeze changes. Use the verified account owner and official support case. Do not bypass MFA or create a replacement tenant.
- **Mail failure** — Stop further changes, compare recorded routing to the agreed target, retain message identifiers privately and escalate. Restore prior DNS only when the service owner confirms the old path still works and approves restoration.
- **Licence or access failure** — Pause the rollout. Check the affected user's entitlement, service status and support ownership. Escalate to the new provider with a sanitised timeline.
- **After provider handover** — A local rollback is not guaranteed. Any reversal needs explicit provider confirmation. Preserve evidence, issue status updates and obtain customer acceptance after recovery.

## Primary references

Recheck current provider instructions for each engagement.

- [GoDaddy UK — Move Microsoft 365 away](https://www.godaddy.com/en-uk/help/move-my-microsoft-365-email-away-from-godaddy-40094)
- [Microsoft Graph — list domains](https://learn.microsoft.com/graph/api/domain-list?view=graph-rest-1.0)
- [Microsoft Graph — domain properties](https://learn.microsoft.com/graph/api/resources/domain?view=graph-rest-1.0)
