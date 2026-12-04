import { LightningElement,wire ,api} from 'lwc';
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import IS_PASSWORD_PROTECTED from "@salesforce/schema/Document_Checklist__c.Is_Password_Protected__c";
import DOCUMENT_PASSWORD from "@salesforce/schema/Document_Checklist__c.Document_Password__c";

import decryptData from '@salesforce/apex/DocumentChecklistEncodingController.getDecryptedPassword';

export default class DocumentPasswordCmp extends LightningElement {
    documentPassword ;
    decryptedPassword = '';
    showLink = true;

    @api recordId;

    @wire(getRecord, {
        recordId: "$recordId",
        fields: [DOCUMENT_PASSWORD, IS_PASSWORD_PROTECTED]
      })receiveRecord(response) {
        this.documentPassword = getFieldValue(response.data, DOCUMENT_PASSWORD);
        this.showLink = getFieldValue(response.data, IS_PASSWORD_PROTECTED) == 'Yes' ? true : false;
    }
    showPassword(event){
        event.preventDefault();
        decryptData({encryptedRequest : this.documentPassword})
        .then((result)=>{
            try{
                this.decryptedPassword = result;
                this.showLink = false;
            }
            catch(error)
            {   
                console.log(JSON.stringify(error)); 
            }
            
        })
        .catch((error)=>{
            console.log(JSON.stringify(error)); 
        })
    }

}