import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import getRejectReopenReasons from '@salesforce/apex/RejectReviewReopenController.getRejectReopenReasons';
import reopenOpportunity from '@salesforce/apex/RejectReviewReopenController.reopenOpportunity';

export default class RejectReviewReopen extends LightningElement {
    @api recordId;
    @track reasonOptions = [];
    @track selectedReason;
    @track isLoading = true;

    @wire(getRejectReopenReasons)
    wiredReasons({ error, data }) {
        if (data) {
            this.reasonOptions = data.map(reason => {
                return { label: reason, value: reason };
            });
            this.isLoading = false;
        } else if (error) {
            // console.log(error);
            // this.showToast('Error', 'Error fetching reasons', 'error');
            // this.isLoading = false;
            const msg = error?.body?.message || error?.message || 'Error fetching reasons';
    this.showToast('Error', msg, 'error');
    this.isLoading = false;
    console.error('getRejectReopenReasons error', JSON.stringify(error));
        }
    }

    handleReasonChange(event) {
        this.selectedReason = event.detail.value;
    }

    get isButtonDisabled() {
        return !this.selectedReason || this.isLoading;
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleReopen() {
        this.isLoading = true;
        reopenOpportunity({ oppId: this.recordId, reason: this.selectedReason })
            .then(() => {
                this.showToast('Success', 'Opportunity reopened successfully', 'success');
                this.dispatchEvent(new CloseActionScreenEvent());
                // Optional: Refresh view
                // eval("$A.get('e.force:refreshView').fire();");
                 //window.location.reload();
            })
            .catch(error => {
                console.log(error);
                let message = 'Unknown error';
                if (error.body && error.body.message) {
                    message = error.body.message;
                }
                this.showToast('Error', message, 'error');
                this.isLoading = false;
            });
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
}