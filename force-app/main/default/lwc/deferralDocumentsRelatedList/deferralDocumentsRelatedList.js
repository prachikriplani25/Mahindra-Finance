import { LightningElement,api ,track} from 'lwc';
import getDocumentChecklistRecords from '@salesforce/apex/DeferralDocumentsRelatedListController.getDocumentChecklistRecords';
import { updateRecord} from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import DEFERRED_TILL_DATE_FIELD from '@salesforce/schema/Document_Checklist__c.Deferred_Till_Date__c';
import REFERRENCE_FIELD from '@salesforce/schema/Document_Checklist__c.Name';
import { NavigationMixin } from 'lightning/navigation';

export default class DeferralDocumentsRelatedList extends NavigationMixin(LightningElement) {
    @api recordId;
    title ='Deferred Document Checklists';
    columns = [];
    @track records =[];
    iconName ='custom:custom58';
    @track draftValues;
    currentApprovalId;
    enableEdit = false;
    showSpinner = false;
  
    get hasRecords(){
        return this.records && this.records.length > 0;
    }

    connectedCallback(){
        this.getDocumentData();
    }

    getDocumentData(){
        this.showSpinner = true;
        getDocumentChecklistRecords({applicationId : this.recordId })
        .then((result=>{
            console.log('result'+ result);
            var resultMap = JSON.parse(result);
            this.currentApprovalId = resultMap.currentApprovalId;
            this.enableEdit = resultMap.enableEdit;
            let columns = []; 
            // processing columns for data table
            resultMap.fieldList.map(element=>{
                let column;
                if(element.fieldPath === REFERRENCE_FIELD.fieldApiName){
                 column = {
                        label: element.label,
                        fieldName: 'nameUrl',
                        type: 'url',
                        typeAttributes: {label: { fieldName: element.fieldPath }, 
                        target: '_blank'
                        },
                        wrapText: true
                    }
                }else{
                    column = {label: element.label, 
                                fieldName: element.fieldPath,
                                wrapText: true
                                }
                    if(column.fieldName === DEFERRED_TILL_DATE_FIELD.fieldApiName){
                        column.type = 'date-local';
                        column.typeAttributes ={
                            month: "2-digit",
                            day: "2-digit",
                            year: "numeric"
                            };
                        column.editable = {fieldName : 'deferralDateEditable'};
                    }
                }
                columns = [...columns ,column];
            });
            this.columns = columns;
             // processing records for data table
            if(resultMap.records){
                this.title ='Deferred Document Checklists '+'('+resultMap.records.length+')';
                let nameUrl;
                this.records = resultMap.records.map(row => { 
                    let deferralDateEditable = false;
                    nameUrl = `/${row.Id}`;
                    if(row.Approval__c === this.currentApprovalId && this.enableEdit){
                        deferralDateEditable = true;
                    }
                    if(row.Applicant__r?.Name !=undefined){
                        row.Applicant__c = row.Applicant__r.Name;
                    }
                    return {...row , nameUrl,deferralDateEditable} 
                });
                // to display the approval related document checklist first then remaining documents
                var editableRecords = this.records.filter(item => item.Approval__c === this.currentApprovalId);
                var noEditableRecords = this.records.filter(item => item.Approval__c !== this.currentApprovalId);
                this.records = [...editableRecords,...noEditableRecords];
            }
        }))
        .catch((error)=>{
            this.ShowToast('Error', error.body?.message || 'Error occured while fetching/processing the documents', 'error', 'dismissable');
        })
        .finally(() => {
            this.showSpinner = false;
        });
    }
    handleSave(event) {
            this.draftValues = event.detail.draftValues;
            let isValid = true;
            console.log('this.draftValues'+ JSON.stringify(this.draftValues));
            this.draftValues.forEach(draft => {
                if(draft[DEFERRED_TILL_DATE_FIELD.fieldApiName]){
                    let deferralDate = new Date (draft[DEFERRED_TILL_DATE_FIELD.fieldApiName]);
                    if(deferralDate <= new Date()){
                        isValid = false;
                    }
                }
            });
            if(!isValid){
                this.ShowToast('Error', 'Deferral should be greater than today\'s date', 'error', 'dismissable');
                return;
            }
            const recordInputs = this.draftValues.slice().map(draft => {
                const fields = Object.assign({}, draft);
                return { fields };
            });
            // Updating the records using the UiRecordAPi
            const promises = recordInputs.map(recordInput => updateRecord(recordInput));
            Promise.all(promises).then(res => {
                this.ShowToast('Success', 'Records Updated Successfully!', 'success', 'dismissable');
                this.draftValues = [];
            }).catch(error => {
                console.log('error'+ JSON.stringify(error));
                let erorr;
                if (Array.isArray(error.body)) {
                    erorr = error.body.map(e => e.message).join(', ');
                } 
                // UI API write operations, Apex read and write operations 
                // and network errors return a single object
                else if (typeof error.body.message === 'string') {
                    erorr = error.body.message;
                }
                this.ShowToast('Error', erorr, 'error', 'dismissable');
            }).finally(() => {
                this.draftValues = [];
                this.getDocumentData();
            });
    }

    ShowToast(title, message, variant, mode){
        const evt = new ShowToastEvent({
                title: title,
                message:message,
                variant: variant,
                mode: mode
            });
            this.dispatchEvent(evt);
    }
}