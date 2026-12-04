import { LightningElement,api,wire } from 'lwc';
import getFieldSetFieldsInfo from '@salesforce/apex/GenericRecordFormController.getFieldSetFields';
export default class GenericRecordForm extends LightningElement {
    @api fieldSetName;
    @api objectApiName;
    @api recordId;

    fields;
    error;

    @wire(getFieldSetFieldsInfo, {
        objectApiName: '$objectApiName',
        fieldSetName: '$fieldSetName'
    })
    wiredFields({ data, error }) {
        if (data) {
            this.fields = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.fields = undefined;
        }
    }
}