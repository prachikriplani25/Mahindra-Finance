import { LightningElement,api,wire,track } from 'lwc';
import LightningConfirm from "lightning/confirm";
import getProbableMatchRecords from '@salesforce/apex/DedupeScreenController.getProbableMatchRecords';
import getDedupeReportRecords from '@salesforce/apex/DedupeScreenController.getDedupeReportRecords';
import saveCPCRemarks from '@salesforce/apex/DedupeScreenController.saveCPCRemarks';
import updateDedupeCaseStatus from '@salesforce/apex/UpdateCaseStatusOfCPCController.updateDedupeCaseStatus';
import updatePosidexTasksAndCallPosidexAPI from '@salesforce/apex/DedupeScreenController.updatePosidexTasksAndCallPosidexAPI';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { loadStyle } from 'lightning/platformResourceLoader';
import Mahindra_LWC_CSS from '@salesforce/resourceUrl/Mahindra_LWC_CSS';
import noDataMessage from '@salesforce/label/c.CPC_MSG_No_Case_Or_Dedupe_Error_Message';
import noDataPresent from '@salesforce/label/c.No_Data_to_Display';
import noApplicantDedupeMsg from '@salesforce/label/c.No_Dedupe_For_Applicant';
import {getRecord, getFieldValue } from 'lightning/uiRecordApi';
import APPLICATION_ID from "@salesforce/schema/Opportunity.Application_Id__c";
import Id from "@salesforce/user/Id";
import isValidCaseStatus from '@salesforce/apex/DedupeScreenController.isValidCaseStatus';
import CPC_MSG_No_Activity_FCU_SendBack_Error_Message from '@salesforce/label/c.CPC_MSG_No_Activity_FCU_SendBack_Error_Message'; 
import DEDUPE_BUTTON_DISABLE_DURATION from '@salesforce/label/c.Dedupe_Button_Disable_Duration'; 
import saveCpcDedupeSelection from '@salesforce/apex/DedupeScreenController.saveCpcDedupeSelection'; // PL-2010

//define row actions
const actions = [
    { label: 'View Address', name: 'viewAddress' },
    { label: 'View Contracts', name: 'viewContracts' }
];


export default class DedupeScreen extends LightningElement {
    userId = Id;
    @api recordId;
    // Only set in normal mode - keeps the wire from firing when opened from Reports
    @track wireRecordId;
    // true when opened from Reports section - shows all applicants in view-only mode
    fromReport = false;

    get genericParameter(){
        return this._allParameter;
    }
    @api set genericParameter(value){
        this._allParameter = value;
        if(Object.prototype.hasOwnProperty.call(this._allParameter, "c__fromReport")){
            this.fromReport = this._allParameter.c__fromReport === 'true' || this._allParameter.c__fromReport === true;
        }
        if(Object.prototype.hasOwnProperty.call(this._allParameter, "c__recordId")){
            this.recordId = this._allParameter.c__recordId;
            if(this.fromReport){
                // Opened from Reports - load all applicants, no case update
                this.fetchDedupeDataForReport();
            } else {
                // Normal flow - trigger the wire and update case status
                this.wireRecordId = this._allParameter.c__recordId;
                updateDedupeCaseStatus({recordId: this.recordId}).then(result => {
                    console.log('Data ->', result);
                }).catch(error => {
                    console.log('Error : ', error);
                });
            }
        }
    }

    @track columns =[];
    @track columnsToIterate =[];
    @track kycColumns = [];
    @track error;
    isError;
    isEmpty
    showAction = false;
    @track dataToDisplay = [];
    @track applicantData=[];
    @track remarksList = [];
    @track activeSectionName;
    @track dedupeRecords = [];
    @track disableProceed = false;
    @track disableSendBack = true;
    // PL-2010 - Start
    hideSendBack = false;
    get showSendBack(){
        return !this.hideSendBack;
    }
    // PL-2010: no remark input for BOT, where Send Back is hidden
    get showCPCRemarksInput() {
        return !this.fromReport && !this.hideSendBack;
    }
    // PL-2010 - End
    @track currentCPCRemarks = '';
    @track showRemarks = false;
    @track currentApplicantID=[];
    @track applicantNameValue = '';
    isSendBack;
    currentDedupeRecordIdForAddress;
    currentDedupeRecordUCICForAddress;
    currentDedupeRecordIdForContract;
    currentDedupeRecordUCICForContract;
    noCaseOrDedupeMsg=noDataMessage;
    noDedupesendBackApplicant;
    applicantPartyRelationshipData = {};
    @track isNoDedupeFound = false;

