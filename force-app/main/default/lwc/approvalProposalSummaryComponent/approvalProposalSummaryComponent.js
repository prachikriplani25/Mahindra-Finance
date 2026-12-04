import { LightningElement ,api,track} from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import USER_ID from '@salesforce/user/Id';

//importing all Apex methods
import saveData from '@salesforce/apex/ProposalSummeryTableController.saveData';
import saveRatiosData from '@salesforce/apex/ProposalSummeryTableController.saveRatiosData';
import additionalParemeters from '@salesforce/apex/ProposalSummeryTableController.displayAdditionalParameters'

//importing all Custom labels
import CHANGE_TO_HEADER from '@salesforce/label/c.LWC_Approval_Header_ChangeTo';
import OFFERED_HEADER from '@salesforce/label/c.LWC_Approval_Header_Offered';
import PARAMETERS_HEADER from '@salesforce/label/c.LWC_Approval_Header_Parameters';
import RATIO_PARAMETERS_HEADER from '@salesforce/label/c.LWC_Approval_Header_Ratio_Parameters';
import RATIO_VALUES_HEADER from '@salesforce/label/c.LWC_Approval_Header_Ratio_Values';
import REQUESTED_HEADER from '@salesforce/label/c.LWC_Approval_Header_Requested';
import TYPE_HEADER from '@salesforce/label/c.LWC_Approval_Header_Type';
import STATUS_HEADER from '@salesforce/label/c.LWC_Approval_Header_Status';
import REJECT_REASON_LABEL from '@salesforce/label/c.REJECT_REASON_LABEL';
import BUSINESS_UNIT_LABEL from '@salesforce/label/c.BUSINESS_UNIT_LABEL';
import DISBURSEMENT_PARAMETERS from '@salesforce/label/c.Disbursement_Parameters';
import DISBURSEMENT_VALUES from '@salesforce/label/c.Disbursement_Values';
import FCU_PARAMETERS from '@salesforce/label/c.FCU_PARAMETERS';
import FCU_VALUES from '@salesforce/label/c.FCU_VALUES';
import SALES_CHARGES_ERROR from '@salesforce/label/c.LWC_Approval_Sales_Charges_Validation_Error_Message';
import TENURE_ERROR from '@salesforce/label/c.Tenure_Error';
import LTV_ERROR from '@salesforce/label/c.LTV_Error';
import AIR_ERROR from '@salesforce/label/c.AIR_ERROR';
import SANCTIONED_AMOUNT_ERROR from '@salesforce/label/c.Sanctioned_Loan_Amount_Error';
import PROPOSAL_TABLE_SUCCESS from '@salesforce/label/c.Proposal_Table_Success';
export default class ApprovalProposalSummaryComponent extends LightningElement {
    @api recordId;
    @api assetData;
    @api approvalData;
    @api approvalWrapperData;
    @api isReadonly;
     @api strComment;
    @track showSpinner;
    originalSanctionDataStr = '';
    @track data = [];
    data1 = [];
    disData =[];
    @track fcuData =[];
    @api message = 'Please save the Summary table to take action.';
    @track showmessage = false;
    blnABMView = false;
    blnReferredLocked = false;
    blnShowTableDis = false;
    disTable = false;
    blnShowFCU = false;
    blnShowTableSanction = false;
    ratioTable = false;
    ratioTableEditable = false;
    isNotHighestApprovingAuthority = false;
    assetUsage;
    taAccountActive;
    approvalId;
    requesteValue;
    @track blnDisableApprove
    isReferedUser = false;
    isCurrentApprover = false;
    showValuationCharges = false; // to toggle valuation changes.
    verticals = ['BRE','BFE']; // this is to show Valuation changes based on verticals
    @track chargesList = ['Processing Charges','Documentation Charges','Service Charges','Cash Handling Charge','Valuation Charge'];
    label = {
        CHANGE_TO_HEADER,
        OFFERED_HEADER,
        PARAMETERS_HEADER,
        RATIO_PARAMETERS_HEADER,
        RATIO_VALUES_HEADER,
        REQUESTED_HEADER,
        STATUS_HEADER,
        TYPE_HEADER,
        REJECT_REASON_LABEL,
        BUSINESS_UNIT_LABEL,
        DISBURSEMENT_PARAMETERS,
        DISBURSEMENT_VALUES,
        FCU_PARAMETERS,
        FCU_VALUES
    }
    @track columns;
    @track tableData;
    
