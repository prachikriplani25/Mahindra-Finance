import { LightningElement ,api, track, wire} from 'lwc';

//Import apex methods
import updateTask from '@salesforce/apex/DisbursementScreenComponentController.updateTask';
import getPendingCase from '@salesforce/apex/DisbursementScreenComponentController.getPendingCase';
import callClosureAPI from '@salesforce/apex/DisbursementScreenComponentController.callClosureAPI';
import validateDMSIdentifier from '@salesforce/apex/DisbursementScreenComponentController.validateDMSIdentifier';
import callAdditionalValidationsFromLWC from '@salesforce/apex/AdditionalValidationService.callAdditionalValidationsFromLWC';
import getAddOnProductWithDisbursement from '@salesforce/apex/DisbursementScreenComponentController.getAddOnProductWithDisbursement';
import hasBodyFundingDisbursement from '@salesforce/apex/DisbursementScreenComponentController.hasBodyFundingDisbursement';
import logError from '@salesforce/apex/DisbursementScreenComponentController.logError';
//Import Standard methods
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import LightningConfirm from 'lightning/confirm';

//Import UIApi
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import {getRecord, getFieldValue } from "lightning/uiRecordApi";

//Get Loan Application 
import OPPORTUNITY_OBJECT from '@salesforce/schema/Opportunity';

//Get Loan Application field
import CPS_DISBURSEMENT_STATUS from "@salesforce/schema/Opportunity.CPC_Disbursement_Task_Status__c";
import TOTAL_NO_ASSETS from "@salesforce/schema/Opportunity.Total_No_of_Units__c";
import APPLICATION_ID from "@salesforce/schema/Opportunity.Application_Id__c";
import DISBURSEMENT_TO from "@salesforce/schema/Opportunity.Disbursement_To__c";
import PRIMARY_APPLICANT from "@salesforce/schema/Opportunity.Primary_Applicant__c";
import CPS_DISBURSEMENT_SENDBACK from "@salesforce/schema/Opportunity.Disbursement_Details_Send_Back__c";
import CPS_DISBURSEMENT_REMARKS from "@salesforce/schema/Opportunity.Disbursement_Details_CPC_Remarks__c";
import CO_APPLICANT from "@salesforce/schema/Opportunity.Repayment_Account_From__c";
import CPC_PRE_DO_VERIFICATION_TASK_STATUS from "@salesforce/schema/Opportunity.CPC_Pre_DO_Verification_Task_Status__c";
import PRE_DO_VALIDATION_SEND_BACK from "@salesforce/schema/Opportunity.Pre_DO_Validation_Send_Back__c";
import CPC_TVR_TASK_STATUS from "@salesforce/schema/Opportunity.CPC_TVR_Task_Status__c";
import CPC_DISBURSEMENT_TASK_STATUS from "@salesforce/schema/Opportunity.CPC_Disbursement_Task_Status__c";
import SECTOR from '@salesforce/schema/Opportunity.Sector__c';
import CONTRACT_TYPE from '@salesforce/schema/Opportunity.Contract_Type__c';
import Id from "@salesforce/user/Id";

// Import Label 
import NO_PENDING_CASE_MESSAGE from '@salesforce/label/c.CPC_MSG_No_Activity_Error_Message';
import SEND_BACK_COMMENTS_VALIDATION_MSG from '@salesforce/label/c.SPDC_SendBack_Comments_Validation_Msg';
import INCOMPLETE_CASES_ERROR from '@salesforce/label/c.Incomplete_Pre_DO_Cases_Error';
import ADDITIONAL_VALIDATIONS_ERROR from '@salesforce/label/c.Additional_Validations_Error';
import SENDBACK_ADDITIONAL_VALIDATIONS_WARNING from '@salesforce/label/c.Sendback_Additional_Validations_Warning';
import NO_SENDBACK_PROCEED_MSG from '@salesforce/label/c.Disbursement_MSG_Proceed_Error';
import NO_SENDBACK_WITH_OTHER_MSG from '@salesforce/label/c.CPC_MSG_SendBack_Selected_With_Other_Error';
import DISBURSEMENT_BANK_ACC_DETAILS from '@salesforce/label/c.Disbursement_Bank_Account_Details';
import SEND_BACK_COMPLETED from '@salesforce/label/c.Send_Back_Completed';
import SEND_BACK_COMPLETED_MSG from '@salesforce/label/c.Send_Back_Completed_Success_Msg';
import TASK_COMPLETED from '@salesforce/label/c.Task_Completed';
import DISBURSEMENT_SUCCESS_MSG from '@salesforce/label/c.Disbursement_Activity_Completed';
export default class DisbursementScreen extends NavigationMixin(LightningElement) {

