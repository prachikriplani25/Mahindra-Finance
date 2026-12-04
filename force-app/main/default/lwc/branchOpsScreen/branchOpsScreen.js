import { LightningElement ,api, track, wire} from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { updateRecord} from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import getFieldsAndRecords from '@salesforce/apex/RelatedDataTableViewController.getFieldsAndRecords';
import uploadDocument from '@salesforce/apex/BranchOpsScreenController.uploadDocument';
import getOtherDocument from '@salesforce/apex/BranchOpsScreenController.getOtherDocument';
import getNumberOfInstallments from '@salesforce/apex/BranchOpsScreenController.getNumberOfInstallments';
import submitVerification from '@salesforce/apex/BranchOpsScreenController.submitVerification';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import DOCUMENT_CHECKLIST from '@salesforce/schema/Document_Checklist__c';
import PHYSICAL_VERIFICATION_STATUS from '@salesforce/schema/Document_Checklist__c.Physical_Copy_Verification_Status__c';
import APPLICATION_ID from "@salesforce/schema/Opportunity.Application_Id__c";
import BRANCh_OPS_STATUS from "@salesforce/schema/Opportunity.Branch_Ops_Verification_Status__c";
import PHYSICAL_VERIFICATION_COMPLETION_DATE from "@salesforce/schema/Opportunity.Physical_Verification_Completion_Date__c";
import PDC_Error from '@salesforce/label/c.Branch_Ops_PDC_Error';
import SPDC_Error from '@salesforce/label/c.Branch_Ops_SPDC_Error';
import Deferred_Date_Error from '@salesforce/label/c.Branch_Ops_Deferred_Date_Error';
import getCheques from '@salesforce/apex/ChequeDetailsScreenController.getChildChecklists';
import Skip_Deferred from '@salesforce/label/c.Exclude_Deferred_Status';
export default class BranchOpsScreen extends LightningElement {
    label = {
        PDC_Error,
        SPDC_Error,
        Deferred_Date_Error
    };

    
    @api sobjectApiName = 'Document_Checklist__c';
    @api relatedFieldApiName = 'Loan__c';
    @api filterConditions=" ((Document_Master__r.Is_System_Generated__c = true AND Document_Master__r.Physical_Copy_Required__c = 'Yes' AND Is_Physical_Signed__c = true) OR (Document_Master__r.Is_System_Generated__c = false AND Document_Master__r.Physical_Copy_Required__c = 'Yes') )";
    @api rowActionHandler;
    @api fieldSetName='Branch_Ops_View';
    @api recordId;
    @track isSplitView = false;
    @track isShowModal = false;
    @track columns = [];
    @track checklist;
    @track siteURL;
    @track spinner;
    @track modelSpinner;
    @track draftValues;
    @track checklistId;
    @track chequeDetails = false;
    @track masterId;
    @track records=[];
    @track pickListOptions;
    @track newPagename;
    @track newPageUrl;
    @track errors;
    @track installments;
    @track mapRecords;
    @track branchOpsStatus;
    @track error;
    @track isEmpty;
    @track documentName;
    @track completionDate;
    @track branchOpsComments;
    _wiredData;
    _loanProperties;
    
    get genericParameter(){
        return this._allParameter;
    }
    @api set genericParameter(value){
        this._allParameter= value;
        if(Object.prototype.hasOwnProperty.call(this._allParameter, "c__recordId")){
            this.recordId = this._allParameter.c__recordId;
        }
    }

    @wire(getRecord, {
        recordId: "$recordId",
        fields: [APPLICATION_ID, BRANCh_OPS_STATUS, PHYSICAL_VERIFICATION_COMPLETION_DATE]
      })receiveRecord(response) {
        this._loanProperties = response;
        this.newPagename="Loan Application - " + getFieldValue(response.data, APPLICATION_ID);
        this.newPageUrl = "/" + this.recordId;
        this.branchOpsStatus = getFieldValue(response.data, BRANCh_OPS_STATUS);
        this.completionDate = getFieldValue(response.data, PHYSICAL_VERIFICATION_COMPLETION_DATE);
    }

    @track newPagename;
    @track newPageUrl;
    

    @wire(getObjectInfo, { objectApiName: DOCUMENT_CHECKLIST })
    objectInfo;
 
