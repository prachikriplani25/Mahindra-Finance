import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import isC1User from '@salesforce/apex/PersonalDiscussionController.isC1User';
import getApplicantDiscussions from '@salesforce/apex/PersonalDiscussionController.getApplicantDiscussions';

export default class PersonalDiscussionTab extends LightningElement {
    @api recordId;

    @track sections = [];
    @track isLoading = true;
    @track isC1User = false;
    @track hasError = false;
    @track errorMessage = '';

    connectedCallback() {
        this.loadData();
    }

    loadData() {
        this.isLoading = true;
        this.hasError = false;

        Promise.all([
            isC1User(),
            getApplicantDiscussions({ opportunityId: this.recordId })
        ])
        .then(([c1Result, applicantData]) => {
            this.isC1User = c1Result;
            this.sections = applicantData.map((item, index) => ({
                applicantId: item.applicantId,
                applicantName: item.applicantName,
                label: `${item.applicantName}`,
                pdId: item.pdRecord ? item.pdRecord.Id : null,
                saveSuccess: false
            }));
            this.isLoading = false;
        })
        .catch(error => {
            this.isLoading = false;
            this.hasError = true;
            this.errorMessage = error?.body?.message || error?.message || 'An unexpected error occurred while loading Personal Discussion data.';
        });
    }

    get hasApplicants() {
        return this.sections && this.sections.length > 0;
    }

    get activeSections() {
        return this.sections.length > 0 ? [this.sections[0].applicantId] : [];
    }

    handleSuccess(event) {
        const savedRecord = event.detail.id;
        const form = event.target;
        const applicantId = form.dataset.applicantId;

        this.sections = this.sections.map(section => {
            if (section.applicantId === applicantId) {
                return { ...section, pdId: savedRecord, saveSuccess: true };
            }
            return section;
        });

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Personal Discussion details saved successfully.',
                variant: 'success'
            })
        );

        setTimeout(() => {
            this.sections = this.sections.map(section => {
                if (section.applicantId === applicantId) {
                    return { ...section, saveSuccess: false };
                }
                return section;
            });
        }, 3000);
    }

    handleError(event) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error saving Personal Discussion',
                message: event.detail.detail || 'Please review the form and try again.',
                variant: 'error',
                mode: 'sticky'
            })
        );
    }
}