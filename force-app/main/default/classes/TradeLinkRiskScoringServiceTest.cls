@IsTest
private class TradeLinkRiskScoringServiceTest {

    private static Outlet_Performance__c buildPerformance() {

        return new Outlet_Performance__c(
            Period_Start__c = Date.today().addDays(-30),
            Period_End__c = Date.today().addDays(-1),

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
    }

    @IsTest
    static void testLowRisk() {

        Outlet_Performance__c performance =
            buildPerformance();

        Test.startTest();

        TradeLinkRiskScoringService.RiskResult result =
            TradeLinkRiskScoringService.evaluate(performance);

        Test.stopTest();

        System.assertEquals(0.00, result.score);
        System.assertEquals('Low', result.riskLevel);
        System.assertEquals(false, result.generateRecovery);
    }

    @IsTest
    static void testMediumRisk() {

        Outlet_Performance__c performance =
            buildPerformance();

        performance.Actual_Sales__c = 6000;
        performance.Previous_Period_Sales__c = 6000;

        Test.startTest();

        TradeLinkRiskScoringService.RiskResult result =
            TradeLinkRiskScoringService.evaluate(performance);

        Test.stopTest();

        System.assertEquals(30.00, result.score);
        System.assertEquals('Medium', result.riskLevel);
        System.assertEquals(false, result.generateRecovery);
    }

    @IsTest
    static void testHighRiskBoundary() {

        Outlet_Performance__c performance =
            buildPerformance();

        performance.Actual_Sales__c = 6000;
        performance.Previous_Period_Sales__c = 6000;
        performance.Stockout_Rate__c = 25;

        Test.startTest();

        TradeLinkRiskScoringService.RiskResult result =
            TradeLinkRiskScoringService.evaluate(performance);

        Test.stopTest();

        System.assertEquals(50.00, result.score);
        System.assertEquals('High', result.riskLevel);
        System.assertEquals(true, result.generateRecovery);

        System.assertEquals(60.00, result.recoveryProbability);
        System.assertEquals(25.00, result.contributionMargin);
        System.assertEquals(200.00, result.interventionCost);
        System.assertEquals(7, result.deadlineDays);
    }

    @IsTest
    static void testCriticalRisk() {

        Outlet_Performance__c performance =
            buildPerformance();

        performance.Actual_Sales__c = 1000;
        performance.Stockout_Rate__c = 80;
        performance.Completed_Visits__c = 0;
        performance.Delivered_Quantity__c = 0;
        performance.Open_Complaints__c = 10;

        Test.startTest();

        TradeLinkRiskScoringService.RiskResult result =
            TradeLinkRiskScoringService.evaluate(performance);

        Test.stopTest();

        System.assertEquals(100.00, result.score);
        System.assertEquals('Critical', result.riskLevel);
        System.assertEquals(true, result.generateRecovery);

        System.assertEquals(40.00, result.recoveryProbability);
        System.assertEquals(25.00, result.contributionMargin);
        System.assertEquals(350.00, result.interventionCost);
        System.assertEquals(3, result.deadlineDays);
    }

    @IsTest
    static void testInvalidSalesTarget() {

        Outlet_Performance__c performance =
            buildPerformance();

        performance.Sales_Target__c = 0;

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            TradeLinkRiskScoringService.evaluate(performance);
        } catch (
            TradeLinkRiskScoringService.InvalidPerformanceException ex
        ) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'A zero sales target must be rejected.'
        );
    }

    @IsTest
    static void testNullPerformance() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            TradeLinkRiskScoringService.evaluate(null);
        } catch (
            TradeLinkRiskScoringService.InvalidPerformanceException ex
        ) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'Null performance must be rejected.'
        );
    }
}