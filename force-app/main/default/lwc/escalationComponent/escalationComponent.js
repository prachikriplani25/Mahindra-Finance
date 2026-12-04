/**
 * @description       : This is javascript file for the component. We are doing 2 wire methods one to fetch all the data and another one to fetch only report details.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 24-11-2023
 * @last modified by  : Rohit Goel
**/
import { LightningElement,wire } from 'lwc';
import ageingBucketDetails from "@salesforce/apex/EscalationsController.ageingBucketDetails";
import reportDetails from "@salesforce/apex/EscalationsController.reportDetails";
import { NavigationMixin } from 'lightning/navigation';
export default class EscalationComponent extends NavigationMixin(LightningElement) {
    fetchedData;
    reportData;
    isError = false;
    @wire(ageingBucketDetails)
    ageingBucketDetails({error, data}) {
        if (error) {
            console.error('Error' , JSON.stringify(error));
            this.isError = true;
        } else if (data) {
            this.fetchedData= data;
        }
    }
    @wire(reportDetails)
    reportDetails({error, data}) {
        if (error) {
            console.error('Error' , JSON.stringify(error));
            this.isError = true;
        } else if (data) {
            this.reportData = data;
        }
    }
    handleClick(){
        if(this.reportData.allBECodes && this.reportData.reportID){
            this.navigateToReport();
        }
    }
    // Re-direct user to report in new tab
    navigateToReport() {
        this[NavigationMixin.GenerateUrl]({
            type: "standard__recordPage",
            attributes: {
                recordId: this.reportData.reportID,
                objectApiName: 'Report',
                actionName: 'view'
            },
            state: {
                fv0: this.reportData.allBECodes
            }
        }).then(url => {
            window.open(url, "_blank");
        });
    }
    // show error block
    get errorBlock() {
        return this.isError;
    }
}