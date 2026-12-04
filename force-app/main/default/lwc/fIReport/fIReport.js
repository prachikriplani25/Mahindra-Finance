import { LightningElement,wire, api } from 'lwc';
import { loadStyle } from 'lightning/platformResourceLoader';
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import APPLICATION_ID from "@salesforce/schema/Opportunity.Application_Id__c";

import getApplicantData from '@salesforce/apex/FIReportController.getApplicantDetails';
export default class FIReport extends LightningElement {
    newPagename;
    newPageUrl;
    urlLoaded = false;
    connectedCallback(){
        loadStyle(this, '/resource/FIReport')
        .then(() => {
                console.log('CSS file loaded successfully.');
                // You can perform additional actions after the CSS is loaded
            })
            .catch(error => {
                console.error('Error loading CSS file:', error);
            });
    }

    @api applicantData;
    __recordId;
    
	_allParameter;
    // RG : We are sending the state from the Aura component then below we can extract the parameters.
    // TODO We can make record ID as non @api
    get genericParameter(){
        return this._allParameter;
    }
    @api set genericParameter(value){
        this._allParameter= value;
        if(Object.prototype.hasOwnProperty.call(this._allParameter, "c__recordId")){
            this._recordId = this._allParameter.c__recordId;
            this.wiredApplicantData();
        }
    }
    get recordId(){
        return this._recordId;
    }
    _getRecordResponse;
    @wire(getRecord, {
        recordId: "$recordId",
        fields: [APPLICATION_ID]
      })receiveRecord(response) {
        this._getRecordResponse = response;
        this.newPagename="Loan Application - " + getFieldValue(response.data, APPLICATION_ID);
        this.newPageUrl = "/" + this.recordId;
        this.urlLoaded = true;
    }
    flag= false;
    async wiredApplicantData(){
        const data = await getApplicantData({ recordId: this.recordId})
		if(data) {
            this.applicantData = data;
		}else {
			this.error = error;
		}
    }
    
}