    isCpcSelectionEnabled = false;  // PL-2010
    isSavingCpcSelection = false;  // PL-2010

    get showProceedButton(){
        return !this.isNoDedupeFound;
    }

    get noDedupeApplicantRecord(){
        if(this.noDedupesendBackApplicant && this.dataToDisplay && this.dataToDisplay.length){
            return this.dataToDisplay.find(d => d.applicantRecordId === this.noDedupesendBackApplicant) || null;
        }
        return null;
    }

    get noDedupeRemarkValue(){
        let rec = this.noDedupeApplicantRecord;
        return (rec && rec.currentCPCRemarks) ? rec.currentCPCRemarks : '';
    }

    get showCPCRemarksSection() {
        return !this.fromReport;
    }

    objectApiName1 = 'Dedupe_Match_Result__c';
    fields = [];
    connectedCallback() {
        Promise.all([
            loadStyle(this, Mahindra_LWC_CSS + '/lwc.css')
        ]).then(() => {
            console.log('Loaded Style');
        });
    }

    //added for MT-17148
    hasRendered = false;
    renderedCallback() {
        if (!this.hasRendered) {
            this.hasRendered = true;
            setTimeout(() => {
                this.injectGlobalModalFix();
            }, 50);
        }
    }

    injectGlobalModalFix() {
        let style = document.getElementById('custom-quickaction-modal-width');
        if (!style) {
            style = document.createElement('style');
            style.id = 'custom-quickaction-modal-width';
            document.head.appendChild(style);
        }
        style.innerText = `
            div.panel-wrapper, 
            div.modal-container, 
            .slds-modal__container,
            .modal-container.slds-modal__container {
                width: 92% !important;
                max-width: 90rem !important;
                min-width: 50rem !important;
            }
            .slds-modal__content, 
            .quick-action-panel {
                width: 100% !important;
                max-width: 100% !important;
            }
        `;
    }

    // Loads dedupe records for all applicants - called when opened from Reports section
    fetchDedupeDataForReport() {
        getDedupeReportRecords({ currentLoanApplicationId: this.recordId })
            .then(data => { this.handleDedupeData(data, undefined); })
            .catch(error => { this.handleDedupeData(undefined, error); });
    }
    @track newPagename;
    @track newPageUrl;
    @wire(getRecord, {
        recordId: "$recordId",
        fields: [APPLICATION_ID]
      })receiveRecord(response) {
        this.newPagename="Loan Application - " + getFieldValue(response.data, APPLICATION_ID);
        this.newPageUrl = "/" + this.recordId;
    }
    // Normal mode only - wireRecordId is never set in report mode so this wire stays silent
    @wire(getProbableMatchRecords, {currentLoanApplicationId: '$recordId'})
    wiredMatches(result){
        const { data, error } = result;
        this.handleDedupeData(data, error);
    }

    // Processes the Apex response - shared by both normal mode (wire) and report mode (imperative call)
    handleDedupeData(data, error){
        if(data){
            if(data =='CaseNotFound') {
                this.isEmpty = true;
            }
            else if(data.length > 0){
                let deDupeData = JSON.parse(data); 
                let listOfFields = JSON.parse(deDupeData.FIELD_LIST);
                let listOfKycFields = deDupeData.KYC_FIELD_LIST ? JSON.parse(deDupeData.KYC_FIELD_LIST) : [];
                let listOfRecords = JSON.parse(deDupeData.RECORD_LIST);
                let isReadOnly = deDupeData.Is_Read_Only;
                this.isCpcSelectionEnabled = !this.fromReport && deDupeData.CPC_INLINE_SELECTION_ENABLED === 'true';  // PL-2010
                this.hideSendBack = deDupeData.Hide_Send_Back === 'true'; // PL-2010
                if(deDupeData.APPLICANT_PARTY_RELATIONSHIP_DATA){
                    this.applicantPartyRelationshipData = JSON.parse(deDupeData.APPLICANT_PARTY_RELATIONSHIP_DATA);
                }
                if(isReadOnly == 'false'){
                    this.showAction = true;
                }
                this.processRemarks(data);
                if(listOfKycFields && listOfKycFields.length > 0){
                    this.processKycColumns(listOfKycFields);
                }
                if(listOfFields && listOfFields.length > 0){
                    this.processColumns(listOfFields);
                }
                let applicantList = deDupeData.NODEDUPE_APPLICANT_LIST ? JSON.parse(deDupeData.NODEDUPE_APPLICANT_LIST) : {};
                console.log('applicantList-->'+JSON.stringify(applicantList));
                console.log('applicantList'+ applicantList);
                console.log('applicantList.length > 0'+ (Object.keys(applicantList).length > 0));

                if(applicantList && (Object.keys(applicantList).length > 0)){
                    this.processApplicantsWithoutDedupe(applicantList);
                    this.isNoDedupeFound = true;
                    this.showMessage = true;
                    this.isEmpty = false;
                    this.disableSendBack = false;
                    this.disableProceed = this.hideSendBack ? false : true; // PL-2010
                    this.noCaseOrDedupeMsg = noApplicantDedupeMsg + this.applicantNameValue;
                    console.log('this.noCaseOrDedupeMsg'+this.noCaseOrDedupeMsg);
                } else if(listOfRecords && listOfRecords.length > 0){
                    this.processRecords(listOfRecords);
                }else{
                    this.isEmpty = true;
                    this.noCaseOrDedupeMsg = noDataPresent;
                }
                
            }else{
                this.showMessage = true;
                this.isEmpty = true;
                this.noCaseOrDedupeMsg = noDataPresent;
            }
        }
       else if (error) {
           this.isError = true;
           this.error = error.body.message;
       }
   }
   
