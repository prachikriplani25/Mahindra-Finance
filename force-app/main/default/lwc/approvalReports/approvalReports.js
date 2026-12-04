import { api,
    LightningElement,
    track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getReportDetails from '@salesforce/apex/ReportController.getReportDetails'; 
import FORM_FACTOR from '@salesforce/client/formFactor';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import generateCamReport from '@salesforce/apex/ReportController.generateCamReport';
import generateBureauReport from '@salesforce/apex/DocumentViewerController.generateBureauReport';

//labels
import BUREAU_REPORT_ERROR_MSG from '@salesforce/label/c.Bureau_Report_Error_Msg';

export default class ApprovalReports extends NavigationMixin(LightningElement) {
    @api recordId;
    @api valuationReportId;
    @api inspectionReportIsApplicable;
    @api valuationReportIsApplicable;
    @api bureauReportData;
    @api showBureauMenu;
    @api isCPVPresent;
    @api loanApplicationRecordType;
    @track applicantFIRemark;

    @wire(getReportDetails, { applicationId: '$recordId'})
     reportCallback({error, data}){
        if(data){
            console.log("data: "+JSON.stringify(data));
            this.valuationReportId = data.ValuationReport;
            this.inspectionReportIsApplicable = data.InspectionReportIsApplicable;
            this.valuationReportIsApplicable = data.ValuationReportIsApplicable;
            this.applicantFIRemark = data.primaryApplicantFIRemarks;
            this.isCPVPresent = data.cpvPresent;
            this.loanApplicationRecordType = data.loanApplicationRecordType;
            this.bureauReportData = [];
            data.BureauReport.forEach(row=>{
                if(row.Applicant__r){
                    this.showBureauMenu = true;
                    let doc = {};
                    doc.label = row.Applicant__r.First_Name__c +'-'+ row.Applicant__r.Applicant_Type__c; 
                    doc.value = row.Id;
                    this.bureauReportData.push(doc);
                }
            });
        }
        else if(error) {
            console.log(error);
        }

    }


    //Navigate to CAM report
    camReportUrl = '';
        navigateToCAMReport(event) {
            let approvalflow = 'Sales' ;
            let url = '';
            if(this.loanApplicationRecordType=='Personal_Loan'){
                console.log('record type is personal loan');
                url = '/apex/plcamreport?id=' + this.recordId;
            } else {
                console.log('record type is PV loan');
                url = '/apex/camreport?id=' + this.recordId+'&approvalflow='+approvalflow;
            }
            if(FORM_FACTOR==='Large'){
                this[NavigationMixin.GenerateUrl]({
                    type: 'standard__webPage',
                    attributes: {
                        url: url
                        //added approval flow parameter to cover the sales approval process charges fields
                    }
                }).then(vfURL => {
                    window.open(vfURL);
                    this.camReportViewed();
                });
           }
            else{
                //added approval flow parameter to cover the sales approval process charges fields
                generateCamReport({recordId:this.recordId,approvalflow :approvalflow,loanApplicationRecordType: this.loanApplicationRecordType})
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
                        this.camReportViewed();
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
        //Navigate to FI report
        navigateToFIReport() {
            if(this.isCPVPresent){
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
            }
            
    }
         //Navigate to Bureau report
         navigateToBureauReport(event) {
            this.showSpinner = true;
            this.bureauReportId = event.detail.value;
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

    //Navigate to Valuation report
    navigateToValuationReport(event){
        this.showSpinner = true;
        console.log('valuationReportId : ',this.valuationReportId);   
        if(this.valuationReportId){
            // incase of desktop using the DocumentViewer vf page
            console.log('FORM_FACTOR : ',FORM_FACTOR);
            if(FORM_FACTOR==='Large'){
            this[NavigationMixin.GenerateUrl]({
                type: 'standard__webPage',
                attributes: {
                    url: '/apex/DocumentViewer?recordId=' + this.valuationReportId+'&FORM_FACTOR='+FORM_FACTOR
                }
            }).then(vfURL => {
                window.open(vfURL);
            });
            this.showSpinner = false;
            }else{ // incase of mobile using the contentdocument for viewing the document 
                generateBureauReport({recordId:this.valuationReportId})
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
                            message: 'Valuation Report Generation failed',
                            variant: 'error'
                        }));
                    }
                });
                this.showSpinner = false;
            }
           
        }
        
    }

    //Navigate to Asset Inspection Report
    navigateToAssetInspection(){
        if(this.inspectionReportIsApplicable){
                this[NavigationMixin.Navigate]({
                type: "standard__component",
                attributes: {
                    componentName: "c__genericURLAddressableComponent"
                },
                state: {
                    c__recordId: this.recordId,
                    c__lwc: "assetInspectionReport",
                    // c__formFactor: FORM_FACTOR,
                }
            });
        }
       
}
camReportViewed(){
    const customEvent = new CustomEvent('camrepotviewed', {
        detail: {
            viewed: true
        }
    });
    // Dispatch the event
    this.dispatchEvent(customEvent);
}
}