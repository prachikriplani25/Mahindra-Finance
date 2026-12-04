import { LightningElement, api, wire, track } from 'lwc';
import getApplicantsDetail from '@salesforce/apex/DynamicReportOrganizerController.getApplicantsDetail';
import getContracts from '@salesforce/apex/DynamicReportOrganizerController.getContracts'; // Import the Apex method
import getAssetDedupeReportId from '@salesforce/apex/DynamicReportOrganizerController.getAssetDedupeReportId';
import isPLLoanApplication from '@salesforce/apex/PLUtility.isPersonalLoanApplication';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { getRelatedListRecords } from 'lightning/uiRelatedListApi';

export default class DynamicRecordOrganizer extends NavigationMixin(LightningElement) { // Extend NavigationMixin
    @api recordId;
    _isPLLoan = false;
    isLoaded = false;
    applicantList = [];
    defaultValue;
    fieldsInfo = [];
    errorString;
    filterCondition;
    error;
    currentApplicantId; // Store selected applicant ID
    showModal = false;
    @track contractList = []; // Track contract list for the data table
    assetDedupeReportId;
    assetEngineNo;
    assetChassisNo;
    assetSerialNo;
    assetRegistrationNo;

    @wire(isPLLoanApplication, { applicationId: '$recordId' })
    wiredIsPLLoan({ data, error }) {
        if (data !== undefined) {
            this._isPLLoan = data;
        } else if (error) {
            console.error('PLUtility.isPersonalLoanApplication error:', JSON.stringify(error));
            this._isPLLoan = false;
        }
    }

    get hidePlReports() {
        return this._isPLLoan;
    }

    @wire(getAssetDedupeReportId)
    wiredAssetDedupeReportId({ data }) {
        if (data) this.assetDedupeReportId = data;
    }

    @wire(getRelatedListRecords, {
        parentRecordId: '$recordId',
        relatedListId: 'Loan_Assets__r',
        fields: [
            'Loan_Asset__c.Engine_No__c',
            'Loan_Asset__c.Chassis_No__c',
            'Loan_Asset__c.Serial_No__c',
            'Loan_Asset__c.Registration_No__c'
        ]
    })
    wiredLoanAsset({ data }) {
        if (data?.records?.length > 0) {
            const f = data.records[0].fields;
            this.assetEngineNo = f.Engine_No__c?.value;
            this.assetChassisNo = f.Chassis_No__c?.value;
            this.assetSerialNo = f.Serial_No__c?.value;
            this.assetRegistrationNo = f.Registration_No__c?.value;
        }
    }

    @wire(getApplicantsDetail, { recordId: '$recordId' })
    wiredLabels({ error, data }) {
        if (data) {
            if (data.isSuccess) {
                data.applicantList.forEach(applicant => {
                    if (applicant.applicantType === 'Applicant') {
                        this.defaultValue = applicant.applicantId;
                        this.currentApplicantId = applicant.applicantId; // Initialize with default value
                        this.filterCondition = 'Document_Master__r.Available_on_Report__c = true AND Applicant__c = \'' + applicant.applicantId + '\'';
                    }
                    this.fieldsInfo.push({ label: applicant.applicantDisplayName, value: applicant.applicantId, order: applicant.order });
                });
                this.fieldsInfo.sort((a, b) => {
                    return a.order - b.order;
                });
            } else {
                this.error = error;
                console.log('Error000## ' + JSON.stringify(this.error));
            }
            this.isLoaded = true;
        }
        if (error) {
            this.error = error;
            console.log('Error000## ' + JSON.stringify(this.error));
        }
    }

    // Handle the change in applicant selection
    handleApplicantChange(event) {
        this.currentApplicantId = event.detail.value; // Update selected applicant ID
        this.filterCondition = 'Document_Master__r.Available_on_Report__c = true AND Applicant__c = \'' + event.detail.value + '\'';
        this.template.querySelector('c-document-checklist-table').filterConditions = this.filterCondition;
        this.template.querySelector('c-document-checklist-table').init();
    }

    showSOAReports() {
        if (this.currentApplicantId) {
            // Use Lightning Navigation to open the LWC as a new tab with the applicantId as a parameter
            this[NavigationMixin.GenerateUrl]({
                type: 'standard__navItemPage',
                attributes: {
                    apiName: 'SOA_Report', // The tab name you'll configure below
                },
                state: {
                    c__applicantId: this.currentApplicantId // Passing applicantId as a custom parameter
                }
            }).then(url => {
                window.open(url, '_blank'); // Open the generated URL in a new tab
            });
        } else {
            this.showToast('Error', 'Please select an applicant.', 'error');
        }
    }
    showInternalExposureDetails() {
        if (this.recordId) {
            // Use Lightning Navigation to open the LWC as a new tab with the applicantId as a parameter
            this[NavigationMixin.GenerateUrl]({
                type: 'standard__navItemPage',
                attributes: {
                    apiName: 'InternalExposureDetails', // The tab name you'll configure below
                },
                state: {
                    c__recordId: this.recordId// Passing LoanApplicationId as a custom parameter
                }
            }).then(url => {
                window.open(url, '_blank'); // Open the generated URL in a new tab
            });
        } else {
            this.showToast('Error', 'Please try again after some time.', 'error');
        }
    }

    showGSTReport() {
        if (this.recordId) {
            console.log('recordId'+ this.recordId);
            // Use Lightning Navigation to open the LWC as a new tab with the LoanId as a parameter
            this[NavigationMixin.GenerateUrl]({
                type: 'standard__navItemPage',
                attributes: {
                    apiName: 'GST_Report', // The tab name you'll configure below
                },
                state: {
                    c__recordId: this.recordId// Passing LoanApplicationId as a custom parameter
                }
            }).then(url => {
                window.open(url, '_blank'); // Open the generated URL in a new tab
            });
        } else {
            this.showToast('Error', 'Please try again after some time.', 'error');
        }
    }
    
    showAssetDedupeReport() {
        if (!this.assetDedupeReportId) {
            this.showToast('Error', 'Report not found. Please contact your administrator.', 'error');
            return;
        }
        const params = new URLSearchParams();
        if (this.assetEngineNo) params.append('fv0', this.assetEngineNo);
        if (this.assetChassisNo) params.append('fv1', this.assetChassisNo);
        if (this.assetSerialNo) params.append('fv2', this.assetSerialNo);
        if (this.assetRegistrationNo) params.append('fv3', this.assetRegistrationNo);
        const qs = params.toString();
        const url = `/lightning/r/Report/${this.assetDedupeReportId}/view${qs ? '?' + qs : ''}`;
        window.open(url, '_blank');
    }

    // Utility method to show toast messages
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
            })
        );
    }

    // Define the columns for the data table
    get columns() {
        return [
            { label: 'Contract Number', fieldName: 'HPA_NO', type: 'text' }
        ];
    }
}