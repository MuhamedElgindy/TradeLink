public inherited sharing class TradeLinkRiskScoringService {

    public class ConfigurationException extends Exception {}
    public class InvalidPerformanceException extends Exception {}

    private static final List<String> FACTOR_KEYS = new List<String>{
        'Sales_Target_Gap',
        'Sales_Decline',
        'Stockout_Rate',
        'Visit_Compliance_Gap',
        'Order_Fill_Rate_Gap',
        'Open_Complaints'
    };

    private static final List<String> BAND_KEYS = new List<String>{
        'Low', 'Medium', 'High', 'Critical'
    };

    @TestVisible
    private static Map<String, Recovery_Risk_Factor__mdt> factors =
        Recovery_Risk_Factor__mdt.getAll();

    @TestVisible
    private static Map<String, Recovery_Risk_Band__mdt> bands =
        Recovery_Risk_Band__mdt.getAll();

    public class RiskResult {
        public Decimal score = 0;
        public String riskLevel;
        public Boolean generateRecovery;
        public Decimal recoveryProbability;
        public Decimal contributionMargin;
        public Decimal interventionCost;
        public Integer deadlineDays;
        public String dominantFactor;
        public String riskFactors;

        public Map<String, Decimal> factorPoints =
            new Map<String, Decimal>();
    }

    public static RiskResult evaluate(Outlet_Performance__c performance) {

        validateInput(performance);

        Map<String, Decimal> metrics = new Map<String, Decimal>{
            'Sales_Target_Gap' =>
                100 - (performance.Actual_Sales__c /
                       performance.Sales_Target__c * 100),

            'Sales_Decline' =>
                (performance.Previous_Period_Sales__c -
                 performance.Actual_Sales__c) /
                 performance.Previous_Period_Sales__c * 100,

            'Stockout_Rate' =>
                performance.Stockout_Rate__c,

            'Visit_Compliance_Gap' =>
                100 - (performance.Completed_Visits__c /
                       performance.Planned_Visits__c * 100),

            'Order_Fill_Rate_Gap' =>
                100 - (performance.Delivered_Quantity__c /
                       performance.Ordered_Quantity__c * 100),

            'Open_Complaints' =>
                performance.Open_Complaints__c
        };

        RiskResult result = new RiskResult();

        Decimal totalWeight = 0;
        Decimal highestPoints = 0;

        List<String> reasons = new List<String>();

        for (String key : FACTOR_KEYS) {

            Recovery_Risk_Factor__mdt config = factors.get(key);

            if (config == null ||
                config.Weight__c == null ||
                config.Weight__c < 0 ||
                config.Saturation_Threshold__c == null ||
                config.Saturation_Threshold__c <= 0) {

                throw new ConfigurationException(
                    'Invalid risk factor configuration: ' + key
                );
            }

            totalWeight += config.Weight__c;

            Decimal severity =
                metrics.get(key) / config.Saturation_Threshold__c;

            severity = clamp(severity);

            Decimal points = severity * config.Weight__c;

            result.score += points;

            result.factorPoints.put(
                key,
                points.setScale(2)
            );

            if (points > 0) {
                reasons.add(
                    config.MasterLabel + ': ' +
                    String.valueOf(points.setScale(2))
                );
            }

            if (points > highestPoints) {
                highestPoints = points;
                result.dominantFactor = key;
            }
        }

        if (totalWeight != 100) {
            throw new ConfigurationException(
                'Risk factor weights must total 100.'
            );
        }

        result.score = result.score.setScale(2);

        result.riskFactors = reasons.isEmpty()
            ? 'No risk factors detected.'
            : String.join(reasons, '; ');

        applyRiskBand(result);

        return result;
    }

    private static Decimal clamp(Decimal value) {

        if (value < 0) {
            return 0;
        }

        if (value > 1) {
            return 1;
        }

        return value;
    }

    private static void applyRiskBand(RiskResult result) {

        Decimal previousMinimum = -1;

        for (String key : BAND_KEYS) {

            Recovery_Risk_Band__mdt band = bands.get(key);

            if (band == null ||
                band.Minimum_Score__c == null ||
                band.Minimum_Score__c < 0 ||
                band.Minimum_Score__c > 100 ||
                band.Minimum_Score__c <= previousMinimum ||
                (key == 'Low' && band.Minimum_Score__c != 0)) {

                throw new ConfigurationException(
                    'Invalid risk band configuration: ' + key
                );
            }

            previousMinimum = band.Minimum_Score__c;

            if (band.Generate_Recovery__c &&
                (!isPercentage(band.Recovery_Probability__c) ||
                 !isPercentage(band.Contribution_Margin__c) ||
                 !isNonNegative(band.Intervention_Cost__c) ||
                 !isPositive(band.Action_Deadline_Days__c))) {

                throw new ConfigurationException(
                    'Invalid recovery settings: ' + key
                );
            }

            if (result.score >= band.Minimum_Score__c) {

                result.riskLevel = key;
                result.generateRecovery = band.Generate_Recovery__c;
                result.recoveryProbability =
                    band.Recovery_Probability__c;
                result.contributionMargin =
                    band.Contribution_Margin__c;
                result.interventionCost =
                    band.Intervention_Cost__c;

                result.deadlineDays =
                    band.Action_Deadline_Days__c == null
                    ? 0
                    : band.Action_Deadline_Days__c.intValue();
            }
        }
    }

    private static void validateInput(Outlet_Performance__c p) {

        if (p == null ||
            !isPositive(p.Sales_Target__c) ||
            !isNonNegative(p.Actual_Sales__c) ||
            !isPositive(p.Previous_Period_Sales__c) ||
            !isPercentage(p.Stockout_Rate__c) ||
            !isPositive(p.Planned_Visits__c) ||
            !isNonNegative(p.Completed_Visits__c) ||
            !isPositive(p.Ordered_Quantity__c) ||
            !isNonNegative(p.Delivered_Quantity__c) ||
            !isNonNegative(p.Open_Complaints__c)) {

            throw new InvalidPerformanceException(
                'Incomplete or invalid outlet performance data.'
            );
        }
    }

    private static Boolean isPositive(Decimal value) {
        return value != null && value > 0;
    }

    private static Boolean isNonNegative(Decimal value) {
        return value != null && value >= 0;
    }

    private static Boolean isPercentage(Decimal value) {
        return value != null && value >= 0 && value <= 100;
    }
}