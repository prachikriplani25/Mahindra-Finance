import { LightningElement, api, track, wire } from 'lwc';
import updateCheques from '@salesforce/apex/ChequeDetailsScreenController.updatePDCCheques';
import getInstallments from '@salesforce/apex/ChequeDetailsScreenController.getInstallments';
import getChecklists from '@salesforce/apex/ChequeDetailsScreenController.getChildChecklists';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import CHEQUE_DETAILS from '@salesforce/schema/Document_Checklist__c';
export default class ChildChecklists extends LightningElement {
    @api documentChecklistId;
    @api viewMode = false;
    @api applicationId;
    @api documentName;
    @track cheques;
    @track showModel = true;
    @track spinner = false;
    @track isEditable = false;
    @track startCheque;
    @track chequeNumbers;
    @track showTable = false;
    columns = [
        { label: 'Cheque Number', fieldName: 'Cheque_Number__c', editable: { fieldName: 'isEditable'}},
        { label: 'Cheque Date', fieldName: 'Cheque_Date__c', type: 'date-local', editable: { fieldName: 'isEditable'} ,
            typeAttributes: {
                year: "numeric",
                month: "numeric",
                day: "numeric"
            }
        }
        // commented for demo purpose
        // ,
        // {
        //     label: 'View Document',
        //     type: 'button',
        //     typeAttributes: {
        //         label: 'View',
        //         name: 'view',
        //         title: 'View',
        //         value: 'view',
        //         iconName:'utility:preview',
        //         variant:'Brand',
        //         disabled: { fieldName: 'isDisibled'}
        //     } // Changed from _self to _blank RG  UDBTEY 3012
        // }
    ];

    @wire(getObjectInfo, { objectApiName: CHEQUE_DETAILS })
    wirePickList({ error, data }) {
        if (data) {
            this.isEditable = data.updateable;
            this.installmentsCheque();
        } else if (error) {
            console.log(error);
        }
    }


    hideModalBox(){
        this.showModel=false;
    }

    handleEditCellChange(event){
        let draftValues = JSON.parse(JSON.stringify(event.detail.draftValues));
        draftValues.forEach(row=>{
            if(row.hasOwnProperty('Cheque_Number__c'))
            {
                this.cheques[row.index].Cheque_Number__c = row.Cheque_Number__c
            }
            if(this.documentName === 'Post Dated Cheque' && row.hasOwnProperty('Cheque_Date__c')){
                this.cheques[row.index].Cheque_Date__c = row.Cheque_Date__c
            }
        });
    }
     
    handleSave(event){
        let inputCheques = [];
        var fieldsMissing;
        this.cheques.forEach(row=>{
            if(row.Cheque_Number__c && ( this.documentName === 'Post Dated Cheque' ? row.Cheque_Date__c : true) ){
                let cheque ={
                    Cheque_Number__c:row.Cheque_Number__c,
                    Cheque_Date__c:row.Cheque_Date__c,
                    Related_Document_Checklist__c: this.documentChecklistId,
                    Loan__c : this.applicationId
                }
                if(row.Id){
                    cheque.Id = row.Id;
                }
                inputCheques.push(cheque);
            }else{
                fieldsMissing = true;
            }
        })
        
        if(!fieldsMissing){
            updateCheques({ cheques:  inputCheques})
            .then((result) => {
                this.ShowToast('Success', 'Cheques Updated Successfully!', 'success', 'dismissable');
                this.showModel = false;
            }).catch(error => {
                this.ShowToast('Error', error.body.message, 'error', 'dismissable');
            })
        }else{
            this.ShowToast('Error', "Please enter all the cheque numbers and cheque dates", 'error', 'dismissable');
        }
        
        
    }

    @api validateChequeuDetails(){
        var fieldsMissing = false;
        this.cheques.forEach(row=>{
            if(row.Cheque_Number__c && ( this.documentName === 'Post Dated Cheque' ? row.Cheque_Date__c : true) ){
                let cheque ={
                    Cheque_Number__c:row.Cheque_Number__c,
                    Cheque_Date__c:row.Cheque_Date__c,
                }
            }else{
                fieldsMissing = true;
            }
        });
        return fieldsMissing;
    }