   processColumns(listOfFields){
   
    let items = [];
    listOfFields.map(element=>{
        if(element.fieldPath==='DOB__c'){
            items = [...items ,{label: element.label, 
                fieldName: element.fieldPath,type:'date-local',initialWidth: 120,cellAttributes: {
                    class: {
                        fieldName: 'shadeTheCell'
                    }
                },typeAttributes:{
                    month: "numeric",
                    day: "numeric",
                    year: "numeric"
                }}]
        }
        else if(element.fieldPath==='Voter_Id__c'){
            items = [...items ,{label: element.label, 
                fieldName: element.fieldPath,type:element.type,initialWidth: 140,cellAttributes: {
                    class: {
                        fieldName: 'shadeTheCell'
                    }
                } }]
        }
        else{ // PL-2010 starts
            let calculatedWidth = 120;
            if (element.fieldPath === 'Is_Selected__c' || element.label === 'Select') {
                calculatedWidth = 80;
            }
            items = [...items, {
                label: element.label,
                fieldName: element.fieldPath,
                type: element.type,
                wrapText: true,
                initialWidth: calculatedWidth,
                cellAttributes: {
                    class: {
                        fieldName: 'shadeTheCell'
                    }
                }
            }];

            if (element.fieldPath === 'Is_Selected__c' && this.isCpcSelectionEnabled) {
                items[items.length - 1].type = 'boolean';
                items[items.length - 1].editable = true;
            }
        } // PL-2010 ends
        });

        const kycFieldPaths = new Set(this.kycColumns.map(c => c.fieldName));
        const filteredItems = items.filter(col => !kycFieldPaths.has(col.fieldName));
        this.columns = [...filteredItems];
        this.columnsToIterate = [...filteredItems];
    }

    processKycColumns(listOfKycFields){
        this.kycColumns = listOfKycFields.map(element => ({
            label: element.label,
            fieldName: element.fieldPath
        }));
    }