    connectedCallback(){
        this.approvalData = this.approvalWrapperData.lstApprovalRecord;
        this.assetData = this.approvalWrapperData.loanAssetRecord;
        // Check if Sector__c is in verticals to set showValuationCharges
        const sector = this.approvalData?.Loan__r?.Sector__c || null;
        this.showValuationCharges = this.verticals.includes(sector);
        this.getApprovalrecord();
        
    }

    getAdditionalParameterData(loanId){
        additionalParemeters({loanId : loanId})
        .then(result=>{
            let parsedResult = JSON.parse(result);
            this.columns = parsedResult.columnInfo;
            this.tableData = parsedResult.records;
        })
    }

    get showSanctionSave(){
        return !this.isNotHighestApprovingAuthority && this.blnReferredLocked && this.blnShowTableSanction;
    }

    get showProposalSummary(){
        return this.isCurrentApprover || this.isReferedUser;
    }

    @api
    getApprovalrecord(){
        this.getAdditionalParameterData(this.approvalData?.Loan__c);

        if(this.approvalData?.Referred_To__c === USER_ID){
            this.isReferedUser = true;
        }else{
            this.isReferedUser  = false;
        }
        if(this.approvalWrapperData.lstApprovelLevelWrapper != null){
            if(this.approvalWrapperData.lstApprovelLevelWrapper[0].recIdForApprover === USER_ID){
                this.isCurrentApprover = true;
            }else{
                this.isCurrentApprover  = false;
            }
        }
        
        

            // if(this.assetData !== this.undefined || this.assetData !== '' || this.assetData !== null){
            //     this.assetUsage = this.assetData.Asset_Usage__c
            //     if( this.assetData.Dealer_Broker_Name__c !== null ||  this.assetData.Dealer_Broker_Name__c !== undefined ||  this.assetData.Dealer_Broker_Name__c !== '')  {
            //     this.taAccountActive = this.assetData.Dealer_Broker_Name__r.TA_Account_Active__c;
            //     }
            // }
                this.approvalId = this.approvalData?.Id;
                console.log(this.approvalData?.Id);
                if(this.approvalData?.Approval_Status__c == 'Refer'){
                    this.blnReferredLocked = false;
                }else{
                    this.blnReferredLocked = true; 
                }
                //for Credit Underwriting false..
                if(this.approvalData?.Credit_Underwriting__c == false){
                    if(this.approvalData?.Type__c === 'Sanction'){
                        if(this.approvalData?.Loan__r.Is_Final_Approval__c && !this.isReferedUser){
                            this.isNotHighestApprovingAuthority = false;
                        }else{
                            this.isNotHighestApprovingAuthority = true;
                        }
                        this.blnShowTableSanction = true;
                        this.blnSalesApprovalFlow = true;
                        this.setTableData(this.approvalData);
                    }
                    if(this.approvalData?.Type__c === 'Pre-DO Approval'){
                        //this.blnShowTableSanction = true; //not required for Pre-DO Approval
                       // this.blnSalesApprovalFlow = false; //not required for Pre-DO Approval
                        this.isNotHighestApprovingAuthority = true;
                        //this.setTableData(this.approvalData); //not required for Pre-DO Approval
                    }
                    
                }
                console.log('blnShowTableSanction :',this.blnShowTableSanction);
                //for Credit Underwriting True.. currenty not in use
                if(this.approvalData?.Credit_Underwriting__c === true){
                    if(this.approvalData?.Type__c === 'Sanction' ){
                        if(this.approvalData?.Approval_Status__c !== 'Submitted' &&  this.approvalData?.Approval_Status__c !== 'Refer' && this.approvalData?.Approval_Status__c !== 'Referred Comments'  && this.approvalData?.Approving_Authority_Level__c !== 'L1'){
                            this.blnShowTableSanction = true;
                        }
                        else if((this.approvalData?.Approval_Status__c === 'Submitted'  || this.approvalData?.Approval_Status__c === 'Refer' || this.approvalData?.Approval_Status__c === 'Referred Comments' ) && this.approvalData?.Approving_Authority_Level__c !== 'L1'){
                            this.blnABMView = true;
                        }
                        else if((this.approvalData?.Approval_Status__c === 'Submitted'  || this.approvalData?.Approval_Status__c === 'Refer' || this.approvalData?.Approval_Status__c === 'Referred Comments') && this.approvalData?.Approving_Authority_Level__c === 'L1'){
                            this.blnShowTableSanction = true;
                        }
                        if(this.approvalData?.Approval_Status__c !== 'Approved by L2' && this.approvalData?.Approval_Status__c !== 'Approved by L1' && this.approvalData?.Approval_Status__c !== 'Submitted'){
                            this.ratioTable = true;
                            this.blnShowTableSanction = false;
                            
                            if (this.approvalData?.Current_User__c === 'True') {
                                this.ratioTableEditable = true;
                            }
                            
                        }
                    }
                    if(this.approvalData?.Type__c === 'Pre-DO Approval'){
                        this.blnDeferralView = true;
                    }
                }
                
                if (this.approvalData?.Type__c === 'FCU') {
                    this.blnShowFCU = true;
                    this.setTableDataFCU(this.approvalData);
                }
            
    }

