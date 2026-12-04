import { LightningElement, api, track } from 'lwc';

export default class ApplicantKYCDetailsForFcuPortal extends LightningElement {
    @api recordId;
    @track hasData = false;
    @track dataChecked = false;

    handleHasData(event) {
        this.hasData = event.detail;
        this.dataChecked = true;
    }
}