    //fetch picklist options
    @wire(getPicklistValues, {
        recordTypeId: "$objectInfo.data.defaultRecordTypeId",
        fieldApiName: PHYSICAL_VERIFICATION_STATUS
    })wirePickList({ error, data }) {
        if (data) {
            this.pickListOptions = data.values;
            if(Skip_Deferred =='true'){
                this.pickListOptions = this.pickListOptions.filter(item => item.value !== "Deferred");
            }
                    }
                        else if (error) {
            console.log(error);
        }
    }

   connectedCallback(){
    getNumberOfInstallments({ recordId: this.recordId })
      .then((result) => {
        this.installments = result;
      })
      .catch((error) => {
        this.error = error;
      });
   }

    @wire(getFieldsAndRecords, {strObjectApiName: '$sobjectApiName',
    strfieldSetName: '$fieldSetName',
    relatedFieldApiName: '$relatedFieldApiName',
    recordId: '$recordId',filterConditions: '$filterConditions',pickList: '$pickListOptions'})
    wiredContacts(wireResult){
    this.spinner = true;
    const { data, error } = wireResult;
    this._wiredData = wireResult;
        if(data){
            if(data.length > 0){
                let objStr = JSON.parse(data);   
                let listOfFields= JSON.parse(Object.values(objStr)[1]);
                let listOfRecords = JSON.parse(Object.values(objStr)[0]);
                
                this.processColumns(listOfFields);
                if(listOfRecords.length > 0){
                    this.processRecords(listOfRecords);
                }else{
                    this.isEmpty = true;
                }
                
            }else{
                this.isEmpty = true;
            }
            this.spinner = false;
        }
       else if (error) {
           this.spinner = true;
           this.error = error;
       }
   }

    processColumns(listOfFields){
        listOfFields.splice(-4);
        let items = [];
        listOfFields.map(element=>{
            items = [...items ,{label: element.label, 
            fieldName: element.fieldPath}];
        });

        items.push({
                label: 'View Document',
                type: 'button',
                typeAttributes: {
                    label: 'View',
                    name: 'splitView',
                    title: 'Split View',
                    value: 'splitView',
                    iconName:'utility:preview',
                    variant:'Brand',
                    disabled: { fieldName: 'isDisibled'}
                } // Changed from _self to _blank RG  UDBTEY 3012
        });
        items.forEach(row=>{
            if(row.fieldName === 'Physical_Copy_Verification_Status__c'){
                row.label = 'Status';
                row.fieldName = 'Physical_Copy_Verification_Status__c';
                row.type = 'picklistColumn';
                row.editable = {fieldName : 'statusEditable'};
                row.typeAttributes = {
                    placeholder: 'Choose Status', 
                    options: { fieldName: 'pickListOptions' }, 
                    value: { fieldName: 'Physical_Copy_Verification_Status__c' }, // default value for picklist,
                    context: { fieldName: 'Id' } // binding account Id with context variable to be returned back
                };
            }
            if(row.fieldName === 'Physical_Copy_Deferral_Date__c'){
                row.type = 'date-local';
                row.editable = {fieldName : 'deferredEditable'};
                row.typeAttributes= {
                    year: "numeric",
                    month: "numeric",
                    day: "numeric"
                }
            }
            if(row.fieldName === 'Number_Of_Cheques_Branch_Ops__c'){
                row.type ="number",
                row.editable = {fieldName : 'numberOfChequesEditable'};
            }
        });
        
        this.columns = [...items];   
        this.columns = JSON.parse(JSON.stringify(this.columns));   
    }

    processRecords(listOfRecords){
        listOfRecords.forEach((raw) => {
            raw.pickListOptions = this.pickListOptions;
            raw.previewUrl = window.location.host+"/apex/DocumentViewer?recordId="+raw.Id;
            raw.isDisibled = true;
            if(raw.DMS_Identifier__c){
                raw.isDisibled = false;
            }
            if((this.branchOpsStatus === 'Completed' || this.branchOpsStatus === 'Completed with Deferred' || this.completionDate) && (
                raw.Physical_Copy_Verification_Status__c === 'Verified' || 
                raw.Physical_Copy_Verification_Status__c === 'Not applicable')){
                    raw.statusEditable = false;
                    raw.deferredEditable = false;
                }else{
                    raw.deferredEditable = true;
                    raw.statusEditable = true;
                    if(raw.Document__c ==='Post Dated Cheque' || raw.Document__c ==='Security Post Dated Cheque'){
                        raw.numberOfChequesEditable =true;
                    }
                }            
        });

        this.records = JSON.parse(JSON.stringify(listOfRecords));
        this.mapRecords={};
        this.records.forEach(row=>{
            this.mapRecords[row.Id] = row;
        });

        this.columns.forEach(function(col, index, object){
            if(col.type === 'action'){
                object.splice(index, 1);
            }
        });
        this.columns = this.columns.concat( [
            { type: 'action', typeAttributes: { rowActions: this.getRowActions } }
        ] );
    }


