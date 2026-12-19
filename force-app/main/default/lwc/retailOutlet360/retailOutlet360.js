import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import CURRENCY from '@salesforce/i18n/currency';
import getOutlet360 from '@salesforce/apex/TradeLinkOutlet360Controller.getOutlet360';

export default class RetailOutlet360 extends NavigationMixin(LightningElement) {
    @api recordId;
    data;
    error;
    response;
    loading = true;
    currency = CURRENCY;

    @wire(getOutlet360, { outletId: '$recordId' })
    wiredOverview(response) {
        this.response = response;
        this.data = response.data;
        this.error = response.error;
        this.loading = false;
    }

    get outletName() { return this.data?.outlet?.Name; }
    get performance() { return this.data?.performance; }
    get currentRecovery() { return this.data?.currentRecovery; }
    get riskLevel() { return this.currentRecovery?.Risk_Level__c || 'No visible assessment'; }
    get riskClass() {
        const level = this.currentRecovery?.Risk_Level__c;
        return 'risk ' + (level === 'Critical' || level === 'High' ? 'risk-alert' : 'risk-neutral');
    }
    get salesTarget() { return this.performance?.Sales_Target__c; }
    get actualSales() { return this.performance?.Actual_Sales__c; }
    get revenueAtRisk() { return this.currentRecovery?.Estimated_Revenue_at_Risk__c; }
    get expectedRecovery() { return this.data?.expectedRecovery; }
    get hasExpectedRecovery() { return this.expectedRecovery != null; }
    get hasRiskAmount() { return this.revenueAtRisk != null; }
    get achievement() {
        if (this.salesTarget == null || this.salesTarget <= 0 || this.actualSales == null) return null;
        return this.actualSales / this.salesTarget;
    }
    get hasAchievement() { return this.achievement != null; }
    get achievementWidth() {
        const clamped = Math.max(0, Math.min(100, (this.achievement || 0) * 100));
        return 'width:' + clamped + '%';
    }
    get recoveryRows() { return this.data?.recoveries || []; }
    get orderRows() { return this.data?.orders || []; }
    get caseRows() { return this.data?.cases || []; }
    get taskRows() { return this.data?.tasks || []; }
    get hasRecoveries() { return this.recoveryRows.length > 0; }
    get hasOrders() { return this.orderRows.length > 0; }
    get hasCases() { return this.caseRows.length > 0; }
    get hasTasks() { return this.taskRows.length > 0; }
    get unavailable() { return (this.data?.unavailable || []).join(', '); }
    get errorMessage() { return this.error?.body?.message || 'Unable to load outlet information.'; }

    async handleRefresh() {
        if (!this.response) return;
        this.loading = true;
        try { await refreshApex(this.response); }
        catch (error) { this.error = error; this.data = undefined; }
        finally { this.loading = false; }
    }
    openRecord(event) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: event.currentTarget.dataset.id, actionName: 'view' }
        });
    }
}
