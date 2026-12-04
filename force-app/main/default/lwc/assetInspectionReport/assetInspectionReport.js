import { LightningElement, api, wire,track } from 'lwc';
import { getRelatedListRecords} from 'lightning/uiRelatedListApi';
import LOAN_ASSET_FIELDS from '@salesforce/label/c.Loan_Asset_Fields';
import DOCUMENT_CHECKLIST_FIELDS from '@salesforce/label/c.DocumentChecklistFields';
import getAssetData from '@salesforce/apex/AssetInspectionController.getAssetDetails';
import {getRecord} from "lightning/uiRecordApi";
import APPLICATION_ID from "@salesforce/schema/Opportunity.Application_Id__c";
import { loadStyle } from 'lightning/platformResourceLoader';
import customStyles from '@salesforce/resourceUrl/AssetInspectionReportStyles';

//label for fields on UI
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
import Photographed_By_Name from '@salesforce/label/c.Photographed_by_Name';
export default class AssetInspectionReport extends LightningElement {
    //@api recordId;
    __recordId;
    loanApplication;
    queryVerificationId;
    loanAssets =[];
    documents =[];
    hasAsset =false;
    hasDocuments =false;
    loanAssetFields =[];
    documentChecklistFields =[];
    _allParameter;
    baseurl;
    newPagename ='Loan Application - ';
    newPageUrl;
    applicationId
    urlLoaded =false;
    @track columns = [
        { label: 'Document', fieldName: 'Document_Name__c'},
        { label: 'View Document', fieldName: 'View_Document__c', type: 'url',typeAttributes: { 
            label: {
                fieldName: 'ViewDocument'
            },
            target: '_blank'  
        } } 
    ];
    connectedCallback(){
        this.loanAssetFields =LOAN_ASSET_FIELDS.split(',');
        this.documentChecklistFields =DOCUMENT_CHECKLIST_FIELDS.split(',');
        this.baseurl = window.location.origin;
        loadStyle(this, customStyles)
        .then(() => {
            console.log('Custom CSS loaded successfully');
        })
        .catch(error => {
            console.error('Error loading custom CSS:', error);
        });
    }
   /* renderedCallback() {
        // Load the static resource (CSS file) and apply it to the component
        loadStyle(this, customStyles)
            .then(() => {
                console.log('Custom CSS loaded successfully');
            })
            .catch(error => {
                console.error('Error loading custom CSS:', error);
            });
    }*/
    @api
    get recordId(){
        return this.__recordId;
    }
    // We are sending the state from the Aura component then below we can extract the parameters.
    // TODO We can make record ID as non @api
    get genericParameter(){
        return this._allParameter;
    }
    @api set genericParameter(value){
        this._allParameter= value;
        if(Object.prototype.hasOwnProperty.call(this._allParameter, "c__recordId")){
            this._recordId = this._allParameter.c__recordId;
        }
    }
    get recordId(){
        return this._recordId;
    }
    @wire(getRecord, { recordId: '$recordId', fields: [APPLICATION_ID] })
    applicationRecord({ error, data }) {
        if (data) {
            this.applicationId = data.fields.Application_Id__c.value;
        } else if (error) {
            console.error('Error fetching Application record: ', error);
        }
    }
    @wire(getAssetData, { recordId: '$recordId'})
    wiredAssetData({ error, data }) {
        if (data) {
            const assetDetail =  data;
            this.newPageUrl = '/lightning/r/$Opportunity/'+this.recordId+'/view';
            this.urlLoaded =true;
            this.hasAsset =  data.assetName  && data.assetName != '';
            let rec = [];
            rec.push({ label: Asset_Name, value: assetDetail?.assetName, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Mfg_Year_Month, value: assetDetail?.mfgYearAndMonth, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Vehicle_Registration_Number, value: assetDetail?.registrationNumber, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Engine_Number, value: assetDetail?.engineNumber, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Chassis_Number, value: assetDetail?.chassisNumber, class: 'slds-grid slds-p-bottom_x-small '});  
            rec.push({ label: Serial_Number, value: assetDetail?.serialNumber, class: 'slds-grid slds-p-bottom_x-small slds-border_bottom'});
            rec.push({ label: Meter_Reading, value: assetDetail?.meterReading, class: 'slds-grid slds-p-top_x-small slds-p-bottom_x-small'});  
            rec.push({ label: Tyre_Condition, value: assetDetail?.tyreCondition, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Body_Condition, value: assetDetail?.bodyCondition, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Colour, value: assetDetail?.colour, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Installation_Completed, value: assetDetail?.installationCompleted, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Inspection_Date, value: assetDetail?.inspectionDate, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: Photographed_By_Name, value: assetDetail?.photographedByName, class: 'slds-grid slds-p-bottom_x-small'});  
            rec.push({ label: MMFSL_Executive_Name, value: assetDetail?.mmfslExecutiveName, class: 'slds-grid slds-p-bottom_x-small'});  
            this.loanAssets.push({Id: assetDetail?.assetName , record: rec});
        }
    }
   @wire (getRelatedListRecords, {
    parentRecordId :'$recordId',
    relatedListId : 'Document_Checklists__r',
    fields : '$documentChecklistFields',
    where: '{ Document__c: { like: "Asset Inspection%" }}',
   })
   wiredDocumentCheklistRecords({error, data}){
    if(data){
        const records =data.records;
        if(records.length>0){
            this.hasDocuments =true;
            this.documents =data.records.map(record => ({
                id: record.fields.Id.value,
                View_Document__c : this.baseurl+'/apex/DocumentViewer?recordId='+record.fields.Id.value,
                Document_Name__c : record.fields.Document_Name__c.value,
                ViewDocument : 'click here'
            }));
            console.log('data2',JSON.stringify(this.documents));
        }
    }
    else if(error){
        console.log('error occured' + JSON.stringify(error));
    }
   }
}