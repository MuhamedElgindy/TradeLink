# Solution design: TradeLink

## 1. Discovery and value
| Observed challenge | Candidate root cause to validate | Prioritized use case |
|---|---|---|
| Fragmented commercial view | Disconnected ERP, SFA and distributor systems; mismatched identifiers | P1 integrated outlet performance and executive dashboard |
| Missed recovery opportunities | Reactive reviews, no prioritized intervention queue | P1 risk scoring and recovery workflow |
| Distributor fulfillment blind spots | Delayed secondary-order visibility and missing delivery events | P1 fulfillment exception management |
| Inconsistent sales execution | Visits and stock signals not connected to outlet outcomes | P2 visit compliance and stockout intervention |
| Slow customer service | Cases not linked to account, order and outlet | P2 complaint triage and resolution |

P1 = high value and feasible with data readiness; P2 = valuable after foundational integration. Validate priority with Commercial Director, sales managers/reps, distributor operations, finance, customer service, IT/ERP owners, security and data governance. Workshop: map actual journeys, exceptions and current KPI definitions; sample source files; confirm matching grain, data ownership, data latency and role visibility; co-design approval matrix; validate business case with Finance; agree acceptance criteria and sign-off. 
| Proposed pilot KPI (not achieved outcome) | Baseline and target |
|---|---|
| Reporting preparation time | Baseline time study; reduce 50% |
| Visit completion | Baseline completed/planned; +10 percentage points |
| Fill rate | Delivered/ordered quantities; +5 percentage points |
| Revenue recovery | Compare eligible matched cohort, approved interventions vs actual recovered; target 10% of identified risk |
| Case resolution | Median time to closure; reduce 20% |
Use comparable periods, territories, product mix and baseline before/after or matched groups. Finance approves attributable incremental margin net of intervention cost. Avoid double-counting overlapping orders and recovered revenue. Measure data completeness and matching before interpreting KPIs.

## 2. Product recommendation
CRM sales and service capabilities through Salesforce Sales Cloud and Service Cloud (commercial entitlement mix subject to vendor quote). Standard accounts, contacts, products, prices, orders and cases; custom outlet performance and recovery model. Keep ERP as financial/inventory authority. Use existing middleware where viable; evaluate MuleSoft if current capabilities are insufficient. Defer Consumer Goods Cloud until route planning, retail execution and trade promotion depth justify it; defer Experience Cloud distributor portal until external-user requirements and economics are validated. Data 360 and Agentforce are gated future increments. No replacement of ERP, no production order orchestration, no full trade promotion management, no real AI or middleware deployment within this prototype.

## 3. Logical model and source-of-truth
| Entity | Master / purpose | Integration key |
|---|---|---|
| Account | ERP legal customer/distributor, CRM relationship enrichment | External_Account_ID__c |
| Contact | Agreed master by attribute (CRM relationship, ERP contacts where authoritative) | External_Contact_ID__c |
| Product2 and Pricebook | ERP product and prices, Salesforce consumption | External_Product_ID__c; pricebook/currency/effective key mapping |
| Retail_Outlet__c | SFA outlet master, linked retailer/distributor accounts | External_Outlet_ID__c |
| Order and OrderItem | ERP primary/direct orders, DMS secondary orders; canonical source-qualified IDs | External_Order_ID__c; External_Order_Item_ID__c |
| Outlet_Performance__c | Aggregation by outlet and time period from governed source metrics | External_Performance_ID__c |
| Case | CRM service master, external case references | External_Case_ID__c |
| Task | CRM follow-up/visit task | No unique external ID observed; production integration ledger or unique key needed |
| Recovery_Opportunity__c | CRM detection and human-approved action | Recovery_Key__c, length 100, unique external ID |
Preserve source-qualified IDs and mapping tables for shared entities. For performance grain, require stable outlet, period and revision policy. Reject orphan references, negative metrics, invalid percentages and mismatched dates; quarantine errors. Standard order amounts and derived quantities must use authoritative source semantics. Reconcile counts, totals, completeness, duplicates and exceptions against each source.

## 4. Integration target design (not deployed)
ERP -> middleware -> CRM accounts/products/prices/order snapshots; SFA -> outlet/visit/stock signals; DMS -> secondary orders/delivery status; CRM -> approved service or recovery feedback only when explicitly in scope. Existing middleware or MuleSoft uses System APIs for source isolation, Process APIs for mapping/reconciliation and Experience APIs only if channels require them.
| Flow | Pattern | Control |
|---|---|---|
| Customer/product/price | scheduled incremental bulk upsert | source-qualified ID, effective date, canonical mapping |
| Orders and lines | incremental bulk or event-triggered updates | header before lines, immutable source ID, currency and status mapping |
| Fulfillment/stock/visits | incremental events or scheduled load as source supports | source timestamps/version, replay and delayed-event guards |
| Performance | scheduled aggregate after complete dependencies | run watermark, completeness checkpoint, durable audit |
| Recovery feedback | explicit approved outbound message if necessary | correlation, duplicate suppression, replay |