    processRecords(listOfRecords){
        var fieldsToDisplay = [];
        var applicantFullName;
        var finalColumns = [];
        listOfRecords.forEach((raw) => {
            var record = {};
            record.Id = raw.Id;
            var fieldValue;
            var applicantId;
            var dedupeRecordName;
            var posidexUrl;
            var data = {};
            this.columnsToIterate.forEach((col)=>{
             
               applicantId=raw['Applicant__c'];
                if(raw.hasOwnProperty(col.fieldName)){
                    fieldValue = raw[col.fieldName];
                    if(col.fieldName == 'Name'){
                        dedupeRecordName = raw['Name'];
                    }
                    if(col.type === "date" && raw[col.fieldName] !== undefined){
                       raw[col.fieldName] = new Date(raw[col.fieldName]).toLocaleString('en-US');
                    }
                    if(col.fieldName =='Match_Type__c'){
                        raw[col.fieldName] =raw[col.fieldName].replaceAll(',',', ');
                    }
                    if(col.fieldName =='Phone_Distinct_Ucics__c') {
                        try {
                            if(raw[col.fieldName]) {
                                let phoneDict = JSON.parse(raw[col.fieldName]);
                                let formattedPhoneStr = '';
                                if(Array.isArray(phoneDict) && phoneDict.length > 0) {
                                    for(let key in phoneDict[0]) {
                                        formattedPhoneStr += key + ' - ' + phoneDict[0][key] + '\n';
                                    }
                                    if(formattedPhoneStr.length > 2) {
                                        formattedPhoneStr = formattedPhoneStr.slice(0, -2);
                                    }
                                }
                                raw[col.fieldName] = formattedPhoneStr;
                            }
                        } catch(e) {
                            console.error('Error parsing Phone Distinct JSON: ', e);
                        }
                    }
                    if(col.fieldName =='Is_Selected__c'){
                        if(raw[col.fieldName] == true){
                            raw['shadeTheCell'] = 'slds-theme_shade';
                        } 
                    }
                    finalColumns.push({label:col.label, fieldName:col.fieldName, wrapText: true});
                }else if(col.fieldName.split(".").length > 1){
                    var splitValue = col.fieldName.split('.');
                    if(col.fieldName == 'Applicant__r.Applicant_Full_Name__c'){
                        applicantFullName = raw[splitValue[0]][splitValue[1]];
                    }else if(col.fieldName == 'Applicant__r.Posidex_URL__c'){
                        posidexUrl = raw[splitValue[0]][splitValue[1]];
                        col.fieldName = "/" + raw['Id'];   
                        col.typeAttributes =  { 
                            label:  'Posidex Screen',
                            target: '_blank'
                        };
                        finalColumns.push({label:col.label, fieldName:col.fieldName, wrapText: true, typeAttributes : col.typeAttributes});
                    }
                }
                raw.applicantRecordId = applicantId;
                raw.applicantName = applicantFullName;
                raw.dedupeRecordId = raw['Id'];
                raw.posidexUrl = posidexUrl;
            })
            // Build KYC Details key-value text for inline column display
            if(this.kycColumns.length > 0){
                const kycText = this.kycColumns
                    .filter(col => Object.prototype.hasOwnProperty.call(raw, col.fieldName) && raw[col.fieldName])
                    .map(col => col.label + ': ' + raw[col.fieldName])
                    .join('\n');
                raw.kycDetailsText = kycText || '—';
            }
            //this.columns = [];
            //this.columns = [...finalColumns];
            finalColumns = [];
            this.dedupeRecords.push(raw);
        });
				this.columns = this.columns.filter(col => col.fieldName !== 'Applicant__r.Applicant_Full_Name__c' && col.fieldName !== 'Applicant__r.Id');
        if(this.kycColumns.length > 0){
            const kycColumn = {
                label: 'KYC Details',
                fieldName: 'kycDetailsText',
                type: 'text',
                wrapText: true,
                cellAttributes: { class: { fieldName: 'shadeTheCell' } }
            };
            const fatherNameIdx = this.columns.findIndex(col => col.fieldName === 'Father_s_Name__c');
            if(fatherNameIdx !== -1){
                this.columns.splice(fatherNameIdx + 1, 0, kycColumn);
            } else {
                this.columns.push(kycColumn);
            }
        }
        this.columns.push({
            type: 'action',
            typeAttributes: {
                rowActions: actions,
                menuAlignment: 'right'
            },cellAttributes: {
                class: {
                    fieldName: 'shadeTheCell'
                }
            }
        });
        var recordsPerApplicant = new Map();
        if(this.dedupeRecords && this.dedupeRecords.length){
           
            //Binding dedupe records to Applicant 
            for(let i=0; i<this.dedupeRecords.length; i++){
               
                if(recordsPerApplicant.get(this.dedupeRecords[i].applicantRecordId)){
                    let records = recordsPerApplicant.get(this.dedupeRecords[i].applicantRecordId);
                    records.push(this.dedupeRecords[i]);
                    recordsPerApplicant.set(this.dedupeRecords[i].applicantRecordId,records);
                }else{
                    let records = [];
                    records.push(this.dedupeRecords[i]);
                    recordsPerApplicant.set(this.dedupeRecords[i].applicantRecordId,records);
                }
               
            }
       
            for(let key of recordsPerApplicant.keys()){
                let applicantRecordIdValue = key;
                let dedupeRecordsArray = recordsPerApplicant.get(key);
                let dedupeRecord = dedupeRecordsArray.at(0);
                let applicantNameValue = dedupeRecord.applicantName;
                // Format applicant name when Applicant Type is "Other"
                if(this.applicantPartyRelationshipData[key]){
                    let partyRelData = this.applicantPartyRelationshipData[key];
                    let applicantName =  applicantNameValue;
                    let relationshipType = partyRelData.Type__c || '';
                    let relatedPartyName = partyRelData.Related_Party_Name__c || '';
                    let relatedPartyApplicantType = partyRelData.Related_Party_Applicant_Type__c || '';
                    if(relationshipType && relatedPartyName && relatedPartyApplicantType){
                        applicantNameValue = applicantName + ' (' + relationshipType + ' [' + relatedPartyName + ' - ' + relatedPartyApplicantType + '])';
                    }
                }
                let posidexUrlValue = dedupeRecord.posidexUrl;
                let filterConditionForApplicantValue = 'Id = \''+key+'\'';
                let filterConditionForDedupeValue = 'Applicant__c = \''+key+'\'';
                let linkValue = '/'+key;
                //cheking if applicant have remarks 
                let remarksPerApplicantPresent;
                let remarksPerApplicant = this.remarksList[key];
                if(remarksPerApplicant && remarksPerApplicant.length > 0){
                    remarksPerApplicantPresent = true;
                }else{
                    remarksPerApplicantPresent = false;
                }
            this.dataToDisplay.push({remarksListPresent:remarksPerApplicantPresent, applicantRecordId:applicantRecordIdValue, applicantName : applicantNameValue, dedupeRecords : dedupeRecordsArray, dedupeRecordCount: dedupeRecordsArray.length, remarksList : remarksPerApplicant,currentCPCRemarks:this.currentCPCRemarks,showRemarks:false,link:linkValue,posidexUrl:posidexUrlValue,filterConditionForApplicant:filterConditionForApplicantValue,filterConditionForDedupe:filterConditionForDedupeValue,showAddress:false,showContracts:false});
            
            }
        }
       
        if(this.dataToDisplay && this.dataToDisplay.length > 0){
            
            for(let i=0;i<this.dataToDisplay.length;i++){
                let remarksList=this.remarksList[this.dataToDisplay[i].applicantRecordId];
               
                for(let key in remarksList){
                  
                    if(remarksList[key] && remarksList[key].dateTimeRemarks){
                        let localTime=remarksList[key].dateTimeRemarks;
                        if(localTime){
                            localTime=new Date(localTime).toLocaleString('en-US');
                            this.remarksList[this.dataToDisplay[i].applicantRecordId][key]['dateTimeRemarks'] = localTime;
                        }
                    }
                }
            }
           
            this.error = undefined;
            this.isError = false;
            this.isEmpty = false;   
        }
       
    }

