import { LightningElement, api, wire } from 'lwc';
import getActiveBureauResponses from '@salesforce/apex/BureauSummaryController.getActiveBureauResponses';

export default class BureauSummary extends LightningElement {
    @api recordId;

    bureauResponses = [];
    errorMessage;

    @wire(getActiveBureauResponses, { opportunityId: '$recordId' })
    wiredBureauResponses({ data, error }) {
        if (data) {
            this.bureauResponses = data;
            this.errorMessage = undefined;
        } else if (error) {
            this.bureauResponses = [];
            this.errorMessage = error?.body?.message || 'Unable to fetch active bureau responses.';
        }
    }

    get hasBureauResponses() {
        return this.bureauResponses.length > 0;
    }
}