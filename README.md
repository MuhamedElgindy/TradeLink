<div align="center">

# TradeLink
### FMCG Commercial Control Tower

**From fragmented commercial data to actionable revenue recovery.**

Salesforce CRM · Apex · Flow · Custom Metadata · Analytics

[Architecture](#solution-architecture) · [Recovery Engine](#revenue-recovery-engine) · [Roles & Security](#roles--security) · [Validation](#validation) · [Documentation](#documentation)

</div>

| Developer-org validation | Apex coverage | Apex test pass rate | Analytics |
| :---: | :---: | :---: | :---: |
| **213/213** components | **89%** org-wide | **100%** | **7 reports + 1 dashboard** |

## The challenge

FMCG manufacturers often operate across disconnected ERP, SFA and distributor systems. TradeLink provides a Salesforce proof of concept that connects commercial visibility, sales execution, distributor fulfillment and customer service to an actionable recovery process.

| Business challenge | TradeLink capability |
| --- | --- |
| Fragmented performance data | Commercial Control Tower |
| Underperforming outlets | Explainable risk scoring |
| Distributor fulfillment gaps | Order and delivery analytics |
| Missed sales visits and stockouts | Outlet performance monitoring |
| Disconnected complaints | Customer service visibility |

## Demonstration results

| Revenue at risk | Expected recovery | Actual recovered | Recovery opportunities |
| :---: | :---: | :---: | :---: |
| **$67,678.27** | **$28.84K** | **$3,000** | **11** |

> Synthetic demo data: 9 Critical and 2 High opportunities; 10 Pending Approval and 1 Recovered. These are not measured client outcomes.

## Solution Architecture

![TradeLink solution architecture](docs/diagrams/TradeLink_Solution_Architecture.png)

Salesforce is the engagement and recovery layer. ERP remains the system of record for financial and transactional data. External integrations and Data 360 are proposed extensions.

## Data Model

![TradeLink entity relationship diagram](docs/diagrams/TradeLink_Entity_Relationship_Diagram.png)

**Standard CRM objects** (Accounts, Contacts, Products, Orders, Cases and Tasks) are extended with Retail Outlet, Outlet Performance and Recovery Opportunity.

## Revenue Recovery Engine

![TradeLink risk scoring engine](docs/diagrams/TradeLink_Risk_Scoring_Engine.png)

The configurable Apex engine evaluates six performance factors. High and Critical risks generate eligible recovery opportunities. A unique recovery key prevents duplicates and protects existing decisions.

![TradeLink revenue recovery workflow](docs/diagrams/TradeLink_Recovery_Workflow.png)

## Roles & Security

```mermaid
flowchart TD
    CD["Commercial Director"] --> SM["Sales Manager"]
    CD --> SVM["Service Manager"]
    SM --> SR["Sales Representative"]
    SVM --> SA["Service Agent"]
    EI["ERP Integration User"]:::integration
    classDef management fill:#14334c,color:#fff,stroke:#14334c;
    classDef operation fill:#e5f2ed,color:#145b54,stroke:#16776c;
    classDef integration fill:#e5effb,color:#17426e,stroke:#2866a0;
    class CD,SM,SVM management;
    class SR,SA operation;
```

*TradeLink business-role hierarchy. The integration user is a separate API identity, not a management role.*

| Persona | Intended responsibility |
| --- | --- |
| Commercial Director | Executive oversight and commercial analytics |
| Sales Manager | Team performance and authorized recovery approval |
| Sales Representative | Assigned outlets, visits and follow-up tasks |
| Service Manager / Agent | Service operations and case visibility |
| ERP Integration User | Scoped API access for data imports |

![TradeLink security architecture and permission model](docs/diagrams/TradeLink_Security_Architecture.png)

Private sharing, permission sets, field access and a custom approval permission work together. The dynamic dashboard runs in viewer context. Some personas were configured but not provisioned with additional full-license users in the prototype.

## Analytics

**TradeLink Commercial Control Tower** contains seven source reports:

| Commercial performance | Operational execution |
| --- | --- |
| Recovery Pipeline | Distributor Fulfillment |
| Revenue Recovery | Stockout Analysis |
| Outlet Sales Performance | Sales Visit Compliance |
| | Customer Service Performance |

[Dashboard metadata](force-app/main/default/dashboards/TradeLink_Executive_Dashboards/JXcXrdOmOxQwmCpmGyiTZaMPpXtxGJ.dashboard-meta.xml) · [Reports](force-app/main/default/reports/TradeLinkCommercialAnalytics)

## Validation

**Final development-org dry run:** 213/213 components validated; 18/18 deployment tests passed. A subsequent standalone Apex run reported 19 tests, 100% pass rate and 89% org-wide coverage.

| Apex class | Coverage |
| --- | ---: |
| TradeLinkRiskScoringService | 94% |
| TradeLinkRecoveryService | 82% |
| TradeLinkRecoveryBatch | 100% |
| TradeLinkRecoveryScheduler | 100% |

## Technical Decisions

| Technology | Why |
| --- | --- |
| Standard CRM + custom objects | Reuse platform capabilities and model the FMCG domain |
| Apex + Batch + Scheduler | Bulk-safe, configurable periodic scoring |
| Flow | Post-approval follow-up automation |
| Custom Metadata | Configurable weights, thresholds and recovery assumptions |
| External IDs | Repeatable imports and duplicate prevention |
| Native reports and dashboards | Role-aware visibility without custom dashboard code |

## Implemented vs. Roadmap

| Implemented PoC | Proposed extensions |
| --- | --- |
| CRM data model and security | Live ERP / SFA / DMS integration |
| Apex scoring and recovery workflow | Middleware and production reconciliation |
| Synthetic data imports | Data 360 harmonization |
| Native reports and dashboard | Agentforce visit-preparation assistant |

<details>
<summary>Integration and future architecture diagrams</summary>

![TradeLink detailed integration design](docs/diagrams/TradeLink_Detailed_Integration.png)

![TradeLink Data 360 architecture](docs/diagrams/TradeLink_Data_360_Architecture.png)

![TradeLink implementation roadmap](docs/diagrams/TradeLink_Implementation_Roadmap.png)

</details>

## Project Structure

```text
TradeLink/
├── force-app/main/default/   # Salesforce metadata & Apex
├── data/seed/                # Pilot demo records
├── data/analytics/           # Expanded demo dataset & import
├── docs/                     # Architecture, diagrams, security
├── config/
├── scripts/
└── sfdx-project.json
```

### Getting started

```powershell
git clone https://github.com/MuhamedElgindy/TradeLink.git
cd TradeLink
sf apex run test --test-level RunLocalTests --target-org TalinDev --wait 20 --code-coverage
```

Use your own authenticated developer-org alias. Review metadata dependencies, picklists, user assignments and dashboard ownership before deploying to a new org. Preview data imports before executing. A clean-org deployment is not certified.

## Documentation

[Solution Design](docs/architecture/Solution_Design.md) · [Architecture Decisions](docs/architecture/ADR.md) · [Security Model](docs/security/Security_Model.md) · [All Diagrams](docs/diagrams)

---

**Mohamed Elgindy** · Salesforce Developer | Software Engineer

[GitHub Profile](https://github.com/MuhamedElgindy)
