# TradeLink pilot — 100 synthetic records

Extract into the TradeLink project root, preserving `data/seed`. Requires Salesforce CLI, PowerShell, authenticated TalinDev, and the metadata configured in Step 05. Use a development org only. The script does not create metadata or delete records.

```powershell
powershell -ExecutionPolicy Bypass -File .\data\seed\import-data.ps1
powershell -ExecutionPolicy Bypass -File .\data\seed\import-data.ps1 -Org TalinDev -Execute
```

First command previews counts only. Second imports in dependency order using Bulk API 2.0, resolves logical foreign keys into Salesforce IDs, and checks each stage by querying the imported keys. The `resolved/` folder contains org-specific IDs: do not commit it. If an import fails, inspect the CLI error/job results, correct the issue, rerun; matching keys are skipped, not updated. Existing records with matching keys are assumed to belong to this pilot; review any collisions first. No transaction spans multiple stages. Do not run simultaneously. Standard Price Book must already be active. Single-currency USD assumed. Orders stay Draft so line items can be created. Cases and tasks assume standard statuses New and Not Started and priorities High/Medium/Normal; verify if customized. Current org user is assigned as sales rep and task owner. Recovery opportunities are intentionally not seeded. November metrics are present for all eight outlets and October for three; performance snapshots are synthetic external-system aggregates, not derived solely from the eight sample orders. The data spans four regions (Upper Egypt is not included in this small pilot). No live org test was possible; use the preview and verify results before increasing volume.

CSV counts: 9 Accounts, 8 Outlets, 10 Contacts, 6 Products, 2 custom Price Books, 18 Price Book Entries (including 6 standard prices), 8 Orders, 16 Order Items, 6 Cases, 6 Tasks, 11 Outlet Performance = 100. Existing Standard Price Book excluded from count.

Verify:
```powershell
sf data query --query "SELECT Name,Type,External_Account_ID__c FROM Account WHERE External_Account_ID__c != null" --target-org TalinDev
sf data query --query "SELECT Name,Sales_Achievement__c,Sales_Decline__c,Visit_Compliance__c,Order_Fill_Rate__c FROM Outlet_Performance__c ORDER BY Period_End__c DESC" --target-org TalinDev
sf data query --query "SELECT OrderNumber,TotalAmount,External_Order_ID__c FROM Order WHERE External_Order_ID__c != null" --target-org TalinDev
```

For OUT-001 November: sales achievement 43.33%, sales decline 45.83%, visit compliance 25%, fill rate 60%, stockout 35%. Risk scores are not yet calculated.
