import { LightningElement, api,track} from 'lwc';
import getData from '@salesforce/apex/SPDCEntryScreen.getData';
import getBankMasterDetails from '@salesforce/apex/SPDCEntryScreen.getBankMasterDetails';
import getLoanandCreateCase from '@salesforce/apex/SPDCEntryScreen.getLoanandCreateCase';  
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCheques from '@salesforce/apex/ChequeDetailsScreenController.getChildChecklists';
import Id from "@salesforce/user/Id";
import SPDC_MAKER_FIELD from  "@salesforce/schema/Document_Checklist__c.SPDC_Entry_Maker__c";
import SPDC_CHECKER_STATUS from  '@salesforce/schema/Document_Checklist__c.SPDC_Entry_Checker_Status__c';
import updateCaseAndDocumentChecklist from '@salesforce/apex/SPDCEntryScreen.updateCaseAndDocumentChecklist';
import SPDC_No_Task_Error_Message from '@salesforce/label/c.SPDC_No_Task_Error_Message';
import SPDC_Entry_Submitted_Message from '@salesforce/label/c.SPDC_Entry_Submitted_Message';
import SPDC_Branch_Ops_Cannot_Submit from '@salesforce/label/c.SPDC_Branch_Ops_Cannot_Submit';
import SPDC_Document_Updated_Msg from '@salesforce/label/c.SPDC_Document_Updated_Msg';
import SPDC_Number_of_Cheques_Msg from '@salesforce/label/c.SPDC_Number_of_Cheques_Msg';
import SPDC_Cheque_Number_Validation_Msg from '@salesforce/label/c.SPDC_Cheque_Number_Validation_Msg';
import SPDC_SendBack_Comments_Validation_Msg from '@salesforce/label/c.SPDC_SendBack_Comments_Validation_Msg';
import SPDC_Cheque_Numbers_Validation from '@salesforce/label/c.SPDC_Cheque_Numbers_Validation';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class CreateSPDCEntryScreen extends LightningElement {
    currentUserId = Id;
    docId;
    contentDocumentId;
    bankName;
    branch;
    accntHolder;
    accntNumber;
    accntType;
    ifsc;
    chequeDetails=false;
    showWarning = false;
    warningMessage;
    @track documentDetailsWrapper;
    showCPCView = false;
    allowCPCActions = false;
    readOnlyView = false;
    error;
    strComment;
    showCommentSection = false;
    showSpinner = false;
    showRecordDetails = false;
    masterId;
    documentName;
    label ={
        SPDC_No_Task_Error_Message,
        SPDC_Entry_Submitted_Message,
        SPDC_Branch_Ops_Cannot_Submit,
        SPDC_Document_Updated_Msg,
        SPDC_Number_of_Cheques_Msg,
        SPDC_Cheque_Number_Validation_Msg,
        SPDC_SendBack_Comments_Validation_Msg,
        SPDC_Cheque_Numbers_Validation
    }
    showComments = false;

    __recordId;
    @api set recordId(strRecordId){
        if(strRecordId && this._recordId !== strRecordId){
            this._recordId = strRecordId;
            this.getRecords();
        }
    }
    get recordId(){
        return this._recordId;
    }
    createSPDCEntry(event) {
       event.preventDefault();
       this.showSpinner = true;
       const spdcFields = event.detail.fields;
       let spdcMaker = SPDC_MAKER_FIELD.fieldApiName;
       spdcFields[SPDC_MAKER_FIELD.fieldApiName] = this.currentUserId;
       const inputFields = this.template.querySelectorAll('lightning-input-field');
       if ( inputFields ) { 
            inputFields.forEach( field => {
                if(field.name == 'accntHolder'){
                    this.accntHolder = field.value;
                }
                else if(field.name == 'accntNum'){
                    this.accntNumber = field.value;
                }
                else if(field.name == 'accntType'){
                    this.accntType = field.value;
                }
                else if(field.name == 'ifsc'){
                    this.ifsc = field.value;
                }
                else if(field.name == 'bankName'){
                    this.bankName = field.value;
                }
                else if(field.name == 'branch'){
                    this.branch = field.value;
                }
                console.log(field.name, JSON.stringify( field.value ));
            });
        }

        if(this.accntHolder && this.accntNumber && this.accntType && this.ifsc && this.bankName && this.branch){
            getCheques({ checklistId: this.docId })
            .then((result) => {
                //if(result.length > 0){
                    this.template.querySelector('lightning-record-edit-form').submit(spdcFields);
                /*}else{
                    this.ShowToast('Error', 'Please Enter All Cheque Details!!', 'error', 'dismissable');
                }*/
            })
            .catch((error) => {
                this.error = error;
                console.log('error'+ this.error);
                this.ShowToast('Error', "Error occured while processing the request !!", 'error', 'dismissable');
            })
            .finally(() => {
                this.showSpinner = false;
              });
        }else{
            this.ShowToast('Error', 'Please fill all required fields!!', 'error', 'dismissable');
            this.showSpinner = false;
        }
   }
   get showComments(){
     return this.strComment & this.showComments;
    }

    getRecords() {
        // to re-initialie the values
        this.reset();
        this.showSpinner = true;
        getData({ recordId: this.recordId })
        .then((result) => {
            var documentChecklistRecord;
            console.log('data' + JSON.stringify(result));
            this.documentDetailsWrapper = result;
            documentChecklistRecord = this.documentDetailsWrapper?.docChecklistRecord;
            if(documentChecklistRecord){
                this.docId = documentChecklistRecord.Id;
                this.contentDocumentId = documentChecklistRecord.View_Document__c;
                this.strComment = documentChecklistRecord.CPC_Remarks__c;
                this.masterId = documentChecklistRecord.Document_Master__c;
                this.documentName = documentChecklistRecord.Document__c;
            }
            if(this.documentDetailsWrapper.isCPCUser){
                this.showCPCView = true;
                if(this.documentDetailsWrapper.caseRecord?.Id){
                    this.allowCPCActions = true;
                    // if(documentChecklistRecord[SPDC_CHECKER_STATUS.fieldApiName] === 'Send Back'){
                    //     this.showWarning = true;
                    //     this.warningMessage = 'You sent back this activity to maker !';   
                    //     this.showRecordDetails = true; 
                    // }
                }else{
                    this.showWarning = true;
                    this.warningMessage = this.label.SPDC_No_Task_Error_Message;
                }
            } 
            else if(this.documentDetailsWrapper.isBranchOpsUser){
                if(documentChecklistRecord.SPDC_Entry_Checker_Status__c && documentChecklistRecord[SPDC_CHECKER_STATUS.fieldApiName] !== 'Send Back' ){
                    this.readOnlyView = true;
                    this.showWarning = true;
                    this.showRecordDetails = true;
                    this.warningMessage = this.label.SPDC_Entry_Submitted_Message;
                }
                if(documentChecklistRecord.SPDC_Entry_Checker_Status__c && documentChecklistRecord[SPDC_CHECKER_STATUS.fieldApiName] === 'Send Back'){
                    this.showComments = true;
                }
            }else{
                this.showWarning = true;
                this.warningMessage = this.label.SPDC_Branch_Ops_Cannot_Submit;
            }
            })
        .catch((error) => {
            console.log('error'+ JSON.stringify(error));
            this.ShowToast('Error', "Error occured while fetching the details!!", 'error', 'dismissable');
        })
        .finally(()=>{
            this.showSpinner = false;
        });
    }

    ifscCode(event){
        getBankMasterDetails({ ifscCodeEntered: event.target.value })
            .then((result) => {
                this.bankName = result.bankName;
                this.branch = result.branch;
            })
            .catch((error) => {
            })
    }
    get isViewMode(){
        if(this.readOnlyView || this.showCPCView){
            return true;
        }else{
            return false;
        }
    }

    handleSuccess() {
        this.showSpinner = true;
        getLoanandCreateCase({ recordId: this.recordId })
        .then(()=> {
            console.log('Task created');
            this.ShowToast('success', this.label.SPDC_Document_Updated_Msg, 'success', 'dismissable');
            this.readOnlyView = true;
            this.closeQuickAction();
        })
        .catch((error) => {
            console.log('Exception occurred', JSON.stringify(error));
            this.ShowToast('Error', "Error occured while processing the request !!", 'error', 'dismissable');
        })
        .finally(()=>{
            this.showSpinner = false;
        });
    }

    closeQuickAction() {
            this.dispatchEvent(new CloseActionScreenEvent());
    }
    
    openChequeDetails(event){
        if(this.masterId &&  this.docId){
            if(this.chequeDetails){
                this.template.querySelector("c-child-checklists").installmentsCheque();
            }else{
                this.chequeDetails = true;
            }
        }else{
            this.ShowToast('Error', this.label.SPDC_Cheque_Number_Validation_Msg, 'error', 'dismissable');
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

    /* To hide details incase if there are no taks or error,
    for Branch ops alone will display warning and details */
    get hideDetails(){
        return (this.showWarning || this.error) && !this.showRecordDetails
    }

    handleSendBack(){
        this.showCommentSection = true;
    }
    handleError(event){
        console.log(JSON.stringify(event));
        this.ShowToast('Error', 'Error ocurred while submitting the record', 'error', 'dismissable');
    }
    
    handleProceed(){
        this.updateDetails('Proceed');
    }
    // To update documentchecklist, task and notification to maker
    updateDetails(actionName){
        this.showSpinner = true;
        updateCaseAndDocumentChecklist({docChecklistRecord : this.documentDetailsWrapper?.docChecklistRecord,
                                        caseId : this.documentDetailsWrapper.caseRecord?.Id,
                                        action : actionName,
                                        comments : this.strComment})
        .then((result)=>{
            this.ShowToast('Success', "Successfully completed "+actionName +" action", 'success', 'dismissable');
            this.showCommentSection = false;
            this.getRecords();
        })
        .catch((error)=>{
            console.log('error',error);
            this.ShowToast('Error', "Error occured while processing the request !!", 'error', 'dismissable');
        })
        .finally(()=>{
            this.showSpinner = false;
        });
    }
    changeComment(event){
        this.strComment = event.target.value;
    }
    // to handle send back save action
    handleSave(event){
        if(!this.strComment){
            this.ShowToast('Error', this.label.SPDC_SendBack_Comments_Validation_Msg, 'error', 'dismissable');
            return;
        }
        this.updateDetails('Send Back');
    }
    // to hide the comment section
    hideCommentSection(){
        this.showCommentSection = false;
    }

    closeAllModals(){
        this.showCommentSection = false;
    }

    reset(){
        this.showWarning = false;
        this.warningMessage = undefined;
        this.error = undefined;
        this.showCPCView = false;
        this.allowCPCActions = false;
        this.readOnlyView = false;
        this.documentDetailsWrapper = null;
        this.strComment = null;
        this.showCommentSection = false;
        this.showRecordDetails = false;
    }
}