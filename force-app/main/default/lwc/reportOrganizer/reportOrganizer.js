import { LightningElement,wire,api,track } from 'lwc';
import FORM_FACTOR from '@salesforce/client/formFactor';
import { NavigationMixin } from 'lightning/navigation';
import getApplicantDetails from '@salesforce/apex/ReportOrganizerController.getApplicantDetails';
import getApprovalData from '@salesforce/apex/ApprovalUtility.getApprovalData';
import getBureauReport from '@salesforce/apex/ReportOrganizerController.getBureauReport';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import verityFIReportDetailsExists from '@salesforce/apex/FIReportController.verityFIReportDetailsExists';
import BUREAU_REPORT_ERROR_MSG from '@salesforce/label/c.Bureau_Report_Error_Msg'; 
import getReportVisibility from '@salesforce/apex/ReportOrganizerController.getReportVisibility';

export default class ReportOrganizer extends NavigationMixin(LightningElement) {

    @api recordId;
    @track record;
    @track options = [];
    @track currentApplicantId;
    @track currentApplicantName;
    isError;
    value;
    error;
    wiredApprovalData1;
    bureauReportId;
    blnSalesApprovalFlow = false;
    validFIReport = false;
    showModal = false;
    isInspectionReportVisible = false;
    basefilterCondition = "Document_Master__r.Document_Name__c = 'SOA' AND Applicant__c ='";

    @wire(getReportVisibility, {recordId: '$recordId'})
    wiredIsVerticalSectorEligible({error,data}) {
        if (data) {
            this.isInspectionReportVisible = data.inspectionReport;   
        }else if (error) {
            this.isError = true;
            this.error = error.body.message;
        }
    }

    /*To open bureau report*/
    @wire(getBureauReport, { applicationId: '$recordId'})
    wiredBureauReportResult({ error, data }) {
        if (data) {
            this.bureauReportId = data;
        } else if (error) {
            this.isError = true;
            this.error = error.body.message;
        }
    }

    /* 
    To open deviation Record page
    */
    @wire(
        getApprovalData, { strRecordId: '$recordId' }
    )
    wiredApprovalDataResult(result) {
    
        this.wiredApprovalData1 = result;
    
    }

    /* 
    To verift FIReport 
    */
    @wire(verityFIReportDetailsExists, { recordId: '$recordId'})
    wiredResult({ error, data }) {
        if (data) {
            console.log(data);
            this.fiValidationResult = data;
            if(this.fiValidationResult && this.fiValidationResult.length === 0){
                this.validFIReport = true;
            }
        } else if (error) {
            this.isError = true;
            this.error = error.body.message;
        }
    }
    get comboOptions() {
        return this.options;
    }
    connectedCallback(){
        //Calling Apex Method and getting Data and Metadata together in 1 call. Here in following code, separating metadata(Columns for Rarticular Object) and data
        getApplicantDetails({opportunityId : this.recordId})
        .then(data => {
                if(data){
                    const optionsData = JSON.parse(data);
                    for (const key in optionsData) {
                        if (optionsData.hasOwnProperty(key)) {
                            if(optionsData[key].startsWith('-')){
                                let originalValue = optionsData[key];
                                const withoutDash = originalValue.slice(1);
                                this.value = optionsData[key];
                                this.currentApplicantId = withoutDash;
                                this.filterCondition = '';
                                this.filterCondition = this.basefilterCondition.concat(this.currentApplicantId).concat("'");
                            }
                            this.options = [...this.options ,{value: optionsData[key] , label: key}];
                          //  this.options.push({label:key,value:optionsData[key]});
                        }
                    }
                }
        })
        .catch(error => {
            this.isError = true;
            this.error = error.body.message;
        });
    }

    handleChange(event) {
        this.currentApplicantId = event.detail.value;
        this.currentApplicantName = event.detail.label;
        this.filterCondition = '';
        if(this.currentApplicantId.startsWith('-')){
            const originalApplicantId = this.currentApplicantId;
            this.currentApplicantId = originalApplicantId.slice(1);
        }
        this.filterCondition = this.basefilterCondition.concat(this.currentApplicantId).concat("'");
            }

