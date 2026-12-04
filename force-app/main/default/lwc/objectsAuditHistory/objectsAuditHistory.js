/**
 * @description       : This component is for showing audit history on the record page.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 12-02-2024
 * @last modified by  : Rohit Goel
**/
import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getAuditData from '@salesforce/apex/FieldHistoryController.getAuditData';
import TIME_ZONE  from '@salesforce/i18n/timeZone';
import { getRecord } from 'lightning/uiRecordApi'; // Importing getRecord wire adapter

const FIELDS = ['Opportunity.RecordType.Name'];
 const baseColumns = [
    {
        label: 'Entity Name',
        fieldName: 'objectURL',
        type: 'url',
        sortable: true,
        cellAttributes: { alignment: 'left' },
        typeAttributes: {
            label: {
                target: '_blank',
                fieldName: 'objectName',
                tooltip: 'Click to view record'
            }
        }
    },
    {
        label: 'Date',
        fieldName: 'createdDate',
        type: 'date',
        cellAttributes: { alignment: 'left' },
        typeAttributes: {
            year: "numeric",
            month: "short",
            day: "2-digit",
            hour: "numeric",
            minute: "numeric",
            second: "numeric",
            timeZone: TIME_ZONE
        }
    },
    { label: 'Field Name', fieldName: 'fieldName', type: 'text' },
    { label: 'Field Type', fieldName: 'fieldType', type: 'text' },
    { label: 'Old Value', fieldName: 'oldValue', type: 'text' },
    { label: 'New Value', fieldName: 'newValue', type: 'text' },
    { label: 'Owner', fieldName: 'fieldOwner', type: 'text' }       
];

 const fcuColumns = [
    {
        label: 'Modified By',
        fieldName: 'lastModifiedByName',
        type: 'text'
    }
];

export default class ObjectsAuditHistory extends NavigationMixin(LightningElement) {
    @track filterValue = 'All';

    get filterOptions() {
        return [
            { label: 'All Changes', value: 'All' },
            { label: 'User Changes', value: 'User' },
            { label: 'System Changes', value: 'System' },
        ];
    }
 
    @track columns = []; // Start with an empty array by default
    @track isFcuApplication = false;
    @track tableData = [];  // Track the data for reactivity
    @track finalDateClone = [];  //This is to store the final data belongs to current application
    filterApplied = false;
    
    connectedCallback(){
        
        if(localStorage.getItem('auditHistoryFilter')){
            console.log(localStorage.getItem('auditHistoryFilter'));
            this.filterValue = localStorage.getItem('auditHistoryFilter');
        } else{
            localStorage.setItem('auditHistoryFilter','All');
        }
    }
    // newPage= false;
    @api recordId; // to fetch record id of page
    @api objectApiName; // to fetch object name of record page
   
    _inputJSON; // variable to store json
    @api
    set json(value) {
        try {
            
            JSON.parse(value)
            this._inputJSON = value;
        }
        catch (e) {
            this.error = e.message;
        }
    }
    get json() {
        return this._inputJSON;
    }
  
    updateColumns() {
        // Initialize with base columns
        let selectedColumns = JSON.parse(JSON.stringify(baseColumns));
   
      
        // Append fcuColumns if isFcuApplication is true
        if (this.isFcuApplication) {
            for (let i = 0; i < fcuColumns.length; i++) {
                selectedColumns.push(fcuColumns[i]);
            }
        }

        // Modify columns dynamically based on additional flags
        if (this.dateFlag) {
            for (let i = 0; i < selectedColumns.length; i++) {
                if (selectedColumns[i].fieldName === 'createdDate') {
                    selectedColumns[i].type = 'datetime';
                    selectedColumns[i].label = 'DateTime';
                }
            }
        }

        this.columns = selectedColumns;
    }

    @api
    set showDateTime(data) {
        this.dateFlag = data;
        this.updateColumns();
    }

    get showDateTime() {
        return this.dateFlag;
    }

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredRecord({ error, data }) {
        if (data) {
            const recordTypeInfo = data.recordTypeInfo;
            const recordTypeName = recordTypeInfo ? recordTypeInfo.name : null;

            this.isFcuApplication = (recordTypeName === 'OneApp' || recordTypeName === 'Vehicle Loan');
            this.updateColumns(); // Update columns after determining record type
        } else if (error) {
            console.error('Error fetching record details:', error);
        }
    }

