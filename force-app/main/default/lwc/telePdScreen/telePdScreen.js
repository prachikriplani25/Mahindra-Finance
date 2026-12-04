import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import {
    getPicklistValuesByRecordType
} from 'lightning/uiObjectInfoApi';

import APPLICANT_OBJECT from '@salesforce/schema/Applicant__c';

import getScreenData from
    '@salesforce/apex/TelePdScreenController.getScreenData';
import saveForm from
    '@salesforce/apex/TelePdScreenController.saveForm';
import addRemark from
    '@salesforce/apex/TelePdScreenController.addRemark';
import getCallHistoryDetails from
    '@salesforce/apex/TVRQuestionairController.getCallHistoryDetails';

const AUTO_FIELDS = [
    { key: 'Vertical', label: 'Vertical' },
    { key: 'Appl ID', label: 'Appl ID' },
    { key: 'Name', label: 'Name' },
    { key: 'Marital Status', label: 'Marital Status' },
    { key: 'Entity Type', label: 'Entity Type' },
    { key: 'Asset', label: 'Asset' },
    { key: 'Asset Type', label: 'Asset Type' },
    { key: 'Loan Amount', label: 'Loan Amount' },
    { key: 'Tenure', label: 'Tenure' },
    { key: 'Loan Type', label: 'Loan Type' }
];

const QUESTION_FIELDS = [
    {
        api: 'Tele_PD_PD_Type_c__c',
        label: 'PD Type',
        kind: 'picklist'
    },
    {
        api: 'Tele_PD_Done_With__c',
        label: 'Tele PD done with',
        kind: 'picklist'
    },
    {
        api: 'Tele_PD_Current_Residence__c',
        label: 'Current Residence',
        kind: 'picklist'
    },
    {
        api: 'Tele_PD_Stablity_In_case_of_Rented__c',
        label: 'Stablity (In case of Rented)',
        kind: 'text'
    },
    {
        api: 'Tele_PD_Permanent_Address_Details__c',
        label: 'Permanent Address Details (If Rented)',
        kind: 'text'
    },
    {
        api: 'Customer_Segment_as_per_Tele_PD__c',
        label: 'Customer Segment as per Tele PD',
        kind: 'picklist'
    },
    {
        api: 'Tele_PD_Family_Background__c',
        label: 'Family Background',
        kind: 'textarea'
    },
    {
        api: 'Tele_PD_Other_Income_Sources__c',
        label: 'Other Income Sources',
        kind: 'textarea'
    },
    {
        api: 'Tele_PD_Observation_Status__c',
        label: 'Observation Status',
        kind: 'picklist'
    },
    {
        api: 'Tele_PD_Overall_Final_Remarks__c',
        label: 'Overall Final Remarks',
        kind: 'textarea'
    },
    {
        api: 'Tele_PD_Additional_Remarks_1__c',
        label: 'Additional Remarks 1',
        kind: 'textarea'
    },
    {
        api: 'Tele_PD_Additional_Remarks_2__c',
        label: 'Additional Remarks 2',
        kind: 'textarea'
    }
];

