import { LightningElement,api, track, wire} from 'lwc';
import updateTimeStamp from '@salesforce/apex/ApprovalOnLoadhandler.updateTimeStamp';

export default class ApprovalOnLoadComponent extends LightningElement {
    @api recordId
    @api objectApiName
    
    connectedCallback(){
        console.log('RecordID',this.recordId);
            updateTimeStamp({ recId: this.recordId })
            .then(result => {
                console.log(result);
            })
            .catch(error => {
                console.log(error);
            })
    }
}