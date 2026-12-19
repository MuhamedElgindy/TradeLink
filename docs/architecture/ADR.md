# Architecture decision records
Status: accepted for prototype unless marked proposed.
| ID | Decision | Alternatives / rationale | Consequence |
|---|---|---|---|
| ADR-01 | Keep ERP authoritative (proposed integration) | Replace ERP vs CRM engagement layer; preserve transaction/financial integrity | Requires mappings, reconciliation and agreed master ownership |
| ADR-02 | Standard CRM + three custom business objects | All custom vs standard reuse; reduce implementation and training cost | Align standard lifecycle and pricing semantics |
| ADR-03 | Unique source external IDs and recovery key | Name matching or unrestricted insert; identifiers safe for repeat import | Task needs a dedicated integration ledger; source namespace essential |
| ADR-04 | Metadata-driven deterministic scoring in Apex | Hardcoded logic or pure Flow; transparent configuration, bulk processing and tests | Governance and threshold calibration needed |
| ADR-05 | Flow for approval follow-up, custom permission and validation | Apex trigger or fully autonomous action; simple transition and human oversight | Check prior state, owner, deadline and single task creation |
| ADR-06 | Batch processing and preserving existing recovery decisions | Recompute every change vs periodic evaluation | Explicit policy for late data and revisions |
| ADR-07 | Native reports and role-aware dashboard | Custom LWC dashboard; reduce maintenance and leverage sharing | Validate report sharing and running-user behavior |
| ADR-08 | Existing middleware first, MuleSoft if justified (proposed) | point-to-point; central mapping, retry, logging | Licensing, operations maturity and latency assessment |
| ADR-09 | Defer Data 360 and AI until data foundation established (proposed) | big-bang licensing; minimize upfront cost/risk | Gated future use cases and evaluation |
| ADR-10 | Pilot before wider rollout (proposed) | all territories at once; controlled value validation | Representative cohort and clear stage gates |
