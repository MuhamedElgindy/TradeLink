<div align="center">

<img src="docs/branding/TradeLink_Logo.svg" alt="TradeLink logo — FMCG Commercial Control Tower" width="620"/>

**From fragmented commercial data to actionable revenue recovery.**

Salesforce CRM · Apex · Flow · Custom Metadata · Native Analytics

[Architecture](#solution-architecture) · [Data Model](#data-model) · [Recovery](#revenue-recovery) · [Security](#roles-and-security) · [LWC](#retail-outlet-360-lwc) · [Validation](#validation)

</div>

## Business challenge

TradeLink is a Salesforce proof of concept for an FMCG manufacturer selling through distributors, retailers and direct channels. It connects outlet performance, distributor fulfillment, sales execution and customer service, then turns underperformance into actionable recovery opportunities.

| Revenue at risk | Expected recovery | Actual recovered | Recovery opportunities |
| :---: | :---: | :---: | :---: |
| **$67,678.27** | **$28.84K** | **$3,000** | **11** |

*Synthetic demo results: 9 Critical, 2 High; 10 Pending Approval and 1 Recovered. Not measured client outcomes.*

## Solution architecture

![Solution architecture](docs/diagrams/01_Solution_Architecture.svg)

The deployed prototype uses native Salesforce CRM, configurable Apex and Flow, synthetic CSV imports, reports and dashboards. External systems and middleware are proposed, not connected.

## Data model

![Core Salesforce data model](docs/diagrams/02_Data_Model.svg)

Standard CRM objects are extended by **Retail Outlet**, **Outlet Performance** and **Recovery Opportunity**.

![Retail account and outlet example](docs/diagrams/03_Retail_Account_Example.svg)

[Detailed entity relationship diagram](docs/diagrams/TradeLink_Entity_Relationship_Diagram.png)

## Revenue recovery

![Risk scoring engine](docs/diagrams/07_Risk_Scoring.svg)

![Recovery lifecycle](docs/diagrams/04_Recovery_Lifecycle.svg)

Apex evaluates the latest completed performance. High/Critical risk generates a recovery record; the unique recovery key prevents duplicate generation. An authorized manager approves the intervention, and Flow creates the follow-up task.

## Roles and security

![Role hierarchy](docs/diagrams/05_Role_Hierarchy.svg)

![Security layers](docs/diagrams/06_Security_Model.svg)

Sales managers review team results and authorize recovery; sales representatives manage assigned outlets and follow-ups. Private sharing, field-level access, permission sets and approval validation protect the workflow. Some personas were configured without additional full-license users.

## Commercial analytics

The **TradeLink Commercial Control Tower** combines seven reports: Recovery Pipeline, Revenue Recovery, Outlet Sales Performance, Distributor Fulfillment, Stockout Analysis, Sales Visit Compliance and Customer Service Performance.

[Dashboard metadata](force-app/main/default/dashboards/TradeLink_Executive_Dashboards/JXcXrdOmOxQwmCpmGyiTZaMPpXtxGJ.dashboard-meta.xml) · [Report metadata](force-app/main/default/reports/TradeLinkCommercialAnalytics)

## Retail Outlet 360 LWC

**Source prepared — deployment and UAT pending.** A read-only record-page component that brings outlet KPIs, risk assessment, recovery records, orders, open cases and tasks together. The Apex controller enforces sharing and user-mode field/object access. The existing recovery engine and approval flow are unchanged.

[Component source](force-app/main/default/lwc/retailOutlet360) · [Deployment and verification](docs/Outlet_360_Deployment.md)

## Validation

| Baseline developer-org dry run | Apex tests | Org-wide coverage |
| :---: | :---: | :---: |
| **213/213 components** | **18/18 deployment tests; standalone summary reported 19/19** | **89%** |

These results precede the new LWC. A fresh deployment validation and tests are required before claiming it works in the org.

## Proposed architecture

![Future integration](docs/diagrams/08_Future_Integration.svg)

| Implemented baseline | Pending / future |
| --- | --- |
| CRM data model, security and synthetic import | Retail Outlet 360 LWC deployment and UAT |
| Apex recovery and Flow | Live ERP / SFA / DMS integration |
| Native reports and commercial dashboard | Production middleware and Data 360 |
| | Agentforce (optional, not implemented) |

## Repository

```text
force-app/main/default/  Salesforce metadata, Apex and LWC source
data/seed/               Synthetic pilot dataset
data/analytics/          Expanded analytics dataset
docs/                    Diagrams, design and deployment documentation
```

[Solution Design](docs/architecture/Solution_Design.md) · [Architecture Decisions](docs/architecture/ADR.md) · [Security Model](docs/security/Security_Model.md) · [All Diagrams](docs/diagrams)

---

**Mohamed Elgindy** · Salesforce Developer | Software Engineer

[GitHub Profile](https://github.com/MuhamedElgindy)
