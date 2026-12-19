@IsTest
private class TradeLinkRecoveryServiceTest {

    private static Retail_Outlet__c createOutlet(
        String suffix,
        Boolean assignRep
    ) {

        Account retailer = new Account(
            Name = 'Test Retailer ' + suffix,
            Type = 'Retailer'
        );

        insert retailer;

        Retail_Outlet__c outlet = new Retail_Outlet__c(
            Retailer__c = retailer.Id,
            External_Outlet_ID__c = 'TEST-' + suffix,
            Active__c = true,
            Assigned_Sales_Rep__c = assignRep
                ? UserInfo.getUserId()
                : null
        );

        if (!Retail_Outlet__c.Name.getDescribe().isAutoNumber()) {
            outlet.put('Name', 'Test Outlet ' + suffix);
        }

        insert outlet;

        return outlet;
    }

    private static Outlet_Performance__c createPerformance(
        Id outletId,
        String suffix,
        String riskLevel,
        Integer daysAgo
    ) {

        Outlet_Performance__c performance =
            new Outlet_Performance__c(
                Retail_Outlet__c = outletId,
                External_Performance_ID__c = 'TEST-' + suffix,

                Period_Start__c =
                    Date.today().addDays(-daysAgo - 29),

                Period_End__c =
                    Date.today().addDays(-daysAgo),

                Sales_Target__c = 10000,
                Actual_Sales__c = 10000,
                Previous_Period_Sales__c = 10000,

                Stockout_Rate__c = 0,

                Planned_Visits__c = 10,
                Completed_Visits__c = 10,

                Ordered_Quantity__c = 100,
                Delivered_Quantity__c = 100,

                Open_Complaints__c = 0
            );

        if (riskLevel == 'Medium' || riskLevel == 'High') {
            performance.Actual_Sales__c = 6000;
            performance.Previous_Period_Sales__c = 6000;
        }

        if (riskLevel == 'High') {
            performance.Stockout_Rate__c = 25;
        }

        if (riskLevel == 'Critical') {
            performance.Actual_Sales__c = 1000;
            performance.Stockout_Rate__c = 80;
            performance.Completed_Visits__c = 0;
            performance.Delivered_Quantity__c = 0;
            performance.Open_Complaints__c = 10;
        }

        if (!Outlet_Performance__c.Name.getDescribe().isAutoNumber()) {
            performance.put('Name', 'Test Performance ' + suffix);
        }

        insert performance;

        return performance;
    }

    @IsTest
    static void testHighRiskRecoveryCreation() {

        Retail_Outlet__c outlet =
            createOutlet('HIGH', true);

        Outlet_Performance__c performance =
            createPerformance(outlet.Id, 'HIGH', 'High', 1);

        Test.startTest();

        TradeLinkRecoveryService.ProcessingResult result =
            TradeLinkRecoveryService.processOutlets(
                new Set<Id>{outlet.Id}
            );

        Test.stopTest();

        System.assertEquals(
            1,
            result.created,
            String.join(result.errors, '; ')
        );

        System.assertEquals(0, result.failed);

        Recovery_Opportunity__c recovery = [
            SELECT Risk_Score__c,
                   Risk_Level__c,
                   Recovery_Status__c,
                   Recovery_Key__c,
                   Outlet_Performance__c,
                   OwnerId,
                   Assigned_Sales_Rep__c,
                   Estimated_Revenue_at_Risk__c,
                   Action_Deadline__c
            FROM Recovery_Opportunity__c
            WHERE Retail_Outlet__c = :outlet.Id
            LIMIT 1
        ];

        System.assertEquals(50.00, recovery.Risk_Score__c);
        System.assertEquals('High', recovery.Risk_Level__c);

        System.assertEquals(
            'Pending Approval',
            recovery.Recovery_Status__c
        );

        System.assertEquals(
            performance.Id,
            recovery.Outlet_Performance__c
        );

        System.assertEquals(
            UserInfo.getUserId(),
            recovery.OwnerId
        );

        System.assertEquals(
            UserInfo.getUserId(),
            recovery.Assigned_Sales_Rep__c
        );

        System.assertEquals(
            4000.00,
            recovery.Estimated_Revenue_at_Risk__c
        );

        System.assertEquals(
            Date.today().addDays(7),
            recovery.Action_Deadline__c
        );
    }

    @IsTest
    static void testLowAndMediumRiskSkipped() {

        Retail_Outlet__c lowOutlet =
            createOutlet('LOW', true);

        Retail_Outlet__c mediumOutlet =
            createOutlet('MEDIUM', true);

        createPerformance(
            lowOutlet.Id, 'LOW', 'Low', 1
        );

        createPerformance(
            mediumOutlet.Id, 'MEDIUM', 'Medium', 1
        );

        Test.startTest();

        TradeLinkRecoveryService.ProcessingResult result =
            TradeLinkRecoveryService.processOutlets(
                new Set<Id>{
                    lowOutlet.Id,
                    mediumOutlet.Id
                }
            );

        Test.stopTest();

        System.assertEquals(2, result.evaluated);
        System.assertEquals(2, result.skipped);
        System.assertEquals(0, result.created);
        System.assertEquals(0, result.failed);
    }

