/**
 * @description       : Created this component to show tasks of record type notes in data table
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 31-10-2023
 * @last modified by  : Rohit Goel
**/
import { LightningElement, wire, track, api } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getTasks from '@salesforce/apex/FetchTaskDataforPostSanctionNotesScreen.getTasks';
import updateTask from '@salesforce/apex/FetchTaskDataforPostSanctionNotesScreen.updateTask';
import postSanctionLabel from '@salesforce/label/c.Post_Sanction_CPC_Verification_Notes';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import Id from "@salesforce/user/Id";
const COLS = [
    { label: 'Comments', fieldName: 'Description', type: 'text' , initialWidth: 300, wrapText:true },
    { label: 'Completed', fieldName: 'Completed', type: 'boolean', editable: true, initialWidth: 450 },
];
export default class PostSanctionNotesScreenCopy extends LightningElement {
    userId = Id;
    label = { postSanctionLabel};
    @track taskData = [];
    @track columns = COLS;
    @track draftValues =null ;
    @api recordId;
    _wiredResult;  
    @wire(getTasks, { opportunityId: '$recordId' })
    wiredTasks(wireResult){
        const { data, error } = wireResult;
        this._wiredResult = wireResult;
        if(data){
            this.taskData = data.map(record => ({
                ...record,
                Completed: record.Status === 'Completed',
            }));
        }
        else if(error) {
            console.error(error)
        }
    }
    handleSave(event) {
				let taskList = [];
                this.draftValues = event.detail.draftValues; // RG Taking values in draftValues and marking it null in end to hide the save and cancel buttons
				for (let i = 0; i < event.detail.draftValues.length; i++) {
						taskList.push({ Id : this.draftValues[i].Id,ownerId : this.userId ,  Status: this.draftValues[i].Completed === true ? 'Completed': 'Open'});
				}
            // RG : Changed the parameter of the function to serialize the object which will be deserialized in class
            updateTask({tasklist: JSON.stringify(taskList)})
            .then(() => {
                this.ShowToast('Success', 'Records Updated Successfully!', 'success', 'dismissable'); 
                this.draftValues = undefined
                return this.refreshData();  
           })
           .catch((error) => {
            console.error('@@ erorr' , error);
               this.error = error;
           });
    }
    refreshData() {
        return refreshApex(this._wiredResult);
    }
    ShowToast(title, message, variant, mode){
        const evt = new ShowToastEvent({
                title: title,
                message:message,
                variant: variant,
                mode: mode
            });
            this.dispatchEvent(evt);
    }
}