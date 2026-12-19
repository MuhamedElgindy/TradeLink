# TradeLink | FMCG Commercial Control Tower

Salesforce solution prototype for a manufacturer selling through distributors, retailers and direct channels. The solution unifies commercial visibility and turns outlet underperformance into actionable revenue recovery opportunities.

## What works in the prototype
- Lightning app and standard CRM objects, extended with Retail Outlet, Outlet Performance and Recovery Opportunity.
- Role-based access, approval authorization, validation rules, recovery follow-up Flow.
- Configurable Apex scoring, batch and scheduler classes; unique recovery keys protect against duplicate generation.
- Synthetic pilot and larger analytics datasets, seven reports, executive dashboard.
- Last reported full Apex test run: **19/19 passed; 89% org-wide coverage**. This is evidence from the development org, not a fresh validation of this documentation package.

## Demonstration
Synthetic data produced 11 recovery opportunities (9 Critical, 2 High); 10 pending and one recovered. Identified revenue at risk: **$67,678.27**; expected recovery displayed as **$28.84K**; actual recovered: **$3,000**. These are sample metrics, not measured client benefits.

## Architecture and supporting materials
- [Solution design](docs/architecture/Solution_Design.md)
- [Decision records](docs/architecture/ADR.md)
- [Security model](docs/security/Security_Model.md)
- [Architecture](docs/diagrams/TradeLink_Solution_Architecture.png)
- [Entity relationships](docs/diagrams/TradeLink_Entity_Relationship_Diagram.png)
- [Recovery workflow](docs/diagrams/TradeLink_Recovery_Workflow.png)
- [Risk scoring](docs/diagrams/TradeLink_Risk_Scoring_Engine.png)
- [Integration](docs/diagrams/TradeLink_Detailed_Integration.png)
- [Data 360](docs/diagrams/TradeLink_Data_360_Architecture.png)
- [Security diagram](docs/diagrams/TradeLink_Security_Architecture.png)
- [Roadmap](docs/diagrams/TradeLink_Implementation_Roadmap.png)

## Setup for the existing Salesforce DX project
This documentation pack supplements the existing source repository; it does not contain or replace the deployed Apex, metadata or CSV scripts. Inspect the source and manifest before deploying to a clean sandbox. Assign permission sets to authorized test users, activate the Standard Price Book if needed, validate all picklists and record types, and run the pilot and analytics imports in dependency order. Do not run against production. Example for the already configured developer org:

```powershell
sf org display --target-org TalinDev
sf apex run test --test-level RunLocalTests --target-org TalinDev --wait 20 --code-coverage
powershell -ExecutionPolicy Bypass -File .\data\analytics\import-analytics.ps1 -Org TalinDev
# Review preview output before optionally adding -Execute.
```

Run the recovery batch only after verifying input data, and verify its existing job/schedule before scheduling anything new. Test reruns, record visibility and approval under actual role users. A clean-org deployment is not certified by this pack.

## Scope boundaries
External ERP/SFA/DMS systems, real-time middleware, Data 360, Agentforce, and production security/operational hardening are proposed architecture, not live integrations. All sample data is synthetic. Do not publish org credentials, access tokens, real customer data, usernames, private assessment materials, screenshots with identifying information, or auth files. Use a private repository unless publication is authorized.