    @IsTest
    static void testDuplicatePrevention() {

        Retail_Outlet__c outlet =
            createOutlet('DUPLICATE', true);

        createPerformance(
            outlet.Id,
            'DUPLICATE',
            'Critical',
            1
        );

        Set<Id> ids = new Set<Id>{outlet.Id};

        Test.startTest();

        TradeLinkRecoveryService.ProcessingResult firstRun =
            TradeLinkRecoveryService.processOutlets(ids);

        TradeLinkRecoveryService.ProcessingResult secondRun =
            TradeLinkRecoveryService.processOutlets(ids);

        Test.stopTest();

        System.assertEquals(
            1,
            firstRun.created,
            String.join(firstRun.errors, '; ')
        );

        System.assertEquals(0, secondRun.created);
        System.assertEquals(1, secondRun.duplicates);

        System.assertEquals(
            1,
            [
                SELECT COUNT()
                FROM Recovery_Opportunity__c
                WHERE Retail_Outlet__c = :outlet.Id
            ]
        );
    }

    @IsTest
    static void testLatestPerformanceSelected() {

        Retail_Outlet__c outlet =
            createOutlet('LATEST', true);

        createPerformance(
            outlet.Id,
            'OLD',
            'High',
            31
        );

        Outlet_Performance__c latest =
            createPerformance(
                outlet.Id,
                'LATEST',
                'Critical',
                1
            );

        Test.startTest();

        TradeLinkRecoveryService.ProcessingResult result =
            TradeLinkRecoveryService.processOutlets(
                new Set<Id>{outlet.Id}
            );

        Test.stopTest();

        System.assertEquals(
            1,
            result.created,
            String.join(result.errors, '; ')
        );

        Recovery_Opportunity__c recovery = [
            SELECT Outlet_Performance__c,
                   Risk_Level__c,
                   Risk_Score__c
            FROM Recovery_Opportunity__c
            WHERE Retail_Outlet__c = :outlet.Id
            LIMIT 1
        ];

        System.assertEquals(
            latest.Id,
            recovery.Outlet_Performance__c
        );

        System.assertEquals('Critical', recovery.Risk_Level__c);
        System.assertEquals(100.00, recovery.Risk_Score__c);
    }

    @IsTest
    static void testMissingSalesRep() {

        Retail_Outlet__c outlet =
            createOutlet('NO-REP', false);

        createPerformance(
            outlet.Id,
            'NO-REP',
            'Critical',
            1
        );

        Test.startTest();

        TradeLinkRecoveryService.ProcessingResult result =
            TradeLinkRecoveryService.processOutlets(
                new Set<Id>{outlet.Id}
            );

        Test.stopTest();

        System.assertEquals(0, result.created);
        System.assertEquals(1, result.failed);
        System.assertEquals(1, result.errors.size());
    }

    @IsTest
    static void testNoPerformance() {

        Retail_Outlet__c outlet =
            createOutlet('NO-PERFORMANCE', true);

        Test.startTest();

        TradeLinkRecoveryService.ProcessingResult result =
            TradeLinkRecoveryService.processOutlets(
                new Set<Id>{outlet.Id}
            );

        Test.stopTest();

        System.assertEquals(0, result.created);
        System.assertEquals(1, result.skipped);
        System.assertEquals(0, result.failed);
    }

    @IsTest
    static void testExistingDecisionPreserved() {

        Retail_Outlet__c outlet =
            createOutlet('PRESERVE', true);

        createPerformance(
            outlet.Id,
            'PRESERVE',
            'Critical',
            1
        );

        Set<Id> ids = new Set<Id>{outlet.Id};

        TradeLinkRecoveryService.ProcessingResult firstRun =
            TradeLinkRecoveryService.processOutlets(ids);

        System.assertEquals(
            1,
            firstRun.created,
            String.join(firstRun.errors, '; ')
        );

        Recovery_Opportunity__c recovery = [
            SELECT Id, Recovery_Status__c
            FROM Recovery_Opportunity__c
            WHERE Retail_Outlet__c = :outlet.Id
            LIMIT 1
        ];

        recovery.Recovery_Status__c = 'Rejected';

        update recovery;

        Test.startTest();

        TradeLinkRecoveryService.ProcessingResult secondRun =
            TradeLinkRecoveryService.processOutlets(ids);

        Test.stopTest();

        recovery = [
            SELECT Recovery_Status__c
            FROM Recovery_Opportunity__c
            WHERE Id = :recovery.Id
        ];

        System.assertEquals(1, secondRun.duplicates);
        System.assertEquals(0, secondRun.created);

        System.assertEquals(
            'Rejected',
            recovery.Recovery_Status__c
        );
    }

    @IsTest
    static void testEmptyInput() {

        Test.startTest();

        TradeLinkRecoveryService.ProcessingResult result =
            TradeLinkRecoveryService.processOutlets(
                new Set<Id>()
            );

        Test.stopTest();

        System.assertEquals(0, result.created);
        System.assertEquals(0, result.failed);
        System.assertEquals(0, result.evaluated);
    }
}