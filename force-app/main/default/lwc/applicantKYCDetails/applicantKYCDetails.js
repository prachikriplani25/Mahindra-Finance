import { LightningElement,api, track, wire } from 'lwc';
import getKYCDetails from '@salesforce/apex/ApplicantKYCController.getKYCDetails';
export default class ApplicantKYCDetails extends LightningElement {
    @api recordId;
    @track data;
    @track aadharkyc;
    @track aadharData;
    @track digilockerkyc;
    @track digilockerData;
    @track ckyc;
    @track ckycData;
    @track isExpanded = true;
    @track isCKYCExpanded = true;
    @track isDigiExpanded = true;
    buttonLabel = 'Expand';

    @wire(getKYCDetails,{"recordId" : "$recordId"})
    kycData({ error, data }) {
        if (data) {
            this.data = data;
            let foundAny = false;
            for (var i = 0; i < this.data.length; i++) {
                if(this.data[i].kyc_data.aadhaar_xml){
                    this.aadharkyc = true;
                    this.aadharData = this.data[i];
                    foundAny = true;
                }
                if(this.data[i].kyc_data.ckyc_details){
                    this.ckyc = true;
                    this.ckycData = this.data[i];
                    foundAny = true;
                }
                if(this.data[i].kyc_data.digilocker){
                    this.digilockerkyc = true;
                    this.digilockerData = this.data[i];
                    foundAny = true;
                }
            }
            this.dispatchEvent(new CustomEvent('hasdata', { detail: foundAny }));
        } else if (error) {
            this.dispatchEvent(new CustomEvent('hasdata', { detail: false }));
        }
    }
    handleToggle() {
        this.isExpanded = !this.isExpanded;
        this.buttonLabel = this.isExpanded ? 'Expand' : 'Collapse';
    }
    handleCKYCToggle() {
        this.isCKYCExpanded = !this.isCKYCExpanded;
        this.buttonLabel = this.isExpanded ? 'Expand' : 'Collapse';
    }
    handleDigiToggle() {
        this.isDigiExpanded = !this.isDigiExpanded;
        this.buttonLabel = this.isExpanded ? 'Expand' : 'Collapse';
    }
}