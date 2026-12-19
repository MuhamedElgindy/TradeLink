# Security and governance
Prototype uses private record visibility with Contact controlled by parent, roles and sharing rules supporting business responsibilities, and permission sets for object/field access. Verify actual metadata before assuming any persona access. Sharing grants record access; it does not grant object/field privileges. 
| Persona | Intended access | Restriction |
|---|---|---|
| Commercial director / executive | cross-team analytics and read visibility | no unnecessary operational edits |
| Sales manager | team outlets/performance/recoveries; authorized approval | only assigned custom approval permission; eligibility rules |
| Sales rep | assigned operational records and action tasks | no approval; external ID fields restricted |
| Service agent | permitted account/case context and case work | no unrelated commercial approvals |
| Integration user | source-specific objects/fields required for import | dedicated noninteractive credentials, no broad admin permissions |
Permission sets: TradeLink_Executive, TradeLink_Sales_Manager, TradeLink_Sales_Rep, TradeLink_Service_Agent, TradeLink_Integration_User. Groups support sharing; exact rules and role licenses must be checked in target org.
Apex: examine explicit sharing and CRUD/FLS at user entry points; privileged scheduled automation needs narrowly defined authority and auditing. Reports/dashboard folders must be shared independently from underlying records; verify dynamic dashboard running-user behavior and drill-down access. No direct link should bypass permissions. Manager dashboard access was observed; complete remaining negative tests with representative licensed users.
Checklist: rep cannot approve; manager can approve pending recovery exactly once; missing rep/deadline rejected; wrong outlet/performance relationship rejected; external IDs hidden where required; unauthorized territory inaccessible; report export restricted; integration user cannot access unauthorized objects; verify API login restrictions, audit trail, sharing and FLS; enforce retention, consent where applicable and PII minimization. Monitor logs without secrets, review grants periodically, apply rotation and incident process. Production policies require customer security and legal approval.
