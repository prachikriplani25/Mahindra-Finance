import { LightningElement, api, wire } from 'lwc';
import { loadStyle } from 'lightning/platformResourceLoader';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import APPLICATION_ID from '@salesforce/schema/Opportunity.Application_Id__c';
import { CurrentPageReference } from 'lightning/navigation';

import getApplicantData from '@salesforce/apex/GstVerificationReportController.getApplicantDetails';

export default class GstVerificationReport extends LightningElement {
    _recordId;

    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        console.log('recordId set'+ value);
        this._recordId = value;
        if (this._recordId) {
            // fetch data when parent sets/changes the record id
            this.fetchApplicantData();
        } else {
            this.applicantData = undefined;
            this.error = undefined;
        }
    }

    @api applicantData;

    newPagename;
    newPageUrl;
    urlLoaded = false;

    isLoading = false;
    error;

    @wire(CurrentPageReference)
    currentPageReference;

    connectedCallback() {
        // Reuse the existing FIReport static resource styling.
        loadStyle(this, '/resource/gstVerificationReport').catch(() => {
            // non-blocking
        });

        this._recordId = this.currentPageReference?.state?.c__recordId;
        console.log('connectedCallback recordId :'+ this._recordId);
        if(this._recordId){
            this.fetchApplicantData();
        }else{
            this.showToast('Error', 'Loan Application ID is not found.', 'error');
        }
    }

    @wire(getRecord, {
        recordId: '$recordId',
        fields: [APPLICATION_ID]
    })
    wiredRecord({ data }) {
        if (!data) return;
        this.newPagename = 'Loan Application - ' + getFieldValue(data, APPLICATION_ID);
        this.newPageUrl = '/' + this.recordId;
        this.urlLoaded = true;
    }

    async fetchApplicantData() {
        if (!this.recordId || this.isLoading) return;
        this.isLoading = true;
        this.error = undefined;
        console.log('fetchApplicantData---1---recordId :'+ this.recordId);
        try {
            console.log('fetchApplicantData recordId :'+ this.recordId);
            const data = await getApplicantData({ recordId: this.recordId });
            this.applicantData = data;
            console.log('applicantData :'+ JSON.stringify(this.applicantData));
        } catch (e) {
            console.log('fetchApplicantData error :'+ e);
            this.error = e;
            this.applicantData = undefined;
        } finally {
            this.isLoading = false;
        }
    }

    /**
     * Optional hook for parent components to force a reload.
     */
    @api
    refresh() {
        return this.fetchApplicantData();
    }

    get hasApplicantData() {
        return Array.isArray(this.applicantData) && this.applicantData.length > 0;
    }

    get hasError() {
        return !!this.error;
    }

    get showNoData() {
        return !this.isLoading && !this.hasError && !!this.recordId && !this.hasApplicantData;
    }
}