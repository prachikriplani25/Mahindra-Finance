import { LightningElement, api } from 'lwc';
import FORM_FACTOR from '@salesforce/client/formFactor';
import generateCamReport from '@salesforce/apex/ShowApprovalAccordingToUserLevel.generateCamReport';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CamReport extends  NavigationMixin(LightningElement) {

    @api recordId;
    showSpinner = true;

    connectedCallback(){
        this.navigateToCAMReport();
    }
    _allParameter;
    get genericParameter(){
        return this._allParameter;
    }

    @api set genericParameter(value){
        this._allParameter= value;
        if(Object.prototype.hasOwnProperty.call(this._allParameter, "c__recordId")){
            this.recordId = this._allParameter.c__recordId;
        }
        
    }

    navigateToCAMReport(){
        let approvalflow = 'Sales';
        console.log(this.recordId);
        if(FORM_FACTOR==='Large'){
            this[NavigationMixin.GenerateUrl]({
                type: 'standard__webPage',
                attributes: {
                    url: '/apex/camreport?id=' + this.recordId+'&approvalflow='+approvalflow
                    //added approval flow parameter to cover the sales approval process charges fields
                }
            }).then(vfURL => {
                console.log('vfURL'+ vfURL);
                window.open(vfURL,"_self");
            });
       }
        else{
            //added approval flow parameter to cover the sales approval process charges fields
            generateCamReport({recordId:this.recordId,approvalflow :approvalflow})
            .then(url => {
                if (url!='') {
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
                        message: 'Cam Report Generation failed',
                        variant: 'error'
                    }));
                }
            });
        }
        window.setTimeout(()=>{this.showSpinner = false;}, 3000);
    }

    navigateToLoan(event){
        this[NavigationMixin.Navigate]({
            type: "standard__recordPage",
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Opportunity',
                actionName: 'view'
            }
        });
    }
}