import { LightningElement,wire, api } from 'lwc';
import { loadStyle } from 'lightning/platformResourceLoader';
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import APPLICATION_ID from "@salesforce/schema/Opportunity.Application_Id__c";
import { CurrentPageReference, NavigationMixin } from "lightning/navigation";
import getApplicantData from '@salesforce/apex/FIReportController.getApplicantDetails';
export default class FiReportPortal extends LightningElement {

    
    @wire(CurrentPageReference)
    currentPageReference;

 /*  currentPageReference;
  // Injects the page reference that describes the current page
  @wire(CurrentPageReference)
  setCurrentPageReference(currentPageReference) {
    this.currentPageReference = currentPageReference;

    if (this.connected) {
      // We need to have the currentPageReference, and to be connected before
      // we can use NavigationMixin
      this.generateUrls();
    } else {
      // NavigationMixin doesn't work before connectedCallback, so if we have
      // the currentPageReference, but haven't connected yet, queue it up
      this.generateUrlOnConnected = true;
    }
  }

  showPanelUrl;
  noPanelUrl;

  // Determines the display for the component's panel
  get showPanel() {
    // Derive this property's value from the current page state
    return this.currentPageReference && this.currentPageReference.state.c__showPanel == "true";
  }

  generateUrls() {
    this[NavigationMixin.GenerateUrl](this.showPanelPageReference).then(
      (url) => (this.showPanelUrl = url),
    );
    this[NavigationMixin.GenerateUrl](this.noPanelPageReference).then(
      (url) => (this.noPanelUrl = url),
    );
  }

  // Returns a page reference that matches the current page
  // but sets the 'c__showPanel' page state property to 'true'
  get showPanelPageReference() {
    return this.getUpdatedPageReference({
      c__showPanel: "true", // Value must be a string
    });
  }

  // Returns a page reference that matches the current page
  // but removes the 'c__showPanel' page state property
  get noPanelPageReference() {
    return this.getUpdatedPageReference({
      // Removes this property from the state
      c__showPanel: undefined,
    });
  }

  // Utility function that returns a copy of the current page reference
  // after applying the stateChanges to the state on the new copy
  getUpdatedPageReference(stateChanges) {
    // The currentPageReference property is read-only.
    // To navigate to the same page with a modified state,
    // copy the currentPageReference and modify the copy.
    return Object.assign({}, this.currentPageReference, {
      // Copy the existing page state to preserve other parameters
      // If any property on stateChanges is present but has an undefined
      // value, that property in the page state is removed.
      state: Object.assign({}, this.currentPageReference.state, stateChanges),
    });
  }

  handleShowPanelClick(evt) {
    evt.preventDefault();
    evt.stopPropagation();
    // This example passes true to the 'replace' argument on the navigate API
    // to change the page state without pushing a new history entry onto the
    // browser history stack. This prevents the user from having to press back
    // twice to return to the previous page.
    this[NavigationMixin.Navigate](this.showPanelPageReference, true);
  }

  handleNoPanelClick(evt) {
    evt.preventDefault();
    evt.stopPropagation();
    this[NavigationMixin.Navigate](this.noPanelPageReference, true);
  }*/
    urlLoaded = false;
    connectedCallback(){
        this.connected = true;


        loadStyle(this, '/resource/FIReport')
        .then(() => {
                console.log('CSS file loaded successfully.');
                // You can perform additional actions after the CSS is loaded
            })
            .catch(error => {
                console.error('Error loading CSS file:', error);
            });

        loadStyle(this, '/resource/modalsize')
        .then(() => {
            console.log('ModelCSS file loaded successfully.');
            // You can perform additional actions after the CSS is loaded
        })
        .catch(error => {
            console.error('Error loading CSS file:', error);
        });
    }
    @api recordId;
    @api applicantData;
    //__recordId;
    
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
   // get recordId(){
   //     return this._recordId;
   // }
    _getRecordResponse;
    @wire(getRecord, {
        recordId: "$recordId",
        fields: [APPLICATION_ID]
      })receiveRecord(response) {
        //console.log('response.data.$recordId-----', $recordId);
        this.wiredApplicantData();
        console.log('response.data.$id-----', this.id);
        console.log('response.data.APPLICATION_ID-----', APPLICATION_ID);
        console.log('response.data.this.recordId-----', this.recordId);
        console.log('response-----', response);
        console.log('response.data-----', JSON.stringify(response.error));
        console.log('response.data-----', response.data);
        //console.log('response.data.APPLICATION_ID-----', response.data.APPLICATION_ID);
        this._getRecordResponse = response;
        this.newPagename="Loan Application - " + getFieldValue(response.data, APPLICATION_ID);
        this.c__recordId = this.recordId;
        this.newPageUrl = "/" + this.recordId;
        this.urlLoaded = true;
    }
    flag= false;
    async wiredApplicantData(){
        const data = await getApplicantData({ recordId: this.recordId})
        if(data) {
            this.applicantData = data;
            console.log('$$$Data$$' +JSON.stringify(this.applicantData));
        }else {
            this.error = error;
      console.log('$$$Error$$' +error);
        }
    }
    
}