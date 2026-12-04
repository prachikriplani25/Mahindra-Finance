import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getStageWiseData from '@salesforce/apex/OppHighlightsPanelController.getStageWiseData';

// Define fields to get from Opportunity
import STAGE_NAME from '@salesforce/schema/Opportunity.StageName';
import SUB_STAGE from '@salesforce/schema/Opportunity.Sub_Stage__c';
import OWNERNAME from '@salesforce/schema/Case.OwnerId';
import TYPE from '@salesforce/schema/Case.Type';
import STATUS from '@salesforce/schema/Case.Status';

const FIELDS = [STAGE_NAME, SUB_STAGE];
const COLUMNS = [OWNERNAME, TYPE,STATUS];

export default class OppHighlightsPanel extends LightningElement {
    @api recordId;
    stageName;
    subStage;
    finalResultString;
    hasAddedClasses = false;
    error;

renderedCallback(){
    if (this.hasAddedClasses) return;
    this.hasAddedClasses = true;
    // Fetch all matching divs
    const divs = this.template.querySelectorAll('div.slds-card__header, article.slds-card, div.slds-card__body');
    
    // Iterate through the NodeList
    divs.forEach(div => {
        console.log('proofss');
        // Add one or more classes, for example: 'my-new-class' and 'another-class'
        div.style.setProperty('slds-box', 'important');
    });

}

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredOpportunity({ error, data }) {
        if (data) {
            this.stageName = data.fields.StageName.value;
            this.subStage = data.fields.Sub_Stage__c.value;
            // Now call Apex imperatively
            getStageWiseData({ 
                stage: this.stageName, 
                subStage: this.subStage, 
                currentRecordId: this.recordId
            })
            .then(result => {
                
                if(result){
                    this.finalResultString = result;
                }
               
            })
            .catch(err => {
                this.error = err;
            });

        } else if (error) {
            this.error = error;
        }
    }

    get showSanctionStage(){
        return  this.stageName == 'Sanction';
    }

    get showPostSanctionStage(){
        return this.stageName == 'Post Sanction'; 
    }

    get showPreDOData(){
        return this.stageName == 'Pre-DO'; 
    }

}