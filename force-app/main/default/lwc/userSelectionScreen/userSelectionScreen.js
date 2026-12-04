import { LightningElement, wire, api, track } from 'lwc';
import getUsersFilter from '@salesforce/apex/ReassignApprovalController.getUsersFilter';
import reassignApprover from '@salesforce/apex/ReassignApprovalController.reassignApprover';

export default class UserSelectionScreen extends LightningElement {

    @api recordId;
    selectedId;
    closewindow;
    usersFilter;
    @api showspinner = false;
    @wire(getUsersFilter, {recordId : '$recordId'})
    wiredUsersFilter({ error, data }) {
        if (data) {
            this.usersFilter = data;
            let response = {
                status : '',
                message : '',
                variant : ''
            }
            if(this.usersFilter == 'No User Found'){
                response.status = 'error';
                response.variant = 'error';
                response.message = 'No Other Approver Found';
                const valueSelectedEvent = new CustomEvent('reassignstatus', {detail:  response });
                this.dispatchEvent(valueSelectedEvent);
            }
        }
    }
    handleSelectionChange(event){
        this.selectedId = event.detail;
    }

    removeValue(event){
        this.selectedId = event.detail;
    }

    handleSelectedUser(event){
        console.log(this.recordId);
        const valueSelectedEvent = new CustomEvent('showspinner', {detail:  true });
        this.dispatchEvent(valueSelectedEvent);
        this.showspinner = true;
        let response = {
            status : 'error',
            variant : 'error',
            message : 'No Approver Selected'
        }
        if(this.selectedId == null || this.selectedId == undefined || this.selectedId == ''){
            const valueSelectedEvent = new CustomEvent('toaststatus', {detail:  response });
            this.dispatchEvent(valueSelectedEvent);
        } else{
            reassignApprover({strRecordId: this.recordId, reassignedApprover: this.selectedId})
            .then(result=>{
                if(result == 'Success'){
                    let response = {
                        status : 'success',
                        variant : 'success',
                        message : 'Approver is Reassigned Successfully'
                    }
                    const valueSelectedEvent = new CustomEvent('toaststatus', {detail:  response });
                    this.dispatchEvent(valueSelectedEvent);
                } else{
                    let response = {
                        status : 'success',
                        variant : 'success',
                        message : 'Error while reassigning approver.'
                    }
                    const valueSelectedEvent = new CustomEvent('toaststatus', {detail:  response });
                    this.dispatchEvent(valueSelectedEvent);
                }
            });
        }
        this.showspinner = false;
    }

    handleCancel(event){
        const valueSelectedEvent = new CustomEvent('windowclose', {detail:  false });
        this.dispatchEvent(valueSelectedEvent);
    }
}