    getObject(Id, parameter, offered, requested, Name) {
        const summeryObj = {
            Id,
            parameter,
            offered : offered !== undefined ? offered : null,
            requested : requested !== undefined? requested : null,
            Name: Name !== undefined? Name: requested !== undefined? requested : null,  // Use nullish coalescing for fallback
            styleColor: offered !== requested ? 'red-text' : 'black-text'
        };
        return summeryObj;
    }

    setTableData(tableData) {
        this.data= [];
        var objTenure = {};
        var objLTV = {};
        var objAIR = {};
        var objProcessingCharges = {};
        var objDocumentationCharges = {};
        var objServiceCharges = {};
        var objCashHandlingCharges = {};
        var objValuationCharges = {};
        var objTotalCharges = {};
        var styleColor;
        let disableApprove = false;
        let originalSanctionData = [];

        //create trnure record
        objTenure = this.getObject('1','Tenure',tableData.Offered_Tenure__c,tableData.Requested_Tenure__c,tableData.Approved_Tenure__c);
        this.data.push(objTenure);
        originalSanctionData.push(objTenure);
        disableApprove = objTenure.requested != null && objTenure.Name != objTenure.requested;

        //Create LTV record
        objLTV.id = '2';
        objLTV.parameter = 'LTV';
        objLTV.offered = tableData.Offered_LTV__c !== undefined ? (tableData.Offered_LTV__c).toFixed(2) + '%' : null;
        objLTV.requested = tableData.Requested_LTV__c !== undefined ? (tableData.Requested_LTV__c).toFixed(2) + '%' : null;
        objLTV.Name = tableData.Approved_LTV__c !== undefined ? (tableData.Approved_LTV__c).toFixed(2) + '%' : objLTV.requested;
        styleColor = objLTV.offered !== objLTV.requested && objLTV.requested ? 'red-text' : 'black-text';
        objLTV.styleColor = styleColor;
        disableApprove = disableApprove ? disableApprove : objLTV.requested != null && objLTV.Name != objLTV.requested;
        this.data.push(objLTV);
        originalSanctionData.push(objLTV);
        
        //Create AIR record
        objAIR.id = '3';
        objAIR.parameter = 'AIR';
        objAIR.offered = tableData.Offered_Annual_Interest_Rate__c !== undefined ? (tableData.Offered_Annual_Interest_Rate__c).toFixed(2) + '%' : null;
        objAIR.requested = tableData.Requested_Annual_Interest_Rate__c !== undefined ? (tableData.Requested_Annual_Interest_Rate__c).toFixed(2) + '%' : null;
        objAIR.Name = tableData.Approved_Annual_Interest_Rate__c !== undefined ? (tableData.Approved_Annual_Interest_Rate__c).toFixed(2) + '%' : objAIR.requested;
        styleColor = objAIR.offered !== objAIR.requested && objAIR.requested ? 'red-text' : 'black-text';
        objAIR.styleColor = styleColor;
        this.data.push(objAIR);
        originalSanctionData.push(objAIR);
        disableApprove = disableApprove ? disableApprove : objAIR.requested != null && objAIR.Name != objAIR.requested;
        
        //create processing charges record
        objProcessingCharges = this.getObject('4','Processing Charges',tableData.Offered_Processing_Charges__c,tableData.Requested_Processing_Charges__c,tableData.Approved_Processing_Charges__c);
        this.data.push(objProcessingCharges);
        originalSanctionData.push(objProcessingCharges);
        disableApprove = disableApprove ? disableApprove : objProcessingCharges.requested != null && objProcessingCharges.Name != objProcessingCharges.requested;
        
        // too add additional field charges only for sales approval flow
        if(this.blnSalesApprovalFlow){
            if(tableData.Offered_Documentation_Charges__c){
                objDocumentationCharges = this.getObject('5','Documentation Charges',tableData.Offered_Documentation_Charges__c,tableData.Requested_Documentation_Charges__c,tableData.Approved_Documentation_Charges__c);
                this.data.push(objDocumentationCharges);
                originalSanctionData.push(objDocumentationCharges);
                disableApprove = disableApprove ? disableApprove : objDocumentationCharges.requested != null && objDocumentationCharges.Name != objDocumentationCharges.requested;
            }
           
            if(tableData.Offered_Service_Charges__c){

                objServiceCharges = this.getObject('6','Service Charges',tableData.Offered_Service_Charges__c,tableData.Requested_Service_Charges__c,tableData.Approved_Service_Charges__c);
                this.data.push(objServiceCharges);
                originalSanctionData.push(objServiceCharges);
                disableApprove = disableApprove ? disableApprove : objServiceCharges.requested != null && objServiceCharges.Name != objServiceCharges.requested;
            }
            
            if(tableData.Offered_Cash_Handling_Charge__c){
                objCashHandlingCharges = this.getObject('7','Cash Handling Charge',tableData.Offered_Cash_Handling_Charge__c,tableData.Requested_Cash_Handling_Charge__c,tableData.Approved_Cash_Handling_Charge__c);
                this.data.push(objCashHandlingCharges);
                originalSanctionData.push(objCashHandlingCharges);
                disableApprove = disableApprove ? disableApprove : objCashHandlingCharges.requested != null && objCashHandlingCharges.Name != objCashHandlingCharges.requested;
            }
        
            if(tableData.Offered_Valuation_Charges__c && this.showValuationCharges){
                objValuationCharges = this.getObject('8','Valuation Charge',tableData.Offered_Valuation_Charges__c,tableData.Requested_Valuation_Charges__c,tableData.Approved_Valuation_Charges__c);
                this.data.push(objValuationCharges);
                originalSanctionData.push(objValuationCharges);
                disableApprove = disableApprove ? disableApprove : objValuationCharges.requested != null && objValuationCharges.Name != objValuationCharges.requested;
            }

            let totalApprovedCharges = 0;
            totalApprovedCharges = objProcessingCharges?.Name != undefined ? (totalApprovedCharges + objProcessingCharges.Name) : totalApprovedCharges; 
            totalApprovedCharges = objDocumentationCharges?.Name != undefined ? (totalApprovedCharges + objDocumentationCharges.Name) : totalApprovedCharges; 
            totalApprovedCharges = objServiceCharges?.Name != undefined ? (totalApprovedCharges + objServiceCharges.Name) : totalApprovedCharges; 
            totalApprovedCharges = objCashHandlingCharges?.Name != undefined ? (totalApprovedCharges + objCashHandlingCharges.Name) : totalApprovedCharges; 
            totalApprovedCharges = objValuationCharges?.Name != undefined ? (totalApprovedCharges + objValuationCharges.Name) : totalApprovedCharges; 
        
            // to show the total charges values, UDBTEY-6153
            objTotalCharges = this.getObject('9','Total Charges',tableData.Total_Offered_Charges__c,tableData.Total_Requested_Charges__c,(totalApprovedCharges).toFixed(2));
            objTotalCharges.totalRowStyle = 'totalRowStyle slds-p-top_small';
            objTotalCharges.isTotalRow = true;
            this.data.push(objTotalCharges);
            originalSanctionData.push(objTotalCharges);
        }
        this.originalSanctionDataStr = JSON.stringify(originalSanctionData);
        this.setBlnDisableApprove(disableApprove);
    }

