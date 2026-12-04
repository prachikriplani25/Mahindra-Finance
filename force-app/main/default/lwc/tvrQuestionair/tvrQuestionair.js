import { LightningElement, api, wire, track } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import getLoanData from '@salesforce/apex/TVRQuestionairController.getTVRData';
import getApplicantData from '@salesforce/apex/TVRQuestionairController.getApplicantData';
import saveTvrData from '@salesforce/apex/TVRQuestionairController.saveTvrData';
import getRelatedCaseRecord from '@salesforce/apex/TVRQuestionairController.getRelatedCaseRecord';
import updateCaseStatus from '@salesforce/apex/TVRQuestionairController.updateCaseStatusInProgress';
import assignTvrToRegionalUser from '@salesforce/apex/TVRQuestionairController.assignTvrToRegionalUser';
import getBranchOpsUsers from '@salesforce/apex/BranchOpsUserController.getBranchOpsUsers';
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
import TvrSuccessError from '@salesforce/label/c.TVR_Success_Error';
import TvrHoldError from '@salesforce/label/c.TVR_Hold_Error';
import TvrSendBackError from '@salesforce/label/c.TVR_Send_Back_Error';
import APPLICATION_ID from "@salesforce/schema/Opportunity.Application_Id__c";
import { getRecordNotifyChange,getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from "lightning/navigation";
import errorMsgLabel from '@salesforce/label/c.CPC_MSG_No_Activity_Error_Message';
import Id from "@salesforce/user/Id";
import getCallHistoryDetails from '@salesforce/apex/TVRQuestionairController.getCallHistoryDetails';
import { IsConsoleNavigation,getFocusedTabInfo, closeTab} from 'lightning/platformWorkspaceApi';
export default class tvrScreen extends  NavigationMixin(LightningElement){
    @track valueOfSelectAll;
    @track tvrScreenData;
    isRenderCallbackActionExecuted = false;
    _recordId;
    @api loanId;
    @api options;
    @api applicantData;
    @track applicantUpdatedData = [];
    @track cpcSendBackRemarks = '';
    @track isTvrUnhold = true ;  // indicates TVR is not on hold--> implemented as part of 5759
    errorMessage;
    applicantWrapper;
    componentlink = '/lightning/cmp/c__dialerFormComponent?c__ApplNo=';
    paramLink = '&c__CallParams=';
    isUpdated = false;
    sectionName = '';
    tvrReasons = [];
    isTvrHoldReason = false;
    isReadOnly = true;
    @api sectionWrapperList = [];  // TODO why @api
    @api detailWrapperList = [];  // TODO why @api
    @api tvrVerifiedList = [];
    @api updatedSectionWrapperList;
    @track showComponent = false;
    @track isButtonVisible = true;
    userId = Id;
    hideQuestionair =true;
    caseRec ={};
    noActivityErrorMsg =errorMsgLabel;
    isLoaded =false;
    @track newPagename;
    @track newPageUrl;
    showTvrRemarks =false;
    tvrHoldRemarks;
    // Regional TVR properties
    @track showRegionalTvrModal = false;
    @track branchOpsUserOptions = []; // Formatted options for searchable combobox
    @track selectedBranchOpsUser = null;
    @track selectedBranchOpsUserId = '';
    @track isLoadingBranchOpsUsers = false;
    isSaving = false; // MT-18911: TVR Complete in progress (CIAR call history check)
    @track branchOpsUserMessage = '';
    @track branchOpsUserMessageVisible = false;
    
    // Getter for dynamic search help text
    get searchHelpText() {
        if (this.isLoadingBranchOpsUsers) {
            return 'Loading branch operations users...';
        }
        
        if (this.branchOpsUserOptions.length === 0) {
            return 'No branch operations users available';
        }
        
    }
    
    @wire(IsConsoleNavigation) isConsoleNavigation;
    @wire(getRecord, {
        recordId: "$recordId",
        fields: [APPLICATION_ID]
      })receiveRecord(response) {
        this.newPagename="Loan Application - " + getFieldValue(response.data, APPLICATION_ID);
        this.newPageUrl = "/" + this.recordId;
    }

    async loadCaseData() {
        await getRelatedCaseRecord({ loanApplicationId: this.recordId })
            .then(result => {
                let read_only = true;
                let case_rec;
                let is_tvr_unhold = true;
                result.forEach(item => {
                    if (item.OwnerId == this.userId && 
                        (item.Status != 'Completed' && item.Status != 'Closed' && item.Status != 'Sent Back')) {
                        read_only = false;
                        case_rec = item;
                        if (item.Status == 'On Hold') {
                            is_tvr_unhold = false;
                        }
                    }
                });
                this.isReadOnly = read_only;
                this.caseRec = result[0];
                this.isTvrUnhold = is_tvr_unhold;
                if (this.caseRec?.Id) {
                    this.hideQuestionair = false;
                }
                this.isLoaded = true;
                this.setBranchOpsUserMessage();
            })
            .catch(error => {
                this.error = error;
            });
    }

    setBranchOpsUserMessage(){
        let caseStatus = this.caseRec.Status;
        let caseOwnerProfileName = this.caseRec.Owner.Profile.Name;
        let regionalTvrUser = this.caseRec.Loan_Application__r.Regional_TVR_User__r;
        let tvrTaskStatus = this.caseRec.Loan_Application__r.CPC_TVR_Task_Status__c;
        
        this.branchOpsUserMessage = '';
        this.branchOpsUserMessageVisible = false;
        
        if(regionalTvrUser){
            let regionalTvrUserName = this.caseRec.Loan_Application__r.Regional_TVR_User__r.Name;
            let regionalTvrUserEmail = this.caseRec.Loan_Application__r.Regional_TVR_User__r.Email;
            if(caseOwnerProfileName == 'Branch Ops User' && this.userId != this.caseRec.OwnerId){
                // Check if TVR task is completed and current user is CPC conducting TVR
                if(tvrTaskStatus === 'Completed' ){
                    this.branchOpsUserMessage = 'TVR task completed by Branch Ops user ' + regionalTvrUserName + ' (' + regionalTvrUserEmail + ')';
                    this.branchOpsUserMessageVisible = true;
                }
                // Check if case is currently assigned to Branch Ops User
                else if(tvrTaskStatus === 'Open' || tvrTaskStatus === 'On Hold'){
                    this.branchOpsUserMessage = 'TVR assigned to Branch Ops user ' + regionalTvrUserName + ' (' + regionalTvrUserEmail + ')';
                    this.branchOpsUserMessageVisible = true;
                }
                // Check if TVR was sent back
                else if(tvrTaskStatus === 'Send Back'){
                    this.branchOpsUserMessage = 'TVR sent back from Branch Ops user ' + regionalTvrUserName + ' (' + regionalTvrUserEmail + ')';
                    this.branchOpsUserMessageVisible = true;
                }
            // Fallback for previously assigned cases
            } else if(caseOwnerProfileName !== 'Branch Ops User' && this.userId === this.caseRec.OwnerId){
                this.branchOpsUserMessage = 'TVR was previously assigned to ' + regionalTvrUserName + ' (' + regionalTvrUserEmail + ')';
                this.branchOpsUserMessageVisible = true;
            }
        }
    }
    showComp() {
        this.showComponent = true;
        this.isButtonVisible = false;
    }
    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    } 
    //  renderedCallback(){
    //     if(this.isRenderCallbackActionExecuted){
    //         return;
    //     }
    //     this.isRenderCallbackActionExecuted = true;
    //         if(this.recordId){
    //             this.wiredTVRData();
    //         }
    //  }        
    //@wire(getLoanData, { recordId: '$recordId' })

    // RG : Commented below code
    // @api set recordId(strRecordId){
    //         if(strRecordId && this._recordId !== strRecordId){
    //             this._recordId = strRecordId;
    //             this.wiredTVRData();
    //         }
    // }
    // get recordId(){
    //     return this._recordId;
    // }

    recordId;
    _allParameter;
    // RG : We are sending the state from the Aura component then below we can extract the parameters.
    // TODO We can make record ID as non @api
    get genericParameter(){
        return this._allParameter;
    }
    @api set genericParameter(value){
        this._allParameter= value;
        if(Object.prototype.hasOwnProperty.call(this._allParameter, "c__recordId")){
            this.recordId = this._allParameter.c__recordId;
            this.loadCaseData();
            this.wiredTVRData();
        }
    }
	async wiredTVRData(){
        const data = await getLoanData({ recordId: this.recordId})
		if(data) {
            console.log('@@ called wire');
            this.loanId = this.recordId;  // we can remove @api
            this.tvrScreenData = data;
            for(let i = 0; i < this.tvrScreenData.length; i++){
                this.detailWrapperList = []; // we can remove @api
                console.log('sectionWiseLength', this.tvrScreenData[i].detailWrapperList.length);
                for(let j = 0; j < this.tvrScreenData[i].detailWrapperList.length; j++){
                    let detailWrapper = {
                    APIName : this.tvrScreenData[i].detailWrapperList[j].APIName,
                    Value : this.tvrScreenData[i].detailWrapperList[j].Value,
                    Label : this.tvrScreenData[i].detailWrapperList[j].Label,
                    tvrVerified : this.tvrScreenData[i].detailWrapperList[j].tvrVerified,
                    ihmList : this.tvrScreenData[i].detailWrapperList[j].ihmList
                    }
                this.detailWrapperList.push(detailWrapper);  
                }
                let sectionWrapper = {
                sectionName : this.tvrScreenData[i].sectionName,
                applicantId : this.tvrScreenData[i].applicantId,
                detailWrapperList : this.detailWrapperList
                }
                this.sectionWrapperList.push(sectionWrapper);
            }

            // RG : running this loop to give some key value to all the items in table
            for(let i = 0; i < this.tvrScreenData.length; i++){
                this.tvrScreenData[i].key = i;
                this.tvrScreenData[i].sectionVerified = '';
                console.log('@@ this section Name' , this.tvrScreenData[i].sectionName);
                for(let j = 0; j < this.tvrScreenData[i].detailWrapperList.length; j++){
                   this.tvrScreenData[i].detailWrapperList[j].key = 111+j;
                }
            }
		}else {
            console.log('No Data Found');
			this.error = error;
		}
    }
    @wire(getApplicantData, { recordId: '$recordId' })
	wiredApplicantData({data, error}){
		if(data) {
            this.applicantData = data;
            for(let i = 0; i < this.applicantData.length; i++){
                     this.applicantWrapper = {
                        Name : this.applicantData[i].applicantType + ' - ' + this.applicantData[i].applicantFullName,
                        Mobile : this.applicantData[i].mobileNumber,
                        applicationId:this.applicantData[i].applicationId,
                        selected : false
                    }
                this.applicantUpdatedData.push(this.applicantWrapper);
            }
            console.log('--applicantData--',this.applicantData);
		}else {
            console.log('No Data Found');
			this.error = error;
		}
    }
    options = [
        { label: 'Verified', value: 'Verified' },
        { label: 'Not Verified', value: 'Not Verified' }
    ];
    tvrHoldReasons = [
        { label: 'Applicant Not Reachable/Not Available', value: 'Applicant Not Reachable/Not Available' },
        { label: 'Co-Applicant Not Reachable/Not Available', value: 'Co-Applicant Not Reachable/Not Available' },
        { label: 'Guarantor Not Reachable/Not Available', value: 'Guarantor Not Reachable/Not Available' },
        { label: 'Others', value: 'Others' }
    ];
    handlePicklistChange(event) {
        for(let i = 0; i < this.sectionWrapperList.length; i++){
                    //console.log('--combo Label Name--', event.target.label);
                    //console.log('sectionWiseLength', this.sectionWrapperList[i].detailWrapperList.length);
                    for(let j = 0; j < this.sectionWrapperList[i].detailWrapperList.length; j++){
                        if(this.sectionWrapperList[i].detailWrapperList[j].Label == event.target.name && this.sectionWrapperList[i].sectionName == event.target.label){
                            this.sectionWrapperList[i].detailWrapperList[j].tvrVerified = event.target.value;
                            this.isUpdated = true;
                            break;
                        }
                    }
                    if(this.isUpdated){
                        this.isUpdated = false;
                        break;
                    }
    }
   // this.updatedSectionWrapperList.push(this.sectionWrapperList);
    console.log('--New List--', this.sectionWrapperList);
    console.log('--ID-- ', event.target.id);
    console.log('--Field Label Name-- ',event.target.name);
}
// RG : Created a event handler to to be called when All picklist is changed which would mark all the child as true or false
handleSelectAll(event) {
    // Added by RG 
    for(let i = 0; i < this.tvrScreenData.length; i++){
        // let labelMatch = false;
            if(this.tvrScreenData[i].sectionName === event.target.label){
                this.tvrScreenData[i].sectionVerified = event.target.value;
                for(let j = 0; j < this.tvrScreenData[i].detailWrapperList.length; j++){
                    this.tvrScreenData[i].detailWrapperList[j].tvrVerified = event.target.value;
                }
            }
        }
    for(let i = 0; i < this.sectionWrapperList.length; i++){
        if(this.sectionWrapperList[i].sectionName === event.target.label){
            for(let j = 0; j < this.sectionWrapperList[i].detailWrapperList.length; j++){
                    this.sectionWrapperList[i].detailWrapperList[j].tvrVerified = event.target.value;                    
            }
        }
    }
    // Chagne ends here RG 
}
async handleTvrSuccess(){
    this.tvrVerifiedList = [];
    console.log('--sectionWrapperList-- ',this.sectionWrapperList);
    for(let i = 0; i < this.sectionWrapperList.length; i++){
        for(let j = 0; j < this.sectionWrapperList[i].detailWrapperList.length; j++){
            this.tvrVerifiedList.push(this.sectionWrapperList[i].detailWrapperList[j].tvrVerified);     
        }
    }
    if(this.tvrVerifiedList.includes('') || this.tvrVerifiedList.includes('Not Verified')){
        console.log('--inside error--');
        const event = new ShowToastEvent({
            title: 'TVR Success Error',
            message: TvrSuccessError,
            variant: 'Error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }else{
        // MT-18911: server validates TVR Remarks and the mandatory connected call (CIAR) before completing
        this.isSaving = true;
        try{
            const blockReason = await saveTvrData({recordId : this.loanId ,
                tvrData:JSON.stringify(this.sectionWrapperList),
                tvrStatus:'Completed',
                tvrHoldRemarks: '',
                tvrHoldReason:'', sendBackRemarks:this.cpcSendBackRemarks,caseRecId:this.caseRec?.Id});
                if(blockReason){
                    this.showToast("Error !", "error", blockReason);
                    return; // stay on the screen so the user can make the call / enter remarks
                }
                this.sectionWrapperList = []; // RG Added here to reset the array values;
                this.wiredTVRData();
                    this.showToast(
                      "Success !",
                      "success",
                      "TVR Completion Successful !"
                    );
        }
        catch(error){
            this.showToast(
                "Error !",
                "error",
                error?.body?.message || "TVR Completion Failed!"
              );
            return; // MT-18911: stay on the screen on failure
        }
        finally{
            this.isSaving = false;
        }
        this.dispatchEvent(new CloseActionScreenEvent());
        if(this.isConsoleNavigation){
            const { tabId } = await getFocusedTabInfo();
            closeTab(tabId);
            this.refreshData();
        }
        else{
            this.handleCloseWindow(); 
        }    
    }
}
/**
 * @description Handle Regional TVR button click - opens modal to select branch ops user
 */
async handleRegionalTvr(){
    try {
        this.showRegionalTvrModal = true;
        this.isLoadingBranchOpsUsers = true;
        
        // Load initial branch ops users
        await this.loadBranchOpsUsers();
        
    } catch (error) {
        console.error('Error opening Regional TVR modal:', error);
        this.showToast(
            'Error',
            'error',
            'Failed to load branch operations users. Please try again.'
        );
        this.showRegionalTvrModal = false;
    } finally {
        this.isLoadingBranchOpsUsers = false;
    }
}

/**
 * @description Load branch operations users for the searchable combobox
 */
async loadBranchOpsUsers() {
    try {
        this.isLoadingBranchOpsUsers = true;
        
        const users = await getBranchOpsUsers({
            searchTerm: '', // Load all users initially
            limitSize: 200 // Increased limit for better search experience
        });
        
        // Transform users for TVR searchable combobox
        this.branchOpsUserOptions = users.map(user => ({
            label: `${user.Name} (${user.Email})`,
            value: user.Id,
            description: `${user.Username} • ${user.Phone || 'No Phone'} • ${user.Profile?.Name || 'Branch User'}`,
            user: user // Store full user data for selection event
        }));
        
        console.log('Loaded branch ops users:', this.branchOpsUserOptions.length);
        
    } catch (error) {
        console.error('Error loading branch ops users:', error);
        this.showToast(
            'Error',
            'error',
            'Failed to load branch operations users: ' + (error.body?.message || error.message)
        );
        this.branchOpsUserOptions = [];
    } finally {
        this.isLoadingBranchOpsUsers = false;
    }
}

/**
 * @description Handle search term change from TVR searchable combobox
 */
handleBranchOpsSearch(event) {
    const { searchTerm } = event.detail;
    console.log('Search initiated for:', searchTerm);
    
    // The TVR searchable combobox handles client-side filtering internally
    // This event can be used for server-side search if needed in the future
    
    // Optional: Implement server-side search for large datasets
    // if (searchTerm && searchTerm.length >= 3) {
    //     this.performServerSearch(searchTerm);
    // }
}

/**
 * @description Handle branch ops user selection from TVR searchable combobox
 */
handleBranchOpsUserSelection(event) {
    const { value, selectedOption, user } = event.detail;
    
    this.selectedBranchOpsUserId = value;
    this.selectedBranchOpsUser = user;
    
    console.log('Selected branch ops user:', {
        userId: value,
        userName: user?.Name,
        userEmail: user?.Email
    });
    
    // Optional: Show success message
    if (user) {
        this.showToast(
            'User Selected',
            `Selected: ${user.Name} (${user.Email})`,
            'success'
        );
    }
}

/**
 * @description Cancel Regional TVR modal
 */
handleRegionalTvrCancel() {
    this.showRegionalTvrModal = false;
    this.selectedBranchOpsUser = null;
    this.selectedBranchOpsUserId = '';
    
    // Clear the searchable combobox selection
    const searchableCombobox = this.template.querySelector('c-tvr-searchable-combobox');
    if (searchableCombobox) {
        searchableCombobox.clearSelection();
    }
    
    // Reset the options array
    this.branchOpsUserOptions = [];
}

/**
 * @description Assign TVR to selected regional user by changing case owner
 */
async handleAssignRegionalTvr() {
    if (!this.selectedBranchOpsUser) {
        this.showToast(
            'Error',
            'error',
            'Please select a branch operations user to assign the TVR.'
        );
        return;
    }
    
    if (!this.caseRec || !this.caseRec.Id) {
        this.showToast(
            'Error',
            'error',
            'Case record not found. Please refresh and try again.'
        );
        return;
    }
    
    try {
        this.isLoadingBranchOpsUsers = true;
        this.caseRec.OwnerId = this.selectedBranchOpsUser.Id;
        
        // Call Apex method to change case owner to selected branch ops user
        await this.assignCaseToRegionalUser({
            caseToUpdate: this.caseRec,
            branchOpsEmail: this.selectedBranchOpsUser.Email
        });
        
        this.showToast(
            'Success',
            'success',
            `TVR successfully assigned to ${this.selectedBranchOpsUser.Name} (${this.selectedBranchOpsUser.Email})`
        );
        
        // Close modal and refresh data
        this.handleRegionalTvrCancel();
        this.refreshData();
        
        // Close the screen if in console navigation
        if(this.isConsoleNavigation){
            const { tabId } = await getFocusedTabInfo();
            closeTab(tabId);
        } else {
            this.handleCloseWindow();
        }
        
    } catch (error) {
        console.error('Error assigning regional TVR:', error);
        this.showToast(
            'Error',
            'error',
            'Failed to assign TVR to regional user: ' + (error.body?.message || error.message)
        );
    } finally {
        this.isLoadingBranchOpsUsers = false;
    }
}

/**
 * @description Assign case to regional user via Apex
 */
async assignCaseToRegionalUser(params) {
    return await assignTvrToRegionalUser(params);
}
handleTvrHold(){
    this.tvrVerifiedList = [];
    console.log('--sectionWrapperList-- ',this.sectionWrapperList);
    for(let i = 0; i < this.sectionWrapperList.length; i++){
        for(let j = 0; j < this.sectionWrapperList[i].detailWrapperList.length; j++){
                 this.tvrVerifiedList.push(this.sectionWrapperList[i].detailWrapperList[j].tvrVerified);
        }
    }
    // You cannot mark this application as 'TVR Hold' as all the details are verified
    console.log('--this.tvrVerifiedList--',this.tvrVerifiedList);
    if(!this.tvrVerifiedList.includes('') && !this.tvrVerifiedList.includes('Not Verified')){
        const event = new ShowToastEvent({
            title: 'TVR Hold Error',
            message: TvrHoldError,
            variant: 'Error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }else{
        console.log('--Inside Tvr True');
        this.isTvrHoldReason = true;
    }
}
async handleTvrSendback(){
    this.tvrVerifiedList = [];
    console.log('--sectionWrapperList-- ',this.sectionWrapperList);
    console.table('## before section wrapper list' , this.sectionWrapperList);
    for(let i = 0; i < this.sectionWrapperList.length; i++){
        for(let j = 0; j < this.sectionWrapperList[i].detailWrapperList.length; j++){
                 this.tvrVerifiedList.push(this.sectionWrapperList[i].detailWrapperList[j].tvrVerified);
        }
    }
    console.log('--this.tvrVerifiedList--',this.tvrVerifiedList);
    console.log('--this.tvrVerifiedList.Includes--',this.tvrVerifiedList.includes('Not Verified'));
    if(!this.tvrVerifiedList.includes('Not Verified') || this.tvrVerifiedList.includes('')){
        console.log('--Inside False If of Sendback');
        const event = new ShowToastEvent({
            title: 'TVR Sendback Error',
            message: TvrSendBackError,
            variant: 'Error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }else{
        if(this.cpcSendBackRemarks!=''){
            try{
                console.table('## section wrapper list' , this.sectionWrapperList);
                await saveTvrData({
                    recordId : this.loanId , 
                    tvrData:JSON.stringify(this.sectionWrapperList), 
                    tvrStatus:'Send Back', tvrHoldReason:'',  tvrHoldRemarks: '',
                    sendBackRemarks: this.cpcSendBackRemarks, caseRecId :this.caseRec?.Id});
                    this.sectionWrapperList = []; // RG Added here to reset the array values;
                    this.wiredTVRData();
                    this.showToast(
                      "Success !",
                      "success",
                      "TVR Sendback Successful !"
                    );
            }
            catch(error){
                this.showToast(
                          "Error !",
                          "error",
                          "TVR Send Back Failed!"
                        );
            }
        this.dispatchEvent(new CloseActionScreenEvent());
        if(this.isConsoleNavigation){
            const { tabId } = await getFocusedTabInfo();
            closeTab(tabId);
            this.refreshData();
        }
        else{
            this.handleCloseWindow(); 
        }    
        }else{
            const event = new ShowToastEvent({
                title: 'TVR Sendback Error',
                variant: 'Error',
                message : 'TVR Remarks cannot be Blank',
                mode: 'dismissable'
            });
            this.dispatchEvent(event);
        }
    }  
}
handleTvrReason(e){
    this.tvrReasons = e.detail.value;
    if(this.tvrReasons.includes('Others')){
        this.showTvrRemarks=true;
    }
    else{
        this.showTvrRemarks=false;
    }
}
async submitTvrHold(){
    if(this.tvrReasons.includes('Others')&& (!this.tvrHoldRemarks)){
        let tvrRemarksCmp = this.template.querySelector(".tvrRemarksCmp");
        tvrRemarksCmp.setCustomValidity("Please enter the TVR Hold Remarks");
        tvrRemarksCmp.reportValidity();

    }
    else{
        this.handleCancel();  // RG Added
    this.isLoaded =false;
    try{
        if(this.tvrReasons==''){
            this.showToast(
                "Error !",
                "error",
                "TVR Hold Reason is Mandatory!"
              );
        }else{
            await saveTvrData({recordId : this.loanId , 
                tvrData:JSON.stringify(this.sectionWrapperList), 
                tvrStatus:'On Hold', 
                tvrHoldRemarks: this.tvrHoldRemarks,
                tvrHoldReason:this.tvrReasons, sendBackRemarks:'',caseRecId:this.caseRec?.Id});
                this.wiredTVRData();
                        this.showToast(
                          "Success !",
                          "success",
                          "TVR Hold Successful !"
                        );
                        if(this.isConsoleNavigation){
                            const { tabId } = await getFocusedTabInfo();
                            closeTab(tabId);
                            this.refreshData();
                        }
                        else{
                            this.handleCloseWindow(); 
                        }         
        }
    }
    catch(error){
        console.log('@@ERROR  ' , JSON.stringify(error));
        this.showToast(
            "Error !",
            "error",
            "TVR Hold Failed!"
          );
    }finally{
        this.isLoaded =true;
    }
    
    }
    
}
async handleTvrUnhold(event){ //5759
    console.log('inside method')
    await updateCaseStatus({caseId: this.caseRec.Id}).then( result =>{
        console.log('Data ->', result);
    })
    .catch(error => {
        console.log('Error : ',error);
    })
    this.showToast(
        "Success !",
        "success",
        "TVR Unhold Successful !"
      ); 
      if(this.isConsoleNavigation){
        const { tabId } = await getFocusedTabInfo();
        closeTab(tabId);
        this.refreshData();
    }else{
        this.handleCloseWindow();
    } 
}

showToast(title, variant, message) {
    const event = new ShowToastEvent({
      title,
      message,
      variant,
      mode: "dismissable"
    });
    this.dispatchEvent(event);
  }
handleCancel(){
    console.log('$$$ ' , 'called');
    this.isTvrHoldReason = false;
}
handleCancelScreen(){
    this.dispatchEvent(new CloseActionScreenEvent());
}
handleRemarks(ev){
    this.cpcSendBackRemarks = ev.target.value;
}

// RG : Created this function to close the window.
handleCloseWindow(){
    setTimeout(function() { 
        window.close();
         }, 3000);
}

// to handle the selected applicants for initiating the call
handleCheck(event){
    let checked = event.target.checked;
    let applicantName = event.target.dataset.id;
    var selectedApplicant = this.applicantUpdatedData.find(applicant=>
        applicant.Name === applicantName
    );
    selectedApplicant.selected = checked;
}

handleInitiateCall(event){
    var selectedApplicant = false;
    let mobileNumbers ='';
    let applicationId;
    this.applicantUpdatedData.forEach((applicant)=>{
        if(applicant.selected){
            mobileNumbers += applicant.Mobile +'|';
            selectedApplicant = true;
            applicationId = applicant.applicationId;
        }
    })
    mobileNumbers = mobileNumbers.slice(0, -1);
    if(!selectedApplicant){
        this.showToast(
            "Error !",
            "error",
            "Atleast one Applicant to be selected to Initiate the call !"
          );
    }else{
        let callUrl = window.location.origin+this.componentlink+applicationId+this.paramLink+mobileNumbers;
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__webPage',
            attributes: {
                url: callUrl
            }
        }).then(url => {
            window.open(url, "_blank");
        });
    }
    
}
handletvrHoldRemarks(event){
    this.tvrHoldRemarks =event.target.value;
}
    handleCallHistory(){
        getCallHistoryDetails({recordId: this.loanId})
            .then(result => {
                if(result){
                    let form = document.createElement('form');
                    form.action = result.CallHistoryUrl;
                    form.method = 'POST';
                    form.target = '_blank';
                    console.log('form -> ', form);
                    let params = {
                        'SAP Code': result.SAPCode,
                        'Application No.': result.ApplicationNo,
                        'Branch Code': result.BranchCode,
                        'Module Code': result.ModuleCode
                    };
                    
                    for(let key in params){
                        let input = document.createElement('input');
                        input.type = 'hidden';
                        input.name = key;
                        input.value = params[key];
                        form.appendChild(input);
                    }
                    console.log('params -> ', params);
                    console.log('form -> ', form);
                    document.body.appendChild(form);
                    form.submit();
                    document.body.removeChild(form);
                }
            })
            .catch(error => {
                this.showToast('Error', 'error', 'Error fetching Call History details: ' + (error.body ? error.body.message : error.message));
            });
    }

refreshData() {
    this.loadCaseData();
}
}