    processApplicantsWithoutDedupe(applicantList){
        Object.keys(applicantList).forEach((applicantId) => {
            this.isNoDedupeFound = true;
            if(!Object.prototype.hasOwnProperty.call(applicantList, applicantId)){
                return;
            }
            let applicantInfo = applicantList[applicantId] || {};
            console.log('applicantInfo'+JSON.stringify(applicantInfo));
            if(this.applicantNameValue != '') {
                this.applicantNameValue += ',';
            }
            this.applicantNameValue += ' '+applicantInfo.Applicant_Full_Name__c +' ('+applicantInfo.Applicant_Type__c+' )';
            
            this.isEmpty = true;
        });

        // Build the no-dedupe banner message here so it is available to pre-fill
        // the CPC Remarks textarea below and gets surfaced on the screen via the
        // existing {noCaseOrDedupeMsg} bindings.
        this.noCaseOrDedupeMsg = noApplicantDedupeMsg + this.applicantNameValue;

        // Determine the applicant whose saved sendback (CPC) remarks should be
        // surfaced and against whom the new sendback remark will be persisted.
        // Prefer the primary applicant (Applicant_Type__c = 'Applicant'); if the
        // primary has no saved remarks, fall back to any other no-dedupe applicant
        // that does have remarks; otherwise fall back to the primary if present, or
        // the first no-dedupe applicant in the list.
        if(!this.noDedupesendBackApplicant){
            let allIds = Object.keys(applicantList);
            let primaryId = allIds.find(id => (applicantList[id] || {}).Applicant_Type__c === 'Applicant');
            let hasRemarks = (id) => this.remarksList && this.remarksList[id] && this.remarksList[id].length > 0;
            let chosenId;
            if(primaryId && hasRemarks(primaryId)){
                chosenId = primaryId;
            } else {
                chosenId = allIds.find(id => hasRemarks(id)) || primaryId || allIds[0];
            }
            this.noDedupesendBackApplicant = chosenId;
        }

        if(this.noDedupesendBackApplicant && !this.dataToDisplay.some(d => d.applicantRecordId === this.noDedupesendBackApplicant)){
            let applicantInfo = applicantList[this.noDedupesendBackApplicant] || {};
            let remarksPerApplicant = this.remarksList[this.noDedupesendBackApplicant] || [];
            // Pre-fill the CPC Remarks textarea with the most recent saved remark
            // for the chosen applicant (remarks come back from Apex sorted ASC by
            // dateTimeRemarks, so the last entry is the latest). The user can edit
            // or clear this before clicking Send Back.
            let latestRemarkText = '';
            if(remarksPerApplicant.length > 0){
                let lastRemark = remarksPerApplicant[remarksPerApplicant.length - 1];
                latestRemarkText = (lastRemark && lastRemark.remarksText) ? lastRemark.remarksText : '';
            }
            if(latestRemarkText == '' || latestRemarkText == null){
                latestRemarkText = this.noCaseOrDedupeMsg;
            }
            this.dataToDisplay.push({
                remarksListPresent: remarksPerApplicant.length > 0,
                applicantRecordId: this.noDedupesendBackApplicant,
                applicantName: applicantInfo.Applicant_Full_Name__c || '',
                dedupeRecords: [],
                remarksList: remarksPerApplicant,
                currentCPCRemarks: latestRemarkText,
                showRemarks: false,
                link: '/' + this.noDedupesendBackApplicant,
                posidexUrl: '',
                filterConditionForApplicant: '',
                filterConditionForDedupe: '',
                showAddress: false,
                showContracts: false
            });
            // Seed currentApplicantID so sendbackLoanApplication's loop fires for
            // this applicant even when the user accepts the pre-filled remark
            // without touching the textarea (no onchange event).
            if(this.currentApplicantID.includes(this.noDedupesendBackApplicant) === false){
                this.currentApplicantID.push(this.noDedupesendBackApplicant);
            }
        }
    }

