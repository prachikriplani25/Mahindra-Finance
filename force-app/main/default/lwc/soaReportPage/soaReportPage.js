import { LightningElement, wire, track } from 'lwc';
import getContracts from '@salesforce/apex/DynamicReportOrganizerController.getContracts';
import getLoanApplication from '@salesforce/apex/DynamicReportOrganizerController.getLoanApplication';
import { CurrentPageReference } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import FORM_FACTOR from '@salesforce/client/formFactor';
import SIGNATURE from '@salesforce/label/c.SOA_report_Signature';
import SOA_FORM_ACTION_URL from '@salesforce/label/c.SOA_FormActionUrl';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import POSIDEX_FIELD from '@salesforce/schema/Applicant__c.Posidex_Output__c';
import CONTRACT_TYPE_FIELD from '@salesforce/schema/Opportunity.Contract_Type__c';
const PROBABLE_MATCH = 'Probable Match';
const INTERNAL_BT_REFINANCE = 'Internal_BT_Refinance';
export default class SoaReportPage extends NavigationMixin(LightningElement) {
    @track contractList = [];
    @track selectedContract;
    @track selectedContractDate;
    @track showForm = false;
    @track base64String; // Accept the Base64 string as an input property
    @track pdfDataUrl; // Store the data URL for rendering in the iframe
    @track ShowPDF = false; 
    @track tableData;
    @track isMobile;
    @track showSpinner = true;
    application;
    applicantId;
    signature = SIGNATURE;
    formMethod = 'POST';
    formActionUrl = SOA_FORM_ACTION_URL;

    columns = [
        { label: 'Contract Number', fieldName: 'HPA_NO', type: 'text' },
        {
            type: 'button',
            typeAttributes: {
                label: 'Generate',
                name: 'generate',
                variant: 'brand',
                disabled: {fieldName: 'disableGenerate'}
            }
        },
        {
            type: 'button',
            typeAttributes: {
                label: 'View',
                name: 'view',
                variant: 'brand',
                disabled: false
            }
        }
    ];

    @wire(CurrentPageReference)
    currentPageReference;

    // PL-2067
    @wire(getRecord, { recordId: '$applicantId', fields: [POSIDEX_FIELD] })
    applicantRecord;

    get opportunityId() {
        return this.application?.applicationId;
    }

    @wire(getRecord, { recordId: '$opportunityId', fields: [CONTRACT_TYPE_FIELD] })
    opportunityRecord;

    get showCifColumn() {
        if (!this.applicantRecord?.data || !this.opportunityRecord?.data) {
            return false;
        }
        const posidexOutput = getFieldValue(this.applicantRecord.data, POSIDEX_FIELD);
        const contractType = getFieldValue(this.opportunityRecord.data, CONTRACT_TYPE_FIELD);
        return posidexOutput === PROBABLE_MATCH && contractType !== INTERNAL_BT_REFINANCE;
    }
    // PL-2067

    connectedCallback() {
        this.applicantId = this.currentPageReference?.state?.c__applicantId;

        if (this.applicantId) {
            this.fetchLoanApplication();
            this.fetchContracts();
        } else {
            this.showToast('Error', 'Applicant ID is missing.', 'error');
        }
        setTimeout(() => {
            console.log('Action executed after 500ms delay.');
            this.checkFormFactor();
            
        }, 500); // 500ms delay
        
    
    }

    fetchLoanApplication() {
        getLoanApplication({ recordId: this.applicantId })
        .then(result => {
            this.application = result;
        })
        .catch(error => {
            this.showToast('Error', 'Failed to fetch contracts.', 'error');
        });
    }

    fetchContracts() {
        getContracts({ applicantId: this.applicantId })
            .then(result => {
                
                if (result.isSuccess && result.contractList && Array.isArray(result.contractList)) {
                    const uniqueContracts = new Set();
                    this.contractList = result.contractList
                        .filter(contract => {
                            if (contract && contract.hpaNo && !uniqueContracts.has(contract.hpaNo)) {
                                uniqueContracts.add(contract.hpaNo);
                                return true;
                            }
                            return false;
                        })
                        .map(contract => {
                            const contractLength = contract.hpaNo.length;
                            let showGenerate;
                            let showView = true;
                            let disableGenerate = false;
               
                            return {
                                CIF_NO: contract.cifNo,  //PL-2067
                                HPA_NO: contract.hpaNo,
                                HPA_DATE: contract.hpaDate,
                                SRC_SYSTEM_NAME: contract.srcSystemName,
                                id: contract.hpaNo,
                                disableGenerate: disableGenerate,
                                showView: showView,
                                showGenerate: showGenerate
                            };
                            
                        });
                        
                } else {
                    this.showToast('Info', result.message || 'No contracts found.', 'info');
                }
                console.log('this.contractList' ,this.contractList);
                this.showSpinner= false;
            })
            .catch(error => {
                console.log('this.error' ,error);
                this.showSpinner= false;
                this.showToast('Error', 'Failed to fetch contracts.', 'error');

            });
    }

