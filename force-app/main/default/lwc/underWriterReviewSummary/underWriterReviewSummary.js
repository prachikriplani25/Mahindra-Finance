import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const FIELDS = [
    'Opportunity.UW_Profile_Remarks__c',
    'Opportunity.UW_Tele_Verification_Remarks__c',
    'Opportunity.UW_PD_Remarks__c',
    'Opportunity.UW_Income_Remarks__c',
    'Opportunity.UW_Asset_and_Loan_Details_Remarks__c',
    'Opportunity.UW_Banking_Remarks__c',
    'Opportunity.UW_Exposure_Remarks__c'
];

const SECTION_FIELD_MAP = {
    'Profile': 'UW_Profile_Remarks__c',
    'Tele Verification Remarks': 'UW_Tele_Verification_Remarks__c',
    'PD Remarks': 'UW_PD_Remarks__c',
    'Income Remarks': 'UW_Income_Remarks__c',
    'Asset and Loan Details': 'UW_Asset_and_Loan_Details_Remarks__c',
    'Banking Remarks': 'UW_Banking_Remarks__c',
    'Exposure': 'UW_Exposure_Remarks__c'
};

export default class UwRemarksTable extends LightningElement {
    @api recordId;
    @track rows = [];
    orignalValueRows = [];
    flagEnableEdit = true;
    disableCancel = true;
    disableSave = true;
    isLoading = false;

    sectionOptions = Object.keys(SECTION_FIELD_MAP).map(key => ({
        label: key,
        value: key
    }));
    
    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredOpportunity({ data }) {
        if (data) {
            this.rows = [];

            Object.keys(SECTION_FIELD_MAP).forEach(section => {
                const field = SECTION_FIELD_MAP[section];
                const value = data.fields[field]?.value;

                if (value) {
                    this.rows.push({
                        id: Date.now() + Math.random(),
                        section: section,
                        remarks: value,

                        // 🔑 FLAGS
                        isFromBackend: true,
                        disableEdit: !this.flagEnableEdit,
                        disableRemarks : true,
                        rowIndex : '',
                        isFirstRow : ''
                    });
                    this.recalculateIndexes();
                }
            });
            console.log('OUTPUT123 : ',this.rows);
            console.log('OUTPUT123 Str : ',JSON.stringify(this.rows));
            this.orignalValueRows = JSON.parse(JSON.stringify(this.rows));
            if (this.rows.length === 0) {
                this.addRow();
            }
        }
    }

    addRow() {
        if (this.rows.length < 5) {
            this.rows = [
                ...this.rows,
                {
                    id: Date.now(),
                    section: '',
                    remarks: '',
                    isFromBackend: false,   // ❌ no edit button
                    disableEdit: true,
                    disableRemarks : false,
                    rowIndex : '',
                    isFirstRow : ''
                }
            ];
        }
        this.recalculateIndexes();
        this.disableCancel = this.rows.length > 1 ? false : true;
        if(this.rows.length === 1){
            this.orignalValueRows = JSON.parse(JSON.stringify(this.rows));
        }
    }

    removeRow(event) {
    const index = event.target.dataset.index;
        if (this.rows.length > 1) {
            this.rows = this.rows.filter((row, i) => i !== Number(index));
        }
        console.log('OUTPUT : removerow ',JSON.stringify(this.rows));
        let tempRows = this.rows.filter(row => !row.isFromBackend);
        if(tempRows.length == 0){
            this.disableCancel = true;
            this.disableSave = true;
        }
        this.recalculateIndexes();
    }

    get isSingleRow() {
        return this.rows.length === 1;
    }

    get disableAdd() {
        return this.rows.length >= 5;
    }

    handleSectionChange(event) {
        const index = event.target.dataset.index;
        this.rows[index].section = event.detail.value;
        this.disableSave = false;
        this.disableCancel = false;
    }

    handleRemarksChange(event) {
        const index = event.target.dataset.index;
        this.rows[index].remarks = event.detail.value;
        console.log('Orginal handleRemarksChange : ',JSON.stringify(this.orignalValueRows));
        this.disableSave = false;
        this.disableCancel = false;
    }

    handleSave() {
        const fields = { Id: this.recordId };

        this.rows.forEach(row => {
            if (row.section && row.remarks) {
                fields[SECTION_FIELD_MAP[row.section]] = row.remarks;
            }
        });
        this.isLoading = true;
        updateRecord({ fields })
            .then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'UW Remarks updated',
                        variant: 'success'
                    })
                );
            })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error.body.message,
                        variant: 'error'
                    })
                );
            })
            .finally(() => {
                this.isLoading = false; // 🔑 always hide spinner
            });
        this.disableSave = true;
        this.disableCancel = true;
    }

    handleEdit(event) {
        const index = event.target.dataset.index;

        // Example behavior – enable editing
        this.rows[index].disableEdit = false;

        // enable editing row
        this.rows[index].disableRemarks = false;
        
        // update value on edit
        //this.rows[index].remarks = event.detail.value;

        // Optional toast / modal / inline enable logic
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Edit Mode',
                message: 'You can now edit this row',
                variant: 'info'
            })
        );
    }

    handleCancel(event){
        /*
        console.log('OUTPUT : djbckdb');
        const index = event.target.dataset.index;
        const fields = { Id: this.recordId };
        this.rows.forEach(row => {
            if (row.section && row.remarks && !row.isFromBackend) {
                //fields[SECTION_FIELD_MAP[row.section]] = row.remarks;
                //fields[SECTION_FIELD_MAP[row.section]] = '';
                //fields[SECTION_FIELD_MAP[row.remarks]] = '';
                row.section = '';
                row.remarks = '';
                fields[SECTION_FIELD_MAP[row.section]] = row.remarks;
            }
        });

        this.rows = this.rows.filter(row => row.isFromBackend);
        this.disableCancel = true;
        console.log('OUTPUT jdhjd1 : ',JSON.stringify(fields));
        console.log('OUTPUT jdhjd2 : ',fields);
        */
        console.log('Orginal 1111 : ',JSON.stringify(this.orignalValueRows));
        this.rows = JSON.parse(JSON.stringify(this.orignalValueRows));
        this.disableCancel = true;
        this.disableSave = true;

        // let tempRows = this.rows.filter(row => !row.isFromBackend);
        // if(tempRows.length == 0){
        //     this.disableSave = true;
        // }

        this.recalculateIndexes();
    }

    recalculateIndexes() {
        this.rows = this.rows.map((row, index) => ({
            ...row,
            rowIndex : index,
            isFirstRow : index === 0
        }));
    }
}