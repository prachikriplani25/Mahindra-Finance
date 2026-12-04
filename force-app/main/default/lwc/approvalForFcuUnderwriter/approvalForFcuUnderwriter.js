import { LightningElement ,api,track,wire} from 'lwc';
//Apex Calls
import referralApproval from '@salesforce/apex/FCUApprovalHandler.referralApproval';
import approveTheRecord from '@salesforce/apex/FCUApprovalHandler.approveTheRecord';
import saveRejectData from '@salesforce/apex/FCUApprovalHandler.saveRejectData';
import createCommentsForApprovalOfLoan from '@salesforce/apex/FCUApprovalHandler.createCommentsForApprovalOfLoan';
//System features/Api
import { reduceErrors } from 'c/utils';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo, getPicklistValues,getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
//fields and objects
import OPPORTUNITY_OBJECT from '@salesforce/schema/Opportunity';
import BUSINESS_UNIT_NAME from '@salesforce/schema/Opportunity.New_Business_Unit_Name__c';
//Labels
import BUSINESS_UNIT_MANDATORY from '@salesforce/label/c.BUSINESS_UNIT_MANDATORY';
import CHANGE_OF_BUSINESS_UNIT from '@salesforce/label/c.CHANGE_OF_BUSINESS_UNIT';
import REJECT_REASON_SAVED from '@salesforce/label/c.REJECT_REASON_SAVED';
import USER_ID from '@salesforce/user/Id';
import APPROVE_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Approve';
import REFER_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Refer';
import SENDBACK_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_SendBack';
import REJECT_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Reject';
import COMMENT_HEADER from '@salesforce/label/c.LWC_Approval_Header_Comment';
import CANCEL_BUTTON from '@salesforce/label/c.LWC_Cancel_Button';
import SUBMIT_BUTTON from '@salesforce/label/c.LWC_Submit_Button';
import REJECT_REASON_LABEL from '@salesforce/label/c.REJECT_REASON_LABEL';
import BUSINESS_UNIT_LABEL from '@salesforce/label/c.BUSINESS_UNIT_LABEL';
import ADD_REFERRAL_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Add_Referral';
import FCU_UNDERWRITER_REJECT_REASONS from '@salesforce/label/c.FCUUnderwriterRejectedReasons'; 
import FCU_APPROVER_ERROR from '@salesforce/label/c.FCU_Error_message_if_current_user_is_next_approver';
import FCU_REJECT_REASONS from '@salesforce/label/c.FCURejectedReasons'; 
export default class ApprovalForFcuUnderwriter extends LightningElement {

    @api recordId;
    @api objectApiName;
    @api approvalId;
    @api approvalRecordData;
    @api approvalWrapperData;
    ApprovalRecord = [];
    @track pendingApprovalRecord;
    @track strApprovalType;
    @track blnIsFCUUnderwriterApproval = false;
    @track blnShowRejectBtn = true;
    @track blnShowSendBackBtn = true;
    @track blnShowApproveBtn = true;
    @track blnShowReferBtn = true;
    @track blnShowFCUSendBackBtn = false;
    @track isRefer = false;
    @track showFlow =false;
    UWApprove = false;
    isApprove = false;
    finalApproval = false;
    nextApproverId;
    disableNextApprover = false;
    businessUnit = false;
    usrLvl = 'L1';
    showComment = false;
    boolReject = false;
    displayFields = {};
    rejectReasonValue;
    businessUnitValue;
    blnCurrentUserIsApprover = false;
    blnIsFCUApproval = false;
    referredUserId;
    userId;
    showRefralComment = false;
    strComment = '';
    showSpinner = false;
    strActualUserName = '';
    strDeviationRecordId='';
    strDeviationName='';
    strObjectType ='';
    LoanAmount='';
    isReturnZero = false;
    showTable = false;
    showFCUTable = false;
    showButtons = false;
    @track displayMessage;
    @track fcuRecordTypeId;
    defaultRecordTypeId;
    rejectReasons = [];
    objectInfo =[];
    label = {
        APPROVE_BUTTON,
        REFER_BUTTON,
        SENDBACK_BUTTON,
        REJECT_BUTTON,
        COMMENT_HEADER,
        BUSINESS_UNIT_LABEL,
        SUBMIT_BUTTON,
        REJECT_REASON_LABEL,
        CANCEL_BUTTON,
        ADD_REFERRAL_BUTTON

    }
    TypePicklistValues;
    flowApiName ='FCU_Recall_Approval_Process';
    flowParams =[];
    fcuRejectedReasons =[];
    

