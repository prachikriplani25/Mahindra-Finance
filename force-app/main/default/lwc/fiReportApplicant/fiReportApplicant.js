import { LightningElement,api } from 'lwc';
import FORM_FACTOR from '@salesforce/client/formFactor';
import { NavigationMixin } from 'lightning/navigation';
import generateDocUrl from '@salesforce/apex/DocumentViewerController.generateBureauReport';
export default class FiReportApplicant extends NavigationMixin(LightningElement) {
    @api app;
    @api fi;

    get registationDetailLabel(){
        return this.app.isEntityIndividual?'Residential Details': 'Commercial Details';
    }
    // SJ : Added this handler to set the url and flag
    handleViewFile(event) {
        event.stopPropagation();
        event.preventDefault();
        let docId = event.currentTarget.dataset.id;
        if(docId){
            // incase of desktop using the DocumentViewer vf page
            if(FORM_FACTOR==='Large'){
                this[NavigationMixin.GenerateUrl]({
                    type: 'standard__webPage',
                    attributes: {
                        url: '/apex/DocumentViewer?recordId=' + docId+'&FORM_FACTOR='+FORM_FACTOR
                    }
                }).then(vfURL => {
                    window.open(vfURL);
                });
            }
            else{ // incase of mobile using the contentdocument for viewing the document 
                generateDocUrl({recordId:docId})
                .then(url => {
                    console.log(url);
                    if (url) {
                        this[NavigationMixin.Navigate]({
                            type: "standard__recordPage",
                            attributes: {
                                recordId: url,
                                objectApiName: 'ContentDocument',
                                actionName: 'view'
                            }
                        });
                    } else {
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error',
                            message: 'Doc Generation failed',
                            variant: 'error'
                        }));
                    }
                });
            }
        }else{
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Doc Generation failed',
                variant: 'error'
            }));
        }
    }
}