    createObject(Id, parameter,Name) {
        const summeryObj = {
            Id,
            parameter,
            Name,
        };
        return summeryObj;
    }
    
    setTableDataFCU(tableData) {
       
        let samplerName = tableData.Loan__r.FCU_Sampler__c != null ? tableData.Loan__r.FCU_Sampler__r.Name : null;
        let vendorName = tableData.Loan__r.FCU_Vendor__c != null ? tableData.Loan__r.FCU_Vendor__r.Name : null;
        let ManagerName = tableData.Loan__r.FCU_Manager__c != null ? tableData.Loan__r.FCU_Manager__r.Name : null;
        
        this.fcuData.push(this.createObject('1','FCU Sampler',samplerName));
        this.fcuData.push(this.createObject('2','FCU Vendor',vendorName));  
        this.fcuData.push(this.createObject('3','FCU Manager',ManagerName));
        this.fcuData.push(this.createObject('4','FCU Manager Remarks',tableData.Loan__r.FCU_Vendor_Remarks__c));
        this.fcuData.push(this.createObject('5','FCU Vendor Remarks',tableData.Loan__r.FCU_Vendor_Remarks__c));
        this.fcuData.push(this.createObject('6','FCU Sampled Status',tableData.Loan__r.FCU_Sampled_Status__c));
        this.fcuData.push(this.createObject('7','FCU Sampled Status Captured On',tableData.Loan__r.FCU_Sampled_Status_Captured_On__c));
    }


    
    