    updateDisableFlags(event){
       
        if(event.target.value && event.target.value != ''){
            this.disableSendBack = false;
            this.disableProceed = this.hideSendBack ? false : true; // PL-2010
            for(let i=0; i<this.dataToDisplay.length;i++){
                if(this.dataToDisplay[i].applicantRecordId == event.target.name){   
                    this.dataToDisplay[i].currentCPCRemarks = event.target.value;
                    if(this.currentApplicantID.includes(event.target.name) == false){
                        this.currentApplicantID.push(event.target.name);
                    }
                    
                }
            }
            
        }else if(event.target && (event.target.value == undefined || event.target.value == '')){
            this.disableSendBack = true;
            // When no dedupe records are found, Proceed must always remain disabled
            // regardless of the CPC Remarks textarea state.
            this.disableProceed = this.isNoDedupeFound ? true : false;
        }
      
    }


    async sendbackLoanApplication(){
        let isValid = await this.validateTheAction();
        if(!isValid){
            return;
        }
        if(!this.validateNoDedupeRemarks()){
            return;
        }
        const result = await LightningConfirm.open({
            message: "Are you sure you want to Send Back?",
            variant: "default", // headerless
            label: "Dedupe Send Back"
        });
        //result is true if OK was clicked
        if (result) {
            try {
                this.isSendBack = true;

                for(let i=0; i<this.dataToDisplay.length;i++){
                    let row = this.dataToDisplay[i];
                    if(this.currentApplicantID.includes(row.applicantRecordId) || this.currentApplicantID.includes('No_Dedupe_Applicant')){
                        // If currentCPCRemarks is identical to the most recent saved
                        // CPC remark for this applicant (which happens when the
                        // textarea was pre-filled and the user didn't modify it),
                        // skip pushing a duplicate entry and clear currentCPCRemarks
                        // so Apex saveCPCRemarks (which appends only when non-blank)
                        // doesn't write the same remark again. The downstream
                        // updatePosidexTasks still fires in saveCPCRemarks' finally.
                        let typedRemark = row.currentCPCRemarks || '';
                        let lastRemark = (row.remarksList && row.remarksList.length)
                            ? row.remarksList[row.remarksList.length - 1] : null;
                        let isDuplicateOfLastSaved = !!(lastRemark && !lastRemark.isRemarkByBE
                            && lastRemark.remarksText === typedRemark && typedRemark);
                        if(typedRemark && !isDuplicateOfLastSaved){
                            row.remarksList.push({"remarksText":typedRemark,"isRemarkByBE":false,"dateTimeRemarks":new Date().toLocaleString('en-US')});
                        } else if(isDuplicateOfLastSaved){
                            row.currentCPCRemarks = '';
                        }
                        this.saveCPCRemarks();
                    }
                }
            } catch (e) {
                this.isError = true;
                this.error = e?.body?.message || e?.message;
            }
        }
       
    }


