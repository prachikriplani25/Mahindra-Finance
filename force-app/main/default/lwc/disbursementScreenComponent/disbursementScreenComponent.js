import { LightningElement , api, track, wire} from 'lwc';
import getFieldsAndRecords from '@salesforce/apex/RelatedDataTableViewController.getFieldsAndRecords';
export default class DisbursementScreenComponent extends LightningElement {
    @track recordsToDisplay = [];
    isEmpty;
    isError;
    @api sobjectApiName;
    @api fieldSetName = 'Disbursement_Fields';
    @api relatedFieldApiName;
    @api label;
    @track error;
    @track data;
    @track data1=[];
    @track data2=[];
    @api recordId;
    @track columns = [
        {label:"Name", fieldName:"name", 
        cellAttributes: 
            { style: 
            "padding: 10px;"},
            wrapText: true    
        },
        {label:"Value", fieldName:"value", wrapText: true}
    ];
    cssFix = ".slds-form-element_horizontal .slds-form-element__label, .slds-form_horizontal .slds-form-element .slds-form-element__label, .slds-form_stacked .slds-form-element_horizontal .slds-form-element__label";
   
    @wire(getFieldsAndRecords, {strObjectApiName: '$sobjectApiName',
    strfieldSetName: '$fieldSetName',
    relatedFieldApiName: '$relatedFieldApiName',
    recordId: '$recordId'})
   wiredContacts({data, error}){
        if(data){
            if(data.length > 0){
                let objStr = JSON.parse(data);   
                let parsedData = JSON.parse(Object.values(objStr)[1]);   
                let records = JSON.parse(Object.values(objStr)[0]);
                this.processData(parsedData,records);
                this.data = true;
            }else{
                this.isEmpty = true;
            }
        }
       else if (error) {
           this.isError = true;
           this.error = error;
           this.contacts = undefined;
       }
   }

   processData(parsedData,records){
    var data = [];
    parsedData.forEach((col)=>{
        if(col.type === "date" && records[0][col.fieldPath] !== undefined){
            records[0][col.fieldPath] = new Date(records[0][col.fieldPath]).toLocaleDateString();
        }
        data.push(
            {"name":col.label,
             "value":records[0][col.fieldPath] ? records[0][col.fieldPath] : ''}
            );
    })
    this.data1 = data.slice(0, data.length / 2 + 1);
    this.data2 = data.slice(data.length / 2 + 1, data.length);
   }

   toggleSection(event) {
    let buttonid = event.currentTarget.dataset.buttonid;
    let currentsection = this.template.querySelector('[data-id="' + buttonid + '"]');
    if (currentsection.className.search('slds-is-open') == -1) {
        currentsection.className = 'slds-section slds-is-open';
    } else {
        currentsection.className = 'slds-section slds-is-close';
    }
}
}