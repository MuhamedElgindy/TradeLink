public without sharing class TradeLinkRecoveryBatch
    implements Database.Batchable<SObject>,
               Database.Stateful {

    private Integer totalProcessed = 0;
    private Integer totalEvaluated = 0;
    private Integer totalCreated = 0;
    private Integer totalSkipped = 0;
    private Integer totalDuplicates = 0;
    private Integer totalFailed = 0;

    public Database.QueryLocator start(
        Database.BatchableContext context
    ) {
        return Database.getQueryLocator([
            SELECT Id
            FROM Retail_Outlet__c
            WHERE Active__c = TRUE
        ]);
    }

        public void execute(
        Database.BatchableContext context,
        List<SObject> scope
    ) {
        Set<Id> outletIds = new Set<Id>();

        for (SObject outlet : scope) {
            outletIds.add((Id) outlet.get('Id'));
        }

        TradeLinkRecoveryService.ProcessingResult result =
            TradeLinkRecoveryService.processOutlets(outletIds);

        totalProcessed += scope.size();
        totalEvaluated += result.evaluated;
        totalCreated += result.created;
        totalSkipped += result.skipped;
        totalDuplicates += result.duplicates;
        totalFailed += result.failed;

        for (String error : result.errors) {
            System.debug(LoggingLevel.ERROR, error);
        }
    }

    public void finish(Database.BatchableContext context) {

        AsyncApexJob job = [
            SELECT Id,
                   Status,
                   NumberOfErrors,
                   JobItemsProcessed,
                   TotalJobItems
            FROM AsyncApexJob
            WHERE Id = :context.getJobId()
        ];

        System.debug(
            LoggingLevel.INFO,
            '\n===== TradeLink Recovery Batch Summary =====' +
            '\nJob ID: ' + job.Id +
            '\nOutlets Processed: ' + totalProcessed +
            '\nOutlets Evaluated: ' + totalEvaluated +
            '\nRecoveries Created: ' + totalCreated +
            '\nSkipped: ' + totalSkipped +
            '\nDuplicates Prevented: ' + totalDuplicates +
            '\nFailed Records: ' + totalFailed +
            '\nFailed Batch Transactions: ' + job.NumberOfErrors +
            '\n============================================'
        );
    }
}