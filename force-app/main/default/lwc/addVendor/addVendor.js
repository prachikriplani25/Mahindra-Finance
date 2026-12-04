import { LightningElement,wire,api } from 'lwc';
import { getPicklistValues,getObjectInfo } from 'lightning/uiObjectInfoApi';
import STATE from '@salesforce/schema/Account.Delivery_State__c';
import getVendorUsers from "@salesforce/apex/FCUAddVendorController.getVendorUsers";
import updateVendorUsers from "@salesforce/apex/FCUAddVendorController.updateVendorUsers";
import ACCOUNT_OBJECT from '@salesforce/schema/Account';

export default class AddVendor extends LightningElement {
    @api recordTypeName = 'FCU Vendor/Sampler';
    @api recordTypeId;
    @api recordId;
    @api selectedState;
    @api selectedVendor;
    @api showVendor=false;
    @api showMissingVendorMsg=false;
    @api vendorValues;

    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    wiredObjectInfo({ error, data }) {
        if (data) {
            const recordTypeInfos = data.recordTypeInfos;
            this.recordTypeId = Object.keys(recordTypeInfos).find(
                key => recordTypeInfos[key].name === this.recordTypeName
            );

            if (this.recordTypeId) {
                console.log(`Record Type Id for ${this.recordTypeName}: ${this.recordTypeId}`);
            } else {
                console.log(`Record Type with name ${this.recordTypeName} not found`);
            }
        } else if (error) {
            console.error('Error loading object info', error);
        }
    };

    @wire(getPicklistValues,
        {
            recordTypeId:  '$recordTypeId', //pass id dynamically
            fieldApiName: STATE
        }
    )
    stateValues;



    handleStateChange(event) {
        this.selectedState = event.detail.value;
        const foundState = this.stateValues.data.values.find(selectedStateValue => selectedStateValue.value === this.selectedState);
        getVendorUsers({ selectedState: foundState.label,recordId:this.recordId})
            .then(result => {
                this.selectedVendor=null;
                this.vendorValues = result.map(user => ({
                    label: user.Name,
                    value: user.Id
                }));
        
                if(this.vendorValues.length>0 ){
                    this.showVendor = true;
                    this.showMissingVendorMsg=false;
                }else{
                    this.showMissingVendorMsg=true;
                    this.showVendor = false;
                } 
            })
            .catch(error => {
                console.error('Error fetching picklist values:', error);
            });
    }
    handleVendorChange(event){
        this.selectedVendor = event.detail.value;
        updateVendorUsers({ selectedVendor: this.selectedVendor,recordId:this.recordId})
        .then(result => {
            console.log(result);
        })
        .catch(error => {
            console.error('Error fetching picklist values:', error);
        });
    }
}