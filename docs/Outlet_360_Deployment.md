# Retail Outlet 360 | Deployment and verification

**Status:** focused dry-run passed 3/3 tests; component deployed and rendered in the development org. Full persona testing and a new org-wide coverage run remain pending. The previous 213-component validation and 89% coverage refer to the original baseline, not these new files.

The component is read-only. It uses the latest completed outlet performance, the associated recovery assessment, and up to five visible recent recoveries, orders, open cases and open tasks. It does not run the recovery engine or approve records. Financial fields are not added to existing permission sets. Each query uses user mode and the controller uses explicit sharing.

## Deploy to an existing development org

From the Salesforce DX project root, with the original TradeLink metadata already deployed:

```powershell
sf org display --target-org TalinDev

sf project deploy start --metadata "ApexClass:TradeLinkOutlet360Controller" --metadata "ApexClass:TradeLinkOutlet360ControllerTest" --metadata "LightningComponentBundle:retailOutlet360" --metadata "PermissionSet:TradeLink_Outlet_360" --target-org TalinDev --dry-run --test-level RunSpecifiedTests --tests TradeLinkOutlet360ControllerTest --wait 30
```

Inspect the validation output. Only if it succeeds, repeat the same command without `--dry-run`. Run the full local test suite afterwards and record the fresh coverage.

Assign the new permission set to authorized Sales Rep/Manager users in Setup > Permission Sets > TradeLink Outlet 360 > Manage Assignments. This grants controller access only, not object, field or record access. Keep the existing persona permission sets. Use the user's actual username if assigning with Salesforce CLI.

Open a Retail Outlet record in the TradeLink app > gear > Edit Page. Drag **TradeLink Retail Outlet 360** into the main region, Save, and Activate for the TradeLink app (desktop). Avoid replacing unrelated record pages.

## Acceptance checks

- Open a real pilot outlet with performance and a recovery; compare values to the related records.
- Open an outlet without performance; verify the empty state and no fabricated amounts.
- Sales Rep: expected recovery is unavailable if the existing FLS denies it. Assigned record visibility remains intact.
- Sales Manager: expected recovery is displayed when authorized; existing approval actions remain unchanged.
- Verify an unshared outlet cannot be queried using another record ID, even with the controller permission set.
- Check links to records, refresh, empty lists and restricted sections. No DML is performed by the LWC.
- Run `sf apex run test --test-level RunLocalTests --target-org TalinDev --wait 20 --code-coverage`.

Currency presentation assumes the current single-currency development org. Multi-currency display requires record currency handling. Tasks include open records directly linked to the outlet or one of the five accessible displayed recoveries, plus the current performance's recovery if not in that list.