    saveCPCRemarks(){   
          
            saveCPCRemarks({dataToSave: this.dataToDisplay})
            .then((result) => {

            })
            .catch((error) => {
                this.isError = true;
                this.error = error.body.message;
            let errorMessage = 'Dedupe Verification Failed. Please contact your Administrator!';
                this.handleErrorAlertClickProceed(errorMessage);
            }).finally(()=>{
                if(this.isSendBack){
                    this.updatePosidexTasks(true);
                    this.disableSendBack = true;
                }else{
                    this.updatePosidexTasks(false);
                    // this.disableProceed = true;
                }
                
            });
        
  }

    async handleSuccessAlertClickSendBack() {
        const event = new ShowToastEvent({
            title: 'Dedupe Send Back',
            message: 'Loan Application sent back Successfully!',
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
        for(let i=0; i<this.dataToDisplay.length;i++){
           // this.dataToDisplay[i].currentCPCRemarks = '';
            let commentBox = this.template.querySelector('[data-id="' + this.dataToDisplay[i].applicantRecordId + '"]');
            if(commentBox){
                commentBox.value='';
            }
        }
    }

    async handleSuccessAlertClickProceed() {
        const event = new ShowToastEvent({
            title: 'Dedupe Verification Success',
            message: 'Loan Application verified Successfully!',
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }


    async handleErrorAlertClickProceed(errorMessage) {
        const event = new ShowToastEvent({
            title: 'Dedupe Verification Error',
            message: errorMessage,
            variant: 'error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    //PL-2010

    async handleCpcDedupeSave(event) {
        const datatable = event.currentTarget || event.target;
        if (!this.isCpcSelectionEnabled || this.isSavingCpcSelection) return;

        const drafts = event.detail.draftValues || [];
        if (!drafts.length) return;

        const recordsToSave = drafts.map(row => ({
            Id: row.Id,
            Is_Selected__c: row.Is_Selected__c
        }));

        this.isSavingCpcSelection = true;

        try {
            await saveCpcDedupeSelection({
                currentLoanApplicationId: this.recordId,
                recordsToSave: recordsToSave
            });

            const changes = new Map(
                drafts.map(row => [row.Id, row.Is_Selected__c])
            );

            const updatedRow = row => {
                if (!changes.has(row.Id)) return row;

                const selected = changes.get(row.Id);
                return {
                    ...row,
                    Is_Selected__c: selected,
                    shadeTheCell: selected ? 'slds-theme_shade' : ''
                };
            };

            this.dedupeRecords = this.dedupeRecords.map(updatedRow);

            this.dataToDisplay = this.dataToDisplay.map(applicant => ({
                ...applicant,
                dedupeRecords: applicant.dedupeRecords.map(updatedRow)
            }));
            datatable.draftValues = [];

            this.showToast(
                'Success',
                'Dedupe selection saved successfully.',
                'success'
            );

        } catch (error) {
            this.showToast(
                'Error',
                error?.body?.message || error?.message || 'Unable to save Dedupe selection.',
                'error'
            );
        } finally {
            this.isSavingCpcSelection = false;
        }
    }

    async proceedWithLoanApplication(){
        // PL-2010 starts
        if (this.isCpcSelectionEnabled) {
            const hasDrafts = Array.from(
                this.template.querySelectorAll('lightning-datatable')
            ).some(table => (table.draftValues || []).length > 0);

            if (this.isSavingCpcSelection || hasDrafts) {
                this.showToast(
                    'Error',
                    'Please save the Dedupe selection before proceeding.',
                    'error'
                );
                return;
            }

            // PL-2010 : when no dedupe records exist (e.g. purged), BOT can't Send Back,
            // so allow Proceed without a selection (Posidex creates a new UCIC)
            const hasSelection = this.isNoDedupeFound || this.dataToDisplay.some(applicant =>
                (applicant.dedupeRecords || []).some(row => row.Is_Selected__c === true)
            );

            if (!hasSelection) {
                this.showToast(
                    'Error',
                    'Customer record selection is mandatory. Please select at least one record to proceed.',
                    'error'
                );
                return;
            }
        } //PL-2010 ends


        this.disableProceed = true;  
        let isValid = await this.validateTheAction();
        if(!isValid){
            return;
        }
        if(!this.validateNoDedupeRemarks()){
            return;
        }
        const result = await LightningConfirm.open({
            message: "Are you sure you want to Proceed?",
            variant: "default", // headerless
            label: "Dedupe Proceed"
        });
        // PL-2010 : Proceed is the only action for BOT PL, re-enable it if the user cancels
        if (!result) {
            this.disableProceed = false;
            return;
        }
        //result is true if OK was clicked
        try {
            if (result) {
                // PL-2010 : remark input is hidden for BOT PL, don't save the pre-filled no-dedupe text as a CPC remark
                if (this.hideSendBack) {
                    this.dataToDisplay.forEach(row => { row.currentCPCRemarks = ''; });
                }
                this.saveCPCRemarks();
            }
        } catch (error) {
            this.isError = true;
            this.error = error.body.message;
        }
        this.disableDuration = parseInt(DEDUPE_BUTTON_DISABLE_DURATION, 10) * 1000; // PL-2010 : was undeclared
        setTimeout(() => {
            this.isDisabled = false;
        }, this.disableDuration);
        
    }
    processRemarks(dataString){
        let deDupeData = JSON.parse(dataString); 
        let listOfRemarks = JSON.parse(deDupeData.REMARKS_LIST);
        if(listOfRemarks){
            this.remarksList = listOfRemarks;
        }
    }
    updatePosidexTasks(isSendBackFlag){
        updatePosidexTasksAndCallPosidexAPI({ currentOpportunityId : this.recordId, isSendBack : isSendBackFlag })
      .then((result) => {
        
        if(result !== null && result !== undefined && result !== ""){
            const event = new ShowToastEvent({
                title: 'Dedupe Verification Error',
                message: result,
                variant: 'error',
                mode: 'dismissable'
            });
            this.dispatchEvent(event);     
            this.disableProceed = false;    
        }else{
            if(isSendBackFlag){
                this.handleSuccessAlertClickSendBack();
            }else{
                this.handleSuccessAlertClickProceed();
                this.disableProceed = true;
            }
        }
        
        })
      .catch((error) => {
        this.isError = true;
        this.error = error.body.message;
        let errorMessage = 'Dedupe Verification Failed. Please contact your Administrator!';
        this.handleErrorAlertClickProceed(errorMessage);
      });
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
    handleRowActions(event){
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        switch (actionName) {
            case 'viewAddress':
                this.currentDedupeRecordIdForAddress = row.Id;
                for(let i=0; i<this.dataToDisplay.length;i++){
                    for(let j=0; j<this.dataToDisplay[i].dedupeRecords.length;j++){
                        if(this.dataToDisplay[i].dedupeRecords[j].Id == row.Id){
                            this.dataToDisplay[i].showAddress = true;
                            this.currentDedupeRecordUCICForAddress = this.dataToDisplay[i].dedupeRecords[j].CIF_Cluster_ID__c;
                         }

                    }
                  
                }
                break;
            case 'viewContracts':
                this.currentDedupeRecordIdForContract = row.Id;
                for(let i=0; i<this.dataToDisplay.length;i++){
                    for(let j=0; j<this.dataToDisplay[i].dedupeRecords.length;j++){

                        if(this.dataToDisplay[i].dedupeRecords[j].Id == row.Id){
                            this.dataToDisplay[i].showContracts = true;
                            this.currentDedupeRecordUCICForContract = this.dataToDisplay[i].dedupeRecords[j].CIF_Cluster_ID__c;
                         }

                    }
                  
                }
                break;
        }
    }

    /**
     * Validates that CPC Remarks is provided in the no-dedupe scenario.
     * The textarea is marked `required` in markup; this helper fires
     * `reportValidity()` so the field surfaces an inline error and also
     * shows a toast when blank. Returns true when not applicable or when
     * the field has a value, false otherwise.
     */
    validateNoDedupeRemarks(){
        // PL-2010 : remark input is hidden for BOT PL, so no remark is required
        if(!this.isNoDedupeFound || !this.showAction || this.hideSendBack){
            return true;
        }
        let isValid = true;
        const inputs = this.template.querySelectorAll('lightning-textarea.noDedupeCPCRemarks');
        inputs.forEach(input => {
            if(typeof input.reportValidity === 'function' && !input.reportValidity()){
                isValid = false;
            } else if(!input.value || String(input.value).trim() === ''){
                isValid = false;
            }
        });
        if(!isValid){
            this.showToast('Error', 'CPC Remarks is required when no dedupe records are found.', 'error');
        }
        return isValid;
    }

    async validateTheAction() {
        let isValid = true;
        try {
            const result = await isValidCaseStatus({ currentLoanApplicationId: this.recordId });
            if (!result) {
                this.showToast(
                    'Error',
                    CPC_MSG_No_Activity_FCU_SendBack_Error_Message,
                    'error');
                isValid = false;
                this.showAction = false;
            }
        } catch (error) {
            this.showToast(
                'Error',
                'Error occurred while validating the action!',
                'error');
            isValid = false;
        }
        return isValid;
    }

    showToast(title,mesage,variant){
           this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: mesage,
            variant: variant,
            mode: 'dismissable'
        }));
    }
    
}