OAuth with dedicated least-privilege integration account, TLS, secrets in managed vault, API permissions limited to objects and fields. No secrets in Git. Retry transient faults with capped exponential backoff and jitter; quarantine permanent validation failures; DLQ with replay controls; use a correlation ID and source watermark; reconcile totals and completeness; avoid overwriting newer changes via version checks. Salesforce upserts keyed by unique external IDs. Task integration needs an idempotency ledger. Scoring should run against a complete, closed performance period, not partial data. Production gate release upon successful load and reconciliation. Bulk/async for volume, synchronous only if explicit latency requires it.

## 5. Scoring and workflow
TradeLinkRiskScoringService evaluates six inputs; each factor contribution caps at configured weight as the adverse metric approaches saturation. Weights / saturation: sales target gap 30/40, sales decline 15/30, stockout 20/25, visit gap 15/50, fulfillment gap 15/30, complaints 5/5. Thresholds and parameters are governed in custom metadata. Missing/invalid data handling must be tested and monitored. Score range 0–100.
| Risk band threshold | Generate? | Probability | Margin | Cost | Deadline |
|---|---|---|---|---|---|
| Low 0 | no | — | — | — | — |
| Medium 25 | no | — | — | — | — |
| High 50 | yes | 60% | 25% | 200 | 7 days |
| Critical 75 | yes | 40% | 25% | 350 | 3 days |
Revenue at risk = nonnegative sales target shortfall; expected recoverable revenue = risk × recovery probability; expected net contribution = expected revenue × margin − cost. These assumptions are illustrative, not model predictions; calibrate with actual outcomes. Batch evaluates latest eligible completed performance per outlet; key PERF- + performance ID; existing opportunities are not overwritten. This favors preservation of human decisions over automatic rescore; revisions and supersession require policy. Approval requires custom permission, pending status, salesperson and deadline, and no prior stamp; after-save Flow stamps approval and creates a related follow-up task. Human rep executes and records actual recovered revenue; manager monitors. Example: $15,000 target, $6,500 actual, risk $8,500; Critical; expected $3,400; expected net $500; recorded actual $3,000 in sample. 
Configuration for fields, validation and access; Flow for simple after-save orchestration; Apex for bulk processing, configurable scoring, deterministic testing and scheduling; native reports/dashboard instead of custom UI; LWC only where an identified experience gap warrants complexity.

## 6. Data 360 and practical AI increment
Data 360 can ingest multi-source data (DLOs), map to harmonized DMOs and source ID crosswalk, build calculated insights (periodic stockout, sales trends), and activate qualified signals into CRM through governed actions. Validate data volume, freshness, matching and consent; adopt only when cross-source scale/value warrants license and complexity. CRM remains authoritative for recovery decisions.
Agentforce proposed visit-prep assistant: identify assigned outlet, summarize last completed performance, open cases and pending recovery, draft next steps with source records and timestamps. Restrict retrieval to authorized records; use least privilege, no unrestricted execution or autonomous approval, no sensitive unnecessary fields, prompt-injection safeguards, grounding, approved actions and audit. Begin read-only; require explicit human confirmation for any permitted action; test hallucination, permission leakage, action accuracy, incomplete data and escalation. Pilot measure time saved and acceptance rate vs manual prep; security and business sign-off before release.

## 7. Delivery, risks and acceptance
10-week indicative delivery: 2 weeks discovery / 3 configuration & build / 3 integration / 2 UAT and launch. 120 person-days total; staffing estimates and scope in commercial sheet. Gates: baseline/discovery sign-off, model/security review, integration reconciliation, UAT and training, deployment and hypercare. Risks: poor source IDs (profile and crosswalk); latency (freshness SLA and alerting); sharing leaks (persona/UAT and negative tests); score trust (transparent weights, approvals, calibration); adoption (champions and enablement); scope and licensing (stage gates and quote). Use source control, reviewed metadata, sandbox tests, staged validation, deployment plan, rollback strategy and monitored releases. Enable operations with runbook, ownership, knowledge transfer and incident escalation.
Practice building: architect owns discovery and design assurance; functional consultant owns process/config/training; technical consultant owns Apex/integration; shared QA/release support. 12 months: Q1 discovery and architecture templates; Q2 reusable integration mapping/quality and test kits; Q3 FMCG accelerator and demo library; Q4 governance, coaching and retrospective-driven catalogue. 
Why Talin: propose accountable business discovery, right-sized CRM foundation, risk-controlled delivery, measurable adoption and knowledge transfer rather than a big-bang replacement.

## 8. Evidence and production readiness
Observed: 19 tests passed, 89% org-wide coverage; one approved and recovered example, task created; 11 recovery records; expanded synthetic data; manager dashboard viewed successfully. Repeat full test run and verify rep/manager/director access and clean-org deploy before production promotion. Production needs load/performance testing, integration contracts, retention/compliance approval, alerting/reconciliation, disaster recovery, UAT, support model and licenses. No actual AI, Data 360, external integration or measured customer ROI is claimed.
## References for proposed architecture and estimate
- Salesforce integration patterns: https://architect.salesforce.com/docs/architect/fundamentals/guide/integration-patterns
- Data 360 architecture: https://architect.salesforce.com/docs/architect/fundamentals/guide/data-360-architecture
- Bulk API upsert: https://developer.salesforce.com/docs/platform/api-asynch/guide/walkthrough-upsert.html
- Salesforce 2026 editions announcement: https://www.salesforce.com/news/stories/salesforce-simplifies-editions-2026/
- Sales pricing: https://www.salesforce.com/sales/pricing/
