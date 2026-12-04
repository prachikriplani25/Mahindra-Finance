import { LightningElement, api, wire } from 'lwc';
import getAssetData from '@salesforce/apex/AssetInspectionController.getAssetDetails';

import Asset_Name from '@salesforce/label/c.LWC_Asset_Name';
import Mfg_Year_Month from '@salesforce/label/c.LWC_Mfg_Year_Month';
import Vehicle_Registration_Number from '@salesforce/label/c.LWC_Vehicle_Registration_Number';
import Engine_Number from '@salesforce/label/c.LWC_Engine_Number';
import Chassis_Number from '@salesforce/label/c.LWC_Chassis_Number';
import Serial_Number from '@salesforce/label/c.LWC_Serial_Number';
import Meter_Reading from '@salesforce/label/c.LWC_Meter_Reading';
import Tyre_Condition from '@salesforce/label/c.LWC_Tyre_Condition';
import Body_Condition from '@salesforce/label/c.LWC_Body_Condition';
import Colour from '@salesforce/label/c.LWC_Colour';
import Installation_Completed from '@salesforce/label/c.LWC_Installation_Completed';
import Inspection_Date from '@salesforce/label/c.LWC_Inspection_Date';
import MMFSL_Executive_Name from '@salesforce/label/c.LWC_MMFSL_Executive_Name';

export default class AssetInspection extends LightningElement {

    @api recordId;
    label = {
        Asset_Name,
        Mfg_Year_Month,
        Vehicle_Registration_Number,
        Engine_Number,
        Chassis_Number,
        Serial_Number,
        Meter_Reading,
        Tyre_Condition,
        Body_Condition,
        Colour,
        Installation_Completed,
        Inspection_Date,
        MMFSL_Executive_Name
    };
    assetDetails;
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
    @wire(getAssetData, { recordId: '$recordId'})
    wiredAssetData({ error, data }) {
        if (data) {
            this.assetDetails = data;
            //alert(''+this.assetDetails.assetName);
        }
    }
    get assetName() {
        return this.assetDetails?.assetName;
    }
    get mfgYearAndMonth() {
        return this.assetDetails?.mfgYearAndMonth;
    }
    get vehicleRegistrationNumber() {
        return this.assetDetails?.registrationNumber;
    }
    get engineNumber() {
        return this.assetDetails?.engineNumber;
    }
    get chassisNumber() {
        return this.assetDetails?.chassisNumber;
    }
    get serialNumber() {
        return this.assetDetails?.serialNumber;
    }
    get meterReading() {
        return this.assetDetails?.meterReading;
    }
    get tyreCondition() {
        return this.assetDetails?.tyreCondition;
    }
    get bodyCondition() {
        return this.assetDetails?.bodyCondition;
    }
    get colour() {
        return this.assetDetails?.colour;
    }
    get installationCompleted() {
        return this.assetDetails?.installationCompleted;
    }
    get inspectionDate() {
        return this.assetDetails?.inspectionDate;
    }

    get mmfslExecutiveName() {
        return this.assetDetails?.mmfslExecutiveName;
    }
}