export default class TelePdScreen
    extends NavigationMixin(LightningElement) {

    _recordId;
    recordTypeId;

    isLoading = true;
    isSaving = false;

    isEligible = false;
    isCreditUser = false;
    canEdit = false;
    isCompleted = false;

    message = '';
    applicantName = '';
    mobileNumber = '';
    dialerApplicationId = '';
    loanId;

    autoValues = {};
    formValues = {};
    picklistOptions = {};

    remarksHistory = '';
    newRemark = '';
    showRemarkInput = false;

    @api
    set recordId(value) {
        if (value && value !== this._recordId) {
            this._recordId = value;
            this.loadData();
        }
    }

    get recordId() {
        return this._recordId;
    }

    @wire(CurrentPageReference)
    handlePageReference(pageRef) {
        if (!pageRef) {
            return;
        }

        const applicantId = pageRef.state?.c__recordId;

        if (!applicantId) {
            if (!this._recordId) {
                this.isLoading = false;
                this.isEligible = false;
                this.message =
                    'Applicant ID not received. Please open Tele PD ' +
                    'from an Applicant record.';
            }
            return;
        }

        if (applicantId === this._recordId) {
            return;
        }

        this._recordId = applicantId;
        this.loadData();
    }

    @wire(getPicklistValuesByRecordType, {
        objectApiName: APPLICANT_OBJECT,
        recordTypeId: '$recordTypeId'
    })
    wiredPicklists({ data, error }) {
        if (data) {
            const options = {};

            QUESTION_FIELDS
                .filter(field => field.kind === 'picklist')
                .forEach(field => {
                    const metadata =
                        data.picklistFieldValues[field.api];

                    options[field.api] = metadata
                        ? metadata.values.map(value => ({
                            label: value.label,
                            value: value.value
                        }))
                        : [];
                });

            this.picklistOptions = options;

        } else if (error) {
            this.showToast(
                'Error',
                'Unable to load Tele PD picklist values.',
                'error'
            );
        }
    }

    get showForm() {
        return this.isEligible && this.isCreditUser;
    }

    get showSaveSubmit() {
        return this.showForm && this.canEdit;
    }

    get autoFields() {
        return AUTO_FIELDS.map(field => ({
            ...field,
            value: this.autoValues[field.key] || ''
        }));
    }

    get questionFields() {
        return QUESTION_FIELDS.map(field => ({
            ...field,
            value: this.formValues[field.api] || '',
            options: this.picklistOptions[field.api] || [],
            disabled: !this.canEdit,
            isPicklist: field.kind === 'picklist',
            isText: field.kind === 'text',
            isTextArea: field.kind === 'textarea'
        }));
    }

    async loadData() {
        if (!this._recordId) {
            this.message = 'Applicant ID is missing.';
            this.isEligible = false;
            this.canEdit = false;
            this.isLoading = false;
            return;
        }

        this.isLoading = true;

        try {
            const result = await getScreenData({
                applicantId: this._recordId
            });

            if (!result) {
                throw new Error('Apex returned an empty response.');
            }

            this.isEligible = result.isEligible;
            this.isCreditUser = result.isCreditUser;
            this.canEdit = result.canEdit;
            this.isCompleted = result.isCompleted;

            this.message = result.message || '';
            this.applicantName = result.applicantName || '';
            this.mobileNumber = result.mobileNumber || '';

            this.dialerApplicationId =
                result.dialerApplicationId || '';

            this.loanId = result.loanId;

            this.recordTypeId =
                result.recordTypeId ||
                '012000000000000AAA';

            this.autoValues = {
                ...(result.autoValues || {})
            };

            this.formValues = {
                ...(result.formValues || {})
            };

            this.remarksHistory =
                result.remarksHistory || '';

        } catch (error) {
            this.isEligible = false;
            this.isCreditUser = false;
            this.canEdit = false;
            this.message = this.getErrorMessage(error);

        } finally {
            this.isLoading = false;
        }
    }

    handleFieldChange(event) {
        const api = event.target.dataset.field;

        if (!this.canEdit) {
            return;
        }

        this.formValues = {
            ...this.formValues,
            [api]: event.target.value
        };
    }

    async handleSave() {
        await this.saveTelePd(false);
    }

    async handleSubmit() {
        await this.saveTelePd(true);
    }

    async saveTelePd(markComplete) {
        if (!this.canEdit || this.isSaving) {
            return;
        }

        this.isSaving = true;

        try {
            await saveForm({
                applicantId: this._recordId,
                formValues: this.formValues,
                markComplete
            });

            this.showToast(
                'Success',
                markComplete
                    ? 'Tele PD submitted successfully.'
                    : 'Tele PD draft saved successfully.',
                'success'
            );

            await this.loadData();

        } catch (error) {
            this.showToast(
                'Error',
                this.getErrorMessage(error),
                'error'
            );

        } finally {
            this.isSaving = false;
        }
    }

    handleAddRemark() {
        this.showRemarkInput = true;
    }

    handleRemarkChange(event) {
        this.newRemark = event.target.value;
    }

    handleCancelRemark() {
        this.showRemarkInput = false;
        this.newRemark = '';
    }

    async handleSaveRemark() {
        if (this.isSaving) {
            return;
        }

        if (!this.newRemark.trim()) {
            this.showToast(
                'Error',
                'Please enter a remark.',
                'error'
            );
            return;
        }

        this.isSaving = true;

        try {
            const history = await addRemark({
                applicantId: this._recordId,
                remark: this.newRemark
            });

            this.remarksHistory = history;
            this.newRemark = '';
            this.showRemarkInput = false;

            this.showToast(
                'Success',
                'Tele PD remark saved successfully.',
                'success'
            );

        } catch (error) {
            this.showToast(
                'Error',
                this.getErrorMessage(error),
                'error'
            );

        } finally {
            this.isSaving = false;
        }
    }

    handleInitiateCall() {
        if (!this.mobileNumber || !this.dialerApplicationId) {
            this.showToast(
                'Error',
                'Application ID or mobile number is missing.',
                'error'
            );
            return;
        }

        const componentlink =
            '/lightning/cmp/c__dialerFormComponent?c__ApplNo=';
        const paramLink = '&c__CallParams=';

        const callUrl =
            window.location.origin +
            componentlink +
            this.dialerApplicationId +
            paramLink +
            this.mobileNumber;

        this[NavigationMixin.GenerateUrl]({
            type: 'standard__webPage',
            attributes: {
                url: callUrl
            }
        })
        .then(url => {
            window.open(url, '_blank');
        })
        .catch(error => {
            this.showToast(
                'Error',
                this.getErrorMessage(error),
                'error'
            );
        });
    }

    handleCallHistory() {
        if (!this.loanId) {
            return;
        }

        getCallHistoryDetails({
            recordId: this.loanId
        })
        .then(result => {
            if (!result) {
                return;
            }

            const form = document.createElement('form');

            form.action = result.CallHistoryUrl;
            form.method = 'POST';
            form.target = '_blank';

            const params = {
                UserId: result.SAPCode,
                ApplNo: result.ApplicationNo,
                branch: result.BranchCode,
                ModuleCode: result.ModuleCode
            };

            Object.keys(params).forEach(key => {
                const input = document.createElement('input');

                input.type = 'hidden';
                input.name = key;
                input.value = params[key] || '';

                form.appendChild(input);
            });

            document.body.appendChild(form);
            form.submit();
            document.body.removeChild(form);
        })
        .catch(error => {
            this.showToast(
                'Error',
                this.getErrorMessage(error),
                'error'
            );
        });
    }

    handleClose() {
        if (!this._recordId) {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this._recordId,
                objectApiName: 'Applicant__c',
                actionName: 'view'
            }
        });
    }

    getErrorMessage(error) {
        return error?.body?.message ||
            error?.message ||
            'Unexpected error occurred.';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}