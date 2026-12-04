import { LightningElement, api, wire ,track} from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getUnderwriterDocCheckList from '@salesforce/apex/DocumentUploadController.getUnderwriterDocCheckList';
import uploadDocument from '@salesforce/apex/DocumentUploadController.uploadDocument';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import DOCUMENT_CHECKLIST_OBJECT from '@salesforce/schema/Document_Checklist__c';
import LWC_Close_Button from '@salesforce/label/c.LWC_Close_Button';
import LWC_Submit from '@salesforce/label/c.LWC_Submit_Button';
import LWC_Action from '@salesforce/label/c.LWC_Action';
import LWC_Modal_Name from '@salesforce/label/c.LWC_Upload_File_Modal_Name';
import PENDING_MSG from '@salesforce/label/c.LWC_MSG_PENDING_DOCUMENTS';
import FILE_SIZE_LIMIT_MSG from '@salesforce/label/c.LWC_MSG_File_Size_Limit';
import PENDING_DOCUMENTS_WARNING from '@salesforce/label/c.LWC_PENDING_DOCUMENTS_WARNING';
import FILE_UPLOAD_SUCCESS from '@salesforce/label/c.LWC_MSG_File_Upload_Success';
import UPLOAD_FILE_FORMAT from '@salesforce/label/c.LWC_Upload_File_Format';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord } from 'lightning/uiRecordApi';
import getUploadedDocuments from '@salesforce/apex/DocumentUploadController.getUploadedDocuments';
import isPendingApprovalRecordExists from '@salesforce/apex/DocumentUploadController.isPendingApprovalRecordExists';
import FILE_UPLOAD_LIMIT from '@salesforce/label/c.LWC_Upload_File_Limit';
import { refreshApex } from '@salesforce/apex';
import FILE_UPLOAD_SIZE_LIMIT from '@salesforce/label/c.LWC_Upload_File_Size_Limit';

export default class ManualUnderWriterDocumentUpload extends LightningElement {
    @api recordId;
    fileData
    @track documentChecklists=[];
    isHavingData = false;
    error
    isShowModal = true;
    disableButton = true;
    disableActions = false;
    Status_Label=""
    Document_Name_Label=""
    View_Document_Label=""
    showSpinner = true;
    wiredDocumentResult; // To hold the wire reference for refresh
    isPendingApprovalExists = false;
    
    label = {
        LWC_Close_Button,
        LWC_Modal_Name,
        LWC_Submit,
        LWC_Action,
        PENDING_MSG,
        FILE_SIZE_LIMIT_MSG,
        PENDING_DOCUMENTS_WARNING,
        FILE_UPLOAD_SUCCESS,
        UPLOAD_FILE_FORMAT,
        FILE_UPLOAD_LIMIT,
        FILE_UPLOAD_SIZE_LIMIT
    };
    message = this.label.PENDING_MSG;
    connectedCallback(){
        let docChecklist = {
            rownumber : 1,
            filename :'',
            isInitialStage : true,
            View_Document__c : false,
        };
        this.documentChecklists.push(docChecklist);
        this.isHavingData =true;
        this.showSpinner = false;
    }

    get disableUpload() {    
        return !this.isPendingApprovalExists;
    }

    @wire(isPendingApprovalRecordExists, { applicationId : '$recordId' })
    wiredPendingApprovalRecord({ error, data }) {
        if (data) {
            this.isPendingApprovalExists = data;
        }   
        else if (error) {
            this.showToast('Error', 'Failed to check pending approval records', 'error');
        }
    }

    @wire(getObjectInfo, { objectApiName: DOCUMENT_CHECKLIST_OBJECT })
    oppInfo({ data, error }) {
        if (data){
            this.Status_Label = data.fields.Status__c.label;
            this.Document_Name_Label = data.fields.Document_Name__c.label;
            this.View_Document_Label = data.fields.View_Document__c.label;
        }
    }

    @wire(getUploadedDocuments, { loanApplicationRecId : '$recordId' })
    wiredDocuments(result) {
        this.showSpinner = true;
        this.wiredDocumentResult = result; // Store wire result for refresh

        const { data, error } = result;

        if (data) { 
            this.documentChecklists = data?.map((doc, index) => ({
                Id : doc.Id,
                rownumber: index + 1,
                filename: doc.Document_Name__c,
                isInitialStage: true,
                View_Document__c: doc.View_Document__c,
                CheckList_Id__c: doc.Checklist_ID__c,
                showPreview: doc.DMS_Identifier__c ? true : false,
                previewUrl: '/apex/DocumentViewer?recordId=' + doc.Id,
                fileUploaded: false,
                Loan__c : doc.Loan__c
            }));
            this.isHavingData = true;
            this.showSpinner = false;
        }
        else if (error) {
            this.showToast('Error', 'Failed to fetch uploaded documents', 'error');
            this.showSpinner = false;
        }
    }

            