    // we are opening same component again, ie whole component will be reconstructed using this variable to identify original or clone component
    @api
    set openedNewPage(value){
        this._newPage = value;
    }
    get openedNewPage(){
        return this._newPage;
    }
    get showDateTime() {
       
        return this.columns;
    }
    constantMessage = 'Something went wrong. Please refresh the browser.';
    tableData;
    defaultSortDirection = 'asc';
    sortDirection = 'asc';
    sortedBy;
    spinnerFlag = true;
    // Sort buy function to sort the data.
    sortBy(field, reverse, primer) {
        const key = primer
            ? function (x) {
                return primer(x[field]);
            }
            : function (x) {
                return x[field];
            };
        return function (a, b) {
            a = key(a);
            b = key(b);
            return reverse * ((a > b) - (b > a));
        };
    }
    onHandleSort(event) {
        const { fieldName: sortedBy, sortDirection } = event.detail;
        const cloneData = [...this.recordsToDisplay];
        cloneData.sort(this.sortBy(sortedBy, sortDirection === 'asc' ? 1 : -1));
        this.recordsToDisplay = cloneData;
      //  this.prepareData();
        this.sortDirection = sortDirection;
        this.sortedBy = sortedBy;
    }
    totalPages;
    @api recordPerPage;// Also make it inpjut from user  =10
    pageNo = 1;
    @track recordsToDisplay = [];
    isError = false;
    error;
    // used to show record details on the cloned page
    _newPageParams={
        "objectName" : "",
        "url" : ""
    }

    handleFilterChange(event){
        localStorage.setItem('auditHistoryFilter',event.detail.value);
        if(event.detail.value == 'All'){
            this.recordsToDisplay = this.finalDateClone;
            this.filterApplied = false;
        }
        else{
            this.filterApplied = true;
            this.recordsToDisplay = this.finalDateClone
            .filter( r => r.fieldType == event.detail.value);
        } 
        let pageinationComp = this.template.querySelector('c-pagination-component');
        if(pageinationComp){
            pageinationComp.records = this.recordsToDisplay;
        }
    }

   
    @wire(getAuditData, { recordId: '$recordId', objectAPIName: '$objectApiName' })
    wiredData({ error, data }) {
        if (data) {
            this.tableData = data;
            this.finalDateClone = this.tableData;
            if(this.filterValue == 'All'){
                this.tableData = this.tableData;
                this.filterApplied = false;
            }
            else{
                this.filterApplied = true;
                this.tableData = this.tableData
                .filter( r => r.fieldType == this.filterValue);
            } 
            console.log('totalPages',this.totalPages);
            // Finding a current record Id details which can be showon on cloned component 
            let tempRecord = this.tableData.find((element)=>{
                return element.objectURL.includes(this.recordId);
            })

            if(tempRecord){
                this._newPageParams.objectName = tempRecord.objectName;
                this._newPageParams.url = tempRecord.objectURL;
            }
            this.totalPages = Math.ceil(data.length / this.recordPerPage);
            //this.prepareData();
            this.spinnerFlag = false;
            this.isError = false;
        } else if (error) {
            console.error('Wire Error:', error.body.message);
            this.error = error;
            this.spinnerFlag = false;
            this.isError = true;
        }
    }
    // load the component on success
    get successBlock() {
        return (this.recordsToDisplay.length > 0 || this.filterApplied)&& !this.spinnerFlag && !this.isError;
    }
    // show error block
    get errorBlock() {
        return !this.spinnerFlag && this.isError;
    }
    // show pagination child component
    get showChildComponent(){
        return  !this.spinnerFlag && !this.error 
    }
    paginationHandler(event) {
        this.recordsToDisplay = [...event.detail.records];
        this.spinnerFlag = false;
    }
    get sizeTable(){
        return this.recordsToDisplay.length;
    }
    handleNavigation() {
       
        let definition = {
            componentDef: 'c:objectsAuditHistory',
            attributes : {
                recordId : this.recordId,
                objectApiName : this.objectApiName,
                json : this.json,
                showDateTime : this.dateFlag,
                openedNewPage : true,
                recordPerPage : 20
            }
            // We are fixing record per page on cloned page
        };
       
        this[NavigationMixin.GenerateUrl]({
            type: "standard__webPage",
            attributes: {
                url: '/one/one.app#'+btoa(JSON.stringify(definition))
            }
        }).then((url)=>{
             
            window.open(url);
        })
    }
}