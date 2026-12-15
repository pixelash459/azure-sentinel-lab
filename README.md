# Microsoft Sentinel detection lab

I adapted two detections from my [Wazuh home SOC](https://github.com/pixelash459/soc-home-lab) and added an Azure role assignment rule. The lab combines continuous Azure Activity logs with Windows Security events imported from an on-demand VMware guest.

**Two of three rules raised incidents.** I closed three detection incidents. One was a duplicate of the Windows account alert. I used a separate manual case to verify automatic routing. The failed-logon rule has passed only synthetic testing.

![Sentinel showing two closed cases, each with a benign positive classification and a comment](evidence/closures.png)

## Architecture

```mermaid
flowchart LR
    A[Azure Activity] -->|Diagnostic setting| B[AzureActivity]
    W[Windows 11 guest] -->|Selected events| C[CSV]
    C -->|Logs Ingestion API| D[LabWindows_CL]
    B --> S[Sentinel scheduled rules]
    D --> S
    S --> I[Incident queue]
    I -->|New lab cases| R[Assign and tag]
```

The initial CSV was transcribed from the guest console. The scripts support repeat exports. The guest has no continuous Azure connection.

## Incident 1 ? Azure role assignments

**Medium ? Closed ? Benign Positive**

The alert covered three successful writes in the lab resource group on 14 December 2026. The two workspace grants went to service principals during Sentinel onboarding. A later grant gave the lab operator Monitoring Metrics Publisher on the import rule. I compared the grant times and scopes with the deployment before closing the case. The two workspace writes shared a correlation ID, explaining why the rule returned two grouped results for three writes.

![Incident 1 closure with the investigation findings from Sentinel](evidence/incident-1-triage.png)

[Initial alert](evidence/incident.png) ? [Workspace writes grouped by correlation](evidence/role-writes.png) ? [Activity by provider](evidence/activity.png)

## Incident 2 ? Windows account creation

**Low ? Closed ? Benign Positive**

Sentinel alerted on two event 4720 records at the time of import. The guest showed record 236 on 4 December and record 48 on 5 December. Both arrived in a single manual batch on 14 December at 16:00 UTC. I classified the replay as expected. The console view omitted account names, so I could not establish who created the accounts or verify their owners.

![Incident 2 closure explaining the historical import and the limits of the evidence](evidence/incident-2-triage.png)

## Follow-up on incident 3

**Closed | Benign Positive | Duplicate of incident 2**

I matched both alerts to the same two historical event 4720 records. The table contained one manual batch, and both alerts reported two results with the same start and end timestamp. I documented the duplicate in Sentinel, applied `duplicate-of-2` and closed the case. The [initial snapshot](evidence/verification.json) predates the repeat.

| 14 December 2026, UTC | Evidence |
| --- | --- |
| 16:00:33 | The import script set TimeGenerated for the batch. |
| 16:06:53 | Log Analytics recorded ingestion, about six minutes later. |
| 16:08:28 | Azure Activity recorded a successful write to the account-creation rule. |
| 16:08:41 | The first alert matched two rows. Incident 2 opened at 16:09:31. |
| 16:09:46 | [Commit 47be7a7](https://github.com/pixelash459/azure-sentinel-lab/commit/47be7a7) recorded the change in Git. |
| 16:23:47 | The second alert matched two rows. Incident 3 opened at 16:23:56. |

The two one-hour query windows ended at 16:03:37 and 16:18:37. Both covered the upload timestamp and both queries used the 15-minute ingestion filter. The update fell inside that interval. The overlap helps explain why the same rows were eligible twice. The timestamps alone cannot prove that saving the rule forced an immediate rerun. [Microsoft's scheduling documentation](https://learn.microsoft.com/en-us/azure/sentinel/scheduled-rules-overview) distinguishes the initial run from subsequent scheduled runs.

**Investigation takeaway.** Deduplicating by record ID within a query cannot prevent a later run from matching the same record. Check source IDs and ingestion times before counting a second incident as new activity.

## Why the failed-logon rule stayed quiet

VMware Tools was unavailable. I copied the event IDs, record IDs and displayed times from the [guest console](evidence/windows-records.png), used endpoint1 as the host label and interpreted the times as India Standard Time. I marked these rows Manual and left missing fields blank.

The table contained three 4625 events with no source IP. The rule requires six distinct failures from the same address on the same host in one fixed two-minute bucket. The [KQL test](Test-Imports.ps1) passed with inline data. A real guest export through to a failed-logon incident remains unverified.

![Log Analytics showing three failed logons and two account creations with no source IP](evidence/windows-coverage.png)

## Rule configuration

| Detection | MITRE ATT&CK | Entities |
| --- | --- | --- |
| [Azure role assignment](rules/role-assignment.kql) | [T1098.003](https://attack.mitre.org/techniques/T1098/003/) Additional Cloud Roles | Caller account, caller IP, Azure resource |
| [Failed Windows logons](rules/import-failures.kql) | [T1110](https://attack.mitre.org/techniques/T1110/) Brute Force | Host, source IP, target account when unambiguous |
| [Windows account creation](rules/import-created.kql) | [T1136.001](https://attack.mitre.org/techniques/T1136/001/) Local Account | Host and target account |

The account rule assumes a standalone Windows guest. Domain controllers need separate handling. Missing fields cannot populate entities. The mappings were deployed after the original alerts.

All three rules run every 15 minutes. Azure Activity uses a 15-minute lookback. The Windows rules scan an hour and select rows ingested in the last 15 minutes. EventTime preserves the source timestamp. TimeGenerated records the upload. Reimporting a batch can trigger another alert, and a burst crossing a time bucket or import boundary can be missed.

## Incident automation

[Set-Automation.ps1](Set-Automation.ps1) assigns new incidents whose titles start with `Lab - ` to the signed-in deployment operator and adds the `sentinel-lab` tag. The operator still investigates and closes the case. I verified the saved owner, condition and tag through Azure Resource Manager. I tested the rule on 15 December 2026 with incident 4, a manual informational case. I created it at 08:01:11 UTC without an owner or tags. The first read showed neither. The next read showed the expected owner and tag with a modification time of 08:01:15. I closed the test case. It had zero alerts and is excluded from detection counts.

[Get-Triage.ps1](Get-Triage.ps1) reads the two cases from Azure and compares the owner with the signed-in operator without displaying identity details.

![Azure API readback showing the duplicate closure and successful assignment and tagging of the manual case](evidence/case-review.png)

![Azure readback of the three rule mappings and the incident routing rule](evidence/configuration.png)

## Reproduce and verify

1. Select the intended Azure subscription and review the resource names in [Lab.ps1](Lab.ps1). This setup expects a Sentinel workspace in UAE North and subscription activity logs routed to it. The scripts update fixed resource IDs.
2. Run [Set-Import.ps1](Set-Import.ps1) for the custom table and data collection rule. Grant the import identity Monitoring Metrics Publisher on that rule.
3. Run [Set-Rules.ps1](Set-Rules.ps1), [Set-Workbook.ps1](Set-Workbook.ps1) and [Set-Automation.ps1](Set-Automation.ps1). Review [Get-Configuration.ps1](Get-Configuration.ps1) for the deployed settings. The [preview rule schema](https://learn.microsoft.com/en-us/azure/templates/microsoft.securityinsights/2025-10-01-preview/alertrules) exposes the sub-techniques.
4. For existing guest events, run [Export-Events.ps1](Export-Events.ps1) in elevated Windows PowerShell. Review the latest 500 matching records, keep only new rows, and transfer the CSV privately. Keep raw records out of Git.
5. On the CLI host, run `./Import-Events.ps1 -Path <csv-path>`. Use `-Manual` for transcriptions. The separate `-Sample` mode sends seven test rows that both Windows rules exclude.
6. Compare workbook counts with [Get-Evidence.ps1](Get-Evidence.ps1). Its retrospective queries cover 24 hours. Check incident state separately. [Test-Queries.ps1](Test-Queries.ps1) covers the Azure rule and two undeployed SecurityEvent prototypes. [Test-Imports.ps1](Test-Imports.ps1) checks the custom table queries, duplicates, source grouping and sample exclusion.

Run [Test-Csv.ps1](Test-Csv.ps1) for an offline CSV round trip with mock Windows events. It checks that the exporter and importer preserve the source address, account and event IDs. Use `-ValidateOnly` on the importer to inspect rows locally without uploading them. The exporter refuses to overwrite a file. Supply a fresh path with `-Path` for each run.

The workspace has 30-day retention and a 0.1 GB daily ingestion cap. The cap does not guarantee a spending limit. Remove the subscription diagnostic setting separately when retiring the lab.
