import { LightningElement, wire, api, track } from 'lwc';
import getOriginalApprovalDetails from '@salesforce/apex/DelegateReturnOriginalController.getOriginalApprovalDetails';
import updateApproverToOriginal from '@salesforce/apex/DelegateReturnOriginalController.updateApproverToOriginal';

export default class DelegateReturnOriginalScreen extends LightningElement {

    @api recordId;
    comments;
    closewindow;
    @api showspinner = false;
    @track originalApproverDetails;
    @wire(getOriginalApprovalDetails, {applicationId : '$recordId'})
    wiredOriginalApproverDetials({ error, data }) {
        if (data) {
            this.originalApproverDetails = data;
        }
    }
    handleComments(event){
        this.comments = event.detail.value;
    }

    handleSelectedUser(event){
        const valueSelectedEvent = new CustomEvent('showspinner', {detail:  true });
        this.dispatchEvent(valueSelectedEvent);
        this.showspinner = true;
        updateApproverToOriginal({applicationId: this.recordId, comments: this.comments})
        .then(result=>{
            if(result){
                let response = {
                    status : 'success',
                    variant : 'success',
                    message : 'Approval is Assigned to Original Approver.'
                }
                const valueSelectedEvent = new CustomEvent('toaststatus', {detail:  response });
                this.dispatchEvent(valueSelectedEvent);
            } else{
                let response = {
                    status : 'error',
                    variant : 'error',
                    message : 'There is issue while assigning approval to original approver.'
                }
                const valueSelectedEvent = new CustomEvent('toaststatus', {detail:  response });
                this.dispatchEvent(valueSelectedEvent);
            }
        });
        this.showspinner = false;
    }

    handleCancel(event){
        const valueSelectedEvent = new CustomEvent('windowclose', {detail:  false });
        this.dispatchEvent(valueSelectedEvent);
    }
}