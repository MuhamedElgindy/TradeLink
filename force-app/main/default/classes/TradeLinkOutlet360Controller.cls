public with sharing class TradeLinkOutlet360Controller {
    // Each optional section fails closed without exposing inaccessible records or fields.
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getOutlet360(Id outletId) {
        if (outletId == null || outletId.getSObjectType() != Retail_Outlet__c.SObjectType) {
            throw new AuraHandledException('Select a valid Retail Outlet record.');
        }
        Map<String, Object> result = new Map<String, Object>();
        List<Retail_Outlet__c> outlets;
        try {
            outlets = [SELECT Id, Name FROM Retail_Outlet__c
                       WHERE Id = :outletId WITH USER_MODE LIMIT 1];
        } catch (QueryException ex) {
            throw new AuraHandledException('Retail Outlet access is unavailable.');
        }
        if (outlets.isEmpty()) {
            throw new AuraHandledException('Retail Outlet access is unavailable.');
        }
        result.put('outlet', outlets[0]);
        List<String> unavailable = new List<String>();
        Date today = Date.today();
        Id performanceId;
        try {
            List<Outlet_Performance__c> performances = [
                SELECT Id, Name, Period_Start__c, Period_End__c,
                       Sales_Target__c, Actual_Sales__c, Stockout_Rate__c,
                       Planned_Visits__c, Completed_Visits__c, Ordered_Quantity__c,
                       Delivered_Quantity__c
                FROM Outlet_Performance__c
                WHERE Retail_Outlet__c = :outletId AND Period_End__c <= :today
                      AND Period_Start__c != NULL
                WITH USER_MODE
                ORDER BY Period_End__c DESC, Period_Start__c DESC, Id DESC LIMIT 1
            ];
            if (!performances.isEmpty()) {
                result.put('performance', performances[0]);
                performanceId = performances[0].Id;
            }
        } catch (QueryException ex) {
            unavailable.add('Performance');
        }
        Set<Id> relatedIds = new Set<Id>{outletId};
        try {
            List<Recovery_Opportunity__c> recoveries = [
                SELECT Id, Name, Risk_Level__c, Risk_Score__c, Recovery_Status__c,
                       Estimated_Revenue_at_Risk__c, Action_Deadline__c,
                       Recommended_Action_Type__c
                FROM Recovery_Opportunity__c WHERE Retail_Outlet__c = :outletId
                WITH USER_MODE ORDER BY Assessment_Date__c DESC, Id DESC LIMIT 5
            ];
            result.put('recoveries', recoveries);
            for (Recovery_Opportunity__c recovery : recoveries) relatedIds.add(recovery.Id);
            if (performanceId != null) {
                List<Recovery_Opportunity__c> current = [
                    SELECT Id, Name, Risk_Level__c, Risk_Score__c, Recovery_Status__c,
                           Estimated_Revenue_at_Risk__c
                    FROM Recovery_Opportunity__c
                    WHERE Retail_Outlet__c = :outletId AND Outlet_Performance__c = :performanceId
                    WITH USER_MODE ORDER BY Assessment_Date__c DESC, Id DESC LIMIT 1
                ];
                if (!current.isEmpty()) {
                    result.put('currentRecovery', current[0]);
                    Id recoveryId = current[0].Id;
                    relatedIds.add(recoveryId);
                    // The Sales Rep permission set intentionally hides these financial fields.
                    if (Recovery_Opportunity__c.Expected_Recoverable_Revenue__c.getDescribe().isAccessible()) {
                        List<Recovery_Opportunity__c> finance = [
                            SELECT Expected_Recoverable_Revenue__c
                            FROM Recovery_Opportunity__c WHERE Id = :recoveryId WITH USER_MODE LIMIT 1
                        ];
                        if (!finance.isEmpty()) {
                            result.put('expectedRecovery', finance[0].Expected_Recoverable_Revenue__c);
                        }
                    } else {
                        unavailable.add('Expected recovery');
                    }
                }
            }
        } catch (QueryException ex) {
            unavailable.add('Recovery details');
        }
        try {
            result.put('orders', [
                SELECT Id, OrderNumber, EffectiveDate, Status, Fulfillment_Status__c, TotalAmount
                FROM Order WHERE Retail_Outlet__c = :outletId
                WITH USER_MODE ORDER BY EffectiveDate DESC, Id DESC LIMIT 5
            ]);
        } catch (QueryException ex) {
            unavailable.add('Orders');
        }
        try {
            result.put('cases', [
                SELECT Id, CaseNumber, Subject, Status, Priority
                FROM Case WHERE Retail_Outlet__c = :outletId AND IsClosed = false
                WITH USER_MODE ORDER BY CreatedDate DESC, Id DESC LIMIT 5
            ]);
        } catch (QueryException ex) {
            unavailable.add('Cases');
        }
        try {
            result.put('tasks', [
                SELECT Id, Subject, Status, ActivityDate
                FROM Task WHERE WhatId IN :relatedIds AND IsClosed = false
                WITH USER_MODE ORDER BY ActivityDate ASC NULLS LAST, Id ASC LIMIT 5
            ]);
        } catch (QueryException ex) {
            unavailable.add('Tasks');
        }
        result.put('unavailable', unavailable);
        return result;
    }
}
