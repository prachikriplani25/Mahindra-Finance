import { LightningElement, track, wire, api } from 'lwc';
import getApplicants from '@salesforce/apex/FCUApplicantController.getApplicants';
import processApplicants from '@salesforce/apex/FCUApplicantController.processApplicants';
import makeCallout from '@salesforce/apex/FCUApplicantController.makeCallout';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import APPLICATION_ID from "@salesforce/schema/Opportunity.Application_Id__c";
import { RefreshEvent } from "lightning/refresh";

export default class OpportunityApplicants extends LightningElement {
    @api recordId; // Opportunity Id
    @track applicants = [];
    draftValues = [];
    wiredData;

    get genericParameter() {
        return this._allParameter;
    }
    @api set genericParameter(value) {
        this._allParameter = value;
        if (Object.prototype.hasOwnProperty.call(this._allParameter, "c__recordId")) {
            this.recordId = this._allParameter.c__recordId;
        }
    }

    columns = [
        {
            label: 'Applicant Name', fieldName: 'applicantUrl', type: 'url',
            typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' }, editable: false
        },
        { label: 'UCIC', fieldName: 'CIF_Number__c', type: 'text', editable: false },
        { label: 'Applicant Type', fieldName: 'Applicant_Type__c', type: 'text', editable: false },
        {
            label: 'Risk Alert',
            fieldName: 'Risk_Alert__c',
            type: 'boolean',
            editable: true,
            cellAttributes: {
                disabled: { fieldName: 'isRiskAlertDisabled' }  // Disable based on field value
            }
        }
    ];

    @wire(getRecord, {
        recordId: "$recordId",
        fields: [APPLICATION_ID]
    }) receiveRecord(response) {
        this.newPagename = "Loan Application - " + getFieldValue(response.data, APPLICATION_ID);
        this.newPageUrl = "/" + this.recordId;
    }

    @wire(getApplicants, { opportunityId: '$recordId' })
    wiredApplicants(result) {
        this.wiredData = result;
        if (result.data) {
            this.applicants = result.data.map(app => ({
                ...app,
                applicantUrl: `/lightning/r/Applicant__c/${app.Id}/view`,
                isRiskAlertDisabled: app.Risk_Alert__c  // Disable if already checked
            }));
        } else if (result.error) {
            console.error('Error fetching applicants:', result.error);
        }
    }

    handleSave(event) {
        this.draftValues = event.detail.draftValues;
        if (!this.draftValues.length) return;

        let updates = this.draftValues.map(draft => ({
            Id: draft.Id,
            oldRiskAlert: this.applicants.find(app => app.Id === draft.Id)?.Risk_Alert__c || false,
            newRiskAlert: draft.Risk_Alert__c
        }));

        processApplicants({ opportunityId: this.recordId, applicantUpdates: updates })
            .then((result) => {
                if(result=='Record Updated'){
                    makeCallout({opportunityId: this.recordId})
                        .then((result)=>{
                            if (result.startsWith('Success')) {
                                this.dispatchEvent(new ShowToastEvent({
                                    title: 'Success',
                                    message: 'Applicants processed successfully.',
                                    variant: 'success'
                                }));
                                this.dispatchEvent(new RefreshEvent());
                                return refreshApex(this.wiredData).then(() => {
                                    // Lock checkboxes after refresh
                                    this.draftValues = [];
                                    this.applicants = this.applicants.map(app => ({
                                        ...app,
                                        isRiskAlertDisabled: app.Risk_Alert__c  // Ensure checkboxes stay disabled
                                    }));
                                });
                            } else {
                                this.dispatchEvent(new ShowToastEvent({
                                    title: 'Error',
                                    message: result,
                                    variant: 'error',
                                    mode: 'sticky'
                                }));
                            }
                        })
                }else {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error',
                        message: result,
                        variant: 'error',
                        mode: 'sticky'
                    }));
                }
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'An unexpected error occurred while updating applicants.',
                    variant: 'error',
                    mode: 'sticky'
                }));
            });
    }

}