    handleRowAction(event) {
        console.log('In Action');
        const actionName = event.detail.action.name;
        const row = event.detail.row;

        if (this.rowActionHandler) {
            this.rowActionHandler.call()
        } else {
            switch (actionName) {
                case "view":
                    this.handleViewDocument(row);
                    break;
                case "upload":
                    this.handleFileUpload(row);
                    break;
                case "viewSupportingDoc":
                    this.handleViewSupportingeDoc(row);
                    break;
                case "splitView":
                        this.handleSplitViewDocument(row);
                        break;
                default:
            }
        }
    }

    handleViewDocument(row){
        window.open('https://'+row.previewUrl,'_blank' )

    }
    handleViewSupportingeDoc(row){
        this.siteURL = '/apex/DocumentViewer?recordId='+row.supportingDocId+'&applicantId='+this.recordId+'#zoom=fit';
        this.isSplitView = true;
    }
    handleFileUpload(row){
        this.checklist = row;
        this.isShowModal = true;
    }

    handleSplitViewDocument(row){
        this.siteURL = '/apex/DocumentViewer?recordId='+row.Id+'&applicantId='+this.recordId+'#zoom=fit';
        this.isSplitView = true;
    }

    handleRefreshData() {
        this.init();
    }

    openfileUpload(event) {
        this.disableButton = false;
        const file = event.target.files[0]
        var index = event.currentTarget.dataset.id;
        var reader = new FileReader()
        reader.onload = () => {
            this.checklist.filename = file.name;
            this.checklist.base64 = reader.result.split(',')[1];
            this.checklist.Content_Type__c = reader.result.split(',')[0].split(":")[1].split(";")[0];

        }
        reader.readAsDataURL(file)
    }

    addDmsDocument()
    {
        this.modelSpinner = true;
        var checklist = this.checklist;
        if(checklist.filename !== undefined && checklist.base64 !== undefined)
        {
            var base64 = checklist.base64;
            delete checklist.filename;
            delete checklist.base64;
            delete checklist.previewUrl;
            delete checklist.pickListOptions;
            delete checklist.statusEditable;
            delete checklist.attributes;
            getOtherDocument({ documentChecklistRecord: JSON.stringify(checklist) }).then(result=>{
                uploadDocument({ base64: base64, recordId: this.recordId, documentChecklistRecord: JSON.stringify(result) }).then(result=>{
                    this.records.forEach(row=>{
                        if(row.Id === checklist.Id){
                            row.supportingDocId = result;
                        }
                    })
                    this.modelSpinner = false;
                    this.isShowModal = false;
                    this.ShowToast('Success', 'Document Uploaded Successfully!', 'success', 'dismissable');
                    this.processRecords(this.records);
                }).catch(error => {
                    console.log(error);
                    this.ShowToast('Error', error.body.message, 'error', 'dismissable');
                    this.modelSpinner = false;
                })
            }).catch(error => {
                console.log(error);
                this.ShowToast('Error', error.body.message, 'error', 'dismissable');
                this.modelSpinner = false;
            });
        }
    }


    getRowActions( row, doneCallback ) {

        const actions = [];
        actions.push( {
            'label': 'Full Screen View',
            'name': 'view'
        } );
        if ( row['Physical_Copy_Verification_Status__c'] === "Deferred" ) {
            actions.push( {
                'label': 'Upload Document',
                'name': 'upload'
            } );
        } 
        if ( row['supportingDocId'] ) {
            actions.push( {
                'label': 'View Supporting Document',
                'name': 'viewSupportingDoc'
            } );
        } 
        setTimeout( () => {
            doneCallback( actions );
        }, 200 );

    }

