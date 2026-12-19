@IsTest
private class TradeLinkOutlet360ControllerTest {
    private static Retail_Outlet__c makeOutlet(String suffix) {
        Account retailer = new Account(Name = 'Outlet 360 ' + suffix, Type = 'Retailer');
        insert retailer;
        Retail_Outlet__c outlet = new Retail_Outlet__c(
            Retailer__c = retailer.Id, External_Outlet_ID__c = '360-' + suffix,
            Active__c = true, Assigned_Sales_Rep__c = UserInfo.getUserId()
        );
        if (!Retail_Outlet__c.Name.getDescribe().isAutoNumber()) {
            outlet.put('Name', 'Outlet 360 ' + suffix);
        }
        insert outlet;
        return outlet;
    }
    private static Outlet_Performance__c makePerformance(Id outletId, String suffix, Integer daysAgo) {
        Outlet_Performance__c performance = new Outlet_Performance__c(
            Retail_Outlet__c = outletId, External_Performance_ID__c = '360-' + suffix,
            Period_Start__c = Date.today().addDays(-daysAgo - 29),
            Period_End__c = Date.today().addDays(-daysAgo),
            Sales_Target__c = 10000, Actual_Sales__c = 1000,
            Previous_Period_Sales__c = 10000, Stockout_Rate__c = 80,
            Planned_Visits__c = 10, Completed_Visits__c = 0,
            Ordered_Quantity__c = 100, Delivered_Quantity__c = 0, Open_Complaints__c = 10
        );
        if (!Outlet_Performance__c.Name.getDescribe().isAutoNumber()) {
            performance.put('Name', 'Outlet 360 ' + suffix);
        }
        insert performance;
        return performance;
    }
    @IsTest static void latestCompletedPerformanceAndRecovery() {
        Retail_Outlet__c outlet = makeOutlet('LATEST');
        makePerformance(outlet.Id, 'OLD', 60);
        Outlet_Performance__c latest = makePerformance(outlet.Id, 'LATEST', 1);
        Retail_Outlet__c other = makeOutlet('OTHER');
        makePerformance(other.Id, 'OTHER', 1);
        TradeLinkRecoveryService.ProcessingResult processed =
            TradeLinkRecoveryService.processOutlets(new Set<Id>{outlet.Id, other.Id});
        System.assertEquals(2, processed.created, String.join(processed.errors, '; '));
        Test.startTest();
        Map<String, Object> result = TradeLinkOutlet360Controller.getOutlet360(outlet.Id);
        Test.stopTest();
        System.assertEquals(outlet.Id, ((Retail_Outlet__c)result.get('outlet')).Id);
        System.assertEquals(latest.Id, ((Outlet_Performance__c)result.get('performance')).Id);
        Recovery_Opportunity__c recovery = (Recovery_Opportunity__c)result.get('currentRecovery');
        System.assertEquals('Critical', recovery.Risk_Level__c);
        System.assertEquals(Decimal.valueOf('9000'), recovery.Estimated_Revenue_at_Risk__c);
        System.assertEquals(1, ((List<Recovery_Opportunity__c>)result.get('recoveries')).size());
    }
    @IsTest static void emptyOutlet() {
        Retail_Outlet__c outlet = makeOutlet('EMPTY');
        Map<String, Object> result = TradeLinkOutlet360Controller.getOutlet360(outlet.Id);
        System.assertEquals(false, result.containsKey('performance'));
        System.assertEquals(false, result.containsKey('currentRecovery'));
        System.assertEquals(0, ((List<Recovery_Opportunity__c>)result.get('recoveries')).size());
    }
    @IsTest static void rejectsInvalidRecordContext() {
        Account account = new Account(Name = 'Wrong record type');
        insert account;
        for (Id invalid : new List<Id>{null, account.Id}) {
            Boolean rejected = false;
            try { TradeLinkOutlet360Controller.getOutlet360(invalid); }
            catch (AuraHandledException ex) { rejected = true; }
            System.assert(rejected, 'Invalid record context must be rejected');
        }
    }
}