    label ={
        NO_PENDING_CASE_MESSAGE
    }
    userId = Id;
    recordId;
    havePendingCases;
    isWrite = false;
    spinner;
    @track sendbackValue = []; 
    @track sendbackremark;
    //bankingDetailFilterCondition = '';
    cpcPreDOTaskStatus;
    cpcTVRTaskStatus;
    preDOValidationSendBack;
    cpcDisbursementTaskStatus;
    validationStatus = 'Not Validated';

    // used to show record details on the cloned page
    @track newPagename;
    @track newPageUrl;
    @track isCompleted=false;
    @track SendBackOption;
    sector;
    contractType;
    addOnProductId;
    @track bankDisrbursementId = {};
    hasBodyFunding = false;
    disableAllButton = false;

    get showValidate(){
        //return this.cpcDisbursementTaskStatus != 'Send Back';
        //return this.sendbackValue.length == 0 || (this.sendbackValue.length == 1 && this.sendbackValue[0] == 'No Send Back') || (this.sendbackValue.length == 1 && this.sendbackValue[0] == 'Validations Failure');
        if(this.disableAllButton == true){
            return true;
        }
        return (this.validationStatus == 'Success' || this.validationStatus == 'Failure');
    }
    
    set showValidate(value){
        this.validationStatus = value;
    }

    get showSendback(){
        //return this.cpcDisbursementTaskStatus != 'Send Back';
        //return this.sendbackValue.length == 0 || (this.sendbackValue.length == 1 && this.sendbackValue[0] == 'No Send Back') || (this.sendbackValue.length == 1 && this.sendbackValue[0] == 'Validations Failure');
        if(this.disableAllButton == true){
            return true;
        }
        return (this.cpcDisbursementTaskStatus == 'Open' && this.sendbackValue.length > 0  && !(this.sendbackValue.length == 1 && this.sendbackValue[0] == 'No Send Back')) || this.validationStatus != 'Success';
    }
    set showSendback(value){
        this._showSendback = value;
    }

    get showProceed(){
        // return this.cpcDisbursementTaskStatus == 'Open';
        //return this.sendbackValue.length == 0 || (this.sendbackValue.length == 1 && this.sendbackValue[0] == 'No Send Back') || (this.sendbackValue.length == 1 && this.sendbackValue[0] == 'Validations Failure');
        if(this.disableAllButton == true){
            return true;
        }
        return (this.cpcDisbursementTaskStatus == 'Open' && (this.sendbackValue.length == 1 && this.sendbackValue[0] == 'No Send Back')) && this.validationStatus != 'Failure'
    }
    set showProceed(value){
        this._showProceed = value;
    }

    get isWriteSendBack(){
        let editSendBackValue = true;
        /* if(this.bankingDetailObjName != 'Disbursement_Banking_Detail__c'){
            this.editSendBackValue = false;
            this.sendbackValue = ['No Send Back'];
        }*/
        return this.isWrite == true && editSendBackValue == true;
    }
    get genericParameter(){
        return this._allParameter;
    }

    get isWriteRemark(){
        return this.isWrite == true && this.showSendback == true;
    }

    get isBankingDetailLoaded(){
        return this.bankDisrbursementId.asset ? true : false;
    }
    get sendbackremark(){
        return this.sendbackremark;
    }
    set sendbackremark(value) {
        this.sendbackremark = value;
    }

    get sendbackValue(){
        return this.sendbackValue;
    }
    
    set sendbackValue(value){
        this._sendbackValue.push(...value);
        
    }
    get isWrite(){
        return isWrite;
    }

    set isWrite(value){
        this._isWrite = value;
    }
    
    //Added by Arvind Srivastava User Story:MT-14090(DN-422)
    get showBodyDisbursementBankDetail(){
        return this.hasBodyFunding && this.bankDisrbursementId.bodyFund;
    }