     setTableDataDis(tableData,assetUsageData,taAccountActive) {
        this.disData.push(this.createObject('1','Disbursement Resubmission Flag',tableData.Disbursement_Resubmission_Flag__c));
        this.disData.push(this.createObject('2','Disbursement Type',tableData.Loan__r.Disbursement_Type__c));
        this.disData.push(this.createObject('3','TA Balance',tableData.Loan__r.tableData.Loan__r.TA_Ref_Balance__c));
        this.disData.push(this.createObject('4','TA Ageing',tableData.Loan__r.tableData.Loan__r.TA_Ageing__c));
        this.disData.push(this.createObject('5','Usage',assetUsageData));
        this.disData.push(this.createObject('6','TA Account Active',taAccountActive));
     }

   
    setBlnDisableApprove(isDisable,disableAll){
        // Dispatches the event.
        this.dispatchEvent(new CustomEvent('disableapprove', { detail: {
            blnDisableApprove : isDisable,
            blnDisableAll : disableAll,
        }}));
    }
    onValueSelection(event) {
        this.cellvalue = event.target.value;
        let indx = event.target.name;
        this.data[indx].Name = event.target.value;
        this.requesteValue = this.data[indx].requested;
        this.blnDisableApprove = this.blnDisableApprove ? true : this.checkForValueChanges(this.data);
        this.setBlnDisableApprove(this.blnDisableApprove,this.blnDisableApprove);
        this.showmessage = true;
        console.log(this.message);
         // To update the total charges value for sales approval process
         let row = this.data[indx];
         var totalCharges = 0;
         let totalIndex;
         let index=0;
         if(this.blnSalesApprovalFlow && this.chargesList.includes(row.parameter)){
             this.data.forEach((ele)=>{
                 if(this.chargesList.includes(ele.parameter) && ele.Name && !isNaN(ele.Name)){
                     totalCharges += parseInt(ele.Name);
                 }
                 if(ele.parameter === 'Total Charges'){
                     totalIndex = index;
                 }
                 index++;
             });
             this.data[totalIndex].Name = totalCharges;
         }
    
    }

