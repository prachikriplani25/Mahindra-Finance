import { LightningElement, api, wire } from 'lwc';
import updatePostSanctionAndPreDOCaseStatus from '@salesforce/apex/UpdateCaseStatusOfCPCController.updatePostSanctionAndPreDOCaseStatus';
export default class UpdateCaseStatusOfCPC extends LightningElement {

    @api recordId;

    connectedCallback() {
        console.log('inside method')
        updatePostSanctionAndPreDOCaseStatus({recordId: this.recordId}).then( result =>{
            console.log('Data ->', result);//We are not returning anything from Apex.
        })
        .catch(error => {
            console.log('Error : ',error);
        })
    }
}