    handleFCU(){
        this.blnIsFCUApproval = true;
        this.blnShowFCUSendBackBtn = true;
        this.blnShowSendBackBtn = false;
        this.showFCUTable = true;
    }
    handleOneAppUnderwriter(){
        this.blnIsFCUUnderwriterApproval = true;
        this.blnCurrentUserIsApprover?this.showTable =true:this.showTable =false;
    }
//ConnectedCallback
    connectedCallback(){
        this.fcuRejectedReasons =FCU_REJECT_REASONS.split(',');
        if(this.approvalWrapperData.lstApprovelLevelWrapper){
            this.ApprovalRecord = this.approvalWrapperData.lstApprovelLevelWrapper[0];
                    if(this.ApprovalRecord.recIdForApprover === USER_ID){
                    this.blnCurrentUserIsApprover = true;
                    console.log(this.blnCurrentUserIsApprover);
                    }
        }
       
        if(this.approvalRecordData){
            this.strApprovalType = this.approvalRecordData.Type__c ;
            //this is for OneApp underwriter approval
            
            if(this.strApprovalType === 'OneApp Underwriting'){
                this.handleOneAppUnderwriter();
            }
            //this is for FCU Approval
            if(this.strApprovalType === 'FCU'){
               this.handleFCU();
            }
            
            if(this.approvalRecordData.Approval_Status__c === 'Refer'){
                this.showButtons = false;
                if (this.approvalRecordData.Referred_To__c === USER_ID) {
                    this.showRefralComment = true;
                    this.showTable = true; // for unDerwriter
                }else{
                    this.showTable = false;// for unDerwriter
                }
            }else{
                this.showButtons = true;
            }   
        }

    }
    @wire(getObjectInfo, { objectApiName: OPPORTUNITY_OBJECT })
    wiredObjectInfo({error,data}){
        if(data){
            this.objectInfo =data;
            this.defaultRecordTypeId =data.defaultRecordTypeId;
            const objArray  = this.objectInfo.recordTypeInfos;
        for (const i in objArray){
            if(objArray[i].name ==="OneApp"){   
            this.fcuRecordTypeId = objArray[i].recordTypeId;
            }
        }
        }
        else if(error){
            console.log('error : ',error);
        }
    };
    @wire(getPicklistValuesByRecordType, { recordTypeId: "$fcuRecordTypeId", objectApiName: OPPORTUNITY_OBJECT })
    wiredRejectedReasons({error, data}){
        if(data){
            this.TypePicklistValues =data.picklistFieldValues.Withdraw_Rejection_Reason__c.values;
            const underWritterValues =FCU_UNDERWRITER_REJECT_REASONS.split(',');
            const filteredArray = this.TypePicklistValues.filter(obj => underWritterValues.includes(obj.value));
            filteredArray.sort((a, b) => a.value.localeCompare(b.value));
            this.rejectReasons =filteredArray;
            //reject reasons for FCU
            if(this.strApprovalType == 'FCU'){
                const rejectReasonFCU =this.fcuRejectedReasons.map(option=>{
                    return {
                        label: option,
                        value: option
                    };
                });
                this.rejectReasons =[...rejectReasonFCU];
            }
        }
        else if(error){
            console.log('error : ',error);
        }
    }
    
    @wire(getPicklistValues, { recordTypeId: '$defaultRecordTypeId', fieldApiName: BUSINESS_UNIT_NAME })
    BusinessUnitValues

    // FCUApprovalHandler.getFieldsToDisplayForApproval no longer exists in Apex (removed from the class), so the
    // wire failed at runtime and blocked every deploy of this component. displayFields stays empty, as it already
    // was at runtime. Restore the wire here once the Apex method is added back.

    handleRefer(event) {
        // Your logic for Refer button
        this.showComment = true;
        this.strApprovalType = 'Refer';
        this.displayMessage = 'Referal';
        console.log(this.strApprovalType);

    }

