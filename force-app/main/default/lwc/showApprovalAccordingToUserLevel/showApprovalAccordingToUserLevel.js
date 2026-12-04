import {api,LightningElement,track, wire} from 'lwc';
    // SN-12726: Offer generation action in the existing UW button group.
    import GENERATE_OFFER_LABEL from '@salesforce/label/c.SALPL_Offer_Button';
    import { reduceErrors } from 'c/utils';
    import { getObjectInfo, getPicklistValues} from 'lightning/uiObjectInfoApi';
    import { getRecord  } from 'lightning/uiRecordApi';
    import OPPORTUNITY_OBJECT from '@salesforce/schema/Opportunity';
    import PL_PRODUCT_TYPE_FIELD from '@salesforce/schema/Opportunity.PL_Product_Type__c';
    import RESTRICT_MISMATCH_UPLOAD from '@salesforce/schema/Opportunity.Restrict_Name_Mismatch_Upload__c';
    import REJECT_REASON_FIELD from '@salesforce/schema/Opportunity.Withdraw_Rejection_Reason__c';
    import SENDBACK_REASON_FIELD from '@salesforce/schema/Opportunity.Send_Back_Reason__c';
    import BUSINESS_UNIT_NAME from '@salesforce/schema/Opportunity.New_Business_Unit_Name__c';
    import RECORD_TYPE_ID_FIELD from '@salesforce/schema/Opportunity.RecordTypeId';
    import BE_CODE from '@salesforce/schema/Opportunity.BE_Code__c'; //MT-17025
    import USER_ID from '@salesforce/user/Id';
    import { ShowToastEvent } from 'lightning/platformShowToastEvent';
    import getTheApprovalRecordsAccordingToUserLevel from '@salesforce/apex/ShowApprovalAccordingToUserLevel.getTheApprovalRecordsAccordingToUserLevel';
    import createCommentsForApprovalOfLoan from '@salesforce/apex/ShowApprovalAccordingToUserLevel.createCommentsForApprovalOfLoan';
    import REASSIGN_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Reassign';
    import referralApproval from '@salesforce/apex/ShowApprovalAccordingToUserLevel.referralApproval';
    import approveTheRecord from '@salesforce/apex/ShowApprovalAccordingToUserLevel.approveTheRecord';
    import checkRateValidation from '@salesforce/apex/ShowApprovalAccordingToUserLevel.checkRateValidation';
    import checkValidationCPVOutcome from '@salesforce/apex/ShowApprovalAccordingToUserLevel.checkValidationCPVOutcome';
    import getEmployeeMaster from '@salesforce/apex/ApprovalUtility.getEmployeeMaster';
    import getDealerRecommendationDocCheckList from '@salesforce/apex/ApprovalUtility.getDealerRecommendationDocCheckList';
    import getCPVReportDocCheckList from '@salesforce/apex/ApprovalUtility.getCPVReportDocCheckList';
    //PL-1943 START
    import getConfiguredApprovalDocuments from '@salesforce/apex/ApprovalUtility.getConfiguredApprovalDocuments';
    import getConfiguredDocumentChecklist from '@salesforce/apex/ApprovalUtility.getConfiguredDocumentChecklist';
    //PL-1943 END
    import hasActiveQueryVerification from '@salesforce/apex/ApprovalUtility.hasActiveQueryVerification';
    import hasNameMismatchUndertaking from '@salesforce/apex/ApprovalUtility.hasNameMismatchUndertaking';
    import uploadDocument from '@salesforce/apex/ApprovalUtility.uploadDocument';
    import handleDealerRecomendation from '@salesforce/apex/ApprovalUtility.handleDealerRecomendation';
    // Import method to get dealer recommendation limit information
    import getDealerRecommendationLimitInfo from '@salesforce/apex/ApprovalUtility.getDealerRecommendationLimitInfo';
    // Import method to get existing dealer recommendation document
    import getExistingDealerRecommendationDoc from '@salesforce/apex/ApprovalUtility.getExistingDealerRecommendationDoc';

    // Added these classes for Delegate functionality
    import showDeleagteOriginalApproverButton from '@salesforce/apex/DelegateReturnOriginalController.showDeleagteOriginalApproverButton';
    import checkAdminDelegatePermission from '@salesforce/apex/ReassignApprovalController.checkAdminDelegatePermission';
    import forwordCreditApproval from '@salesforce/apex/ApprovalUtility.forwordCreditApproval';
    import getCreditUserForRoundRobin from '@salesforce/apex/ApprovalUtility.getCreditUserForRoundRobin';

    import {refreshApex} from '@salesforce/apex';
    import { NavigationMixin } from 'lightning/navigation';
    import {
    loadStyle
    } from "lightning/platformResourceLoader";
    import modal from "@salesforce/resourceUrl/deviationcss";
    
    import fireport from "@salesforce/resourceUrl/FIReport";
    /* importing labels for table headers */
    import ADD_REFERRAL_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Add_Referral';
    import APPROVE_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Approve';
    import RECALL_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Recall';
    import REFER_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Refer';
    import REJECT_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Reject';
    import SAVE_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_Save';
    import SENDBACK_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_SendBack';
    import UPLOAD_FILE_BUTTON from '@salesforce/label/c.LWC_Approval_Btn_UploadFile';
    import CANCEL_BUTTON from '@salesforce/label/c.LWC_Cancel_Button';
    import SUBMIT_BUTTON from '@salesforce/label/c.LWC_Submit_Button';
    import ASSIGNED_BY_HEADER from '@salesforce/label/c.LWC_Approval_Header_AssignedBy';
    import ASSIGNED_TO_HEADER from '@salesforce/label/c.LWC_Approval_Header_AssignedTo';
    import CHANGE_TO_HEADER from '@salesforce/label/c.LWC_Approval_Header_ChangeTo';
    import COMMENT_HEADER from '@salesforce/label/c.LWC_Approval_Header_Comment';
    import COMMENTS_HEADER from '@salesforce/label/c.LWC_Approval_Header_Comments';
    import DATE_HEADER from '@salesforce/label/c.LWC_Approval_Header_Date';
    import OFFERED_HEADER from '@salesforce/label/c.LWC_Approval_Header_Offered';
    import PARAMETERS_HEADER from '@salesforce/label/c.LWC_Approval_Header_Parameters';
    import RATIO_PARAMETERS_HEADER from '@salesforce/label/c.LWC_Approval_Header_Ratio_Parameters';
    import RATIO_VALUES_HEADER from '@salesforce/label/c.LWC_Approval_Header_Ratio_Values';
    import REQUESTED_HEADER from '@salesforce/label/c.LWC_Approval_Header_Requested';
    import TYPE_HEADER from '@salesforce/label/c.LWC_Approval_Header_Type';
    import STATUS_HEADER from '@salesforce/label/c.LWC_Approval_Header_Status';
    import REJECT_REASON_LABEL from '@salesforce/label/c.REJECT_REASON_LABEL';
    import SENDBACK_REASON_LABEL from '@salesforce/label/c.SENDBACK_REASON_LABEL';
    import BUSINESS_UNIT_LABEL from '@salesforce/label/c.BUSINESS_UNIT_LABEL';
    import BUSINESS_UNIT_MANDATORY from '@salesforce/label/c.BUSINESS_UNIT_MANDATORY';
    import CHANGE_OF_BUSINESS_UNIT from '@salesforce/label/c.CHANGE_OF_BUSINESS_UNIT';
    import REJECT_REASON_SAVED from '@salesforce/label/c.REJECT_REASON_SAVED';
    import DISBURSEMENT_PARAMETERS from '@salesforce/label/c.Disbursement_Parameters';
    import DISBURSEMENT_VALUES from '@salesforce/label/c.Disbursement_Values';
    import FCU_SEND_BACK_APPROVAL_SCREEN_MESSAGE from '@salesforce/label/c.Approval_Screen_FCU_Message';
    import FCU_WITHDRAWN_REJECTED_ERROR_MESSAGE from '@salesforce/label/c.FCU_Withdrawn_Rejected_Error_Message';
    import DEALER_RECOMMENDATION_LETTER_FILE_NAME from '@salesforce/label/c.Dealer_Recommendation_Letter_File_Name';
    
    import ACTIVE_IHM_RECEIPTS_APPROVAL_REJECT_ERROR from '@salesforce/label/c.LWC_Approval_Reject_Active_IHM_Receipts';
    import checkActiveIHMReceipts from '@salesforce/apex/ApprovalUtility.checkActiveIHMReceipts';
    import checkRcuContinuationEndDateForLwc from '@salesforce/apex/LoanApplicationService.checkRcuContinuationEndDateForLwc'; //MT-17947
    import getUserIdByBeSapCode from '@salesforce/apex/ShowApprovalAccordingToUserLevel.getUserIdByBeSapCode';
    
    export default class ShowApprovalAccordingToUserLevel extends NavigationMixin(LightningElement) {
    @api recordId;
    // SN-12726 START: The child owns integration status and publishes button availability.
    generateOfferLabel = GENERATE_OFFER_LABEL;
    showGenerateOffer = false;
    disableGenerateOffer = true;

    handleOfferStateChange(event) {
        this.showGenerateOffer = event.detail.visible;
        this.disableGenerateOffer = event.detail.disabled;
    }

    handleGenerateOffer() {
        this.template.querySelector('c-salpl-generate-offer')?.generate();
    }
    // SN-12726 END
    @api opportunityId;
    @api currentOppId;
    @api objectApiName;
    @api recordTypeId;
    @api becode;
    @track approvaldata = [];
    @track approvaldataBackup = [];
    @track wiredApprovalData;
    @track approvalWrapperData;
    @track wiredApprovalDataResult;
    @track objResponse = [];
    @track searchTerm = '';
    @track bureauReportData = [];
    @track isSampledCase = false;
    @track isSalesApproval = false;
    @track isReadonly = false;
    @track blnOriginalOwnerButton = true;
    @track blnShowForwordApproval = false; 
    @track blnShowOASApprovalButtons = false;
    @track showManualDeviationFlow = false;
    @track showDeleteManualDeviationFlow = false;
    selectedOpportunityIdForManualDeviationFlow;
    selectedOpportunityIdForDeleteManualDeviationFlow;
    @track showForwardLookup =false;
    @track forwardUsers = [];
    @track creditC1Users = {};
    @track showDocumentUploadOption = false; //for Uploading Dealer Recomendation letter
    @track recomendDealerChecked = false;
    @track disableDealerRecomendation = false;
    @track dealerRecommentOldValue;
    @track documentChecklists = [];
    @track fileUploaded = false;
    // Dealer Recommendation Limit tracking variables (AC7: Display used and available limit)
    @track dealerLimitInfo = null;
    @track dealerCode = null;
    @api dealerRecommendedValue = "No";
    // Existing document information wrapper for displaying uploaded dealer recommendation
    @track existingDocumentInfo = null;
    draftValues = [];
    objResponseForLoanlbackup = [];
    @track objResponseForOtherLevel = [];
    objResponseForOtherLevelbackup = [];
    @api showModal = false;
    @api showButton = false;
    strApprovalType = '';
    @api showModalForRecordId = false;
    boolReferral = false;
    boolReject = false;
    boolSendBack = false;
    blnErrorBusiness = false;
    businessUnit = false;
    showError = false;
    strObjectType = '';
    LoanAmount = 0;
    errorMsgForUI = '';
    showSpinner = false;
    strDeviationName = '';
    strDeviationRecordId = '';
    strActualUserName = '';
    showComment = false;
    @api strComment = '';
    isForward = false;
    searchUser = false;
    isReturn = false;
    showHistory = false;
    showBureauMenu = false;
    showViewAllForLoanItems = false;
    isReturnZero = false;
    blnErrorRefer = false;
    blnErrorComments = false;
    blnReferredLocked = true;
    userId = '';
    referredUserId = '';
    blnIsFCUUnderwriterApproval = false;
    blnDisableApprove = false;
    blnDisabledRefer = false;
    blnDisabledSndBack = false;
    blnDisableReject = false;
    blnShowReporButtons = true;
    blnDisableForward = false;
    isSubmited = false;
    sendBackReasonOptions =[];
    rejectedReason =[];
    isApprove = false;
    nextApproverId;
    finalApproval = false;
    showApprovalButtons = true;
    isNotHighestApprovingAuthority = false;
    ShowHighestApprovalComponent = false;
    showCreditList = false;
    showReassignSelecttionScreen = false; // MT-2404
    showDelegateReturnOriginalScreen = false; //MT-5405
    blnReassignButton = false; //MT-5405
    blnOriginalOwnerButton = false; //MT-5405
    showReassignSpinner = false;
    validationFailure = false;
    @track fcuSendBackFlag = false;
    @track loanAssetData;
    @track loanApplicantData;
    @track chApprovalRequired = false;
    objectInfo;
    userLevel = '';
    highestApproverLevel;
    showProposalSummery = true;
    currentApprover;
    @track currentApproverLevel;
    loanParam = null;
    sendBackReason = '';
    forwardUserId;
    addonProducts = [];
    MAS;
    MLS;
    PSL;
    manualDeviationsExits = false;

    //bureau report
    personaType = 'Non Individual';
    @track showBureauReportUploadCmp = false;
    isModalOpen   = false;
    bureauPayload = null;   // holds validated data from child
    @track plProductType;
    @track beSapCode = '';
    @track selectedPaxplFileName = '';
    @track selectedPaxplFile = null;
    //PL-1943 START
    @track configuredDocuments = [];
    @track configuredDocumentSelections = {};
    selectedConfiguredDocument = '';
    documentConfigError = '';
    documentConfigRecordId;
    documentConfigRequest = 0;
    isDocumentConfigLoading = false;
    isDocumentUploading = false;
    //PL-1943 END
    @track isPaxplAssignToBE = false;
    @track isActiveQueryVerificationPresent = false;
    @track isRcuContinuationEnded = false; //MT-17947
    /* header labels */
    label = {
        ADD_REFERRAL_BUTTON,
        APPROVE_BUTTON,
        RECALL_BUTTON,
        REFER_BUTTON,
        REJECT_BUTTON,
        SAVE_BUTTON,
        SENDBACK_BUTTON,
        UPLOAD_FILE_BUTTON,
        CANCEL_BUTTON,
        SUBMIT_BUTTON,
        REASSIGN_BUTTON,
        ASSIGNED_BY_HEADER,
        ASSIGNED_TO_HEADER,
        CHANGE_TO_HEADER,
        COMMENT_HEADER,
        COMMENTS_HEADER,
        DATE_HEADER,
        OFFERED_HEADER,
        PARAMETERS_HEADER,
        RATIO_PARAMETERS_HEADER,
        RATIO_VALUES_HEADER,
        REQUESTED_HEADER,
        STATUS_HEADER,
        TYPE_HEADER,
        REJECT_REASON_LABEL,
        SENDBACK_REASON_LABEL,
        BUSINESS_UNIT_LABEL,
        DISBURSEMENT_PARAMETERS,
        DISBURSEMENT_VALUES,
        FCU_SEND_BACK_APPROVAL_SCREEN_MESSAGE,
        FCU_WITHDRAWN_REJECTED_ERROR_MESSAGE,
        DEALER_RECOMMENDATION_LETTER_FILE_NAME,
        ACTIVE_IHM_RECEIPTS_APPROVAL_REJECT_ERROR
    }
    
    @wire(getRecord, { recordId: '$recordId', fields: [RECORD_TYPE_ID_FIELD,BE_CODE,PL_PRODUCT_TYPE_FIELD] }) //BE_CODE added as per MT-17025
    wiredRecord(result){
        if(result.data){
            this.recordTypeId = result.data.fields.RecordTypeId.value;
            this.becode = result.data.fields.BE_Code__c.value; //MT-17025
            this.plProductType = result.data.fields.PL_Product_Type__c?.value;
            //PL-1943 START
            this.loadConfiguredDocuments().catch(() => {});
            //PL-1943 END
        }
    }

    //MT-17947
    @wire(checkRcuContinuationEndDateForLwc, { loanApplicationId: '$recordId' })
    wiredRcuCheck({ data, error }) {
        if (data !== undefined) {
            this.isRcuContinuationEnded = data;
        } else if (error) {
            console.error('Error fetching RCU Continuation Date logic: ', error);
            this.isRcuContinuationEnded = false;
        }
    }

    get isPaxplProduct(){
        return (this.plProductType || '').toUpperCase() === 'PQXPL';
    }

    get isCpvFileRequired(){
        return this.isActiveQueryVerificationPresent !== true;
    }

    @wire(getRecord, { recordId: '$recordId', fields: [RESTRICT_MISMATCH_UPLOAD] })
    uploadRestriction;

    get showPqxplCpvUpload() {
    return true; //PL-1943: Temporary testing override.
}

    get showPqxplCpvUpload2(){
        return this.isPaxplProduct && !this.isPaxplAssignToBE &&
            this.uploadRestriction?.data?.fields.Restrict_Name_Mismatch_Upload__c.value !== true;
    }

    @wire(hasActiveQueryVerification, { loanApplicationId: '$recordId' })
    wiredHasActiveQueryVerification(result){
        this.queryVerificationResult = result;
        const { data, error } = result;
        this.isActiveQueryVerificationPresent = data === true;
        if(error){
            this.isActiveQueryVerificationPresent = false;
        }
    }

    get nameMismatchLoanId(){
        return this.isPaxplProduct &&
            this.uploadRestriction?.data?.fields.Restrict_Name_Mismatch_Upload__c.value === true
            ? this.recordId : undefined;
    }

    @wire(hasNameMismatchUndertaking, { loanApplicationId: '$nameMismatchLoanId' })
    nameMismatchUndertaking;
    
    handleBlnDisableApprove(event){
        console.log('button check');
        this.blnDisableApprove = event.detail.blnDisableApprove;
        this.blnDisableReject = event.detail.blnDisableAll;
        this.blnDisabledSndBack = event.detail.blnDisableAll;
        this.blnDisabledRefer = event.detail.blnDisableAll;
        this.checkOfferValidity();
    }
    checkOfferValidity(){
        if(USER_ID == this.wiredApprovalData.Loan__r.Credit_Approver__c && this.approvalWrapperData.breOutputRecord !== null && this.approvalWrapperData.lstApprovalRecord.Type__c === 'Sanction'){
                let today = new Date().toISOString().slice(0, 10);
                console.log('today :',today,' : ',this.approvalWrapperData.breOutputRecord.Pre_Approved_Validity__c, ' : ',this.approvalWrapperData.breOutputRecord.Pre_Approved_Validity__c < today);
                if(this.approvalWrapperData.breOutputRecord.Pre_Approved_Validity__c < today){
                    this.blnDisableApprove = true;
                    this.blnDisableReject =  true;
                    this.blnDisabledRefer = true;
                    this.blnDisableForward = true;

                this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: ' Offer Validity is Expired . Please send back case for new offer selection',
                variant: 'Error',
                mode: 'sticky'
            }),
            );
                }
            }
    }
    selectViewAll() {
        this.approvaldata = this.approvaldataBackup;
        this.showViewAll = false;
    }
    selectViewAllForOthers() {
        this.objResponseForOtherLevel = this.objResponseForOtherLevelbackup;
    }
    selectViewAllForLoan() {
        this.objResponse = this.objResponseForLoanlbackup;
        this.showViewAllForLoanItems = false;
    }
    openNodePage(event) {
        let rowId = event.target.dataset.recordId;
    
        event.preventDefault();
        event.stopPropagation();
    
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: rowId,
                objectApiName: 'ProcessInstanceStep',
                actionName: 'view'
            }
        });
    }

    // Flow input variables for Screen Flow: Create_Manual_Deviations
    // Flow input variable API name: opportunityId (Text, Available for input)
    get manualDeviationFlowParams() {
        return [
            {
                name: 'opportunityId',
                type: 'String',
                value: this.selectedOpportunityIdForManualDeviationFlow || this.recordId
            }
        ];
    }

    openManualDeviationFlow(event) {
        //this.selectedOpportunityIdForManualDeviationFlow = event?.currentTarget?.dataset?.value;
        this.showManualDeviationFlow = true;
    }

    closeManualDeviationFlow() {
        this.showManualDeviationFlow = false;
        //this.selectedOpportunityIdForManualDeviationFlow = null;
    }

    

    handleManualDeviationFlowStatus(event) {
        const status = event?.detail?.status;
        if (status === 'FINISHED' || status === 'FINISHED_SCREEN') {
            this.closeManualDeviationFlow();
        }
    }
    
    get deleteManualDeviationFlowParams() {
        return [
            {
                name: 'currentOppId',
                type: 'String',
                value: this.selectedOpportunityIdForDeleteManualDeviationFlow || this.recordId
            }
        ];
    }

    openDeleteManualDeviationFlow(event) {
        this.selectedOpportunityIdForDeleteManualDeviationFlow = event?.currentTarget?.dataset?.value;
        this.showDeleteManualDeviationFlow = true;
    }

    closeDeleteManualDeviationFlow() {
        this.showDeleteManualDeviationFlow = false;
        this.selectedOpportunityIdForDeleteManualDeviationFlow = null;
    }

    handleDeleteManualDeviationFlowStatus(event) {
        const status = event?.detail?.status;
        if (status === 'FINISHED' || status === 'FINISHED_SCREEN') {
            this.closeDeleteManualDeviationFlow();
        }
    }
    
    /* 
    To Change the comment
    */
    changeComment(event) {
        this.strComment = event.target.value;
    }

    refreshComponent(){
        console.log('refreshed Apex');
        this.showProposalSummery = false;
        refreshApex(this.wiredApprovalDataResult);
    }

    get getHighestCreditApprover(){
        return this.wiredApprovalData.Highest_Credit_Approving_Authority_Level__c;
    }

    get getHighestSalesApprover(){
        return this.wiredApprovalData.Highest_Sales_Approving_Authority_Level__c;
    }

    get isBFESector(){
        return this.wiredApprovalData?.Loan__r?.Sector__c === 'BFE';
    }

    get isFcuProcessingBlocked(){
        const stageName = this.wiredApprovalData?.Loan__r?.StageName;
        return this.blnIsFCUUnderwriterApproval && (stageName === 'Rejected' || this.isRcuContinuationEnded); //MT-17947
    }
    
    fetchEmployeeMaster() {
        getEmployeeMaster({ userId: USER_ID })
            .then(result => {
                console.log('EmployeeMaster : ', result, 'USER_ID', USER_ID);
                if (result) {
                    this.currentApproverLevel = result.Sales_User_Level__c;
                    console.log('this.currentApproverLevel : ', this.currentApproverLevel);
                } else {
                    console.log('The current user is not present in Employee master, Approval may not Work.');
                }
            })
            .catch(error => {
                console.error('Error fetching Employee Master: ', error);
            });
    }
    
    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: BUSINESS_UNIT_NAME })
    BusinessUnitValues;

    @wire(getTheApprovalRecordsAccordingToUserLevel,{strUserLevel: '$userLevel', strRecordId: '$recordId'})
    wiredApprovalwrapperDataResult(result) {
        this.wiredApprovalDataResult = result;
        const { error, data } = result;
        if(data){
            this.approvalWrapperData = JSON.parse(data);
            if(this.approvalWrapperData){
            console.log('this.approvalWrapperData : ',this.approvalWrapperData);
            this.approvaldata = [];
            this.showModalForRecordId = false;
            this.showViewAll = false;
            this.showHistory = false;
            this.approvaldataBackup = [];
            this.objResponse = [];
            this.objResponseForLoanlbackup = [];
            this.showViewAllForLoanItems = false;
            this.blnIsFCUUnderwriterApproval = false;
            
            if( this.approvalWrapperData.lstApprovelLevelWrapper !== null){
                    this.errorMsgForUI = '';
                    this.showError = false;
                    this.showModalForRecordId = true;
                    this.showModal = true;
                    this.showSpinner = false;
                for (let i = 0; i < this.approvalWrapperData.lstApprovelLevelWrapper.length && i < 3; i++) {
                    this.objResponse.push(this.approvalWrapperData.lstApprovelLevelWrapper[i]);
                }
                if (this.approvalWrapperData.lstApprovelLevelWrapper.length > 3) {
                    this.showViewAllForLoanItems = true;
                }
                this.objResponseForLoanlbackup = this.approvalWrapperData.lstApprovelLevelWrapper;
                //if(this.objResponseForLoanlbackup[0].isCurrentUserCreditApprover === true){     
                   this.blnShowForwordApproval = true;
                //}//MT-17025
            }else {

                if (this.recordId === undefined || this.recordId === null) {
                    this.showError = true;
                    this.showModalForRecordId = true;
                    this.showSpinner = false;
                    this.errorMsgForUI = 'No approval requests need your attention right now.';
                }
            }
            if(this.approvalWrapperData.blnShowOASApprovalButtons){
                this.blnShowOASApprovalButtons = true;
            }
            if (this.recordId !== null && this.recordId !== '') {

                if (this.approvalWrapperData.lstApprovalHistoryOfWrapper !== null) {
                    for (let i = 0; i < this.approvalWrapperData.lstApprovalHistoryOfWrapper.length && i < 3; i++) {
                        this.approvaldata.push(this.approvalWrapperData.lstApprovalHistoryOfWrapper[i]);
                    }
                    if (this.approvalWrapperData.lstApprovalHistoryOfWrapper.length > 3) {
                        this.showViewAll = true;
                    }
                    this.approvaldataBackup = this.approvalWrapperData.lstApprovalHistoryOfWrapper;
                    this.showHistory = true;
                }
            }
            
            }
            //Approval record data
            if(this.approvalWrapperData.lstApprovalRecord){
                this.wiredApprovalData = this.approvalWrapperData.lstApprovalRecord;
                this.beSapCode = this.wiredApprovalData?.BE_SAP_Code__c || '';
                if(this.wiredApprovalData.Credit_Approving_Authority_Level__c !== undefined && this.wiredApprovalData.Credit_Approving_Authority_Level__c !== ''){
                    this.isSampledCase = true;
                }
                if(this.wiredApprovalData.Approving_Authority_Level__c !== undefined && this.wiredApprovalData.Approving_Authority_Level__c !== ''){
                    this.isSalesApproval = true;
                }
                this.currentApprover = this.wiredApprovalData?.Loan__r?.Credit_Approver__c;
                if(this.wiredApprovalData.Type__c === 'Sanction' && this.wiredApprovalData.Approval_Status__c === 'Submitted' && ( this.wiredApprovalData.L1_Reviewed_CAM_Report_On__c === null || this.wiredApprovalData.L1_Reviewed_CAM_Report_On__c === undefined) ){
                    this.showApprovalButtons = false;
                }else{
                    this.showApprovalButtons = true;
                } 
    
                if (this.wiredApprovalData.Referred_To__c === USER_ID) {
                    this.boolReferral = true;
                }
    
                if(this.wiredApprovalData.Approval_Status__c == 'Refer'){
                    this.blnReferredLocked = false;
                }else{
                    this.blnReferredLocked = true; 
                }
                
                if( this.wiredApprovalData.Type__c === 'FCU'){
                    this.blnIsFCUUnderwriterApproval = true;
                    console.log('this.blnIsFCUUnderwriterApproval : ',this.blnIsFCUUnderwriterApproval);
                    if(this.isFcuProcessingBlocked){
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error',
                            message: this.label.FCU_WITHDRAWN_REJECTED_ERROR_MESSAGE,
                            variant: 'error',
                            mode: 'sticky'
                        }));
                    }
                }

                if(this.wiredApprovalData?.Loan__r?.FCU_Status__c === 'FCU Send Back'){
                    this.fcuSendBackFlag = true;
                }

                if(this.approvalWrapperData?.loanApplicantRecord?.Entity_Type__c == 'Non-Individual' &&  this.approvalWrapperData?.loanApplicantRecord?.Constitution__c != 'PROPFERM'){
                    if(this.wiredApprovalData?.Credit_Approving_Authority_Level__c != null && (this.wiredApprovalData?.Approval_Status__c == 'Approved by L1' || this.wiredApprovalData?.Approval_Status__c == 'Approved by Credit L1')){
                        this.showBureauReportUploadCmp = true;
                    }
                }
                

            }
            
            // Set loan asset data FIRST before using it
            // Requirement: loanAssetData should not be blank - validate it exists
            if(this.approvalWrapperData.loanAssetRecord){
                this.loanAssetData = this.approvalWrapperData.loanAssetRecord[0];
                // Store dealer code for limit calculation
                this.dealerCode = this.loanAssetData.Dealer_Broker_Code__c;
            }
            
            if(this.approvalWrapperData.loanApplicantRecord){
                this.loanApplicantData = this.approvalWrapperData.loanApplicantRecord;
                console.log('loanApplicantData : ',this.loanApplicantData);
                if(this.loanApplicantData.PSL_Category__c === 'Non PSL' || this.loanApplicantData.PSL_Category__c == null){
                    this.PSL = 'NO';
                }else{
                    this.PSL = 'YES';
                }
                // if(this.wiredApprovalData?.Loan__r?.Group_Exposure__c > 5000000 && this.loanApplicantData.Constitution__c == 'Indiv'){
                //     this.chApprovalRequired = true;
                // }

            }

            if(this.approvalWrapperData.addonProducts){
                this.MAS = 'NO';
                this.MLS = 'NO';
                this.addonProducts = this.approvalWrapperData.addonProducts;
                    for(let i = 0; i < this.addonProducts.length; i++){
                        const productName = this.addonProducts[i].Name.toLowerCase().replace(/\s+/g, '');
                        if (productName === 'mahindraarogyasuraksha') {
                            this.MAS = 'YES';
                        }
                        if (productName === 'mahindraloansuraksha') {
                            this.MLS = 'YES';
                        }
                    }
                }

            if(this.approvalWrapperData?.manualDeviations?.length > 0){
                this.manualDeviationsExits = true;
            }
            
            /**
             * AC1: Show Dealer Recommendation component based on below conditions:
             * 1. Sector must be 'BFE' 
             * 2. Contract Type must be 'New'
             * 3. Current user must be a credit approver/referrer
             * 4. Dealer Green Channel flag must be 'Yes'
             */
            if(this.wiredApprovalData?.Loan__r?.Sector__c === 'BFE' && 
               this.wiredApprovalData?.Loan__r?.Contract_Type__c === 'New' && 
               this.objResponseForLoanlbackup[0]?.isCurrentUserCreditApprover === true &&
               this.loanAssetData.Dealer_Green_Channel__c === 'Yes') {
                
                this.showDocumentUploadOption = true;
                // Fetch dealer recommendation limit info for real-time display (AC7)
                this.fetchDealerLimitInfo();

                // Fetch existing document info to display with preview link
                this.fetchExistingDealerRecommendationDoc();
            }
            
            // AC1: Check if any credit user has already uploaded dealer recommendation document
            // If yes, disable the option for other credit users and fetch existing document
            //if(this.wiredApprovalData.Loan__r.Dealer_Recommendation__c === 'Yes'){
                this.dealerRecommentOldValue = this.wiredApprovalData?.Loan__r?.Dealer_Recommendation__c;
                this.dealerRecommendedValue = this.wiredApprovalData?.Loan__r?.Dealer_Recommendation__c;
            //}
            
            if(this.wiredApprovalData?.Is_Dealer_Recommended__c === true){
                this.disableDealerRecomendation = true;
            }
        }else if(error){
            console.log('B1',error);
            this.showModal = false;
            this.showError = true;
            this.showSpinner = false;
        }
        }
    
    @wire(getObjectInfo, { objectApiName: OPPORTUNITY_OBJECT })
    objectInfo;
    
    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: REJECT_REASON_FIELD })
    wiredRejectPicklistValues({error, data}){
        if(data){
            this.rejectedReason = data.values;
        }
        else if(error) {
            console.log('error : ',error);
        }

    }
@wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: SENDBACK_REASON_FIELD })
    wiredSendbackPicklistValues({error, data}){
        if(data){
            this.sendBackReasonOptions =data.values;
        }
        else if(error) {
            console.log(error);
        }

    }
    @wire(checkAdminDelegatePermission, {recordId : '$recordId'})
    reassignButtonVisibilityResult(result) {
        const { error, data } = result;
        if(data){
            this.blnReassignButton = true;
        }else if(error){
            console.log('B1',error);
            this.showModal = false;
            this.showError = true;
            this.showSpinner = false;
        }
    }

    @wire(showDeleagteOriginalApproverButton,{applicationId: '$recordId'})
    originalApproverButtonVisibilityResult(result) {
        const { error, data } = result;
        if(data){
            this.blnOriginalOwnerButton = true;
        }else if(error){
            console.log('B1',error);
            this.showModal = false;
            this.showError = true;
            this.showSpinner = false;
        }
    }
    handleSendBackChange(event) {
        this.sendBackReason = event.detail.value;
        console.log('this.sendBackReason:::',this.sendBackReason);
        console.log('event.detail.value:::',event.detail.value);
       // this.strComment=this.sendBackReason;
    }
    handleChange(event) {
        this.value = event.detail.value;
        if (this.value === 'Change of Business Unit') {
            this.businessUnit = true;
        }else{
            this.businessUnit = false;
        }
        this.value1 = null;
        this.strComment = this.prepropulateRejectReasonInComment();
    }
    handleBusinessUnit(event) {
        this.value1 = event.detail.value;
        this.strComment = this.strComment +' - To : '+this.prepropulateRejectReasonInComment();
    }

    handleSelect(event) {
        const selectedLabel = event.target.innerText;
        console.log(selectedLabel);
        this.searchKey = selectedLabel;
        this.filteredOptions = [];
    }