    getApprovalRecord() {
    
        getApprovalData({
            strRecordId: this.recordId
        })
            .then(data => {
                this.approvalId = data.Id;
                if ((data.Credit_Underwriting__c === false && data.Type__c === 'Sanction' ) && data.Approval_Status__c !== 'Submitted' && data.Approval_Status__c !== 'Refer' && data.Approval_Status__c !== 'Referred Comments' && data.Approving_Authority_Level__c !== 'L1') {
                    this.blnSalesApprovalFlow = true;
                } else  if ((data.Credit_Underwriting__c === false && data.Type__c === 'Sanction' ) && (data.Approval_Status__c === 'Submitted'   || data.Approval_Status__c === 'Refer' || data.Approval_Status__c === 'Referred Comments' ) &&  data.Approving_Authority_Level__c !== 'L1') {
                    this.blnSalesApprovalFlow = true;
                }else if ((data.Credit_Underwriting__c === false && data.Type__c === 'Sanction' ) && (data.Approval_Status__c === 'Submitted'  || data.Approval_Status__c === 'Refer'  || data.Approval_Status__c === 'Referred Comments' ) && data.Approving_Authority_Level__c === 'L1') {
                    this.blnSalesApprovalFlow = true;
                }
            })
            .catch(error => {
                console.log('B1',error);
                this.showModal = false;
                this.showSpinner = false;
                this.isError = true;
                this.error = error.body.message;
            })
    }

    navigateToCAMReport(event) {
        let approvalflow = this.blnSalesApprovalFlow ? 'Sales' : '';
        if(FORM_FACTOR==='Large'){
            this[NavigationMixin.GenerateUrl]({
                type: 'standard__webPage',
                attributes: {
                    url: '/apex/camreport?id=' + this.recordId+'&approvalflow='+approvalflow
                    //added approval flow parameter to cover the sales approval process charges fields
                }
            }).then(vfURL => {
                window.open(vfURL);
            });
       }
        else{
            //added approval flow parameter to cover the sales approval process charges fields
            generateCamReport({recordId:this.recordId,approvalflow :approvalflow})
            .then(url => {
                if (url!='') {
                    this[NavigationMixin.Navigate]({
                        type: "standard__recordPage",
                        attributes: {
                            recordId: url,
                            objectApiName: 'ContentDocument',
                            actionName: 'view'
                        }
                    });
                } else {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error',
                        message: 'Cam Report Generation failed',
                        variant: 'error'
                    }));
                }
            });
        }
    }

    //Navigate to Bureau report
    navigateToBureauReport() {
        this.showSpinner = true;
        if(this.bureauReportId){
            // incase of desktop using the DocumentViewer vf page
            if(FORM_FACTOR==='Large'){
                this[NavigationMixin.GenerateUrl]({
                    type: 'standard__webPage',
                    attributes: {
                        url: '/apex/DocumentViewer?recordId=' + this.bureauReportId+'&FORM_FACTOR='+FORM_FACTOR
                    }
                }).then(vfURL => {
                    window.open(vfURL);
                });
            }
            else{ // incase of mobile using the contentdocument for viewing the document 
                generateBureauReport({recordId:this.bureauReportId})
                .then(url => {
                    console.log(url);
                    if (url) {
                        this[NavigationMixin.Navigate]({
                            type: "standard__recordPage",
                            attributes: {
                                recordId: url,
                                objectApiName: 'ContentDocument',
                                actionName: 'view'
                            }
                        });
                    } else {
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error',
                            message: 'Bureau Report Generation failed',
                            variant: 'error'
                        }));
                    }
                });
            }
        }else{
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: BUREAU_REPORT_ERROR_MSG,
                variant: 'error'
            }));
        }
        this.showSpinner = false;
    }

    //Navigate to FI report
    navigateToFIReport() {
        if(this.validFIReport){
            this[NavigationMixin.Navigate]({
                type: "standard__component",
                attributes: {
                    componentName: "c__genericURLAddressableComponent"
                },
                state: {
                    c__recordId: this.recordId,
                    c__lwc: "fiReport",
                    // c__formFactor: FORM_FACTOR,
                }
            });
        }else{
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: this.fiValidationResult?.join(','),
                variant: 'error',
                mode : 'dismissable'
            }));
        }
        
}
        showSOAReports(){
            if(this.currentApplicantId){
                this.showModal = true;
            }else{
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'Please Select Applicant!',
                    variant: 'error',
                    mode : 'dismissable'
                }));
            }
          
            console.log('Coming here : ',this.showModal );
        }
        navigateToInspectionReport() {
            this[NavigationMixin.Navigate]({
                type: "standard__component",
                attributes: {
                    componentName: "c__genericURLAddressableComponent"
                },
                state: {
                    c__recordId: this.recordId,
                    c__lwc: "assetInspection",
                    // c__formFactor: FORM_FACTOR,
                }
            });
        }
        hideModalBox(){
            this.showModal = false;
        }
}