    handleRowAction(event) {
        console.log(event);
        const actionName = event.target.dataset.name;//event.detail.action.name;
        const HPA_NO = event.target.dataset.id;
        const HPA_DATE = new Date();//this.contractList.find(contract => contract.HPA_NO === HPA_NO).HPA_DATE;
        const SRC_SYSTEM_NAME = this.contractList.find(contract => contract.HPA_NO === HPA_NO).SRC_SYSTEM_NAME;
        if (actionName === 'Generate') {
            this.selectedContract = HPA_NO;
            this.selectedContractDate = this.formatDate(HPA_DATE); 
            console.log('selectedContract',this.selectedContract);
            console.log('selectedContractDate',this.selectedContractDate);
            this.submitForm();
            
        } else if (SRC_SYSTEM_NAME == 'Autofin') {
            this.selectedContract = HPA_NO;
            this.selectedContractDate = this.formatDate(HPA_DATE); 
            this.viewReport(HPA_NO, this.formatDate(HPA_DATE));
            console.log('autoFinone');
        }else {
            this.viewFinoneReport(HPA_NO, this.formatDate(HPA_DATE)); // Call the Finone API
            console.log('Finone');
        }
    }

    viewFinoneReport(contract, date) {
        const visualforceUrl = `/apex/SOAReportViewer?recordId=${this.application.applicationId}&contractNumber=${contract}&reportType=finone&date=${date}`; // Change to your Visualforce page URL
        window.open(visualforceUrl, '_blank'); // Open the Visualforce page in a new tab
    }

    viewReport(row,date) {
        // Define the parameters required for the API call
        const contractNumber = this.selectedContract;// 3185977;//parseInt(row.HPA_NO);
        
         const visualforceUrl = `/apex/SOAReportViewer?recordId=${this.application.applicationId}&contractNumber=${contractNumber}&reportType=autoFin&date=${date}`; // Change to your Visualforce page URL
         window.open(visualforceUrl, '_blank'); // Open the Visualforce page in a new tab

     }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
            })
        );
    }

    convertBase64ToDataUrl(base64String) {
        try {
           
            this.pdfDataUrl = blobUrl//`data:application/pdf;base64,${encodeURIComponent(base64String)}`;
        } catch (error) {
            console.error('Error converting Base64 to Data URL:', error);
        }
    }

    hideModalBox() {  
        this.showForm = false;
    }

    submitForm(){

            // Create a form element
            const form = document.createElement('form');
            form.method = this.formMethod;
            form.action = this.formActionUrl;
            form.target = '_new';
    
            // Create and append hidden input fields
            this.appendHiddenInput(form, 'contractNo', this.selectedContract); 
            this.appendHiddenInput(form, 'empcode', this.application.beCode);
            this.appendHiddenInput(form, 'fromDate', this.selectedContractDate);//'30-Sep-2024'
            this.appendHiddenInput(form, 'appn_no', this.application.applicationNumber);
            this.appendHiddenInput(form, 'signature', this.signature);
            console.log(FORM_FACTOR);
            // Detect the environment
            if (FORM_FACTOR === 'Large') {
                // Append the form to the body and submit it
                document.body.appendChild(form);
                form.submit();
                document.body.removeChild(form); // Clean up the form element
            }else{
                this.showToast('Error', 'Report Generation only works in browser.', 'error');
            }
           
    }
        appendHiddenInput(form, name, value) {
            const input = document.createElement('input');
            input.type = 'hidden';
            input.name = name;
            input.value = value;
            form.appendChild(input);
            console.log(input.name, ' ',input.value);
        }

        formatDate(dateInput) {
            const date = new Date(dateInput);
            const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
            const day = date.getDate();
            const month = months[date.getMonth()];
            const year = date.getFullYear();
            return `${day.toString().padStart(2, '0')}-${month}-${year}`;
        }
    
        checkFormFactor() {
            // FORM_FACTOR values: 'Large', 'Medium', 'Small'
            this.deviceType = FORM_FACTOR;
            console.log('Running on Mobile',FORM_FACTOR);
            const divElement = this.template.querySelector('[data-id="main1"]');
            console.log('Running on Computer',divElement);
            if (FORM_FACTOR === 'Large') {
                if (divElement) {
                    // Remove the class
                    console.log('Running on Computer',divElement);
                    divElement.classList.add('mainDiv');
                }
            }else{
                console.log('Running on Mobile');
                if (divElement) {
                    // Remove the class
                    divElement.classList.remove('mainDiv');
                }
            }
        }
}