//Connected CallBack
    connectedCallback() {
        loadStyle(this, modal);
        loadStyle(this, fireport);
        console.log('Component');
        this.fetchEmployeeMaster();
    }
    
   
    openRecordPage(event) {
    
        var recId = event.target.name;
    
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recId,
                objectApiName: 'Deviation__c',
                actionName: 'view'
            },
        });
    }
    /* 
    To  cancel the approval
    */
    cancelApproval(event) {
        this.strActualUserName = '';
        this.strDeviationRecordId = '';
        this.strDeviationName = '';
        this.strComment = '';
        this.errorMsgForUI = '';
        this.showError = false;
        this.showModal = true;
        this.showComment = false;
        this.strObjectType = '';
        this.LoanAmount = 0;
        this.boolReject = false;
        this.boolSendBack = false;
        this.businessUnit = false;
        this.searchUser =false;
        this.isReturnZero = false;
        this.isApprove = false;
        this.sendBackReason = '';
        this.value = '';
        this.userId = null;
        this.referredUserId = null;
        this.finalApproval = false;
        this.nextApproverId = null;
        this.ShowHighestApprovalComponent = false;
        this.showCreditList = false;
        this.isReadonly = false;
        this.showForwardLookup = false;
        this.nextApproverId = null;
        this.forwardUserId = null;
        this.isPaxplAssignToBE = false;
        this.beSapCode = '';
        this.selectedPaxplFileName = '';
        this.selectedPaxplFile = null;
    }


    handlehigherApproverSelection(event){
        this.nextApproverId = event.detail.selectedUserId;
    }

    removeValue(event) {
        this.nextApproverId = null;
        this.userId = null;
        this.referredUserId = null;
    }

    //MT-2404
    handleToastStatus(event){
        let selectedUser = event.detail;
        if(selectedUser.status == 'error'){
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: selectedUser.message,
                variant: 'error'
            }),
            );
        } else if(selectedUser.status == 'success'){
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: selectedUser.message,
                variant: 'success'
            }),
            );
        }
        this.showReassignSelecttionScreen = false;
        this.showDelegateReturnOriginalScreen = false;
    }

    /* 
    To Approve the record
    */
    approveTheRecord(event) {
        this.showSpinner = true;  
        var recId = event.target.name;
        //Added as per MT-8696
        checkRateValidation({ recId: recId })
        .then(result => {
            if(result != null){
                if(result.status == 'Failed'){
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error',
                        message: result.message,
                        variant: 'error'
                    }),
                    ); 
                    this.validationFailure = true;  
                    this.showSpinner = false; 
                }
        if(this.validationFailure == false){
            checkValidationCPVOutcome({ recId: recId })
            .then(result => {
                if(result!=null){
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error',
                        message: result,
                        variant: 'error'
                    }),
                    );   
                    this.showSpinner = false;  
                }else{
                    this.isReturnZero = false;
                    this.showSpinner = false;  
                
                    for (let i = 0; i < this.objResponse.length; i++) {
                        if (this.objResponse[i].recIdForObject === recId) {
                            this.strActualUserName = this.objResponse[i].strApproverName;
                            this.strDeviationRecordId = recId;
                            this.strDeviationName = this.objResponse[i].strNameForObject;
                            this.strObjectType = this.objResponse[i].strObjectName;
                            this.LoanAmount = this.objResponse[i].LoanAmount;
                
                        }
                
                    }
                    this.isReadonly = true;
                    this.isForward = true;
                    this.searchUser = false;
                    this.showComment = true;
                    this.boolReject = false;
                    this.boolSendBack = false;
                    this.businessUnit = false;
                    this.isApprove = true;
                    this.isPaxplAssignToBE = false;
                    this.strApprovalType = 'Approve';
                    
                    //Pre-Populate Approval Comment when Credit UNderwriter tries to Approve or Reject
                    if(this.currentApprover == USER_ID){     
                        this.loanParam = this.prepropulateApprovalComment();
                    }
                    const approvalStatus = this.wiredApprovalData.Approval_Status__c === 'Referred Comments'?  this.wiredApprovalData.Old_Approval_Status__c : this.wiredApprovalData.Approval_Status__c; 
                    
                    if(this.wiredApprovalData.Loan__r?.Sector__c == 'BPL' && approvalStatus === 'Submitted' && this.wiredApprovalData.Highest_Credit_Approving_Authority_Level__c != null && this.wiredApprovalData.Highest_Credit_Approving_Authority_Level__c != 'C1'){
                            this.ShowHighestApprovalComponent = true;
                    }
                    if((this.wiredApprovalData.Type__c === 'Sanction' || this.wiredApprovalData.Type__c === 'Pre-DO Approval') 
                        && ((approvalStatus === 'Approved by L1' && !this.chApprovalRequired) || approvalStatus =='Approved by L3')  
                        &&  this.wiredApprovalData.Credit_Approving_Authority_Level__c != null 
                        &&  this.wiredApprovalData.Highest_Credit_Approving_Authority_Level__c != 'C1')
                        {
                         console.log('levels ',this.wiredApprovalData.Highest_Credit_Approving_Authority_Level__c,' ',this.currentApproverLevel);
                         const getNum = (val) => val ? parseInt(val.replace(/\D/g, ''), 10) || 0 : 0;

                        if (getNum(this.currentApproverLevel) >= getNum(this.wiredApprovalData.Highest_Credit_Approving_Authority_Level__c)){
                            this.ShowHighestApprovalComponent = false;
                        }else{
                            if(this.wiredApprovalData.Loan__r?.Sector__c == 'BCV' && this.manualDeviationsExits){
                                this.ShowHighestApprovalComponent = false;
                            }else{ 
                                 this.ShowHighestApprovalComponent = true;
                            }
                        }
                    }
                    console.log('ShowHighestApprovalComponent: 2', this.ShowHighestApprovalComponent);
                    if((this.wiredApprovalData.Type__c === 'Sanction') && (approvalStatus === 'Submitted' ||  ( approvalStatus === 'Referred Comments' && this.wiredApprovalData.Old_Approval_Status__c === 'Submitted' )) && this.wiredApprovalData.Loan__r?.Sector__c == 'BCV' &&  this.wiredApprovalData.Credit_Approving_Authority_Level__c != null ){
                        this.showCreditList = true;
                        getCreditUserForRoundRobin({
                            level: 'C1',
                            vertical: this.wiredApprovalData.Loan__r?.Sector__c,
                            contractType: '',
                        })
                        .then(result => {
                             console.log('creditC1Users result ',JSON.stringify(result));
                             if(result){
                                 let data = typeof result === 'string' ? JSON.parse(result) : result;
                                 let usersMap = {};
                                 data.forEach(item => {
                                     // key = userId (used internally for selection/event)
                                     // value = display label (rendered in dropdown list)
                                     usersMap[item.User__r.Id] = item.User__r.Name + ' - ' + item.Sales_User_Level__c + ' - (' + item.User__r.SAP_ID__c + ')';
                                 });
                                 this.creditC1Users = usersMap;
                             }
                            console.log('creditC1Users ',JSON.stringify(this.creditC1Users));
                        })
                        .catch(error => {
                            console.log(error);
                        });
                    }
                }
            })
            .catch(error => {
                console.log(error);
            });
        }
            }
        }).catch(error => {
            console.log(error);
        });
        
    }
    returnTheRecord() {
        this.isReturn = true;
        this.showModal = false;
    
    }
    /* 
    To Reject the record
    */
    RejectTheRecord(event) {
        var recId = event.target.name;
        for (let i = 0; i < this.objResponse.length; i++) {
            if (this.objResponse[i].recIdForObject === recId) {
                this.strActualUserName = this.objResponse[i].strApproverName;
                this.strDeviationRecordId = recId;
                this.strDeviationName = this.objResponse[i].strNameForObject;
            }
    
        }
        this.isReadonly = true;
        this.showComment = true;
        this.searchUser = false;
        this.strApprovalType = 'Reject';
        this.boolReject = true;
        this.isPaxplAssignToBE = false;
        if(this.isPaxplProduct){
            this.value = 'FI negative';
        }
        //Pre-Populate Approval Comment when Credit UNderwriter tries to Approve or Reject
        if(this.currentApprover == USER_ID ){     
            this.loanParam = this.prepropulateApprovalComment();
        }
    }

    //populate Approval comment for Vehicle Loan
    prepropulateApprovalCommentVehicleLoan(){
        var commentstring;

        if(this.loanAssetData.Name != null && this.loanAssetData.Name != '' ){
            commentstring = 'Loan Asset : '+ this.loanAssetData.Name;
        }
        if(this.wiredApprovalData.Loan__r.Sanctioned_Loan_Amount__c != null && this.wiredApprovalData.Loan__r.Sanctioned_Loan_Amount__c != ''){
            commentstring = commentstring +' , Loan Amount : '+ this.wiredApprovalData.Loan__r.Sanctioned_Loan_Amount__c;
        }
       
        if(this.wiredApprovalData?.Loan__r.Tenure__c !== undefined){
            commentstring = commentstring +' , Tenure : '+ this.wiredApprovalData.Loan__r.Tenure__c;
        }
        
        if(this.wiredApprovalData?.Loan__r.Gross_LTV__c !== undefined){
            commentstring = commentstring +' ,Gross LTV : '+ this.wiredApprovalData.Loan__r.Gross_LTV__c;
        }
        
        if(this.wiredApprovalData.Loan__r.Total_Asset_Cost__c != null && this.wiredApprovalData.Loan__r.Total_Asset_Cost__c != ''){
            commentstring = commentstring +' , Asset Cost : '+ this.wiredApprovalData.Loan__r.Total_Asset_Cost__c;
        }
        if(this.wiredApprovalData.Loan__r.Total_No_of_Units__c != null && this.wiredApprovalData.Loan__r.Total_No_of_Units__c > 1 ){
            commentstring = commentstring +' , Number Of Assets : '+ this.wiredApprovalData.Loan__r.Total_No_of_Units__c;
        }
        const annualInterestRate = this.wiredApprovalData.Approved_Annual_Interest_Rate__c != null ? this.wiredApprovalData.Approved_Annual_Interest_Rate__c : this.wiredApprovalData.Requested_Annual_Interest_Rate__c;
        if(annualInterestRate != null){
            commentstring = commentstring +' , Offered AIR : '+ annualInterestRate;
        }
        if(this.PSL === 'NO' || this.PSL === 'YES'){
            commentstring = commentstring +' , PSL : '+ this.PSL;
        }
        if(this.MAS === 'NO' || this.MAS === 'YES'){
            commentstring = commentstring +' , MAS : '+ this.MAS;
        }
        if(this.MLS  === 'NO' || this.MLS === 'YES'){
            commentstring = commentstring +' , MLS : '+ this.MLS;
        }
        return commentstring;
    }

    //populate Approval comment for Personal Loan (BPL)
    prepropulateApprovalCommentPersonalLoan(){
        var commentstring = '';
       
        if(this.wiredApprovalData.Loan__r.Sanctioned_Loan_Amount__c != null && this.wiredApprovalData.Loan__r.Sanctioned_Loan_Amount__c != ''){
            commentstring = commentstring +'  Loan Amount : '+ this.wiredApprovalData.Loan__r.Sanctioned_Loan_Amount__c;
        }
        if(this.wiredApprovalData?.Loan__r.Tenure__c !== undefined){
            commentstring = commentstring +' , Tenure : '+ this.wiredApprovalData.Loan__r.Tenure__c;
        }
        if(this.wiredApprovalData?.Loan__r.Gross_LTV__c !== undefined){
            commentstring = commentstring +' ,Gross LTV : '+ this.wiredApprovalData.Loan__r.Gross_LTV__c;
        }
        const annualInterestRate = this.wiredApprovalData.Approved_Annual_Interest_Rate__c != null ? this.wiredApprovalData.Approved_Annual_Interest_Rate__c : this.wiredApprovalData.Requested_Annual_Interest_Rate__c;
        if(annualInterestRate != null){
            commentstring = commentstring +' , Offered AIR : '+ annualInterestRate;
        }
        if(this.PSL === 'NO' || this.PSL === 'YES'){
            commentstring = commentstring +' , PSL : '+ this.PSL;
        }
        if(this.MAS === 'NO' || this.MAS === 'YES'){
            commentstring = commentstring +' , MAS : '+ this.MAS;
        }
        if(this.MLS  === 'NO' || this.MLS === 'YES'){
            commentstring = commentstring +' , MLS : '+ this.MLS;
        }
        return commentstring;
    }

    //Pre-Populate Approval Comment when Credit Underwriter tries to Approve/Reject.
    prepropulateApprovalComment(){
        var isBPL = this.wiredApprovalData.Loan__r?.Sector__c == 'BPL'? true : false;
        
        var commentstring;

        if(isBPL){
            commentstring = this.prepropulateApprovalCommentPersonalLoan();
        }
        else{
            commentstring = this.prepropulateApprovalCommentVehicleLoan();
        }
        return commentstring;
    }

     //Pre-Populate Approval Comment when Credit Underwriter tries to Approve/Reject.
    prepropulateRejectReasonInComment(){
        var commentstring;

        if(this.value != null && this.value != ''){
            commentstring = 'Reject Reason : '+ this.value;
        }
        if(this.value1 != null && this.value1 != ''){
            commentstring = ' '+ this.value1;
        }

        return commentstring;
    }
    
    // MT-2404
    showReassignWindow(){
        this.showReassignSelecttionScreen = true;
    }

    handleCloseReassign(event){
        this.showReassignSelecttionScreen = false;
    }

    // MT-2404
    showDelegateOriginalWindow(){
        this.showDelegateReturnOriginalScreen = true;
    }

    handleCloseDelegateOriginal(event){
        this.showDelegateReturnOriginalScreen = false;
    }
    showReassginSpinner(event){
        this.showReassignSpinner = event.detail;
    }
    

    closeforwardmodal() {
        if (this.isForward) {
            this.isForward = false;
            this.showModal = true;
            this.showComment = true;
            this.showSpinner = true;
        }
        if (this.isReturn) {
            this.isReturn = false;
            this.showModal = true;
            this.showSpinner = true;
        }
        if (this.isReturnZero) {
            this.isReturnZero = false;
            this.showModal = true;
            this.showSpinner = true;
        }
    }
    forwardTheRecord(event) {
        var recId = event.target.name;
        for (let i = 0; i < this.objResponse.length; i++) {
            if (this.objResponse[i].recIdForObject === recId) {
                this.strActualUserName = this.objResponse[i].strApproverName;
                this.strDeviationRecordId = recId;
                this.strDeviationName = this.objResponse[i].strNameForObject;
                this.strObjectType = this.objResponse[i].strObjectName;
                this.LoanAmount = this.objResponse[i].LoanAmount;
    
            }
    
        }
        this.isReadonly = true;
        this.isForward = true;
        this.searchUser = true;
        this.showComment = true;
        this.boolReject = false;
        this.boolSendBack = false;
        this.businessUnit = false;
        this.strApprovalType = 'Refer';
    }
    // recallTheRecord(event) {
        //     var recId = event.target.name;
        //     this.boolReject = false;
        //     this.businessUnit = false;
        //     //  var strActualUserName = '';
        //     for (let i = 0; i < this.objResponse.length; i++) {
            //         if (this.objResponse[i].recIdForObject === recId) {
                //             this.strActualUserName = this.objResponse[i].strApproverName;
                //             this.strDeviationRecordId = recId;
                //             this.strDeviationName = this.objResponse[i].strNameForObject;
            //         }
    
        //     }
    //     this.showModal = false;
        //     this.showComment = true;
        //     this.strApprovalType = 'Removed';
    // }
    returnToLZeroUser(event) {
        var recId = event.target.name;
        // var strActualUserName = '';
        this.isReadonly = true;
        this.isReturnZero = true;
        this.boolReject = false;
        this.businessUnit = false;
        this.boolSendBack = true;
        for (let i = 0; i < this.objResponse.length; i++) {
            if (this.objResponse[i].recIdForObject === recId) {
                this.strActualUserName = this.objResponse[i].strApproverName;
                this.strDeviationRecordId = recId;
                this.strDeviationName = this.objResponse[i].strNameForObject;
                this.strObjectType = this.objResponse[i].strObjectName;
                this.LoanAmount = this.objResponse[i].LoanAmount;
            }
    
        }
        this.showComment = true;
        this.searchUser = false;
        this.strApprovalType = 'Send Back';
        //Pre-Populate Approval Comment when Credit UNderwriter tries to Approve or Reject
        if(this.currentApprover == USER_ID){     
            this.loanParam = this.prepropulateApprovalComment();
        }
    }
    
    
    /* 
    To submit the record for approval
    */
    async submitForApproval() {
        //PL-1943 START
        if (this.isDocumentUploading || this.isDocumentConfigLoading) {
            this.showToast('Documents', 'Please wait for document processing to finish.', 'error');
            return;
        }
        //PL-1943 END
        
        if (!this.isSubmited) {
            this.isSubmited = true;
            
        let blnErrorComments = false;
        let blnErrorBusiness = false;
        if (this.strComment === null || this.strComment === undefined || this.strComment === '') {
            this.strComment = '';
        }
        if((this.strComment.length < 20 || this.strComment.length > 2000)){
            this.isSubmited = false;
            blnErrorComments = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Comments should be between 20 to 2000 Characters',
                    variant: 'error'
                })
            );
        }
        if(this.isPaxplAssignToBE === true){
            if(!this.beSapCode || this.beSapCode.trim() === ''){
                this.isSubmited = false;
                blnErrorComments = true;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'BE SAP Code is mandatory.',
                        variant: 'error'
                    })
                );
            }else{
                try {
                    const userIdFromSap = await getUserIdByBeSapCode({ beSapCode: this.beSapCode.trim() });
                    if(!userIdFromSap){
                        this.isSubmited = false;
                        blnErrorComments = true;
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Error',
                                message: 'No active user found for entered BE SAP Code.',
                                variant: 'error'
                            })
                        );
                    }else{
                        this.nextApproverId = userIdFromSap;
                    }
                } catch (error) {
                    this.isSubmited = false;
                    blnErrorComments = true;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: 'Unable to validate BE SAP Code.',
                            variant: 'error'
                        })
                    );
                }
            }
        }
        if (this.strApprovalType === 'Reject') {
    
            if (!this.isPaxplProduct && this.value === CHANGE_OF_BUSINESS_UNIT && (this.value1 === '' || this.value1 === undefined)) {
                blnErrorBusiness = true;
                this.isSubmited = false;
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: BUSINESS_UNIT_MANDATORY,
                    variant: 'error'
                }),
                );
            }
            if(!this.isPaxplProduct && (this.value === ''|| this.value === undefined)){
                this.isSubmited = false;
                blnErrorComments = true;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'Rejected reason is mandatory.',
                        variant: 'error'
                    })
                );
            }
            // Added as part of MT-14834 story
            if(this.wiredApprovalData.Type__c === 'Pre-DO Approval' && this.wiredApprovalData.Loan__r.Cash_Flow_Collectible__c === 'Yes'){
                // calling the apex method to check the active IHM Receipts
                const result = await checkActiveIHMReceipts({ applicationId: this.recordId });
                let message = '';
                if (result && (result.success && result.hasActiveReceipts) || !result.success) {
                    this.isSubmited = false;
                    blnErrorComments = true;
                    if((result.success && result.hasActiveReceipts)){
                        message = this.label.ACTIVE_IHM_RECEIPTS_APPROVAL_REJECT_ERROR;
                    }else if(!result.success){
                        message = result.errorMessage;
                    }
                    this.showSpinner = false;
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error',
                        message: message || 'Error checking IHM receipts. Please try again.',
                        variant: 'error',
                        mode: 'sticky'
                    }));
                }
            }
        }
        if (this.strApprovalType === 'Send Back' && this.isPaxplAssignToBE !== true) {
    
            if(this.sendBackReason === ''|| this.sendBackReason === undefined){
                this.isSubmited = false;
                blnErrorComments = true;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'Send back reason is mandatory.',
                        variant: 'error'
                    })
                );
            }
        }
        console.log(this.ShowHighestApprovalComponent);
        console.log(this.showCreditList);
        if( (this.ShowHighestApprovalComponent || this.showCreditList) && (this.nextApproverId === '' || this.nextApproverId === null || this.nextApproverId === undefined)){
            blnErrorComments = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'An approver must be selected before submitting for approval.',
                    variant: 'error'
                })
            );
            this.isSubmited = false;
        }

        if(this.showForwardLookup && (this.nextApproverId === '' || this.nextApproverId === null || this.nextApproverId === undefined)){
            blnErrorComments = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please select user to forward.',
                    variant: 'error'
                })
            );
            this.isSubmited = false;
        }

        if(this.fileUploaded !== true && this.dealerRecommendedValue === "Yes" && this.dealerRecommentOldValue === "No"){
            blnErrorComments = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please upload the Dealer recommendation letter',
                    variant: 'error'
                })
            );
            this.isSubmited = false;
        }
        // PL-2111
        const isNameMismatchRestricted = this.isPaxplProduct &&
            this.uploadRestriction?.data?.fields.Restrict_Name_Mismatch_Upload__c.value === true;
        if(isNameMismatchRestricted && this.isPaxplAssignToBE !== true &&
            (this.strApprovalType === 'Approve' || this.strApprovalType === 'Reject')){
            let validationMessage = '';
            try{
                await Promise.all([
                    refreshApex(this.queryVerificationResult),
                    refreshApex(this.nameMismatchUndertaking)
                ]);
                if(this.queryVerificationResult?.error || this.nameMismatchUndertaking?.error){
                    validationMessage = 'Unable to verify CPV and Name Mismatch Undertaking details. Please refresh and try again.';
                }else if(this.isActiveQueryVerificationPresent !== true){
                    validationMessage = 'Active CPV Query Verification is required before approving or rejecting this application.';
                }else if(this.nameMismatchUndertaking?.data !== true){
                    validationMessage = 'Name Mismatch Undertaking document is required before approving or rejecting this application.';
                }
            }catch(error){
                validationMessage = 'Unable to verify CPV and Name Mismatch Undertaking details. Please refresh and try again.';
            }
            if(validationMessage){
                blnErrorComments = true;
                this.isSubmited = false;
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: validationMessage,
                    variant: 'error'
                }));
            }
        }
        if(this.isPaxplProduct && !isNameMismatchRestricted && this.isPaxplAssignToBE !== true && this.isCpvFileRequired && !this.selectedPaxplFile){
            blnErrorComments = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please upload the CPV Report document',
                    variant: 'error'
                })
            );
            this.isSubmited = false;
        }
        
        //PL-1943 START
        if (!blnErrorComments && !blnErrorBusiness && !this.isPaxplAssignToBE) {
            try {
                const documents = await this.loadConfiguredDocuments();
                const missing = documents.filter(document => document.mandatory &&
                    !document.uploaded && !this.configuredDocumentSelections[document.key]?.file);
                if (missing.length) {
                    throw new Error('Please select files for the mandatory documents: ' + missing.map(document => document.label).join(', '));
                }
            } catch (error) {
                blnErrorComments = true;
                this.isSubmited = false;
                this.showToast('Documents', error?.body?.message || error?.message || 'Unable to verify mandatory documents.', 'error');
            }
        }
        //PL-1943 END
         console.log('this.fileUploaded' + this.fileUploaded);

        if (blnErrorComments === false && blnErrorBusiness === false) {
            this.showSpinner = true;
            if(this.isPaxplProduct && !isNameMismatchRestricted && this.isPaxplAssignToBE !== true && this.selectedPaxplFile) { // PL-2111
                this.uploadCPVReportAndContinue();
            } else {
                this.uploadConfiguredDocumentsAndContinue(); //PL-1943: Upload selected metadata documents before approval.
            }
        }
        }
    }

    handleDealerRecommendationAndProceed() {
        // If dealer recommendation is checked and file uploaded, upload to DMS first
        if(this.showDocumentUploadOption && this.fileUploaded) {
            console.log('Uploading dealer recommendation document before approval...');
            this.addDmsDocument(this.documentChecklists[0]);
            // Note: Actual approval is now triggered from addDmsDocument() after successful upload
        } else if(this.showDocumentUploadOption && !this.fileUploaded) {
            // Dealer recommendation checked but no document uploaded
            // Update the fields and proceed with approval
            console.log('Updating dealer recommendation fields without document upload...');
            this.updateDealerRecommendationFields();
        } else {
            // No dealer recommendation selected, proceed normally
            this.proceedWithApproval();
        }
    }

    uploadCPVReportAndContinue() {
        const file = this.selectedPaxplFile;
        if(!file) {
            this.isSubmited = false;
            this.showSpinner = false;
            this.showToast('Error', 'Please upload the CPV Report document', 'error');
            return;
        }

        const reader = new FileReader();
        reader.onload = () => {
            const base64 = reader.result ? reader.result.split(',')[1] : null;
            if(!base64) {
                this.isSubmited = false;
                this.showSpinner = false;
                this.showToast('Error', 'Unable to read CPV Report file content. Please re-upload and try again.', 'error');
                return;
            }

            getCPVReportDocCheckList({
                fileName: file.name,
                loanApplicationId: this.recordId,
                contentType: file.type
            })
            .then(docChecklist => {
                return uploadDocument({
                    base64: base64,
                    recordId: this.recordId,
                    documentChecklistRecord: docChecklist
                });
            })
            .then(uploadResult => {
                if(uploadResult?.success === true) {
                    this.uploadConfiguredDocumentsAndContinue(); //PL-1943: Continue with selected metadata documents after CPV.
                } else {
                    throw new Error(uploadResult?.message || 'CPV Report upload failed.');
                }
            })
            .catch(error => {
                let message = 'An unknown error occurred while uploading CPV Report.';
                if(error?.message) {
                    message = error.message;
                } else if(error?.body?.message) {
                    message = error.body.message;
                }
                this.isSubmited = false;
                this.showSpinner = false;
                this.showToast('CPV Report Upload Failed', message, 'error');
            });
        };

        reader.readAsDataURL(file);
    }

    /**
     * AC12: Extracted approval logic into separate method
     * This allows us to call it either directly or after document upload
     */
    proceedWithApproval() {
            var approveRecordWrapper = {
                strRecordId: this.strDeviationRecordId,
                strActualApproverName: this.strActualUserName,
                strComment: this.strComment,
                strApprovalType: this.strApprovalType,
                strObjectType: this.strObjectType,
                loanAmount: this.LoanAmount,
                boolReturnToL0: this.isReturnZero,
                isFinalApproval : this.finalApproval,
                isUWApproval : this.isFCUApproval,
                nextApprover : this.nextApproverId,
                chApprovalRequired : this.chApprovalRequired,
                loanParameter : this.loanParam,
                forwordApproval : this.blnShowForwordApproval,
                sendBackReason:this.sendBackReason,
                rejectReason : this.value,
                businessUnit : this.value1,
                beSapCode : this.beSapCode
            };
            approveTheRecord({ approveRecordWrapper: approveRecordWrapper })
                .then(result => {
                    if (result === undefined || result === null) {
                        this.isSubmited = false;
                        this.showModal = false;
                        this.errorMsgForUI = 'Error Approving the record';
                        this.showError = true;
                        this.showSpinner = false;
                    } else {
                        if (result === 'User is not allowed to Approve this record.') {
                            this.isSubmited = false;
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
    
                        } else if(result == 'Unable to find Approver'){
                            this.isSubmited = false;
                            const event = new ShowToastEvent({
                                title: 'Error Approving the record' ,
                                message: 'Unable to find the next Approver',
                                variant: 'Error',
                                mode: 'dismissable'
                            });
                            this.dispatchEvent(event);
                            this.showSpinner = false;
                        }
                        else if(result.includes('Action blocked :')){
                            console.log(result);
                            this.isSubmited = false;
                            const event = new ShowToastEvent({
                                title: 'Error Approving the record' ,
                                message: result,
                                variant: 'Error',
                                mode: 'dismissable'
                            });
                            this.dispatchEvent(event);
                            this.showSpinner = false;
                        }
                        else {
                            this.errorMsgForUI = '';
                            this.showError = false;
                            this.showComment = false;
                            let strAppType = '';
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
                            if(result === 'Forword'){
                                strAppType = 'Forwarded';
                            }
                            const event = new ShowToastEvent({
                                title: 'Record ' + strAppType,
                                message: 'The loan Application has been ' + strAppType,
                                variant: 'success',
                                mode: 'dismissable'
                            });
                            this.strDeviationName = '';
                            this.isSubmited = false;
                            this.strDeviationRecordId = '';
                            this.strComment = '';
                            this.strObjectType = '';
                            this.LoanAmount = 0;
                            this.strApprovalType = '';
                            this.searchUser = false;
                            this.dispatchEvent(event);
                            this.refreshComponent();
                        }
                    }
                })
                .catch(error => {
                    this.isSubmited = false;
                    console.log('error' , error);
                    this.showModal = false;
                    this.showError = true;
                    let errorMessages = reduceErrors(error);
                    this.errorMsgForUI = errorMessages ? errorMessages.join(',') : 'Something went wrong !';
                    this.showSpinner = false;
                    const event = new ShowToastEvent({
                        title: 'Record ' + this.strApprovalType,
                        message: this.errorMsgForUI,
                        variant: 'Error',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
                })
    }
        
    handleUser(event) {
        this.userId = event.detail;
        this.referredUserId = event.detail;
    
    }
    async referralApproval() {
        this.showSpinner = true;
        let blnErrorRefer = false;
    
        if (this.strComment.length < 20 || this.strComment.length > 2000) {
            blnErrorRefer = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Comments should be between 20 to 2000 Characters',
                    variant: 'error'
                })
            );
            this.showSpinner = false;
        }
        if (this.referredUserId === '' || this.referredUserId === null || this.referredUserId === undefined) {
            blnErrorRefer = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please make sure that the user whom you are referring is selected',
                    variant: 'error'
                })
            );
            this.showSpinner = false;
        }
        if (blnErrorRefer === false) {
            referralApproval({ userId: this.userId, recordId: this.recordId, referComments: this.strComment })
            .then(result => {
                console.log(result);
                if(result == 'refered'){
                    this.blnReferredLocked = false;
                            this.errorMsgForUI = '';
                            this.showError = false;
                            this.showComment = false;
                            this.showModal = true;
                            this.referredUserId = '';
                    this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Record has been referred',
                        variant: 'success'
                    })
                    );
                    setTimeout(() => {
                        this.refreshComponent();
                        this.showSpinner = false;
                    }, 500);
                }else if(result.includes('Action blocked :')){
                    console.log(result);
                            const event = new ShowToastEvent({
                                title: 'Error Refering the record' ,
                                message: result,
                                variant: 'Error',
                                mode: 'dismissable'
                            });
                    this.dispatchEvent(event);
                    this.showSpinner = false;        
                }
            })                
        }
    }
    
    referralComment() {
        this.showSpinner = true;
        let blnErrorRefer = false;
        if (this.strComment.length < 20 || this.strComment.length > 2000) {
    
            blnErrorRefer = true;
    
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Comments should be between 20 to 2000 Characters',
                    variant: 'error'
                })
            );
            this.showSpinner = false;
        }
       
        if (blnErrorRefer === false) {
            if (this.referredUserId === '' || this.referredUserId === null || this.referredUserId === undefined){
               // try {
                this.showSpinner = true;
                    createCommentsForApprovalOfLoan({
                        strLoanId: this.recordId, strAction: 'Referred Comments', strComments: this.strComment, strFromUserId: USER_ID, strToUserId: this.currentApprover,
                        strFromUserLevel: this.currentApproverLevel, strToUserLevel: '', strScheme: '', strProcessInstanceId: '', strType: 'Sales', delegationLoanAmount: null, idDelegationFor: null,
                        strStage: ''})
                    .then(result => {
                        
                        this.blnReferredLocked = true;
                        this.showComment = false;
                        this.boolReferral = false;
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Success',
                                message: 'Comments added',
                                variant: 'success'
                            })
                        );
                        
                        setTimeout(() => {
                            this.refreshComponent();
                            this.showSpinner = false;
                        }, 500);
                    })
                    .catch(error => {
                        console.log(error);
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Error adding comments',
                                message: 'Error',
                                variant: 'error'
                            })
                        );
                        this.showSpinner = false;
                    });