    ShowToast(title, message, variant, mode){
        const evt = new ShowToastEvent({
                title: title,
                message:message,
                variant: variant,
                mode: mode
            });
            this.dispatchEvent(evt);
    }

    getStartCheque(event){
        this.startCheque = event.target.value;
        console.log('this.startCheque'+ this.startCheque);
    }

    getChequeNumbers(event){
        this.chequeNumbers = event.target.value;
    }

    generateCheques(){
        this.spinner = true;
        this.showTable = false;
        let startChequeNumber = this.startCheque;
        if(isNaN(startChequeNumber) || !startChequeNumber ){
            this.ShowToast('Error', 'Not a valid number to generate', 'error', 'dismissable');
            this.spinner=false;
            this.showTable = true;
            return;
        }
        startChequeNumber  = Number(startChequeNumber);
        getInstallments({ applicationId: this.applicationId })
        .then((data) => {
            getChecklists({ checklistId: this.documentChecklistId })
            .then((result) => {
                let cheques = [];
                for(let i=0; i < this.chequeNumbers ; i++){
                    cheques.push({
                        isDisibled : true,
                        index : i.toString(),
                        isEditable : this.isEditable && !this.viewMode,
                        Cheque_Number__c : startChequeNumber + i
                    });
                    
                    if(this.documentName === 'Post Dated Cheque'){
                        cheques[i].Cheque_Date__c = data[i].Date__c;
                    }
                    if(result && result[i]){
                        cheques[i].id = data[i].id;
                        if(result[i].DMS_Identifier__c){
                            cheques[i].isDisibled = false;
                            cheques[i].previewUrl = window.location.host+"/apex/DocumentViewer?recordId="+result[i].Id;
                        }
                    }

                }
                if(this.documentName == 'Security Post Dated Cheque'){
                    this.columns = [
                        { label: 'Cheque Number', fieldName: 'Cheque_Number__c', editable: { fieldName: 'isEditable'}}
                    ];
                }
                this.cheques = cheques;
            })
            .catch((error) => {
                this.ShowToast('Error', error.body.message, 'error', 'dismissable');
            })
            .finally(()=>{
                this.spinner=false;
            })
            
        })
        .catch((error) => {
            this.ShowToast('Error', error.body.message, 'error', 'dismissable');
        })
        .finally(()=>{
            this.spinner=false;
        })
        
    }

    @api installmentsCheque(){
        this.showModel = true;
        this.spinner = true;
        this.showTable = false;
        if(this.documentChecklistId){
            getChecklists({ checklistId: this.documentChecklistId })
            .then((result) => {
                if(result && result.length > 0){
                    let i =0;
                    result.forEach(row=>{
                        row.isDisibled = true;
                        if(row.DMS_Identifier__c){
                            row.isDisibled = false;
                            row.previewUrl = window.location.host+"/apex/DocumentViewer?recordId="+row.Id;
                        }
                        row.index = i.toString();
                        row.isEditable = this.isEditable && !this.viewMode;
                        i++;
                    })
                    if(this.documentName == 'Security Post Dated Cheque'){
                        this.columns = [
                            { label: 'Cheque Number', fieldName: 'Cheque_Number__c', editable: { fieldName: 'isEditable'}}
                        ];
                    }
                    this.cheques = result;
                    this.showTable = true;
                }
            })
            .catch((error) => {
                this.ShowToast('Error', error.body.message, 'error', 'dismissable');
            })
            .finally(()=>{
                this.spinner=false;
            })
        }
        
    }

    handleRowAction(event) {
        console.log('In Action');
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        switch (actionName) {
            case "view":
                this.handleViewDocument(row);
                break;
            default:
        }
    }

    handleViewDocument(row){
        window.open('https://'+row.previewUrl,'_blank' )

    }


}