import { LightningElement, api ,track} from 'lwc';
import getCreditUsers from '@salesforce/apex/ApprovalUtility.getCreditUser';
export default class AssignHigherCreditApprover extends LightningElement {

    @api recordId;
    @api approvalRecord;
    @track selectedUserId;
    @track userId;
    @track users = [];
    highestApproverLevel;
    showLookup = false;


    connectedCallback(){
        this.getHigherApprovalAuthority();
    }

    getHigherApprovalAuthority(){
        if(this.approvalRecord){
                this.highestApproverLevel = this.approvalRecord.Highest_Credit_Approving_Authority_Level__c;
                this.getCreditUsers(this.approvalRecord.Loan__r.Branch__c, this.highestApproverLevel);
        }
    }

    getCreditUsers(branch, level){
            getCreditUsers({ branchId : branch, level : level})
            .then(result => {
                this.error = undefined;
                result.forEach(user => {
                    let userObj = {};
                    let sapId = user.User__r.SAP_ID__c?  user.User__r.SAP_ID__c : 'N/A';
                    userObj.label = user.User__r.Name+' - ('+sapId+')';
                    userObj.value = user.User__c;
                    this.users.push(userObj);
                });
                this.showLookup = true;
            })
            .catch(error => {
                this.showLookup = true;
                this.error = error;
                this.users = undefined;
            })
    }

    handleUser(event) {
        this.userId = event.detail;
        this.selectedUserId = event.detail;
        const valueSelectedEvent = new CustomEvent('approverselected', {detail: {
                                                        selectedUserId: this.selectedUserId
                                                    } });
        this.dispatchEvent(valueSelectedEvent);
    }

}