    openfileUpload(event) {
        this.disableButton = false;
        const file = event.target.files[0];
        const fileSize = file.size;
        if(fileSize > parseInt(this.label.FILE_UPLOAD_SIZE_LIMIT)){
            this.showToast('Error',this.label.FILE_SIZE_LIMIT_MSG,'error');
        }else{
            let index = event.currentTarget.dataset.id;
            let reader = new FileReader()
            reader.onload = () => {
                if (file && file.name.endsWith('.msg')) {
                   this.documentChecklists[index].Content_Type__c = 'application/vnd.ms-outlook';    
                }else{
                    this.documentChecklists[index].Content_Type__c = reader.result.split(',')[0].split(":")[1].split(";")[0];
                }
                this.documentChecklists[index].filename = file.name.split('.')[0];
                this.documentChecklists[index].base64 = reader.result.split(',')[1];
                this.documentChecklists[index].fileUploaded = true;
                
                console.log('contenttype'+ this.documentChecklists[index].Content_Type__c);
    
            }
            reader.readAsDataURL(file)
        }
    }

    handleAddRow(){
        this.showSpinner = true;
        if(this.documentChecklists.length >= parseInt(this.label.FILE_UPLOAD_LIMIT)){
            this.showToast('Error', `Maximum ${this.label.FILE_UPLOAD_LIMIT} file(s) can be uploaded.`, 'error');  
            this.showSpinner = false;
            return;
        }
        const newRowNumber = this.documentChecklists.length + 1;
        this.documentChecklists = [...this.documentChecklists,
                                                        {
                                                        rownumber : newRowNumber,
                                                        filename :'',
                                                        isInitialStage : true,
                                                        View_Document__c : false,
                                                        CheckList_Id__c : null
                                                        }
            ];
        this.showSpinner = false;
    }

    removeRow(event){
        this.showSpinner = true;
        const index = event.target.dataset.id;
        this.documentChecklists.splice(index,1);
        if(this.documentChecklists.length === 0){
            let docChecklist = {
                rownumber : 1,
                filename :'',
                isInitialStage : true,
                View_Document__c : false,
            };
            this.documentChecklists.push(docChecklist);
            this.disableButton = true;
        }
        this.documentChecklists = this.documentChecklists.map((row,i)=> ({...row,rownumber : i+1}));
        this.showSpinner = false;
    }


    
   handleClick() {
        this.disableButton = true;

        // Check if all required documents are uploaded
        let allDocsUploaded = this.documentChecklists.every(docCheck => {
            return docCheck.filename !== undefined && docCheck.filename !== '';
        });

        if (allDocsUploaded) {
            // Find the first document that has base64 (ready to be uploaded)
            let firstToUploadIndex = this.documentChecklists.findIndex(docCheck => {
                return docCheck.base64 !== undefined && docCheck.base64 !== '';
            });

            if (firstToUploadIndex !== -1) {
                this.disableActions = true;
                this.message = this.label.PENDING_MSG;

                // Begin upload process
                this.addDmsDocument(this.documentChecklists[firstToUploadIndex], firstToUploadIndex);
            } else {
                this.showToast('Info', 'All documents already processed.', 'info');
                this.disableButton = false;
            }
        } else {
            this.showToast('Warning', this.label.PENDING_DOCUMENTS_WARNING, 'warning');
            this.disableButton = false;
        }
    }


    addDmsDocument(documentChecklistRecord, index) {
        let documentId;
        documentChecklistRecord.isInitialStage = false;
        documentChecklistRecord.Document_Name__c = documentChecklistRecord.filename;
        const base64 = documentChecklistRecord.base64;
        delete documentChecklistRecord.base64;
        const checklistPromise = !documentChecklistRecord.Id
            ? getUnderwriterDocCheckList({
                fileName: documentChecklistRecord.Document_Name__c,
                loanApplicationId: this.recordId,
                contentType: documentChecklistRecord.Content_Type__c
            })
            : Promise.resolve(documentChecklistRecord); // Use current record if no checklist needed

        checklistPromise
            .then(result => {
                console.log('docchecklist', JSON.stringify(result));
                documentId = result.Id || documentChecklistRecord.Id; // fallback if no new ID
                console.log('base64'+ base64);
                if (base64) {
                    return uploadDocument({
                        base64: base64,
                        recordId: this.recordId,
                        documentChecklistRecord: result
                    });
                } else {
                    return Promise.resolve('Upload skipped');
                }
                
            })
            .then(result => {
                this.documentChecklists[index].isCompleted = true;
                this.documentChecklists[index].previewUrl = '/apex/DocumentViewer?recordId='+documentId;
                    this.documentChecklists[index].showPreview = true;

                index++;
                if (this.documentChecklists[index]) {
                    this.addDmsDocument(this.documentChecklists[index], index);
                } else {
                    this.showToast('Success', this.label.FILE_UPLOAD_SUCCESS, 'success');
                    this.disableActions = false;
                        refreshApex(this.wiredDocumentResult);
                }
            })
            .catch(error => {
                console.Log('Error uploading document:' + error);
                let message = 'Unknown error';
                if (Array.isArray(error.body)) {
                    message = error.body.map(e => e?.message).join(', ');
                } else if (typeof error.body?.message === 'string') {
                    message = error.body.message;
                }
                this.message = message;
                this.showToast('Error', message, 'error');
                this.disableActions = false;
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
        if(!this.disableActions){
            this.dispatchEvent(new CloseActionScreenEvent());
        }
    }

    handlePreviewDocument(event) {
        const index = event.currentTarget.dataset.id;
        const document = this.documentChecklists[index];
        if (document && document.previewUrl) {
            window.open(document.previewUrl, '_blank');
        } else {
            this.showToast('Error', 'Document preview not available', 'error');
        }
    }
}