import { api, LightningElement, track, wire } from 'lwc';

export default class customLookup extends LightningElement {
    @api recordId;
    @api objectApiName;
    @api recordsToBeDisplayed;
    value;
    //css
    @track boxClass = 'slds-combobox slds-dropdown-trigger slds-dropdown-trigger_click slds-has-focus';
    @track inputClass = '';

    handleChange(event) {
        this.value = event.detail.value;
        const valueSelectedEvent = new CustomEvent('lookupselected', {detail:  this.value });
        this.dispatchEvent(valueSelectedEvent);
    }

}