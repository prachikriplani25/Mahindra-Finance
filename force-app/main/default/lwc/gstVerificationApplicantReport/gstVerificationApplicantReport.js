import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord } from 'lightning/uiRecordApi'; 
import ADDl_ADDRESS_FIELD from '@salesforce/schema/Applicant__c.GSTIN_Additional_Place_Of_Business_Add__c';
import PRINCIPAL_POB_FIELD from '@salesforce/schema/Applicant__c.GSTIN_Principal_Place_Of_Business__c';
import FILING_DETAILS_FIELD from '@salesforce/schema/Applicant__c.GSTIN_Filing_Details__c';

export default class GstVerificationApplicantReport extends NavigationMixin(LightningElement) {
    @api app;
    formattedprincipalPOB;
    formattedAddlAddress;

    filingDetails=[];

    recordId;

    connectedCallback() {
        this.recordId = this.app?.id;
    }

    @wire(getRecord, { recordId: '$recordId', fields: [ADDl_ADDRESS_FIELD, PRINCIPAL_POB_FIELD, FILING_DETAILS_FIELD] })
    wiredRecord({ data, error }) {
        if (data) {

            const addlAddress = JSON.parse(data.fields.GSTIN_Additional_Place_Of_Business_Add__c.value);
            this.formattedAddlAddress = this.formatAddress(addlAddress);

            const principalPOB = JSON.parse(data.fields.GSTIN_Principal_Place_Of_Business__c.value);
            this.formattedprincipalPOB = this.formatAddress(principalPOB); 
            let filingDetails = JSON.parse(data.fields.GSTIN_Filing_Details__c.value);
            if(filingDetails[0].gstr_1_iff != null){
                
                let gstr1Data = filingDetails[0].gstr_1_iff[0];
                this.filingDetails = [ {Id : 1, 
                    Type : 'GSTR-1/IFF',
                    Tax_Period : gstr1Data.tax_period ? gstr1Data.tax_period : '',
                    Status : gstr1Data.status ? gstr1Data.status : '',
                    FY : gstr1Data.fy ? gstr1Data.fy : '',
                    Date_of_Filing : gstr1Data.date_of_filing ? gstr1Data.date_of_filing : ''
                    }
                ];
            }
            if(filingDetails[0].gstr3b != null){

                let gstr3bData = filingDetails[0].gstr3b[0];
                this.filingDetails.push({Id : 2, 
                    Type : 'GSTR3B',
                    Tax_Period : gstr3bData.tax_period ? gstr3bData.tax_period : '',
                    Status : gstr3bData.status ? gstr3bData.status : '',
                    FY : gstr3bData.fy ? gstr3bData.fy : '',
                    Date_of_Filing : gstr3bData.date_of_filing ? gstr3bData.date_of_filing : ''
                });
            }
        }else{
            console.log('error :', error);
        }
    }

    formatAddress(address) {
    
        const parts = [
            address.door_number,
            address.floor_number,
            address.building_name,
            address.street,
            address.location,
            address.city,
            address.dst,
            address.state_name,
            address.pincode,
            address.latitude ,
            address.longitude
        ];
    
        const formatted = parts
            .filter(v => v && String(v).trim() !== '')
            .join(', ');
    
        return formatted;
    }
}