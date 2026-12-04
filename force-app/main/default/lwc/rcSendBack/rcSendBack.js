import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import PENDING_MSG from '@salesforce/label/c.LWC_MSG_PENDING_DOCUMENTS';
import FILE_UPLOAD_SUCCESS from '@salesforce/label/c.LWC_MSG_File_Upload_Success';
import FILE_SIZE_LIMIT from '@salesforce/label/c.LWC_MSG_File_Size_Limit';
import LWC_Close_Button from '@salesforce/label/c.LWC_Close_Button';
import LWC_Submit from '@salesforce/label/c.LWC_Submit_Button';
import getRCLimitDocCheckList from '@salesforce/apex/DocumentUploadController.getRCLimitDocCheckList';
import uploadDocument from '@salesforce/apex/DocumentUploadController.uploadDocument';
import submitRCSendBack from '@salesforce/apex/DocumentUploadController.submitRCSendBack';

import { CloseActionScreenEvent } from 'lightning/actions';
export default class RcSendBack extends LightningElement {
    @api recordId;
    @track documentChecklists=[];
    filename;
    label = {
        PENDING_MSG,
        FILE_UPLOAD_SUCCESS,
        FILE_SIZE_LIMIT,
        LWC_Submit,
        LWC_Close_Button
    };
    connectedCallback(){
        let docChecklist = {
            rownumber : 1,
            filename :'',
            isInitialStage : true,
            View_Document__c : false,
        };
        this.documentChecklists.push(docChecklist);
    }
    openfileUpload(event) {
        const file = event.target.files[0];
        const fileSize = file.size;
        this.filename = file.name;
        console.log('size'+ fileSize);
        if(fileSize > 3145728){
            this.showToast('Error',this.label.FILE_SIZE_LIMIT,'error');
        }else{
            let reader = new FileReader()
            reader.onload = () => {
                this.documentChecklists[0].filename = file.name;
                this.documentChecklists[0].base64 = reader.result.split(',')[1];
                this.documentChecklists[0].Content_Type__c = reader.result.split(',')[0].split(":")[1].split(";")[0];
                console.log('contenttype'+ this.documentChecklists[0].Content_Type__c);
    
            }
            reader.readAsDataURL(file)
        }
    }
    handleSubmit(event) {
        let allDocsUploaded = this.documentChecklists.every((docCheck)=>{
            return (docCheck.filename !== undefined && docCheck.filename !=='');
            });
        if(allDocsUploaded){
            this.addDmsDocument(this.documentChecklists[0], 0);
                }
        submitRCSendBack({ base64: null, recordId: this.recordId, documentChecklistRecord: null })
        .then(result=>{
            this.showToast('Success','Loan Application Sent Back Successfully !','success');
            this.closeQuickAction();
        }) 
        .catch(error => {
            let message = 'Unknown error';
            if (Array.isArray(error.body)) {
                message = error.body.map(e => e.message).join(', ');
            } else if (typeof error.body.message === 'string') {
                message = error.body.message;
            }
            this.showToast('Error',message,'error');
        });

        console.log('onsubmit event recordEditForm'+ event.detail.fields);
    }
    handleSuccess(event) {
        console.log('onsuccess event recordEditForm', event.detail.id);
    }
    addDmsDocument(documentChecklistRecord, index)
    {
        var documentId;
        documentChecklistRecord.isInitialStage = false;
        documentChecklistRecord.Document_Name__c = documentChecklistRecord.filename;
        let base64 = documentChecklistRecord.base64;
        delete documentChecklistRecord.base64;
        getRCLimitDocCheckList({fileName:documentChecklistRecord.Document_Name__c, 
                                loanApplicationId : this.recordId,
                                contentType : documentChecklistRecord.Content_Type__c})
        .then(result=>{
            console.log('docchecklist',result);
            documentId = result.Id;
            return submitRCSendBack({ base64: base64, recordId: this.recordId, documentChecklistRecord: result });
        })
        .then(result=>{
            this.documentChecklists[index].isCompleted = true;
            this.documentChecklists[index].View_Document__c = true;
            this.documentChecklists[index].previewUrl = "/lightning/cmp/c__lwcWrapper?c__recordId="+documentId+"&c__parentId="+this.recordId+"&c__documentName="+ documentChecklistRecord.Document_Name__c;
            index++;
            documentId = undefined;
            if(this.documentChecklists[index]){
                this.addDmsDocument(this.documentChecklists[index], index);
            }
            this.closeQuickAction();
        })
        .catch(error => {
            let message = 'Unknown error';
            if (Array.isArray(error.body)) {
                message = error.body.map(e => e.message).join(', ');
            } else if (typeof error.body.message === 'string') {
                message = error.body.message;
            }
            this.showToast('Error',message,'error');
        });
    }
    showToast(title,message,variant){
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            }),
        );
    }
    closeQuickAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}