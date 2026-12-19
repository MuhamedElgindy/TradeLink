@IsTest
private class TradeLinkRecoveryBatchTest {

    @TestSetup
    static void setupData() {

        Account retailer = new Account(
            Name = 'Batch Test Retailer',
            Type = 'Retailer'
        );

        insert retailer;

        List<Retail_Outlet__c> outlets =
            new List<Retail_Outlet__c>();

        for (Integer i = 0; i < 2; i++) {

            Retail_Outlet__c outlet = new Retail_Outlet__c(
                Retailer__c = retailer.Id,
                External_Outlet_ID__c = 'BATCH-TEST-' + i,
                Active__c = true,
                Assigned_Sales_Rep__c = UserInfo.getUserId()
            );

            if (!Retail_Outlet__c.Name.getDescribe().isAutoNumber()) {
                outlet.put('Name', 'Batch Test Outlet ' + i);
            }

            outlets.add(outlet);
        }

        insert outlets;

        List<Outlet_Performance__c> performances =
            new List<Outlet_Performance__c>();

        for (Integer i = 0; i < outlets.size(); i++) {

            Outlet_Performance__c performance =
                new Outlet_Performance__c(
                    Retail_Outlet__c = outlets[i].Id,
                    External_Performance_ID__c =
                        'BATCH-PERF-' + i,

                    Period_Start__c =
                        Date.today().addDays(-30),

                    Period_End__c =
                        Date.today().addDays(-1),

                    Sales_Target__c = 10000,

                    Actual_Sales__c =
                        i == 0 ? 1000 : 10000,

                    Previous_Period_Sales__c = 10000,

                    Stockout_Rate__c =
                        i == 0 ? 80 : 0,

                    Planned_Visits__c = 10,

                    Completed_Visits__c =
                        i == 0 ? 0 : 10,

                    Ordered_Quantity__c = 100,

                    Delivered_Quantity__c =
                        i == 0 ? 0 : 100,

                    Open_Complaints__c =
                        i == 0 ? 10 : 0
                );

            if (!Outlet_Performance__c.Name.getDescribe().isAutoNumber()) {
                performance.put('Name', 'Batch Performance ' + i);
            }

            performances.add(performance);
        }

        insert performances;
    }

    @IsTest
    static void testBatchExecution() {

        Test.startTest();

        Id jobId = Database.executeBatch(
            new TradeLinkRecoveryBatch(),
            200
        );

        Test.stopTest();

        AsyncApexJob job = [
            SELECT Status,
                   NumberOfErrors,
                   JobItemsProcessed,
                   TotalJobItems
            FROM AsyncApexJob
            WHERE Id = :jobId
        ];

        System.assertEquals('Completed', job.Status);
        System.assertEquals(0, job.NumberOfErrors);
        System.assertEquals(1, job.JobItemsProcessed);

        List<Recovery_Opportunity__c> recoveries = [
            SELECT Id,
                   Risk_Level__c,
                   Risk_Score__c,
                   Recovery_Status__c,
                   Retail_Outlet__r.External_Outlet_ID__c
            FROM Recovery_Opportunity__c
        ];

        System.assertEquals(
            1,
            recoveries.size(),
            'Only the critical outlet should generate a recovery.'
        );

        System.assertEquals(
            'Critical',
            recoveries[0].Risk_Level__c
        );

        System.assertEquals(
            100.00,
            recoveries[0].Risk_Score__c
        );

        System.assertEquals(
            'Pending Approval',
            recoveries[0].Recovery_Status__c
        );

        System.assertEquals(
            'BATCH-TEST-0',
            recoveries[0].Retail_Outlet__r.External_Outlet_ID__c
        );
    }
}