    handleApprove(event) {
        // Your logic for Approve button
        this.isApprove = true;
        this.UWApprove = true;
        this.showComment = true;
        this.showSpinner = true;  
        var recId = event.target.name;
        this.strApprovalType = 'Approve';
        this.displayMessage = 'Approval';
        console.log(this.strApprovalType);
        this.createWrapper(recId);
    }

    handleSendBack(event) {
        // Your logic for Send Back button
        this.showComment = true;
        this.showSpinner = true;  
        this.isReturnZero = true;
        var recId = event.target.name;
        this.strApprovalType = 'Send Back';
        this.displayMessage = 'Send Back';
        console.log(this.strApprovalType);
        this.createWrapper(recId);
    }

    handleReject(event) {
        // Your logic for Reject button
        this.showComment = true;
        this.boolReject = true;
        this.showSpinner = true;  
        var recId = event.target.name;
        this.strApprovalType = 'Reject';
        this.displayMessage = 'Rejection';
        console.log(this.strApprovalType);
        this.createWrapper(recId);
        
    }

    createWrapper(recId){
        if (this.ApprovalRecord.recIdForObject === recId) {
            this.strActualUserName = this.ApprovalRecord.strApproverName;
            this.strDeviationRecordId = recId;
            this.strDeviationName = this.ApprovalRecord.strNameForObject;
            this.strObjectType = this.ApprovalRecord.strObjectName;
            this.LoanAmount = this.ApprovalRecord.LoanAmount;

        }
        this.showSpinner = false;
    }
    // this method works on click of submit button.
    submitForApproval(event){
        if (!this.isSubmited) {
            this.isSubmited = true;
            let blnErrNextApprover = false;
            let blnErrorComments = false;
            let blnErrorBusiness = false;
            if (this.strComment === null || this.strComment === undefined || this.strComment === '') {
                this.strComment = '';
            }
            

            if (this.strApprovalType === 'Reject') {
                if(this.rejectReasonValue ==='' || this.rejectReasonValue ===undefined){
                    blnErrorComments = true;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: 'Rejected reason is mandatory.',
                            variant: 'error'
                        })
                    );
                    this.isSubmited = false;
                }
                if (this.rejectReasonValue === CHANGE_OF_BUSINESS_UNIT && (this.businessUnitValue === '' || this.businessUnitValue === undefined)) {
                    blnErrorBusiness = true;
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error',
                        message: BUSINESS_UNIT_MANDATORY,
                        variant: 'error'
                    }),
                    );
                    this.isSubmited = false;
                }
            }
            if ((this.strComment.length < 20 || this.strComment.length > 1000) && (this.rejectReasonValue ==='Others')) {
                blnErrorComments = true;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'Comments (between 20 to 1000 chars) are mandatory if the rejected reason is Others.',
                        variant: 'error'
                    })
                );
                this.isSubmited = false;
            }else{
                if((this.strComment.length < 20 || this.strComment.length > 1000)){
                    this.isSubmited = false;
                    blnErrorComments = true;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: 'Comments should be between 20 to 1000 Characters',
                            variant: 'error'
                        })
                    );
                }
            }
            
            if(!this.finalApproval && this.strApprovalType === 'Approve'){
                if((this.nextApproverId === null || this.nextApproverId === undefined || this.nextApproverId === '')){
                    
                        console.log(this.strApprovalType,' : ',this.nextApproverId);
                        blnErrNextApprover = true;
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Error',
                                message: 'please select the next approver or mark final approval as true.',
                                variant: 'error'
                            })
                        );
                    this.isSubmited = false;
                }
            }  
            if(this.nextApproverId === USER_ID){
                blnErrorComments = true;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: FCU_APPROVER_ERROR,
                        variant: 'error'
                    })
                );
                this.isSubmited = false;
            } 

            if (blnErrorComments === false && blnErrorBusiness === false && blnErrNextApprover === false) {
                this.showSpinner = true;
                var approveRecordWrapper = {
                    strRecordId: this.strDeviationRecordId,
                    strActualApproverName: this.strActualUserName,
                    strComment: this.strComment,
                    strApprovalType: this.strApprovalType,
                    strObjectType: this.strObjectType,
                    loanAmount: this.LoanAmount,
                    boolReturnToL0: this.isReturnZero,
                    isUWApproval: this.UWApprove,
                    isFinalApproval: this.finalApproval,
                    nextApprover : this.nextApproverId
                };
                console.log('approveRecordWrapper : ',approveRecordWrapper);
                approveTheRecord({ approveRecordWrapper: approveRecordWrapper })
                .then(result => {
                    console.log(result);
                    if (result === undefined || result === null) {
                        this.showModal = false;
                        this.errorMsgForUI = 'Error Approving the record';
                        this.showError = true;
                        this.showSpinner = false;
                        this.isSubmited = false;
                    }else{
                        if (result === 'User is not allowed to Approve this record.') {
                            this.showModal = false;
                            this.showError = true;
                            this.errorMsgForUI = 'User is not allowed to Approve this record.';
                            this.showSpinner = false;
                            const event = new ShowToastEvent({
                                title: 'Record ' + this.strApprovalType,
                                message: this.errorMsgForUI,
                                variant: 'Error',
                                mode: 'dismissable'
                            });
                            this.dispatchEvent(event);
                            this.isSubmited = false;
                        } else if(result === 'Unable to find Approver'){

                            const event = new ShowToastEvent({
                                title: 'Error Approving the record' ,
                                message: 'Unable to find the next Approver',
                                variant: 'Error',
                                mode: 'dismissable'
                            });
                            this.dispatchEvent(event);
                            this.showSpinner = false;
                            this.isSubmited = false;
                        }
                        else {
                            this.showComment = false;
                            let strAppType = '';
                            this.showTable = false;
                            if (this.strApprovalType === 'Approve') {
                                strAppType = 'Approved';
                            }
                            if (this.strApprovalType === 'Reject') {
                                strAppType = 'Rejected';
                            }
                            if (this.strApprovalType === 'Removed') {
                                strAppType = 'Recalled';
                            }
                            if (result === 'Send Back') {
                                strAppType = 'Send Back';
                            }
                            const event = new ShowToastEvent({
                                title: 'Record ' + strAppType,
                                message: this.strDeviationName + ' has been ' + strAppType,
                                variant: 'success',
                                mode: 'dismissable'
                            });
                            this.strDeviationName = '';
                            this.strDeviationRecordId = '';
                            this.approvalHeader = true;
                            this.strComment = '';
                            this.strObjectType = '';
                            this.LoanAmount = 0;
                            this.strApprovalType = '';
                            this.showButtons = false;
                            this.showSpinner = false;
                            this.dispatchEvent(event);
                            this.isSubmited = false;
                            this.dispatchEvent(new CustomEvent('refreshcompoent', { detail: {refresh : true}}));
                        }
                    }
                })
                if (this.strApprovalType === 'Reject') {
                    saveRejectData({
                        strRejectReason: this.rejectReasonValue,
                        strRecordId: this.recordId,
                        strBusinessUnit: this.businessUnitValue,
                        // type of the approval rejected on this screen (FCU for RCU approver), not the latest approval of the loan
                        strApprovalType: this.approvalRecordData ? this.approvalRecordData.Type__c : null
                    })
                    .then(rejectData =>{
                        if(rejectData === true){
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Success!!',
                            message: REJECT_REASON_SAVED,
                            variant: 'success'
                        }),);
                        this.showTable = false;
                        this.isSubmited = false;
                    }
                    })
                    .catch(error =>{
                        let errorMessages = reduceErrors(error);
                        let errorMsgForUI = errorMessages ? errorMessages.join(',') : 'Something went wrong !';
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Record ' + this.strApprovalType,
                            message: errorMsgForUI,
                            variant: 'Error',
                            mode: 'dismissable'
                        }),);
                        this.isSubmited = false;
                    })
                }
            }

           
        }
    }
    // cancle button logic.
    cancelApproval(event) {
        this.showComment = false;
        this.isRefer = false;
        this.rejectReasonValue = '';
        this.businessUnitValue = '';
        this.strComment = '';
        this.boolReject  = false;
        this.businessUnit = false;
        this.referredUserId = '';
        this.displayMessage = '';
        this.strApprovalType = '';
        this.isApprove = false;
        this.finalApproval = false;
        this.nextApproverId = '';
        this.UWApprove = false;
        this.isReturnZero = false;
        console.log(this.strApprovalType);
    }
    //logic for Final Approval checkbox.
    handleFinalApprovalCheckbox(event){
        this.finalApproval = event.target.checked;
        this.nextApproverId ='';
    }
    //logic for reject button on change of reject reason.
    handleChange(event) {
        this.rejectReasonValue = event.detail.value;
        if (this.rejectReasonValue === 'Change of Business Unit') {
            this.businessUnit = true;
        }else{
            this.businessUnit = false;
        }
    
    }
    //logic for reject reason if select as "Change of business unit.
    handleBusinessUnit(event) {
        this.businessUnitValue = event.detail.value;
    }
    //logic on click of refer.
    handleRefer(event) {
        var recId = event.target.name;
        this.isRefer = true;
        this.showComment = true;
    }
    // handle the selected user for referal.
    handleUser(event) {
        this.userId = event.detail;
        this.referredUserId = event.detail;
    }
    
    removeValue(event) {
        this.userId = null;
        this.referredUserId = null;
        this.nextApproverId = null;
    }
    //logic to select next approvera as.
    handleNextApprover(event){
        this.nextApproverId = event.detail;
        console.log( this.nextApproverId);
    }
    
    fieldsValidation(validateUser) {
        let blnErrorRefer = false;
        if (validateUser == 'true' && (this.referredUserId === '' || this.referredUserId === null || this.referredUserId === undefined)) {
            blnErrorRefer = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please make sure that the user whom you are referring is selected',
                    variant: 'error'
                })
            );
        } else if ( this.strComment === undefined || this.strComment.length < 20 || this.strComment.length > 1000) {
            blnErrorRefer = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Comments should be between 20 to 1000 Characters',
                    variant: 'error'
                })
            );
        }
        
        return blnErrorRefer;
    }
    // this logic for refering user on click of refer button upon selecting user.
    async referralApproval() {
        let blnErrorRefer = false;
        
        blnErrorRefer = this.fieldsValidation('true');
    
        if (blnErrorRefer === false) {
            referralApproval({ userId: this.userId, recordId: this.recordId, referComments: this.strComment });
                    this.showComment = false;
                    this.isRefer = false; 
                    this.referredUserId = '';        
                
                            
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Record has been referred',
                    variant: 'success'
                })
            );
            this.showButtons = false;
            this.dispatchEvent(new CustomEvent('refreshcompoent', { detail: {refresh : true}}));
        }
        
    }

    changeComment(event) {
        this.strComment = event.target.value;
    }
    // logic for the referal comment.
    referralComment() {
    
        let blnErrorRefer = false;
      
        blnErrorRefer = this.fieldsValidation('false');
        
        if (blnErrorRefer === false) {
    
            createCommentsForApprovalOfLoan({
                strLoanId: this.recordId, strAction: 'Referred Comments', strComments: this.strComment, strFromUserId: USER_ID, strToUserId: this.referredUserId,
                strFromUserLevel: '', strToUserLevel: '', strScheme: '', strProcessInstanceId: '', strType: 'Sales', delegationLoanAmount: null, idDelegationFor: null,
                strStage: ''
            })
            .then(data => {
                console.log(data);
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Comments added',
                        variant: 'success'
                    })
                );
                this.showComment = false;
                this.showRefralComment = false;
                this.showTable = false;
                
            })
            .catch(error => {
                console.error(error);
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error adding comments',
                        message: 'Error',
                        variant: 'error'
                    })
                );
            });
            this.dispatchEvent(new CustomEvent('refreshcompoent', { detail: {refresh : true}}));
        }
    }

    //FCU Sendback Methos
    handelRecall(event){
        this.flowParams = [
            {
                name: 'recordId',
                type: 'String',
                value: this.recordId
            }
        ];
        this.showFlow =true;
    }
    handleStatusChange(event){
        if (event.detail.status === 'FINISHED') {
            this.showFlow = false;
            this.showModalForRecordId =false;
        }
    }
    handleModalCLose(event){
        this.showFlow = false;
    }

}