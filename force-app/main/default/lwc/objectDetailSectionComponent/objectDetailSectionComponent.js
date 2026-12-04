import { LightningElement,api,track,wire } from 'lwc';
import getFieldSetData from '@salesforce/apex/ObjectDetailSectionComponentController.getFieldSetData';
import getRelatedListRecords  from '@salesforce/apex/ObjectDetailSectionComponentController.getRelatedListRecords';
import getObjectDetailsSectionMdt from'@salesforce/apex/ObjectDetailSectionComponentController.getObjectDetailsSectionMdt';
import getFieldSetDataWithStageName from'@salesforce/apex/ObjectDetailSectionComponentController.getFieldSetDataWithStageName';
import checkFilterCondition from'@salesforce/apex/ObjectDetailSectionComponentController.checkFilterCondition';
import getFieldsetMappingsMdt from'@salesforce/apex/ObjectDetailSectionComponentController.getFieldsetMappingsMdt';
import updateRecords from '@salesforce/apex/ObjectDetailSectionComponentController.updateRecords';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import { NavigationMixin ,CurrentPageReference} from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ObjectDetailSectionComponent extends LightningElement {
   
    message;
    @api recordId;
    @api objectApiName;
    @track metadataRecords;
    @api tabName;
    @track editable;
    @track showSpinner = false;
    @track mapOfForms = new Map();
    @track NewMap = new Map();
    @api errorMessage;
    recordList = [];
    baseUrl;
    updateStatus;
    sectionName;
    @track displayErrorMessage;
    ShowErrorToast = true;
    oldErrorMesssgae;
    activeSections = [];
    
    
    disconnectedCallback() {
        // Clean up event listener to avoid memory leaks
        document.removeEventListener('click', this.handleClickOutside.bind(this));
        
    }
    handleFormClick(event) {
        // Stop event propagation so clicks inside the form do not trigger the outside click handler
        event.stopPropagation();
    }
    handleClickOutside(event) {
        this.handleSave();
    }
   
    @wire(CurrentPageReference)
    setCurrentPageReference() {
    }
    
    @wire(getObjectDetailsSectionMdt,({objectApiName:'$objectApiName',tabName:'$tabName'}))
    wiredData({data, error}){
        if(data){
            this.showSpinner =true;
            this.metadataRecords = JSON.parse(data);
            const promises = this.metadataRecords.map(rec => {
                this.activeSections.push(rec.Section_Label__c);
                if(rec.Child_Object_Api_Name__c != null && rec.Child_Relationship_Name_of_Object__c != null)
                {
                    rec.renderSection2 = false;
                    this.getChildRecords(rec.Child_Relationship_Name_of_Object__c,rec.Display_field__c,rec.No_Record_types__c,rec.Child_Record_Filter_Condition__c)
                    .then(childRecords => {
                        // Add the fetched child records to the metadata record
                        rec.childRecords = childRecords;
                        rec.hasChildRecords = true;
                    })
                    .catch(err => {
                        console.error('Error fetching related list records:', err);
                    });
                    if(rec.Field_Set_Name_2__c!= null){
                        rec.renderSection2 = true;
                        // get second field set data
                        this.getFieldsetDataWithStageName(this.recordId,rec.Editable_Stage__c,rec.Stage_Field_Name__c,rec.Field_Set_Name_2__c,rec.Child_Object_Api_Name__c,this.objectApiName)
                        .then(objFields => {
                            // Add the fetched child records to the metadata record
                            rec.fields2 = objFields;
                        })
                        .catch(err => {
                            console.error('Error fetching related list records:', err);
                        });
                    }
                }
                else{
                    this.getFieldsetData(rec.Field_Set_Name__c,this.objectApiName,this.recordId)
                    .then(objFields => {
                        // Add the fetched child records to the metadata record
                        rec.fields = objFields;
                        rec.hasChildRecords = false;
                    })
                    .catch(err => {
                        console.error('Error fetching related list records:', err);
                    });
                }
            });
            Promise.all(promises)
                .then(() => {
                    this.showSpinner = false;
                })
                .catch(err => {
                    console.error('Error:', err);
                    this.showSpinner = false;
                });
        }
        else if (error) {
            this.error = error;
            console.error(error);
        }
    }
    
    getFieldsetData(FieldSetname,objectApiName,recordId){
        return getFieldSetData({fieldSetName: FieldSetname,objectApiName: objectApiName,recordId: recordId})
        .then((result) =>{
            return result;
        })
        .catch((error) => {
            this.error = error;
          });
    }
    

    async getChildRecords(relatedListId,displayField,NoRecordTypes,filtercondition) {
        try {
            // Fetch related list records using the provided parameters
            const result = await getRelatedListRecords({
                objectApiName: this.objectApiName,
                recordId: this.recordId,
                relatedListId: relatedListId,
                displayField: displayField,
                noRecordType: NoRecordTypes,
                filterCondition: filtercondition
            });
            // Parse the result into a JavaScript object
            const recArray = JSON.parse(result);
            const MasterData = [];
            // Iterate over each record in the array
            for (const rec of recArray) {
                const recordData = {};
                recordData.record = rec;
                recordData.recordLink = '/' + rec.Id;
                let recordTypeDeveloperName;
                if(rec.RecordType != undefined){
                    recordTypeDeveloperName =  rec.RecordType.DeveloperName;
                }else{
                    recordTypeDeveloperName = 'Master';
                }
                
                // Fetch field set mappings for the record
                const fieldsetResult = await getFieldsetMappingsMdt({
                    objectApiName: rec.attributes.type,
                    recordTypeName: recordTypeDeveloperName
                });
                // Parse field set mappings to extract field set name
                const fieldsetMappings = JSON.parse(fieldsetResult);
                const fieldSetName = fieldsetMappings.Field_Set_Name__c;
                // If field set name is available, fetch field set data
                if (fieldSetName) {
                    recordData.fieldSetName = fieldSetName;
    
                    // Fetch field set data based on the field set name
                    const fieldSetDataResult = await getFieldSetData({
                        fieldSetName: fieldSetName,
                        objectApiName: rec.attributes.type,
                        recordId: rec.Id
                    });
                    // Assign the fetched field set data to recordData
                    recordData.fields = fieldSetDataResult;
                }
                // check filter consition for sendback fields.
                if(this.metadataRecords[0].Stage_Field_Name__c){
                const sendBackEditable = await checkFilterCondition({
                    objectApiName: rec.attributes.type,
                    recordId: rec.Id,
                    filter: this.metadataRecords[0].Stage_Field_Name__c
                });
                recordData.SendBackEditable = sendBackEditable;
            }else{
                recordData.SendBackEditable = true;
            }
                // Log and push the populated recordData to MasterData.
                MasterData.push(recordData);
            }
    
            // Log and return the final MasterData
            return MasterData;
    
        } catch (error) {
            // Handle and log any errors that occurred during the process
            this.error = error;
            console.error('Error:', error);
        }
    }

    getFieldsetDataWithStageName(recordId,stageName,stageNameField,FieldSetname,objectApiName,parentObjApiName){
        return getFieldSetDataWithStageName({recordId: recordId,stageName: stageName,stageFieldName: stageNameField,fieldSetName: FieldSetname,objectApiName: objectApiName,parentObjApiName: parentObjApiName})
        .then((result) =>{
            return result;
        })
        .catch((error) => {
            this.error = error;
          });
    }

    handleSave(event){
        this.showSpinner =true;
        this.recordList = [...this.NewMap.values()];
        if(this.recordList.length > 0){
        updateRecords({sobjectList : this.recordList})
        .then((result)=>{
            try{
                this.updateStatus = JSON.parse(result);
                this.editable = false;
                this.recordList.forEach((rec)=>{
                    notifyRecordUpdateAvailable([{recordId: rec.Id}]);   
                })
                this.removeErrorDiv();
                this.clearMap();
                // Clean up event listener to avoid memory leaks
                document.removeEventListener('click', this.handleClickOutside.bind(this));
            }
            catch(error)
            {   
                // Dispatches the event.
                if(this.ShowErrorToast){
                    let errorMesssgae = result.slice(result.indexOf('error:') + 6);
                    this.displayErrorMessage = errorMesssgae;
                    if(this.displayErrorMessage){
                        const event = new ShowToastEvent({
                            title: 'Error saving the '+this.tabName+' tab',
                            message:this.displayErrorMessage,
                            variant: 'error',
                            mode: 'sticky'
                        });
                        this.dispatchEvent(event);
                        this.ShowErrorToast = false;
                        if(this.oldErrorMesssgae != errorMesssgae){
                            this.ShowErrorToast = true;
                            this.oldErrorMesssgae = errorMesssgae;
                        }
                        
                    }
                }
                
            }
            
            this.showSpinner =false
            
        })
        .catch((error)=>{
            this.showSpinner =false;
        })
    }
    this.showSpinner =false
    } 

    handleChange(event){
        try {
        let recordId = event.detail.recordId;
        let fieldName = event.detail.fieldName;
        let value = event.detail.value;              
            if(this.NewMap.get(recordId) == undefined)
            {
                const fields={};
                fields.Id = recordId;
                fields[fieldName] = value;
                this.NewMap.set(recordId,fields);
            }else{

                const fields = this.NewMap.get(recordId);
                fields[fieldName] = value;
                this.NewMap.set(recordId,fields);
                
            }
        
        } catch (error) {
            console.error('An error occurred:', error);
            // Optionally, handle the error further, display a message, etc.
        }
    }
    handleEdit(event){
        this.editable = true;
        // Add event listener to the document
        const Clickevent = document.addEventListener('click', this.handleClickOutside.bind(this));
    }

    handleCancel(event){
        this.editable = false;
        this.ShowErrorToast = true;
        this.displayErrorMessage = '';
        document.removeEventListener('click', this.handleClickOutside.bind(this));
        this.removeErrorDiv();
        this.clearMap();
    }

    clearMap(){
        this.NewMap.clear();
    }

    removeErrorDiv(){
        let flag= true;
        while(flag == true){
        const divElement = this.template.querySelector('#error');
            if (divElement) {
                divElement.remove();
            }else{
                flag = false;
            }
        }
    }
    
}