public without sharing class TradeLinkRecoveryScheduler
    implements Schedulable {

    private static final Integer BATCH_SIZE = 200;

    public void execute(SchedulableContext context) {

        Integer activeJobs = [
            SELECT COUNT()
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'TradeLinkRecoveryBatch'
              AND JobType = 'BatchApex'
              AND Status IN (
                  'Holding',
                  'Queued',
                  'Preparing',
                  'Processing'
              )
        ];

        if (activeJobs > 0) {
            System.debug(
                LoggingLevel.WARN,
                'TradeLink recovery batch is already running.'
            );
            return;
        }

        Database.executeBatch(
            new TradeLinkRecoveryBatch(),
            BATCH_SIZE
        );
    }
}