    get showDisbursementToBody(){
        return this.hasBodyFunding  && this.addOnProductId !='';
    }

    //Banking detail detail
    bankiDetailLabel;
    bankingDetailObjName;
   //bankingDetailRelationName;
    relationshipId;
    showMultiAssetDisbursement = false; //Added by Arvind Srivastava User Story:MT-14090(DN-422)
    // used to show record details on the cloned page
    @track newPagename;
    @track newPageUrl;
    @api set genericParameter(value){
        this._allParameter= value;
        if(Object.prototype.hasOwnProperty.call(this._allParameter, "c__recordId")){
            this.recordId = this._allParameter.c__recordId;
        }
    }

    @wire(getObjectInfo, {objectApiName:OPPORTUNITY_OBJECT})
    objectInfo;
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName:CPS_DISBURSEMENT_SENDBACK})
    wirePickList({ error, data }) {
        if (data) {
            this.SendBackOption = data.values;
        }
        else if (error) {
            console.log(error);
        }
    }
    _getRecordResponse;
    @wire(getRecord, {
        recordId: "$recordId",
        fields: [TOTAL_NO_ASSETS,CPS_DISBURSEMENT_STATUS, APPLICATION_ID, DISBURSEMENT_TO,PRIMARY_APPLICANT,CO_APPLICANT,CPS_DISBURSEMENT_SENDBACK,CPS_DISBURSEMENT_REMARKS,CPC_PRE_DO_VERIFICATION_TASK_STATUS,CPC_TVR_TASK_STATUS,PRE_DO_VALIDATION_SEND_BACK,CPC_DISBURSEMENT_TASK_STATUS,CONTRACT_TYPE,SECTOR]
      })receiveRecord(response) {
        this.spinner = true;
        this._getRecordResponse = response;
        //Added by Arvind Srivastava User Story:MT-14090(DN-422)
        if(response?.data?.fields?.Total_No_of_Units__c?.value > 1){
            this.showMultiAssetDisbursement = true;
        }
        this.getAddOnProudctWithDisbursementForLoan();
        let error = response && response.error;
        let data = response && response.data;
        let sendBackValue = getFieldValue(response.data, CPS_DISBURSEMENT_SENDBACK);
        let disbursementTo = getFieldValue(response.data, DISBURSEMENT_TO);
        this.newPagename="Loan Application - " + getFieldValue(response.data, APPLICATION_ID);
        this.newPageUrl = "/" + this.recordId;
        this.isCompleted = getFieldValue(response.data, CPS_DISBURSEMENT_STATUS) !== 'Completed';
        this.sendbackValue = sendBackValue ? sendBackValue.split(";") : [];
        this.sendbackremark = getFieldValue(response.data, CPS_DISBURSEMENT_REMARKS);
        this.bankingDetailObjName =  'Disbursement_Banking_Detail__c';
        this.bankiDetailLabel = DISBURSEMENT_BANK_ACC_DETAILS;
        this.cpcPreDOTaskStatus = getFieldValue(response.data,CPC_PRE_DO_VERIFICATION_TASK_STATUS);
        this.cpcTVRTaskStatus = getFieldValue(response.data,CPC_TVR_TASK_STATUS);
        this.preDOValidationSendBack = getFieldValue(response.data,PRE_DO_VALIDATION_SEND_BACK);
        this.cpcDisbursementTaskStatus = getFieldValue(response.data,CPC_DISBURSEMENT_TASK_STATUS);
        //this.bankingDetailRelationName =  'Loan__c';
        //this.bankingDetailFilterCondition =   'Is_Active__c= true';
        this.relationshipId = this.recordId;
        this.sector = getFieldValue(response.data,SECTOR);
        this.contractType = getFieldValue(response.data,CONTRACT_TYPE);
        console.log('Sector->>>',this.sector);
        console.log('Contract Type ->>> : ',this.contractType);
        this.pendingCases().finally(() => { this.spinner = false; });

    }

    async getAddOnProudctWithDisbursementForLoan(){
        if(this.recordId){
            try {
                const [addOnResult, bodyFunding] = await Promise.all([
                    getAddOnProductWithDisbursement({loanId : this.recordId}),
                    hasBodyFundingDisbursement({loanId : this.recordId})
                ]);
                let data = JSON.parse(JSON.stringify(addOnResult));
                this.addOnProductId = data.addOnProducts && data.addOnProducts.length > 0 ? data.addOnProducts[0].Id : '';
                if(data.bankingDisbursements && data.bankingDisbursements.length > 0){
                    data.bankingDisbursements.forEach(disbursment => {
                        if(disbursment.Add_On_Product__c && disbursment.Add_On_Product__c == this.addOnProductId){
                            this.bankDisrbursementId.bodyFund = disbursment.Id;
                        } else {
                            this.bankDisrbursementId.asset = disbursment.Id;
                        }
                    });
                }
                this.hasBodyFunding = bodyFunding;
            } catch(error) {
                let errorMessage = error.body ? error.body.message : error.message;
                this.showToast('Error', errorMessage, 'error', 'dismissable');
                logError({ message: errorMessage, stackTrace: error.body?.stackTrace || error.stack, parentRecordId: this.recordId });
            }
        }
    }


    pendingCases() {
        if(this.recordId){
            return getPendingCase({loanId: this.recordId})
            .then(data => {
                if(data){
                    this.havePendingCases = true;
                    if(data[0].OwnerId != this.userId ){
                        this.isCompleted = false;
                    }else {
                        this.isWrite = true;
                    }
                }else{
                    this.havePendingCases = false;
                    this.isWrite = false;
                }
            })
        }
        return Promise.resolve();
    }
    
    toggleSection(event) {
        let buttonid = event.currentTarget.dataset.buttonid;
        let currentsection = this.template.querySelector('[data-id="' + buttonid + '"]');
        if (currentsection.className.search('slds-is-open') == -1) {
            currentsection.className = 'slds-section slds-is-open';
        } else {
            currentsection.className = 'slds-section slds-is-close';
        }
    }

    handleSelectAll(event) {
        this.sendbackValue = event.target.value? event.target.value : [];
    }
    handleRemarks(ev){
        this.sendbackremark = ev.target.value;
    }

    async handleValidation() {
        try{
                console.log('### 306');
            this.spinner = true;
            await this.pendingCases();
            if(!this.havePendingCases || !this.isCompleted){
                this.spinner = false;
                this.showToast('Validation Error', NO_PENDING_CASE_MESSAGE,'Error');
                console.log('### 311');
            }else{
                console.log('### 314');
                    if(this.sendbackValue && this.sendbackValue.length >  0){
                    var substringFailed = "Validations Failed";
                    var substringDisabled = "Turned Off";
                    const isValidationError = await callAdditionalValidationsFromLWC({loanId: this.recordId});
                    console.log('### isValidationError: ',isValidationError);
                    if(isValidationError.indexOf(substringFailed) !== -1){
                            this.sendbackValue.pop('No Send Back');
                            this.sendbackValue.push('Validations Failure');
                            this.isWrite = true;
                            this.showSendback = true;
                            this.sendbackremark = isValidationError;
                            this.showValidate = 'Failure';
                        this.spinner = false;
                        console.log('this.sendbackValue: ',this.sendbackValue);
                        console.log('this.sendbackremark: ',this.sendbackremark);
                        this.showToast('Disbursement Proceed Error',ADDITIONAL_VALIDATIONS_ERROR,'Error');
                    } else{
                        this.showValidate = 'Success';
                        this.spinner = false;
                        this.showToast('Validation Successful', 'Validation Successful','Success');
                    }
                } else {
                console.log('### 336');
                    this.showToast('Disbursement Proceed Error', NO_SENDBACK_PROCEED_MSG ,'Error');
                }
            }
            

        }catch(error){
            this.spinner = false;
            let errorMessage = error.body ? error.body.message : error.message;
            this.showToast('Error', errorMessage, 'error', 'dismissable');
            logError({ message: errorMessage, stackTrace: error.body?.stackTrace || error.stack, parentRecordId: this.recordId });
        }
    }

    async handleConfirmClick() {
        try{
            this.spinner = true;
            await this.pendingCases();
            if(!this.havePendingCases || !this.isCompleted){
                this.spinner = false;
                this.showToast('Disbursement Proceed Error', NO_PENDING_CASE_MESSAGE,'Error');
            }else{    
                if(this.sendbackValue && this.sendbackValue.length >  0){
                        const result = await LightningConfirm.open({
                            message: 'Are you sure you want to mark this activity complete.',
                            variant: 'header',
                            label: 'Complete Disbursement Activity',
                            theme:'warning'
                            // setting theme would have no effect
                        });
                        //Confirm has been closed
                        //result is true if OK was clicked
                        //and false if cancel was clicked
                        if (result) {

                            if(this.cpcPreDOTaskStatus == 'Open' || (this.cpcTVRTaskStatus !== null && this.cpcTVRTaskStatus == 'Open')){
                                this.spinner = false;
                                this.showToast('Incomplete Pre-DO Tasks', INCOMPLETE_CASES_ERROR ,'Error');
                            }else{
                                this.callQueuebleClass();
                            }

                        } else {
                            this.spinner = false;
                        }
                    } else {
                        this.spinner = false;
                        this.showToast('Disbursement Proceed Error', NO_SENDBACK_PROCEED_MSG ,'Error');
                    }
                }
        }catch(error){
            this.spinner = false;
            let errorMessage = error.body ? error.body.message : error.message;
            this.showToast('Error', errorMessage, 'error', 'dismissable');
            logError({ message: errorMessage, stackTrace: error.body?.stackTrace || error.stack, parentRecordId: this.recordId });
        }
       
    }

    async handleDisbursementSendback(){
        try{
            this.spinner = true;
            await this.pendingCases();
            if(!this.havePendingCases || !this.isCompleted){
                this.spinner = false;
                this.showToast('Disbursement Sendback Error', NO_PENDING_CASE_MESSAGE,'Error');
            }else{
                if(this.sendbackValue.length > 0 && this.sendbackremark){
                    let nosendback = false;
                    if(this.sendbackValue?.includes('No Send Back')){
                        nosendback = true;
                    }
                    /*this.sendbackValue.forEach(row=>{
                        nosendback = row =='No Send Back';
                    }); 
                    */
                    if(nosendback === true){
                        this.spinner = false;
                        this.showToast('Disbursement Sendback Error',NO_SENDBACK_WITH_OTHER_MSG,'Error');
                    }  else {
                        this.spinner = false;
                        this.handleSendbackClick();
                    }
                } else {
                    this.spinner = false;
                    this.showToast('Disbursement Sendback Error',SEND_BACK_COMMENTS_VALIDATION_MSG,'Error');
                }
            }
        }catch(error){
            let errorMessage = error.body ? error.body.message : error.message;
            this.showToast('Error', errorMessage, 'error', 'dismissable');
            logError({ message: errorMessage, stackTrace: error.body?.stackTrace || error.stack, parentRecordId: this.recordId });
        }
       
    }
    async handleSendbackClick() {
        const result = await LightningConfirm.open({
            message: 'Are you sure you want to sendback?',
            variant: 'header',
            label: 'Sendback Disbursement Activity',
            theme:'warning'
            // setting theme would have no effect
        });
        if (result) {
                
            if(this.cpcPreDOTaskStatus == 'Open' || (this.cpcTVRTaskStatus !== null && this.cpcTVRTaskStatus == 'Open')){
                this.showToast('Incomplete Pre-DO Tasks', INCOMPLETE_CASES_ERROR ,'Error');
            }else{
                this.callQueuebleClassSendback();
            }
           
        }
    }

    updateDisbursementTask(status, toastTitle, toastMessage) {
        this.spinner = true;
        updateTask({loanId: this.recordId,status: status, sendbackRemark:this.sendbackremark, sendbackValue:this.sendbackValue.join(';')}) 
            .then((data) => {
                refreshApex(this._getRecordResponse);
                this.showToast( toastTitle, toastMessage,'success');
                this.loanAppPage();
            })
            .catch((error) => {
                let errorMessage = error.body ? error.body.message : error.message;
                this.showToast('Error', errorMessage, 'error', 'dismissable');
            })
            .finally(()=>{
                this.spinner=false;
            })
    }

    loanAppPage() {
        // Redirect to the new page
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                actionName: 'view',
            },
        });
    }
    
    showToast(toastTitle, toastMessage, toastVariant) {
        const event = new ShowToastEvent({
            title: toastTitle,
            message: toastMessage,
            variant: toastVariant,
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    } 

    showToast(toastTitle, toastMessage, toastVariant, mode) {
        const event = new ShowToastEvent({
            title: toastTitle,
            message: toastMessage,
            variant: toastVariant,
            mode: mode
        });
        this.dispatchEvent(event);
    } 

    async callQueuebleClass() {
        try{
            // var substringFailed = "Validations Failed";
            // var substringDisabled = "Turned Off";
            // this.spinner = true;
            // const isValidationError = await callAdditionalValidationsFromLWC({loanId: this.recordId});
            // if(isValidationError.indexOf(substringFailed) !== -1){
            //        this.sendbackValue.pop('No Send Back');
            //        this.sendbackValue.push('Validations Failure');
            //        this.isWrite = true;
            //        this.showSendback = true;
            //        this.sendbackremark = isValidationError;
            //     this.spinner = false;
            //     this.showToast('Disbursement Proceed Error',ADDITIONAL_VALIDATIONS_ERROR,'Error');
            // }else if(isValidationError.indexOf(substringDisabled) !== -1){
            //     // this.showToast('Disbursement Proceed Error',isValidationError,'Error');
            //     this.updateDisbursementTask('Completed', TASK_COMPLETED, DISBURSEMENT_SUCCESS_MSG);
            // }else{
            //     this.updateDisbursementTask('Completed', TASK_COMPLETED, DISBURSEMENT_SUCCESS_MSG);
            // }
            this.spinner = true;
            var closureResponse = await callClosureAPI({loanApplicationId: this.recordId});
            if(closureResponse.isSuccess == true){
                var dmsValidationAPI = await validateDMSIdentifier({loanApplicationId: this.recordId});{
                    if(dmsValidationAPI.isSuccess == false){
                        this.spinner = false;
                        this.disableAllButton = true;
                        this.showToast('Disbursement Proceed Error',dmsValidationAPI.message,'Error', 'sticky');
                    } else{
                        this.spinner = false;
                        this.updateDisbursementTask('Completed', TASK_COMPLETED, DISBURSEMENT_SUCCESS_MSG);
                    }
                }
            } else{
                this.spinner = false;
                if(this.sendbackValue.includes('No Send Back') == true){
                    this.sendbackValue.pop('No Send Back');
                }
                if(this.sendbackValue.includes('Validations Failure') == false){
                    this.sendbackValue.push('Validations Failure');
                }
                this.sendbackremark = this.sendbackremark != null ? this.sendbackremark + '. ' +closureResponse.message : closureResponse.message;
                this.showToast('Disbursement Proceed Error',closureResponse.message,'Error');
            }


        }catch(error){
            let errorMessage = error.body ? error.body.message : error.message;
            this.showToast('Error', errorMessage, 'error', 'dismissable');
            logError({ message: errorMessage, stackTrace: error.body?.stackTrace || error.stack, parentRecordId: this.recordId });
        }
        
    } 

    async callQueuebleClassSendback() {
        try{
            var substringFailed = "Validations Failed";
            this.spinner = true;
            const isValidationError = await callAdditionalValidationsFromLWC({loanId: this.recordId});
            if(isValidationError.indexOf(substringFailed) !== -1){
                if(this.sendbackValue.includes('Validations Failure') == false){
                    this.sendbackValue.push('Validations Failure');
                }
                //this.isWrite = true;
                //this.showSendback = true;
                this.sendbackremark = this.sendbackremark + '. ' +isValidationError;
                this.spinner = false;
                this.showToast('Sendback Warning!!',SENDBACK_ADDITIONAL_VALIDATIONS_WARNING + ' : ' + isValidationError,'Warning', 'sticky');
            }
            this.updateDisbursementTask('Send Back', SEND_BACK_COMPLETED, SEND_BACK_COMPLETED_MSG);
            this.showSendback = false;
        }catch(error){
            this.spinner = false;
            let errorMessage = error.body ? error.body.message : error.message;
            this.showToast('Error', errorMessage, 'error', 'dismissable');
            logError({ message: errorMessage, stackTrace: error.body?.stackTrace || error.stack, parentRecordId: this.recordId });
        }
    }
}