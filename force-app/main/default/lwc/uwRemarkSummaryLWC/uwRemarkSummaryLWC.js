import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue, updateRecord } from 'lightning/uiRecordApi'; 
import BANKING_REMARK from '@salesforce/schema/Opportunity.UW_Banking_Remarks__c';
import ASSET_AND_LOAN_REMARK from '@salesforce/schema/Opportunity.UW_Asset_and_Loan_Details_Remarks__c';
import EXPOSURE_REMARK from '@salesforce/schema/Opportunity.UW_Exposure_Remarks__c';
import INCOME_REMARK from '@salesforce/schema/Opportunity.UW_Income_Remarks__c';
import PD_REMARK from '@salesforce/schema/Opportunity.UW_PD_Remarks__c';
import PROFILE_REMARK from '@salesforce/schema/Opportunity.UW_Profile_Remarks__c';
import TELE_VERIFICATION_REMARK from '@salesforce/schema/Opportunity.UW_Tele_Verification_Remarks__c';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const feild_map = {
    BANKING_REMARK,
    ASSET_AND_LOAN_REMARK,
    EXPOSURE_REMARK,
    INCOME_REMARK,
    PD_REMARK,
    PROFILE_REMARK,
    TELE_VERIFICATION_REMARK
};

export default class UwRemarkSummaryLWC extends LightningElement {
    @api loanApplicationId;
    disableAddRowButton = false;
    id = 0;
    disableCancelButton = true;
    disableSaveButton = true;

    selectedOptions = [];
    data = [];
    
    options = [
        { label: 'Profile', value: 'PROFILE_REMARK' },
        { label: 'Tele Verification Remarks', value: 'TELE_VERIFICATION_REMARK' },
        { label: 'PD Remarks', value: 'PD_REMARK' },
        { label: 'Income Remarks', value: 'INCOME_REMARK' },
        { label: 'Asset and Loan Details', value: 'ASSET_AND_LOAN_REMARK' },
        { label: 'Banking Remarks', value: 'BANKING_REMARK' },
        { label: 'Exposure', value: 'EXPOSURE_REMARK' }
    ];
        
    @track rows = [{id:this.id, name:'Choose feild', value:'', isReadOnly:false, editDisable:true, remarkDisabled:true, options: this.options, disableName: false, disableDelete: true}];
    
    savedOnce = false;
    savedRows = [];

    handleAddRow() {
        if(this.rows.length == 4){
            this.disableAddRowButton = true;
        }
        let filteredOptions = this.updateOptions(null);
        this.id+=1;
        this.rows.push({id:this.id, name:'Choose feild', value:'', isReadOnly:false, editDisable:true, remarkDisabled:true, options: filteredOptions, disableName: false, disableDelete: false});
        if(this.rows.length > 1 && this.savedOnce == false){
            this.rows[0].disableDelete = false;
        }
        this.disableCancelButton = false;
    }

    @wire(getRecord, { recordId: '$loanApplicationId', fields: Object.values(feild_map)})
        wiredRecord({ data, error }) {
        if (data) {
            this.data = data;
        }else{
            console.log('error : ', JSON.stringify(error));
        }
    }

    handleEditRow(event) {
        this.rows[event.target.dataset.index].isReadOnly = false;
        this.rows[event.target.dataset.index].editDisable = true;
    }

    handleDropDownChange(event) {
        const key = event.target.value;
        const index = event.target.dataset.index;
        this.rows[index].name = key;
        const value = getFieldValue(this.data, feild_map[key]);
        this.rows[index].value =  value;
        
        if(value == '' || value == null || value == undefined){
            this.rows[index].isReadOnly = false;
            this.rows[index].editDisable = true;
        }else{
            this.rows[index].isReadOnly = true;
            this.rows[index].editDisable = false;
        }

        this.selectedOptions[index] = key;
        this.rows[index].remarkDisabled = false;
        if(this.rows.length > 1){
            this.rows[index].disableDelete = false;
        }
        this.updateEachRowOptions();
    }

    handleChange(event){
        this.rows[event.target.dataset.index].value =  event.target.value;
        this.disableSaveButton = false;
        this.disableCancelButton = false;
    }

    async handleSave() {
        this.savedOnce = true;
        const fields = {};
        fields.Id = this.loanApplicationId;
        this.rows.forEach(item => {
            let apiName = feild_map[item.name].fieldApiName;
            fields[apiName] = item.value;

            item.isReadOnly = true;
            item.editDisable = false;
            item.disableName = true;
            item.disableDelete = true;
        });
        this.savedRows = JSON.parse(JSON.stringify(this.rows));
        const recordInput = { fields };
        try {
            await updateRecord(recordInput);
            this.disableSaveButton = true;
            this.disableCancelButton = true;
            this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Remarks Submitted!',
                            message: '',
                            variant: 'success'
                        })
                    );
        } catch (error) {
            this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: 'Error while Remarking' + error.body.message,
                            variant: 'error'
                        })
                    );
        }
    }

    handleCancel(){
        if(this.savedRows.length < 1){
            this.rows = [{id:this.id, name:'Choose feild', value:'', isReadOnly:false, editDisable:true, remarkDisabled:true, options: this.options, disableName: false, disableDelete: true}];
        }else{
            this.rows = this.savedRows;
        }
        this.disableSaveButton = true;
        this.disableCancelButton = true;
        if(this.rows.length < 5){
            this.disableAddRowButton = false;
        }
        this.selectedOptions = [];
        this.rows.forEach(row => {
                this.selectedOptions.push(row.name);
            });
        this.updateEachRowOptions();
    }

    handleDeleteRow(event) {
        if(this.rows.length>1){
            this.rows.splice(event.target.dataset.index, 1);
            this.selectedOptions.splice(event.target.dataset.index);
        }
        if(this.rows.length == 1){
            this.rows[0].disableDelete = true;
        }
        this.disableAddRowButton = false;
        
        if(this.rows.length == this.savedRows.length && this.savedOnce == true){
            this.disableSaveButton = true;
            this.disableCancelButton = true;
        }
        this.updateEachRowOptions();
    }

    updateEachRowOptions(){
        this.rows.forEach(row => {
            row.options = this.updateOptions(row.name, row);
        });
    }

    updateOptions(name){
        return this.options.filter(
            row => row.value === name || !this.selectedOptions.includes(row.value)
        );
    }

}