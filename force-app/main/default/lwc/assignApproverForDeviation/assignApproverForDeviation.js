import {
    LightningElement,
    track,
    api
    } from 'lwc';
    import {
    CloseActionScreenEvent
    } from 'lightning/actions';
    import getLoanRecord from '@salesforce/apex/ShowApprovalAccordingToUserLevel.getLoanRecord';
    import getApprovalData from '@salesforce/apex/ShowApprovalAccordingToUserLevel.getApprovalData';
    
    //import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
    import {
    FlowNavigationNextEvent,
    } from 'lightning/flowSupport';
    import {
    loadStyle
    } from "lightning/platformResourceLoader";
    import modal from "@salesforce/resourceUrl/deviationcss";
    
    import {
    updateRecord
    } from 'lightning/uiRecordApi';
    
    
    import OPPORTUNITYID_FIELD from '@salesforce/schema/Opportunity.Id';
    import CREDIT_APPROVAL_STATUS_FIELD from '@salesforce/schema/Opportunity.Credit_Approval_Status__c';
    import CREDIT_APPROVER_FIELD from '@salesforce/schema/Opportunity.Credit_Approver__c';
    import REQUESTED_AIR_HEADER from '@salesforce/label/c.LWC_Deviation_Header_RequestedAIR';
    import APPROVED_AMOUNT_HEADER from '@salesforce/label/c.LWC_Deviation_Header_ApprovedAmount';
    import CONFIRM_BUTTON from '@salesforce/label/c.LWC_Deviation_Btn_Confirm';
    
    
    /*const columns = [
    { label: 'Parameters', fieldName: 'parameter', editable: false },
    { label: 'Offered', fieldName: 'offered', editable: false },
    { label: 'Requested', fieldName: 'requested', editable: false },
    { label: 'Change to', fieldName: 'Name', editable: true }
    ];*/
    
    
    export default class assignApproverForDeviation extends LightningElement {
    @track data = [];
    @track draftValues = [];
    @api recordId;
    showModal = false;
    @api approvalHeader = false;
    @api objectApiName;
    errorMsgForUI = '';
    showSpinner = true;
    strLocation = '';
    requestedAIR = '';
    strSubLocation = '';
    strUserLevel = '';
    showError=false;
    strLoanId = '';
    strRecordId = '';
    strApproverName = '';
    strApproverId = '';
    @track lstUser = [];
    @api isForward=false;
    boolDelegation=false;
    @track lstUserDelegation=[];
    @api isReturn=false;
    strComment='';
    showComment=false;
    strStagename='';
    boolShowAmount=false;
    strDelegationForName='';
    strAmountOfDelegation=0;
    objDelegationUserId='';
    approvals;
     label = {
        REQUESTED_AIR_HEADER,
        APPROVED_AMOUNT_HEADER,
        CONFIRM_BUTTON
     };
    /* 
    To Change the comment
    */
    changeComment(event){
        this.strComment=event.target.value;
    }
    /* 
    To get Deviation Record which is submitted for apporval
    */ 
    /*get columns() {
    return [
    { label: 'Parameters', fieldName: 'parameter', editable: false },
    { label: 'Offered', fieldName: 'offered', editable: false },
    { label: 'Requested', fieldName: 'requested', editable: false },
    { label: 'Change to', fieldName: 'Name', editable: true }
    ];
    }*/
    
    getDeviationRecordDetails(){
    
    
    getApprovalData({
            strRecordId: this.recordId
    }) 
    .then(data => {
    
        // Prepare the data for the datatable
        this.data = [
        { id: '1', parameter: 'Tenure', offered: data.Offered_Tenure__c, requested: data.Requested_Tenure__c, Name: data.Approved_Tenure__c },
        { id: '2', parameter: 'LTV', offered: data.Offered_LTV__c, requested: data.Requested_LTV__c, Name: data.Approved_LTV__c },
        { id: '3', parameter: 'AIR', offered: data.Offered_Annual_Interest_Rate__c, requested: data.Requested_Annual_Interest_Rate__c, Name: data.Approved_Annual_Interest_Rate__c },
        { id: '4', parameter: 'Processing Charges', offered: data.Offered_Processing_Charges__c, requested: data.Requested_Processing_Charges__c, Name: data.Approved_Processing_Charges__c }
        ];
    
    })
    if(this.objectApiName==='Opportunity'){
            getLoanRecord({
                strRecordId: this.recordId,
                strObjectName :this.objectApiName,
                isForward : true,
                isReturn : this.isReturn
                
            })
            .then(result => {
                const objParsedResult = JSON.parse(result);
                if (result) {
                    if(objParsedResult.strStageName==='Sanction' ){
    
                    this.strStagename=objParsedResult.strStageName;
                    this.strUserLevel = objParsedResult.levelOfApprovalValue;
                    this.strLocation = objParsedResult.strLocation;
                    this.strSubLocation = objParsedResult.strSubLocation;
                    this.strRecordId = objParsedResult.strNewRecodId;
                    this.strApproverName = objParsedResult.strApprovedName;
                    this.strApproverId = objParsedResult.strApproverId;
                 
                    this.boolShowAmount=objParsedResult.boolSenpSEP;
                    this.requestedAIR = objParsedResult.requestedAIR;
                   
                    for(var i=0;i<this.lstUser.length;i++){
                     /*   if(this.lstUser[i].strAmount!=null && this.lstUser[i].strAmount!='' && this.lstUser[i].strAmount!=undefined){
                            var val = Math.abs(this.lstUser[i].strAmount);
                            console.log('val'+val);
                            if (val >= 10000000) {
                                val = (val / 10000000).toFixed(2) + ' Cr';
                            } else if (val >= 100000) {
                                val = (val / 100000).toFixed(2) + ' Lac';
                            }
                            console.log('val after'+val);
                            if( this.lstUser[i].strAmount==='CC'){
                                this.lstUser[i].strAmount='CC';
                            }else{
                                this.lstUser[i].strAmount=val;
                            }
                            
                        }
                        if(this.lstUser[i].boolDelegation && this.lstUser[i].lstdelegation !==undefined
                        && this.lstUser[i].lstdelegation.length>0){
                            for(  var j=0;j< this.lstUser[i].lstdelegation.length;j++ ){
                            if(this.lstUser[i].lstdelegation[j].strAmount!==null && this.lstUser[i].lstdelegation[j].strAmount!=='' 
                            && this.lstUser[i].lstdelegation[j].strAmount!==undefined){
                                    var valdel = Math.abs(this.lstUser[i].lstdelegation[j].strAmount);
                        
                            if (valdel >= 10000000) {
                                valdel = (valdel / 10000000).toFixed(2) + ' Cr';
                            } else if (valdel >= 100000) {
                                valdel = (valdel / 100000).toFixed(2) + ' Lac';
                            }
                          
                            if( this.lstUser[i].lstdelegation[j].strAmount==='CC'){
                                this.lstUser[i].lstdelegation[j].strAmount='CC';
                            }else{
                                this.lstUser[i].lstdelegation[j].strAmount=valdel;
                            }
                            }
                        }*/
                        }
                        
                                                }
                    if(this.isForward || this.isReturn ){
                        this.showComment=true;
                    }
                        if(this.isForward){
                        this.showComment=true;
                        this.approvalHeader = true;
                    }
    
                  /*  if ( this.strUserLevel !==null && this.strUserLevel!==''  && (this.lstUser === null || this.lstUser === undefined || this.lstUser.length === 0)) {
                        this.showError = true;
                        this.errorMsgForUI = 'You dont have the user for this search';
                    }
                }else{
                    this.showError = true;
                    this.errorMsgForUI = 'Assign approver for Credit Approval and RFD Credit Approval is only applicable on RFD Credit and Manual Underwriting stages.';
                }*/
                 
                    this.showModal = true;
                  
                    this.showSpinner = false;
                }
            })
            .catch(error => {
                console.log('-------------' + error);
    
            })
        }
        
    }
    connectedCallback() {
        loadStyle(this, modal);
      
        setTimeout(() => {
            this.getDeviationRecordDetails();
        }, 100);
      
    }
    onClickOfBack(){
        this.boolDelegation=false;
        this.showModal=true;
        this.lstUserDelegation=[];
        this.strDelegationForName='';
        this.strAmountOfDelegation='';
        this.objDelegationUserId='';
    }
    /* 
    To Open the Comment Section
    */
    async handleButtonSelect(event) {
        var selectedApproverId = event.target.value;
        var boolDelegationAvailable=false;
        this.strApproverId = selectedApproverId;
        this.showError=false;
        this.errorMsgForUI='';
        this.lstUserDelegation=[];
        this.strDelegationForName='';
        this.strDelegationAmount='';
        
            
      /*  for(var i=0;i<this.lstUser.length;i++){
        if(this.lstUser[i].strId===selectedApproverId && this.lstUser[i].boolDelegation){
        console.log('this.lstUser[i].lstdelegation'+this.lstUser[i].lstdelegation);
        console.log('this.lstUser[i].boolDelegation'+this.lstUser[i].boolDelegation);
        this.boolDelegation=true;
        this.lstUserDelegation=this.lstUser[i].lstdelegation;      
        boolDelegationAvailable=true;
        this.strDelegationForName=this.lstUser[i].strName;
        console.log('this.lstUser[i].lstdelegation'+this.lstUser[i].strAmountOfDelegation);
        console.log('this.lstUser[i].objDelegationUserId d'+this.lstUser[i].objDelegationUserId);
        this.strAmountOfDelegation=this.lstUser[i].strAmountOfDelegation;
        this.objDelegationUserId=this.lstUser[i].strId;
        }
        
    
        }*/
        if(boolDelegationAvailable){
        this.showModal=false;
        this.boolDelegation=true;
          //  return;
        }else{
            this.strDelegationForName='';
            this.boolDelegation=false;
            this.showModal=true;
        }
        
        console.log('handleButtonSelect::');
        if(this.isForward || this.isReturn ){
            this.showSpinner = true;
          //  var selectedApproverId = event.target.value;
          
        }else{
            this.saveRecord();
        }
        
    }
    /* 
    To Assign the approver to the deviation Record
    */
    async saveRecord() {
        console.log('saveRecord') 
        this.showSpinner = true;
        let fields = {};
      
        if(this.objectApiName==='Opportunity'){
            if(this.strStagename==='Sanction' ){
                fields[OPPORTUNITYID_FIELD.fieldApiName] = this.strRecordId;
                fields[CREDIT_APPROVAL_STATUS_FIELD.fieldApiName] = 'Assigned';
                fields[CREDIT_APPROVER_FIELD.fieldApiName] = this.strApproverId;
                console.log('his.strAmountOfDelegation'+this.strAmountOfDelegation);
                console.log('his.this.objDelegationUserId'+this.objDelegationUserId) 
            }
        }
        
        const recordInput = {
            fields
        };
        updateRecord(recordInput)
            .then(result => {
                // this.dispatchEvent(new CloseActionScreenEvent());
              console.log('result::'+ JSON.stringify(result));
                this.showSpinner = false;
                if(this.objectApiName==='Opportunity'){
                const navigateNextEvent = new FlowNavigationNextEvent();
                this.dispatchEvent(navigateNextEvent);
                }else{
                    this.dispatchEvent(new CloseActionScreenEvent());
                }
            })
            .catch(error => {
                console.log('error::'+ JSON.stringify(error))
                this.showError = true;
                if(error?.body?.output?.fieldErrors){
                    if( error.body.output.fieldErrors.Credit_Approval_Status__c?.length > 0 &&
                        error.body.output.fieldErrors.Credit_Approval_Status__c[0]){
                            this.errorMsgForUI =  error.body.output.fieldErrors.Credit_Approval_Status__c[0].message;
                    }
                    if( error.body.output.fieldErrors.Credit_Approver__c?.length > 0 &&
                        error.body.output.fieldErrors.Credit_Approver__c[0]){
                         this.errorMsgForUI +=  error.body.output.fieldErrors.Credit_Approver__c[0].message;
                    }
                    if( error.body.output.fieldErrors.RFD_Credit_Approver__c?.length > 0 &&
                        error.body.output.fieldErrors.RFD_Credit_Approver__c[0]){
                        this.errorMsgForUI =  error.body.output.fieldErrors.RFD_Credit_Approver__c[0].message;
                    }
                    if( error.body.output.fieldErrors.RFD_Credit_Approval_Status__c?.length > 0 &&
                         error.body.output.fieldErrors.RFD_Credit_Approval_Status__c[0]
                        ){
                        this.errorMsgForUI =  error.body.output.fieldErrors.RFD_Credit_Approval_Status__c[0].message;
                    }
                    if( error.body.output.fieldErrors.Approver__c?.length > 0 &&
                         error.body.output.fieldErrors.Approver__c[0]){
                         this.errorMsgForUI =  error.body.output.fieldErrors.Approver__c[0].message;
                    }
                  
                    }
                    
    
                if(error?.body?.output?.errors.length > 0 && error?.body?.output?.errors[0]){
                        this.errorMsgForUI = error.body.output.errors[0].message;
                }
                
                this.showSpinner = false;
            });
    }
    /* 
    To Close the Modal
    */
    closePopup() {
        this.showModal = false;
        this.approvalHeader = false;
            // Creates the event with the data.
            const selectedEvent = new CustomEvent("closeforwardmodal", {
            detail: false
            });
        
            // Dispatches the event.
            this.dispatchEvent(selectedEvent); 
        this.dispatchEvent(new CloseActionScreenEvent());
    }
    
    
    }