    handleSave(event) {
        if(this.errors = this.validateData(event)){
        }else{
            this.draftValues = event.detail.draftValues;
            this.draftValues.forEach(row=>{
                if(row.Physical_Copy_Verification_Status__c === 'Verified' || row.Physical_Copy_Verification_Status__c === 'Not applicable'){
                    row.Physical_Copy_Verification_Date__c = this.formatDate(new Date());
                }
            })
            const recordInputs = this.draftValues.slice().map(draft => {
                const fields = Object.assign({}, draft);
                return { fields };
            });
 
            // Updateing the records using the UiRecordAPi
            const promises = recordInputs.map(recordInput => updateRecord(recordInput));
            Promise.all(promises).then(res => {
                this.ShowToast('Success', 'Records Updated Successfully!', 'success', 'dismissable');
                this.draftValues = [];
            }).catch(error => {
                this.ShowToast('Error', 'An Error Occured!!', 'error', 'dismissable');
            }).finally(() => {
                this.draftValues = [];
                refreshApex(this._wiredData);
            });
        }
        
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

    validateData(event){
        let error = this.triggerError(event);
        event.detail.draftValues.forEach(row=>{
            if(row.Physical_Copy_Verification_Status__c === 'Deferred' && row.Physical_Copy_Deferral_Date__c === undefined){
                error.rows[row.Id] = error.rows[row.Id]? error.rows[row.Id] : {messages:[],fieldNames:[]};
                error.rows[row.Id]['title'] = 'We found 1 error.';
                error.rows[row.Id].messages.push(this.label.Deferred_Date_Error);
                error.rows[row.Id].fieldNames.push('Physical_Copy_Deferral_Date__c');
                error.table.messages.push(this.label.Deferred_Date_Error);
            }
        });
        
        return error.table.messages.length > 0 ? error : undefined;
    }

    triggerError(event) {
        let errors = {
             rows: {
             },
             table: {
                 title: 'Your entry cannot be saved. Fix the errors and try again.',
                 messages: []
             }
         };

         return errors;
     }

    handleSubmit(){
        let isverified = true;
        this.records.forEach(row=>{
            if(!row.Physical_Copy_Verification_Status__c){
                isverified = false;
            }
            if(row.Physical_Copy_Verification_Status__c === 'Verified' && 
                row.Document__c === 'Post Dated Cheque'){
                this.checklistId = row.Id;
            }
        })

        if(isverified){
            getCheques({ checklistId: this.checklistId })
            .then((result) => {
                //if(result.length > 0){
                    this.spinner = true;
                    submitVerification({recordId: this.recordId, comments: this.branchOpsComments})
                    .then((res) => {
                        this.branchOpsStatus = res;
                        this.processRecords(this.records);
                        console.log('BranchOps',this.branchOpsComments);
                        this.ShowToast('Success', 'Physical Verification Completed!', 'success', 'dismissable');
                    })
                    .catch((error) => {
                        this.ShowToast('Error', error.body.message, 'error', 'dismissable');
                    }).finally(() => {
                        this.spinner=false;
                    });  
                /*}else{
                    this.ShowToast('Error', 'Please Enter Cheque Details For Post Dated Cheque Document First!!', 'error', 'dismissable');
                }*/
            })
            .catch((error) => {
                this.error = error;
            })
        }else{
            this.ShowToast('Error', 'Please Verify And Mark Your For All The Documents To Submit The Verification!', 'error', 'dismissable');
        }
    }

    hideModalBox(){
        this.isShowModal=false;
    }
    get tableCss(){
        return this.isSplitView ? 'slds-col slds-size_1-of-2': 'slds-col slds-size_1-of-1';
    }
    get docCss(){
        return this.isSplitView ? 'slds-col slds-size_1-of-2': 'slds-col slds-size_0-of-1';
    }
    closeSplitView(){
        this.isSplitView = false;
    }

    openChequeDetails(event){
        this.records.forEach(row=>{
            if(row.Document__c === 'Post Dated Cheque'){
                this.checklistId = row.Id;
                this.masterId = row.Document_Master__c;
                this.documentName = row.Document__c;
            } 
        })
        
        if(this.checklistId && this.masterId){
            if(this.chequeDetails){
                this.template.querySelector("c-child-checklists").installmentsCheque();
            }else{
                this.chequeDetails = true;
            }
        }else{
            this.ShowToast('Error', 'Post Dated Cheque Not Found!!', 'error', 'dismissable');
        }
        
    }

    formatDate() {
        console.log('formatDate');
        let d = new Date();
        let month = '' + (d.getMonth() + 1);
        let day = '' + d.getDate();
        let year = d.getFullYear();

        if (month.length < 2) 
            month = '0' + month;
        if (day.length < 2) 
            day = '0' + day;
    return [year, month, day].join('-');
    }
    handleCommentsChange(event){
        this.branchOpsComments =event.detail.value;
    }
}