    requesteRatiosValue;
    onValueSelectionRatios(event) {
        this.cellvalue = event.target.value;
        let indx = event.target.name;
        this.data1[indx].Name = event.target.value;
        this.requesteRatiosValue = this.data1[indx].requested;
    
    }

    saveRatiosData() {
    
        const requestedRatioValues = [];
        for (const item of this.data1) {
            requestedRatioValues.push(item.parameter + ',' + item.Name);
        }
    
        if (requestedRatioValues) {
            saveRatiosData({
                requestedRatioValues: requestedRatioValues,
                approvalId: this.approvalId
            })
                .then(data1 => {
                    if (data1 && data1 === true) {
    
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Success!!',
                            message: PROPOSAL_TABLE_SUCCESS,
                            variant: 'success'
                        }),);
                    }
                })
        }
    }

    async saveData() {
        this.showSpinner = true;
        const requestedValues = [];
        let chargesMissing = false;
        for (const item of this.data) {
            if(this.chargesList.includes(item.parameter) && ( item.Name && isNaN(item.Name))){
                chargesMissing = true;
            }
            requestedValues.push(item.parameter + ',' + item.Name);
        }
        if(chargesMissing && this.blnSalesApprovalFlow){
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: SALES_CHARGES_ERROR,
                    variant: 'error'
                }));
                return;
        }
        if (requestedValues) {
            await saveData({
                requestedValues: requestedValues,
                approvalId: this.approvalId
            })
                .then(data => {
                    console.log(data);
                    if (data && data === true) {
                        console.log('if');
                        this.blnDisableApprove = this.checkForValueChanges(this.data);
                        this.showmessage = false;
                        this.setBlnDisableApprove(this.blnDisableApprove,false);
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Success!!',
                            message: PROPOSAL_TABLE_SUCCESS,
                            variant: 'success'
                        }),
    
    
                        );
                    this.showSpinner = false;
                    } else {
                        console.log('else');
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error',
                            message: SANCTIONED_AMOUNT_ERROR,
                            variant: 'error'
                        }));
                        this.showSpinner = false;
                    }
                })
                .catch(error => {
                    console.log(error);
                    let errorThrown = false;
                    if (error.body.message.includes('LTV')) {
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error',
                            message: LTV_ERROR,
                            variant: 'error'
                        }));
                        errorThrown = true;
                    }
                    if (error.body.message.includes('Tenure')) {
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error',
                            message: TENURE_ERROR,
                            variant: 'error'
                        }));
                        errorThrown = true;
                    }
                    if (error.body.message.includes('AIR')) {
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error',
                            message: AIR_ERROR,
                            variant: 'error'
                        }));
                        errorThrown = true;
                    }
                    if(!errorThrown){
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error',
                            message: error?.body?.message,
                            variant: 'error'
                        }));
                    }
                    this.showSpinner = false;
                });
    
        }
    }

    checkForValueChanges(proposalData){
        let disableApprove = false;
        this.valueChangesDetails =[];
        for (const item of proposalData) {
            if(item.Name && item.requested){
                let requested = item.requested+''?.trim().replace('%','');
                let changeTo = item.Name+''?.trim()?.replace('%','');
                requested = parseFloat(requested);
                changeTo = parseFloat(changeTo);
                if(requested !== changeTo){
                    this.valueChangesDetails.push(item.parameter+': Changed from '+requested+' to '+item.Name);
                    disableApprove = true;
                 }
            }
        }
       // added as part of UDBTEY-9039 to add changed values in comment
        this.strComment = (this.valueChangesDetails &&this.valueChangesDetails.length > 0) ? this.valueChangesDetails?.join(', ') :'';
        const event = new CustomEvent('commentchange', {detail:{'comment':this.strComment }});
        this.dispatchEvent(event);
        return disableApprove;
    }

}