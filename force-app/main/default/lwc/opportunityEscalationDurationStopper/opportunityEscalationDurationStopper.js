import { LightningElement,api,wire} from 'lwc';
import userId from '@salesforce/user/Id';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CREDIT_APPROVER from '@salesforce/schema/Opportunity.Credit_Approver__c';
import updateApprovalRecord from '@salesforce/apex/OpportunitySLACalculationHelper.updateApprovalRecord';
const FIELDS = [CREDIT_APPROVER];
export default class OpportunityEscalationDurationStopper extends LightningElement {
    @api recordId;
    opportunity;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredRecord({ error, data }) {
      if (data) {
            this.opportunity = data;
            let creditApprover = this.opportunity.fields.Credit_Approver__c.value;
            if(userId === creditApprover){
                updateApprovalRecord({recordId :this.recordId})
                .then((result) => {
                })
                .catch((error) => {
                    this.showToast('Error !','Failed to update the Approval record','error');
                });
            }
        }else{
            this.showToast('Error !','Failed to get the user record','error');
        }
    }

    showToast(title,message,variant){
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            }),
        );
    }
}