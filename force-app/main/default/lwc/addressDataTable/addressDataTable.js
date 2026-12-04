import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
const FIELDS =['Dedupe_Match_Result__c.Address__c']
export default class AddressDataTable extends LightningElement {
    columns = [
    //     {
    //     label: 'Address Type',
    //     fieldName: 'AddressType',
    //     type: 'text',
    //     sortable: true
    // },
    {
        label: 'Address',
        fieldName: 'Address',
        type: 'text',
        sortable: true
    },
    {
        label: 'City',
        fieldName: 'City',
        type: 'text',
        sortable: true
    },
    {
        label: 'Taluka',
        fieldName: 'Taluka',
        type: 'text',
        sortable: true
    },
    {
        label: 'District',
        fieldName: 'District',
        type: 'text',
        sortable: true
    },
    {
        label: 'State',
        fieldName: 'State',
        type: 'text',
        sortable: true
    },
    {
        label: 'Pin code',
        fieldName: 'Pincode',
        type: 'text',
        sortable: true
    },
    ]
    @api deDupeRecId;
    @api addressList =[];
    isEmpty =false;
    isError =false;
    error;
    @wire(getRecord, { recordId: '$deDupeRecId', fields: FIELDS })
    wiredAddress({ error, data }){
        if(error){
            this.isError =true;
            this.error =error;
        }
        else if(data){
            let addressRecList =[];
            addressRecList =JSON.parse(data.fields.Address__c.value);
            this.addressList =addressRecList;
            if(this.addressList){
                this.isEmpty =false;
            }
            else{
                this.isEmpty =true;
            }
        }
    }
}