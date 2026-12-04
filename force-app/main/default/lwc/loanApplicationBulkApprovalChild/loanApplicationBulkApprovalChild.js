import { LightningElement, api, track } from 'lwc';

export default class LoanApplicationBulkApprovalChild extends LightningElement {
    // Entire details wrapper will now be passed by parent
    @api appDetails;

    // holds approval Id to feed related table components
    @track approvalId;

    // optional error placeholder (no apex call now)
    @track error;

    // loading state not required without apex call; keep for template compatibility
    @track isLoading = false;

    //@track filterCondition = '';

    // react when parent sets/updates appDetails
    renderedCallback() {
        // derive approvalId when details are available
        this.approvalId = this.appDetails?.approvalId;
        let level = this.appDetails?.approvalRec?.Highest_Sales_Approving_Authority_Level__c;
        
        console.log(level);
        //if(level != null){
            //this.FilterCondition = 'Approving_Authority_Level__c = '+level;
        //}
        //console.log(this.FilterCondition);
        
    }

    // expose booleans for template convenience
    get hasDetails() {
        return this.appDetails !== undefined && this.appDetails !== null;
    }
}