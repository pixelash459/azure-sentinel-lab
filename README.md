# Microsoft Sentinel detection lab

A Wazuh home lab ported to Microsoft Sentinel. Azure sends subscription activity continuously. The Windows 11 guest runs on demand, so I import selected events in batches and keep the original Windows timestamp.

**Two of three scheduled rules produced incidents.** The [verification snapshot](evidence/verification.json) shows 50 Azure Activity records, five imported Windows records and one alert per incident. The third rule passed a synthetic threshold test. The guest records were below that threshold.

| Incident | Detection | Severity | Interpretation |
| --- | --- | --- | --- |
| 1 | Azure role assignment | Medium | Expected lab administration |
| 2 | Imported account creation | Low | Two historical records in one alert |

## Evidence from Azure

Sentinel opened incident 1 on 14 December 2026 at 15:52 UTC. The scheduled Azure RBAC rule generated one Medium alert during lab setup. This was an expected administrative change.

![Sentinel incident 1 with one Medium alert](evidence/incident.png)

Two successful role assignment writes shared a correlation ID. The portal query below groups them without displaying the caller, IP address, subscription or correlation ID. These are administrative events during lab setup. A query match alone does not establish malicious activity or incident creation.

![Log Analytics showing two successful writes grouped into one row](evidence/role-writes.png)

The second capture counts incoming Activity Log records by provider. Events include intermediate states, so the total can exceed the number of completed actions.

![Azure activity counts by provider and successful outcome](evidence/activity.png)

## Windows evidence

The guest returned three failed logons (4625) and two account creations (4720). I transcribed event IDs, record IDs and timestamps to the nearest second, used endpoint1 as the lab label and interpreted the displayed times as India Standard Time. Account names and source addresses were absent from this view and remain blank. This batch uses the Manual origin. It cannot establish a shared source or meet the six-failure threshold.

Azure Monitor accepted all five records. Collection metrics showed five received and zero dropped. Log Analytics returned three 4625 rows and two 4720 rows with the Manual label. The original record times predate the import. These were historical account changes, not newly created test users.

![Five Security log records displayed in the VMware guest](evidence/windows-records.png)

Run [Get-Evidence.ps1](Get-Evidence.ps1) for 24-hour query counts, enabled rules and lab incidents. Query counts cover a longer window than scheduled alerts.

## Scheduled rules

All three rules run every 15 minutes. The Azure rule looks back 15 minutes. For Windows imports, [deployment](Set-Rules.ps1) scans one hour and selects rows ingested in the last 15 minutes to accommodate delays. The local rule files omit this scheduling filter for retrospective analysis. The workbook **Sentinel lab - activity and imports** shows Azure activity, role changes and import batches by origin.

| Detection | Input | What to review |
| --- | --- | --- |
| [Azure RBAC write](rules/role-assignment.kql) | AzureActivity | Confirm the role, scope and caller were expected. |
| [Failed logon burst](rules/import-failures.kql) | Imported 4625 | Six failures from one address on one computer in a fixed two-minute bucket. Adapted from Wazuh 100100. |
| [Account created](rules/import-created.kql) | Imported 4720 | Check the original creation time and account. Adapted from Wazuh 100110. |

The Windows rules use LabWindows_CL. TimeGenerated records upload time and EventTime records the guest timestamp. Duplicate event keys are collapsed within a query. Replaying a batch in a later period can alert again. A burst crossing a bucket or upload boundary may be missed. Missing source addresses are excluded from the burst rule.

## Run the lab

Use an existing Sentinel workspace in UAE North with Azure CLI signed in. Review [workspace settings](Lab.ps1) and the workspace name in the original tests before deploying elsewhere.

1. [Set-Import.ps1](Set-Import.ps1) creates the custom table and direct ingestion rule. Assign Monitoring Metrics Publisher to the importing identity on that rule only.
2. [Set-Rules.ps1](Set-Rules.ps1) deploys both import rules. The Azure role rule is maintained separately as [KQL](rules/role-assignment.kql). [Set-Workbook.ps1](Set-Workbook.ps1) deploys the workbook.
3. Run [Export-Events.ps1](Export-Events.ps1) in elevated Windows PowerShell inside the guest. It selects the latest 500 events across IDs 4625 and 4720. Review the CSV locally, keep only new rows and transfer it privately to the CLI host. The file contains machine, account and network identifiers.
4. Run `./Import-Events.ps1 -Path <csv-path>` from the project directory. Use `-Sample` separately for a seven-row pipeline check. Sample rows cannot trigger either scheduled Windows rule.
5. Check the workbook for the expected origin and counts. Check Sentinel incidents separately.

[Test-Queries.ps1](Test-Queries.ps1) checks the Azure query and two original SecurityEvent prototypes. [Test-Imports.ps1](Test-Imports.ps1) exercises both deployed Windows queries against inline records in Log Analytics. It tests duplicate handling, source grouping, the six-event threshold and sample exclusion. The prototypes require a native Windows connector and are not deployed.

## Scope and costs

The workspace uses 30-day retention and a 0.1 GB daily ingestion cap. The cap is not a billing limit. There is no Azure VM, Arc agent or Entra sign-in connector. For teardown, remove the subscription diagnostic setting sentinel-lab-activity separately, then review the lab resource group before deleting it.
