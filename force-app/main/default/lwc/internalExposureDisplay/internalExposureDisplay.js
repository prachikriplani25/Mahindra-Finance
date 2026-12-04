import { LightningElement, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { loadStyle } from 'lightning/platformResourceLoader';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import APPLICATION_ID from '@salesforce/schema/Opportunity.Application_Id__c';
import getApplicantData from '@salesforce/apex/InternalExposureDisplayController.getApplicantDetails';

export default class InternalExposureDisplay extends LightningElement {
    @api applicantData;
    @api recordId;
    newPageName;
    newPageUrl;
    urlLoaded = false;
    error;
    @api reportId; // pass from parent or XML

    columns = [
        { label: 'Loan Date', fieldName: 'Agreement_Date__c', type: 'date', initialWidth: 150  },
        { label: 'Customer Name', fieldName: 'Customer_Name__c', type: 'text', initialWidth: 150  },
        { label: 'Contract No', fieldName: 'Name', type: 'text', initialWidth: 150  },
        { label: 'Capacity', fieldName: 'Entity_Type__c', type: 'text', initialWidth: 150  },
        { label: 'Asset Details', fieldName: 'Asset_Description__c', type: 'text', initialWidth: 150 },
        { label: 'RC No', fieldName: 'RC_Number__c', type: 'text', initialWidth: 150  },
        { label: 'Vertical', fieldName: 'Vertical__c', type: 'text', initialWidth: 150  },
        { label: 'Loan Type', fieldName: 'Loan_Type__c', type: 'text', initialWidth: 150  },
        { label: 'Loan Amount', fieldName: 'Finance_Amount__c', type: 'text', initialWidth: 150  },
        { label: 'EMI Rs', fieldName: 'EMI_Rs__c', type: 'currency', initialWidth: 150  },
        { label: 'Paid (Count of EMI Paid)', fieldName: 'Paid_Count_of_EMI_Paid__c', type: 'number', initialWidth: 150  },
        { label: 'Tenure', fieldName: 'Tenure__c', type: 'number', initialWidth: 150  },
        { label: 'OD', fieldName: 'Outstanding_Amount__c', type: 'currency', initialWidth: 150  },
        { label: 'Net AFC Due', fieldName: 'Total_Receivable__c', type: 'currency', initialWidth: 150  },
        { label: 'Current PDP', fieldName: 'Current_dpd__c', type: 'text', initialWidth: 150  },
        { label: 'Current Aging', fieldName: 'Ageing__c', type: 'text', initialWidth: 150  },
        { label: 'Peak Delay', fieldName: 'Peak_Delay__c', type: 'number', initialWidth: 150  },
        { label: 'Peak Delay Month', fieldName: 'Peak_Delay_Month__c', type: 'text', initialWidth: 150  },
        { label: 'Avg Delay', fieldName: 'Average_Delay__c', type: 'number', initialWidth: 150  },
        { label: 'SOH', fieldName: 'Outstanding_Amount__c', type: 'currency', initialWidth: 150  },
        { label: 'POS(Principal O/s)', fieldName: 'POS_Principle_o_s__c', type: 'number', initialWidth: 150  },
        { label: 'Status', fieldName: 'Contract_Status__c', type: 'text', initialWidth: 150  }
    ];
    // Extract recordId from URL parameters
    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            const recordId = currentPageReference.state?.c__recordId;
            if (recordId) {
                this.recordId = recordId;
                this.fetchApplicantData();
            }
        }
    }
    // Load CSS once when the component initializes
    connectedCallback() {
        loadStyle(this, '/resource/FIReport')
            .then(() => console.log('CSS loaded successfully'))
            .catch(error => console.error('Error loading CSS:', error));
    }
   
    // Get Opportunity Application Id using @wire
    @wire(getRecord, { recordId: '$recordId', fields: [APPLICATION_ID] })
    handleRecord({ data, error }) {
        if (data) {
            this.newPageUrl = '/' + this.recordId;
            this.urlLoaded = true;
            this.newPageName = 'Loan Application - ' + getFieldValue(data, APPLICATION_ID);
        } else if (error) {
            this.error = error;
            console.error('Error fetching record:', error);
        }
    }

    downloadReport() {
        let applicationName;
        this.reportId=this.applicantData[0].reportId
        console.log('applicantData-----'+JSON.stringify(this.applicantData));
        this.applicantData.forEach(app => {
            if(applicationName==null && app.loanApplicationName !=null && app.loanApplicationName !=undefined){
                applicationName=app.loanApplicationName;
            }
        });
        // For Excel export
        const excelUrl = `/lightning/r/Report/${this.reportId}/view?fv0=${applicationName}`;
        window.open(excelUrl, '_blank');
    }
    // Fetch applicant data from Apex
    async fetchApplicantData() {
        try {
            this.applicantData = await getApplicantData({ recordId: this.recordId });
        } catch (error) {
            this.error = error;
            console.error('Error fetching applicant data:', error);
        }
    }
}