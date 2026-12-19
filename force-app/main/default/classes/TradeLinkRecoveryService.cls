public inherited sharing class TradeLinkRecoveryService {

    public class ProcessingResult {
        public Integer evaluated = 0;
        public Integer created = 0;
        public Integer skipped = 0;
        public Integer duplicates = 0;
        public Integer failed = 0;
        public List<String> errors = new List<String>();
    }

    public static ProcessingResult processOutlets(
        Set<Id> outletIds
    ) {
        ProcessingResult result = new ProcessingResult();

        if (outletIds == null || outletIds.isEmpty()) {
            return result;
        }

        Date assessmentDate = Date.today();

        // Retrieve the latest completed performance per outlet
        List<Retail_Outlet__c> outlets = [
            SELECT Id,
                   Name,
                   Assigned_Sales_Rep__c,
                   Assigned_Sales_Rep__r.IsActive,
                   (
                       SELECT Id,
                              Name,
                              Period_Start__c,
                              Period_End__c,
                              Sales_Target__c,
                              Actual_Sales__c,
                              Previous_Period_Sales__c,
                              Stockout_Rate__c,
                              Planned_Visits__c,
                              Completed_Visits__c,
                              Ordered_Quantity__c,
                              Delivered_Quantity__c,
                              Open_Complaints__c
                       FROM Outlet_Performances__r
                       WHERE Period_End__c <= :assessmentDate
                         AND Period_Start__c != NULL
                       ORDER BY Period_End__c DESC,
                                Period_Start__c DESC,
                                Id DESC
                       LIMIT 1
                   )
            FROM Retail_Outlet__c
            WHERE Id IN :outletIds
              AND Active__c = TRUE
        ];

        Set<String> recoveryKeys = new Set<String>();

        for (Retail_Outlet__c outlet : outlets) {
            if (!outlet.Outlet_Performances__r.isEmpty()) {
                recoveryKeys.add(
                    buildRecoveryKey(
                        outlet.Outlet_Performances__r[0].Id
                    )
                );
            }
        }

        // Identify previously generated recoveries
        Set<String> existingKeys = new Set<String>();

        for (Recovery_Opportunity__c recovery : [
            SELECT Recovery_Key__c
            FROM Recovery_Opportunity__c
            WHERE Recovery_Key__c IN :recoveryKeys
        ]) {
            existingKeys.add(recovery.Recovery_Key__c);
        }

        List<Recovery_Opportunity__c> recoveries =
            new List<Recovery_Opportunity__c>();

        for (Retail_Outlet__c outlet : outlets) {

            if (outlet.Outlet_Performances__r.isEmpty()) {
                result.skipped++;
                continue;
            }

            Outlet_Performance__c performance =
                outlet.Outlet_Performances__r[0];

            String recoveryKey =
                buildRecoveryKey(performance.Id);

            if (existingKeys.contains(recoveryKey)) {
                result.duplicates++;
                continue;
            }

            if (outlet.Assigned_Sales_Rep__c == null ||
                !outlet.Assigned_Sales_Rep__r.IsActive) {

                result.failed++;
                result.errors.add(
                    outlet.Name + ': No active assigned sales rep.'
                );
                continue;
            }

            try {
                TradeLinkRiskScoringService.RiskResult risk =
                    TradeLinkRiskScoringService.evaluate(performance);

                result.evaluated++;

                if (!risk.generateRecovery) {
                    result.skipped++;
                    continue;
                }

                Decimal revenueAtRisk = Math.max(
                    0,
                    performance.Sales_Target__c -
                    performance.Actual_Sales__c
                );

                String actionType =
                    getActionType(risk.dominantFactor);

                Recovery_Opportunity__c recovery =
                    new Recovery_Opportunity__c(
                        Recovery_Key__c = recoveryKey,
                        Retail_Outlet__c = outlet.Id,
                        Outlet_Performance__c = performance.Id,
                        Assessment_Date__c = assessmentDate,

                        Risk_Score__c = risk.score,
                        Risk_Level__c = risk.riskLevel,
                        Risk_Factors__c = risk.riskFactors,

                        Estimated_Revenue_at_Risk__c =
                            revenueAtRisk,

                        Recovery_Probability__c =
                            risk.recoveryProbability,

                        Contribution_Margin__c =
                            risk.contributionMargin,

                        Intervention_Cost__c =
                            risk.interventionCost,

                        Recommended_Action_Type__c = actionType,

                        Recommended_Action__c =
                            getActionDescription(actionType),

                        Assigned_Sales_Rep__c =
                            outlet.Assigned_Sales_Rep__c,

                        OwnerId =
                            outlet.Assigned_Sales_Rep__c,

                        Recovery_Status__c = 'Pending Approval',

                        Action_Deadline__c =
                            assessmentDate.addDays(risk.deadlineDays)
                    );

                recoveries.add(recovery);

            } catch (
                TradeLinkRiskScoringService.InvalidPerformanceException ex
            ) {
                result.failed++;
                result.errors.add(
                    outlet.Name + ': ' + ex.getMessage()
                );
            }
        }

        if (!recoveries.isEmpty()) {

            Database.SaveResult[] saveResults =
                Database.insert(recoveries, false);

            for (Integer i = 0; i < saveResults.size(); i++) {

                if (saveResults[i].isSuccess()) {
                    result.created++;
                } else {
                    result.failed++;

                    for (Database.Error error :
                         saveResults[i].getErrors()) {

                        result.errors.add(
                            recoveries[i].Recovery_Key__c +
                            ': ' + error.getMessage()
                        );
                    }
                }
            }
        }

        return result;
    }

    private static String buildRecoveryKey(Id performanceId) {
        return 'PERF-' + String.valueOf(performanceId);
    }

    private static String getActionType(String dominantFactor) {

        String factor = dominantFactor == null
            ? ''
            : dominantFactor.toLowerCase().replace(' ', '_');

        switch on factor {

            when 'stockout_rate' {
                return 'Stock Replenishment';
            }

            when 'visit_compliance_gap' {
                return 'Outlet Visit';
            }

            when 'order_fill_rate_gap' {
                return 'Distributor Escalation';
            }

            when 'open_complaints' {
                return 'Customer Follow-up';
            }

            when 'sales_target_gap', 'sales_decline' {
                return 'Outlet Visit';
            }

            when else {
                return 'Combined Action';
            }
        }
    }

    private static String getActionDescription(String actionType) {

        switch on actionType {

            when 'Stock Replenishment' {
                return 'Review stock availability and coordinate replenishment.';
            }

            when 'Outlet Visit' {
                return 'Schedule an outlet visit to investigate performance gaps and agree on corrective actions.';
            }

            when 'Distributor Escalation' {
                return 'Coordinate with the distributor to investigate fulfillment gaps and resolve delivery issues.';
            }

            when 'Customer Follow-up' {
                return 'Contact the customer, investigate outstanding complaints and agree on resolution actions.';
            }

            when else {
                return 'Review contributing risk factors and coordinate a combined recovery plan.';
            }
        }
    }
}