// } catch (error) {
                //     this.dispatchEvent(
                //         new ShowToastEvent({
                //             title: 'Error adding comments',
                //             message: 'Error',
                //             variant: 'error'
                //         })
                //     );
                //     this.showSpinner = false;
                // }

            }else{
                referralApproval({ userId: this.referredUserId, recordId: this.recordId, referComments: this.strComment })
                .then(result => {
                     if(result == 'refered'){
                    this.blnReferredLocked = true;
                    this.showComment = false;
                    this.boolReferral = false;
                    this.referredUserId = '';
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: 'Successfully added comments and refered to next user.',
                            variant: 'Success'
                        })
                    );
                    console.log('ELSE',this.showComment);
                    setTimeout(() => {
                        this.refreshComponent();
                        this.showSpinner = false;
                    }, 500); 
                }else if(result.includes('Action blocked :')){
                    console.log(result);
                            const event = new ShowToastEvent({
                                title: 'Error Refering the record' ,
                                message: result,
                                variant: 'Error',
                                mode: 'dismissable'
                            });
                    this.dispatchEvent(event);
                    this.showSpinner = false;        
                }
                })
                
                .catch(error => {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error adding comments',
                            message: 'Error',
                            variant: 'error'
                        })
                    );
                    this.showSpinner = false;
                });
                           
            }
        }
    }
    
    
    handleClose(){
        this.camReportUrl = '';
    }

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
    
    handleCamReportViewed(event){
        const { viewed } = event.detail;
        setTimeout(() => {
                console.log('Event received:1', viewed);
                //this.showApprovalButtons = true;
                refreshApex(this.wiredApprovalDataResult);
        }, 4000); // Delay of 2000 milliseconds (2 seconds)

        
    }

    handleCommentChange(event) {
        this.strComment = event.detail.comment;
    }

    forwordApproval(event){
        var recId = event.target.name;
        this.showSpinner = true;
        this.showComment = true;
        console.log('ForwerdApproval');
        this.showForwardLookup =true;
        this.strApprovalType = 'Forword';
        this.strDeviationRecordId = recId;
        this.showSpinner = false;
        this.isPaxplAssignToBE = false;

         //Pre-Populate Approval Comment when Credit UNderwriter tries to Approve or Reject
        if(this.currentApprover == USER_ID){     
            this.loanParam = this.prepropulateApprovalComment();
        }
    }

    handleTypeahead(event){
        let searchString = event.detail;
        if(searchString.length > 2){
            forwordCreditApproval({ userId:  USER_ID, highestCreditRole: this.wiredApprovalData.Highest_Credit_Approving_Authority_Level__c, 
                searchString : searchString,becode : this.becode, applicationId: this.recordId}) //becode added as per MT-17025 //PL-2163
            .then(result => {
                let data = JSON.parse(result);
                this.showSpinner = false;
                let forwardUsersList = data.approversMap;
                this.forwardUsers  = Object.entries(forwardUsersList).map(([label, value]) => ({ label, value }));
            })
            .catch(error => {
                console.log(error);
                this.showSpinner = false;
            });
        }
    }

    handleForwardUser(event){
        this.nextApproverId = event.detail;
        this.forwardUserId = event.detail;
        console.log(this.forwardUserId);
    }

    handlePaxplAssignToBE(event){
        const recId = event.target.name;
        for (let i = 0; i < this.objResponse.length; i++) {
            if (this.objResponse[i].recIdForObject === recId) {
                this.strActualUserName = this.objResponse[i].strApproverName;
                this.strDeviationRecordId = recId;
                this.strDeviationName = this.objResponse[i].strNameForObject;
                this.strObjectType = this.objResponse[i].strObjectName;
                this.LoanAmount = this.objResponse[i].LoanAmount;
            }
        }
        this.isReadonly = true;
        this.showComment = true;
        this.searchUser = false;
        this.boolReject = false;
        this.boolSendBack = false;
        this.businessUnit = false;
        this.showForwardLookup = false;
        this.strApprovalType = 'Send Back';
        this.isReturnZero = true;
        this.isPaxplAssignToBE = true;
        this.beSapCode = this.wiredApprovalData?.BE_SAP_Code__c || '';
    }

    handleBeSapCodeChange(event){
        this.beSapCode = event.target.value;
    }

    get showConfiguredDocumentUpload() {
    return true; //PL-1943: Temporary testing override.
}
    //PL-1943 START
    get showConfiguredDocumentUpload2() {
        return !this.isPaxplAssignToBE &&
            this.uploadRestriction?.data?.fields.Restrict_Name_Mismatch_Upload__c.value !== true &&
            (this.isDocumentConfigLoading || !!this.documentConfigError || this.configuredDocuments.length > 0);
    }

    get configuredDocumentOptions() {
        return this.configuredDocuments.map(document => ({
            value: document.key,
            label: document.label
        }));
    }

    get configuredDocumentControlsDisabled() {
        return this.isSubmited || this.isDocumentUploading || this.isDocumentConfigLoading ||
            !!this.documentConfigError || !this.configuredDocuments.length;
    }

    get configuredFileDisabled() {
        return this.configuredDocumentControlsDisabled || !this.selectedConfiguredDocument;
    }

    get selectedConfiguredFileName() {
        return this.configuredDocumentSelections[this.selectedConfiguredDocument]?.file?.name || '';
    }

    async loadConfiguredDocuments() {
        const applicationId = this.recordId;
        const request = ++this.documentConfigRequest;
        if (this.documentConfigRecordId !== applicationId) {
            // A different application must never inherit this application's files.
            this.configuredDocuments = [];
            this.configuredDocumentSelections = {};
            this.selectedConfiguredDocument = '';
            this.documentConfigRecordId = applicationId;
        }
        this.isDocumentConfigLoading = true;
        this.documentConfigError = '';
        try {
            const documents = await getConfiguredApprovalDocuments({ loanApplicationId: applicationId });
            if (request !== this.documentConfigRequest || applicationId !== this.recordId) {
                throw new Error('Application changed. Please retry.');
            }
            this.configuredDocuments = documents || [];
            if (!this.configuredDocuments.some(document => document.key === this.selectedConfiguredDocument)) {
                this.selectedConfiguredDocument = '';
            }
            return this.configuredDocuments;
        } catch (error) {
            if (request === this.documentConfigRequest && applicationId === this.recordId) {
                this.documentConfigError = error?.body?.message || error?.message || 'Unable to load document configuration.';
                this.configuredDocuments = [];
            }
            throw error;
        } finally {
            if (request === this.documentConfigRequest) this.isDocumentConfigLoading = false;
        }
    }

    handleConfiguredDocumentChange(event) {
        if (this.configuredDocumentControlsDisabled) return;
        this.selectedConfiguredDocument = event.detail.value;
        const input = this.template.querySelector('lightning-input[data-id="configuredDocumentFile"]');
        // Clear only the native picker so a file is never attributed to another document.
        // Stored file selections remain available when switching back or cancelling approval.
        if (input) input.value = '';
    }

    handleConfiguredFileChange(event) {
        if (this.configuredFileDisabled) return;
        const file = event.target.files?.[0];
        if (!file) return;
        this.configuredDocumentSelections = {
            ...this.configuredDocumentSelections,
            [this.selectedConfiguredDocument]: { file, checklist: null, uploaded: false }
        };
    }

    get configuredSelectedFiles() {
        return this.configuredDocuments
            .filter(document => this.configuredDocumentSelections[document.key]?.file)
            .map(document => ({
                key: document.key,
                label: document.label,
                fileName: this.configuredDocumentSelections[document.key].file.name
            }));
    }

    handleRemoveConfiguredFile(event) {
        if (this.configuredDocumentControlsDisabled) return;
        const key = event.currentTarget.dataset.documentKey;
        if (!key) return;
        const selections = { ...this.configuredDocumentSelections };
        delete selections[key];
        this.configuredDocumentSelections = selections;
        if (key === this.selectedConfiguredDocument) {
            const input = this.template.querySelector('lightning-input[data-id="configuredDocumentFile"]');
            if (input) input.value = '';
        }
    }

    readConfiguredDocument(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                const base64 = typeof reader.result === 'string' ? reader.result.split(',')[1] : null;
                if (base64) resolve(base64);
                else reject(new Error('Unable to read selected file content.'));
            };
            reader.onerror = () => reject(new Error('Unable to read selected file.'));
            reader.onabort = () => reject(new Error('File reading was interrupted.'));
            reader.readAsDataURL(file);
        });
    }

    async uploadConfiguredDocumentsAndContinue() {
        const applicationId = this.recordId;
        let currentLabel = 'Document';
        try {
            if (!this.isPaxplAssignToBE && this.showConfiguredDocumentUpload) {
                const selectedDocuments = this.configuredDocuments.filter(document =>
                    this.configuredDocumentSelections[document.key]?.file);
                if (selectedDocuments.length) {
                    this.isDocumentUploading = true;
                    for (const document of selectedDocuments) {
                        currentLabel = document.label;
                        const key = document.key;
                        const selection = this.configuredDocumentSelections[key];
                        // Skip files uploaded successfully on an earlier Submit attempt.
                        if (selection.uploaded === true) continue;
                        const base64 = await this.readConfiguredDocument(selection.file);
                        // Revalidate eligibility and reuse the latest checklist through existing Apex.
                        const checklist = await getConfiguredDocumentChecklist({
                            fileName: selection.file.name,
                            loanApplicationId: applicationId,
                            contentType: selection.file.type,
                            documentKey: key
                        });
                        if (!checklist) throw new Error('Document checklist could not be prepared.');
                        if (applicationId !== this.recordId) throw new Error('Application changed. Please retry.');
                        const result = await uploadDocument({ base64, recordId: applicationId, documentChecklistRecord: checklist });
                        if (result?.success !== true) throw new Error(result?.message || 'Document upload failed.');
                        if (applicationId !== this.recordId) throw new Error('Application changed. Please retry.');
                        // Keep the selection; neither upload nor approval clears these files.
                        this.configuredDocumentSelections = {
                            ...this.configuredDocumentSelections,
                            [key]: { ...selection, checklist, uploaded: true }
                        };
                    }
                    // Verify saved identifiers, including when retrying a previously successful upload.
                    const documents = await this.loadConfiguredDocuments();
                    const unverified = selectedDocuments.filter(selected =>
                        !documents.some(document => document.key === selected.key && document.uploaded));
                    if (unverified.length) {
                        throw new Error('Saved upload could not be verified for: ' +
                            unverified.map(document => document.label).join(', ') +
                            '. Please refresh and check the document.');
                    }
                }
            }
            if (applicationId !== this.recordId) throw new Error('Application changed. Please retry.');
            this.handleDealerRecommendationAndProceed();
        } catch (error) {
            if (applicationId === this.recordId) {
                this.isSubmited = false;
                this.showSpinner = false;
                this.showToast(currentLabel + ' Upload Failed', error?.body?.message || error?.message ||
                    'Unable to upload the document.', 'error');
            }
        } finally {
            this.isDocumentUploading = false;
        }
    }
    //PL-1943 END
    handlePaxplFileChange(event){
        const files = event.target.files;
        this.selectedPaxplFile = (files && files.length > 0) ? files[0] : null;
        this.selectedPaxplFileName = this.selectedPaxplFile ? this.selectedPaxplFile.name : '';
    }

    handleRemovePaxplFile(){
        this.selectedPaxplFile = null;
        this.selectedPaxplFileName = '';
        const fileInput = this.template.querySelector('[data-id="paxplCpvFile"]');
        if(fileInput){
            fileInput.value = '';
        }
    }

    handleCreditC1UserSelection(event){
        // key = userId when selected; null when user clears the selection
        this.nextApproverId = (event.detail && event.detail.key) ? event.detail.key : null;
        console.log('handleCreditC1UserSelection nextApproverId:', event.detail.key);
        console.log('handleCreditC1UserSelection nextApproverId:', this.nextApproverId);
    }

    handleSubmit() {
        const child = this.template.querySelector('c-document-upload-on-check');
        
        if (!child.validate()) {
            // Prevent submit
            return;
        }

        const docs = child.getUploadedDocs();
        console.log('Uploaded Docs: ', docs);

        // Continue your logic...
    }

    handleCheckBox(event){
        this.dealerRecommendedValue = event.detail.value;
        console.log( this.dealerRecommendedValue);
        console.log(event.detail.value);
    }   
    
    handleDocUpload(event){

        console.log('Uploaded Docs: ', event.detail);
        if(event.detail && event.detail.length > 0 && event.detail[0].fileUploaded === true){
            this.fileUploaded = true;
            let docs = event.detail;
            
            // If an existing document checklist exists, add its Id to replace it instead of creating new one
            if(this.existingDocumentInfo?.documentId) {
                docs[0].Id = this.existingDocumentInfo.documentId;
            }
            
            this.documentChecklists = docs;
            console.log(this.documentChecklists[0].base64);
        } else {
            // Document was removed or invalid
            this.fileUploaded = false;
            this.documentChecklists = [];
            console.log('Document upload cleared');
        }
    }
    
    handleDocRemoved(event){
        console.log('Document Removed: ', event.detail);
        this.fileUploaded = false;
        this.documentChecklists = [];
    }

    addDmsDocument(documentChecklistRecord) {
        console.log('documentChecklistRecord',documentChecklistRecord);
        let documentId;
        documentChecklistRecord.isInitialStage = false;
        documentChecklistRecord.Document_Name__c = documentChecklistRecord.filename;
        const base64 = documentChecklistRecord.base64;
         console.log('DMSCALL');
        delete documentChecklistRecord.base64;
        console.log('filename' + documentChecklistRecord.Document_Name__c);
        console.log('filename' + this.recordId);
        console.log('documentChecklistRecord.Content_Type__c' + documentChecklistRecord.Content_Type__c);


        // Call unified method with existingDocumentChecklistId parameter
        // If Id is provided, method will query existing record with all DMS fields
        // If Id is null, method will create a new document checklist record
        const checklistPromise = getDealerRecommendationDocCheckList({
            fileName: this.label.DEALER_RECOMMENDATION_LETTER_FILE_NAME,
            loanApplicationId: this.recordId,
            contentType: documentChecklistRecord.Content_Type__c,
            existingDocumentChecklistId: documentChecklistRecord.Id || null
        });

        checklistPromise
            .then(result => {
                console.log('docchecklist', JSON.stringify(result));
                documentId = result.Id || documentChecklistRecord.Id; // fallback if no new ID
                console.log('base64'+ base64);
                if (base64) {
                    return uploadDocument({
                        base64: base64,
                        recordId: this.recordId,
                        documentChecklistRecord: result
                    });
                } else {
                    return Promise.resolve({success: false, message: 'No file content to upload'});
                }
                
            })
            .then(uploadResult => {
                console.log('Upload Result:', uploadResult);
                
                // Check if upload was successful based on API response
                if(uploadResult?.success === true) {
                    this.documentChecklists[0].isCompleted = true;
                    this.documentChecklists[0].previewUrl = '/apex/DocumentViewer?recordId='+documentId;
                    this.documentChecklists[0].showPreview = true;
                    console.log('File Uploaded Successfully - Status Code:', uploadResult.statusCode);
                    
                    // Update existingDocumentInfo to show uploaded document in child component
                    this.existingDocumentInfo = {
                        documentName: this.documentChecklists[0].filename,
                        previewUrl: '/apex/DocumentViewer?recordId='+documentId
                    };
                    
                    // AC12: After successful document upload, update dealer recommendation flags
                    // Use reusable method with document ID
                    this.updateDealerRecommendationAndProceed(documentId);
                } else {
                    // Upload failed - throw error to be caught by catch block
                    const errorMsg = uploadResult?.message || 'Document upload failed';
                    throw new Error(errorMsg);
                }
            })
            .catch(error => {
                console.error('Error in document upload process:', error);
                
                // Extract meaningful error message from different error formats
                let message = 'An unknown error occurred while uploading the document.';
                if(error?.message) {
                    message = error.message;
                } else if(error?.body?.message) {
                    message = error.body.message;
                }

                // Show user-friendly error toast with sticky mode so user can read it
                this.showToast('Document Upload Failed', message, 'error');
                
                // Reset component state to allow retry
                this.disableActions = false;
                this.isSubmited = false;
                this.showSpinner = false;
                this.showModal = true; // Keep modal open so user can retry
                
                // Reset document upload state to allow re-upload
                if(this.documentChecklists.length > 0) {
                    this.documentChecklists[0].isCompleted = false;
                    this.documentChecklists[0].showPreview = false;
                }
            });
    }

    showToast(title, message, variant){
        const toastConfig = {
            title,
            message,
            variant
        };
        
        // Make error toasts sticky so users can read the full message
        if(variant === 'error') {
            toastConfig.mode = 'sticky';
        } else {
            toastConfig.mode = 'dismissable';
        }
        
        this.dispatchEvent(
            new ShowToastEvent(toastConfig)
        );
    }

    /**
     * @description Fetch dealer recommendation limit information in real-time
     * AC7: Display utilized and available limit for the dealer to underwriter
     * @author Story Implementation - Dealer Green Channel
     */
    fetchDealerLimitInfo() {
            getDealerRecommendationLimitInfo({
                dealerCode: this.dealerCode,
                dealerRecommendationLimit: this.loanAssetData.Dealer_Recommendation_Limit__c
            })
            .then(result => {
                this.dealerLimitInfo = result;
            })
            .catch(error => {
                this.showToast('Error', 'Unable to fetch dealer recommendation limit information', 'error');
            });
    }
    
    /**
     * @description Fetch existing dealer recommendation document if already uploaded
     * Display document name with preview link when dealer is already recommended
     * @author Enhancement - Display Existing Dealer Recommendation
     */
    fetchExistingDealerRecommendationDoc() {
        getExistingDealerRecommendationDoc({
            loanApplicationId: this.recordId
        })
        .then(result => {
            if(result?.documentId) {
                // Structure the data in wrapper format expected by child component
                // Include documentId so that when user uploads new document, it replaces the existing one
                this.existingDocumentInfo = {
                    documentId: result.documentId,
                    documentName: result.documentName,
                    previewUrl: result.previewUrl
                };
            } else {
                this.existingDocumentInfo = {};
            }
        })
        .catch(error => {
            this.existingDocumentInfo = null;
        });
    }

    /**
     * @description Update dealer recommendation fields without document upload
     * This handles the scenario where another approver checks dealer recommendation
     * but doesn't upload a document (document may already be uploaded by previous user)
     * @author Enhancement - Dealer Recommendation for Another Approval
     */
    updateDealerRecommendationFields() {
        // Use reusable method without document ID (null)
        this.updateDealerRecommendationAndProceed(null);
    }

    /**
     * @description Reusable method to update dealer recommendation and proceed with approval
     * Consolidates the common logic used by both document upload and non-upload scenarios
     * @param {String} documentChecklistId - ID of uploaded document checklist (null if no document)
     * @author Enhancement - Dealer Recommendation Refactoring
     */
    updateDealerRecommendationAndProceed(documentChecklistId) {
        handleDealerRecomendation({
            recomendationFlag: this.dealerRecommendedValue === "Yes" && this.dealerRecommentOldValue === "No" ? true : false,
            approvalId: this.wiredApprovalData.Id,
            OppId: this.recordId,
            currentDocumentChecklistId: documentChecklistId
        })
        .then(result => {
            const logMessage = documentChecklistId 
                ? 'Dealer recommendation updated successfully after document upload'
                : 'Dealer recommendation updated successfully without document upload';
            console.log(logMessage);
            
            // Now proceed with the approval process
            console.log('Proceeding with approval...');
            this.proceedWithApproval();
        })
        .catch(error => {
            console.error('Error updating dealer recommendation:', error);
            
            // Show error to user
            let errorMessage = 'Failed to update dealer recommendation. ';
            if(error?.body?.message) {
                errorMessage += error.body.message;
            } else {
                errorMessage += 'Please try again or contact administrator.';
            }
            
            this.showToast('Error', errorMessage, 'error');
            
            // Reset component state to allow retry
            this.isSubmited = false;
            this.showSpinner = false;
            this.showModal = true; // Keep modal open so user can retry
            
            // Reset document upload state if applicable
            if(documentChecklistId && this.documentChecklists.length > 0) {
                this.documentChecklists[0].isCompleted = false;
                this.documentChecklists[0].showPreview = false;
            }
        });
    }


     // ─── Modal controls ──────────────────────────────────────────────────────
    openModal() {
        this.bureauPayload = null;
        this.isModalOpen   = true;
    }
 
    closeModal() {
        this.isModalOpen = false;
    }

    handleBureauValidated(event){
        console.log('bureauvalidated');
        this.isModalOpen = !event.detail;
    }
    }