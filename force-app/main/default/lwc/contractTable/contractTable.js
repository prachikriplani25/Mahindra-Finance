import { LightningElement,wire,track,api } from 'lwc';
import getContractDetailRecordsByUCIC from '@salesforce/apex/DedupeScreenController.getContractDetailRecordsByUCIC';

export default class ContractTable extends LightningElement {

    @api recordId;
    @api ucic;
    @api applicant;
    @track recordsToDisplay = [];
    isEmpty;
    isError;
    @api sobjectApiName;
    @api fieldSetName;
    @api relatedFieldApiName;
    @api filterConditions='';
    @track error;
    @track columns =[];
    @track taskList;

    @wire(getContractDetailRecordsByUCIC, { currentUCIC: '$ucic', applicantId: '$applicant' })
    wiredAddress({ error, data }){
        if(error){
            this.isError = true;
            this.error = error;
            this.contacts = undefined;
        }
        else if(data){
                if(data.length > 0){
                   
                    let deDupeData = JSON.parse(data); 
        
                    for(let key in deDupeData){
                        if(key == 'RECORD_LIST'){
                            let listOfRecords = JSON.parse(deDupeData.RECORD_LIST);
                            if(listOfRecords.length > 0){
                                this.processRecords(listOfRecords);
                            }else{
                                this.isEmpty = true;
                            }
                        }else if(key == 'FIELD_LIST'){
                            let listOfFields = JSON.parse(deDupeData.FIELD_LIST);
                            this.processColumns(listOfFields);
                        }
                    }
                   
                    
                }else{
                    this.isEmpty = true;
                }
            }
               }
  
    processColumns(listOfFields){
        let firstTimeEntry = false;
        let firstFieldAPI;
        let items = [];
            listOfFields.map(element=>{
                //it will enter this if-block just once
                    if(element.type === 'combobox' || element.label == 'Contract Number'){
                        firstFieldAPI  = element.fieldPath; 
                        //perpare first column as hyperlink                                     
                        items = [...items ,
                            {
                                label: element.label, 
                                fieldName: 'URLField',
                                fixedWidth: 150,
                                type: 'url', 
                                typeAttributes: { 
                                    label: {
                                        fieldName: element.fieldPath
                                    },
                                    target: '_blank'
                                },
                                sortable: true ,
                                wrapText: true,
                            }
                        ];
                        firstTimeEntry = true;
                    } else if(element.fieldPath.includes(".Name")){
                        element.label = element.fieldPath.split('.')[0].split('_').slice(0,-1).slice(0, -1).join('_');
                        firstFieldAPI  = element.fieldPath; 
                        //perpare first column as hyperlink                                     
                        items = [...items ,
                            {
                                label: element.label, 
                                fieldName: element.fieldPath,
                                fixedWidth: 150,
                                sortable: true,
                                wrapText: true 
                            }
                        ];
                        firstTimeEntry = true;
                    }else if(element.type === 'url'){
                        firstFieldAPI  = element.fieldPath; 
                        //perpare first column as hyperlink                                     
                        items = [...items ,
                            {
                                label: '',
                                fieldName: element.fieldPath,
                                fixedWidth: 150,
                                type: 'url', 
                                typeAttributes: { 
                                    label: {
                                        fieldName: element.label
                                    },
                                    target: '_blank'
                                },
                                sortable: true,
                                wrapText: true 
                            }
                        ];
                        firstTimeEntry = true;
                    }else if(element.type === 'date'){
                        items = [...items ,
                            {
                                label: element.label,
                                fieldName: element.fieldPath,
                                fixedWidth: 150,
                                type: 'date-local', 
                                typeAttributes: { 
                                    month: "numeric",
                                    day: "numeric",
                                    year: "numeric"
                                },
                                sortable: true,
                                wrapText: true 
                            }
                        ];
                        firstTimeEntry = true;
                    }else {
                        items = [...items ,{label: element.label, 
                        fieldName: element.fieldPath,wrapText: true}]
                    }
    
                    if(this.fieldSetName === 'Posidex_Task_Fields' && element.fieldPath === 'Posidex_Screen_Url__c'){
                        items.splice(-1);
                        items = [...items ,
                            {
                                label: element.label,
                                fieldName: element.fieldPath,
                                fixedWidth: 150,
                                type: 'url', 
                                typeAttributes: { 
                                    label:  'Posidex Screen',
                                    target: '_blank'
                                },
                                sortable: true 
                            }
                        ];
                        firstTimeEntry = true;
                    }
            });
            this.columns = [...items]; 
            console.log('this.columns : '+this.columns);      
        }
    
        processRecords(listOfRecords){
            var records = [];
            listOfRecords.forEach((raw) => {
                var record = {};
                record.Id = raw.Id;
                this.columns.forEach((col)=>{
                    if(col.fieldName  === "URLField"){
                        record[col.fieldName] = "/" + raw.Id;
                        record[col.typeAttributes.label.fieldName] = raw[col.typeAttributes.label.fieldName];
                    }else if(raw.hasOwnProperty(col.fieldName)){
                        record[col.fieldName] = raw[col.fieldName];
                    }else if(col.fieldName.split(".").length > 1){
                        let splitValue = col.fieldName.split('.');
                        record[col.fieldName] = raw[splitValue[0]][splitValue[1]];
                    }
                })
                records.push(record);
            });
            this.recordsToDisplay = records;
            this.error = undefined;
            this.isError = false;
            this.isEmpty = false;    
        }

  
}