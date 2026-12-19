@IsTest
private class TradeLinkRecoverySchedulerTest {

    @IsTest
    static void testJobScheduling() {

        String cronExpression = '0 0 2 * * ?';

        Test.startTest();

        String jobId = System.schedule(
            'TradeLink Recovery Scheduler Test',
            cronExpression,
            new TradeLinkRecoveryScheduler()
        );

        CronTrigger job = [
            SELECT Id,
                   CronExpression,
                   TimesTriggered,
                   CronJobDetail.Name
            FROM CronTrigger
            WHERE Id = :jobId
        ];

        System.assertEquals(
            cronExpression,
            job.CronExpression
        );

        System.assertEquals(
            'TradeLink Recovery Scheduler Test',
            job.CronJobDetail.Name
        );

        System.assertEquals(0, job.TimesTriggered);

        Test.stopTest();
    }

    @IsTest
    static void testSchedulerStartsBatch() {

        Test.startTest();

        new TradeLinkRecoveryScheduler().execute(null);

        Integer batchJobs = [
            SELECT COUNT()
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'TradeLinkRecoveryBatch'
              AND JobType = 'BatchApex'
        ];

        System.assertEquals(
            1,
            batchJobs,
            'The scheduler must start one recovery batch.'
        );

        Test.stopTest();
    }

    @IsTest
    static void testPreventsOverlappingBatch() {

        Test.startTest();

        Database.executeBatch(
            new TradeLinkRecoveryBatch(),
            200
        );

        Integer jobsBefore = [
            SELECT COUNT()
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'TradeLinkRecoveryBatch'
              AND JobType = 'BatchApex'
        ];

        new TradeLinkRecoveryScheduler().execute(null);

        Integer jobsAfter = [
            SELECT COUNT()
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'TradeLinkRecoveryBatch'
              AND JobType = 'BatchApex'
        ];

        System.assertEquals(
            1,
            jobsBefore
        );

        System.assertEquals(
            jobsBefore,
            jobsAfter,
            'The scheduler must not start an overlapping batch.'
        );

        Test.stopTest();
    }
}