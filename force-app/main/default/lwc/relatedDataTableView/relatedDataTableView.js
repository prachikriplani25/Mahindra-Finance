import { LightningElement,wire,track,api } from 'lwc';
import getFieldsAndRecords from '@salesforce/apex/RelatedDataTableViewController.getFieldsAndRecords';

export default class relatedDataTableView extends LightningElement {

    @api recordId;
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
    connectedCallback(){   
        getFieldsAndRecords({strObjectApiName: this.sobjectApiName,
        strfieldSetName: this.fieldSetName,
        relatedFieldApiName: this.relatedFieldApiName,
        recordId: this.recordId,filterConditions: this.filterConditions})
        .then(data => {
            if(data){
                if(data.length > 0){
                    let objStr = JSON.parse(data);   
                    let listOfFields= JSON.parse(Object.values(objStr)[1]);
                    let listOfRecords = JSON.parse(Object.values(objStr)[0]);
                    this.processColumns(listOfFields);
                    if(listOfRecords.length > 0){
                        this.processRecords(listOfRecords);
                    }else{
                        this.isEmpty = true;
                    }
                    
                }else{
                    this.isEmpty = true;
                }
            }
        })
        .catch((error)=>{
            console.log('error',error);
            this.isError = true;
            this.error = error;
            this.contacts = undefined;
        })
    }
  

  processColumns(listOfFields){
    let firstTimeEntry = false;
    let firstFieldAPI;
    let items = [];
        listOfFields.map(element=>{
            //it will enter this if-block just once
                if(element.type === 'combobox'|| element.label == 'Name'){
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
                } else {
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
    }

    processRecords(listOfRecords){
        var records = [];
        listOfRecords.forEach((raw) => {
            var record = {};
            record.Id = raw.Id;
            console.log("Data - Raw", JSON.stringify(raw));
            this.columns.forEach((col)=>{
                if(col.fieldName  === "URLField"){
                    record[col.fieldName] = "/" + raw.Id;
                    record[col.typeAttributes.label.fieldName] = raw[col.typeAttributes.label.fieldName];
                }else if(raw.hasOwnProperty(col.fieldName)){
                    record[col.fieldName] = raw[col.fieldName];
                }else if(col.fieldName.split(".").length > 1){
                    let splitValue = col.fieldName.split('.');
                    if(raw[splitValue[0]])
                    record[col.fieldName] = raw[splitValue[0]][splitValue[1]];
                }
            })
            records.push(record);
        });
        this.recordsToDisplay = records;
        console.log('final data',this.recordsToDisplay);
        this.error = undefined;
        this.isError = false;
        this.isEmpty = false;    
    }

}