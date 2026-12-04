import { LightningElement , wire, track,api} from 'lwc';
import upsertMetaDataRecord from '@salesforce/apex/DataDeletionUIClass.upsertMetaDataRecord';
import getJobName from '@salesforce/apex/DataDeletionUIClass.getJobName';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class DeleteJobs extends LightningElement {
    @api job;
    updateJob; //to decide if job is existing job
    //Input fields
    JobName;
    Active=false;
    BatchSize=200;
    ByPassTrigger=false;
    EmptyRecycleBin=false;
    Type='Identify';
    objectName;
    query;
    sequenceNumber;

    //Validation fields
    objectNameRequired; 
    queryRequired;
    nameRequired;
    requiredMessage='Complete this field.';
    jobNameUnique;
    batchSizeError;
    
    @track jobRecords=[];

    spinner=false;

    connectedCallback(){
        //Set the job values of update operation
        if(this.job){
            this.updateJob=true;
            this.JobName=this.job.DeveloperName;
            this.Active=this.job.Active__c;
            this.ByPassTrigger=this.job.BypassTrigger__c;
            this.EmptyRecycleBin=this.job.EmptyRecycleBin__c;
            this.BatchSize=this.job.BatchSize__c;
            this.query=this.job.Criteria__c;
            this.Type=this.job.Type__c;
            this.objectName=this.job.objectName;
            this.sequenceNumber=this.job.SequenceNumber__c
        }
    }
    disconnectedCallback(){
        // Reset the Job values 
        this.job=undefined;
        this.updateJob=false;
    }

    //To check if job name is already present for creation job
    @wire(getJobName,{jobName:'$JobName'})
    JobNameDetails;


    get typeOptions() {
        return [
            { label: 'Identify', value: 'Identify' },
            { label: 'Delete', value: 'Delete' },
            { label: 'Delete Marked', value: 'Delete Marked' },
        ];
    }
    
    handleChange(event){
        console.log('event.target.value==>'+event.target.value);
        switch (event.target.name) {
            
            case 'JobName': this.JobName=event.target.value;
            break;
            case 'Active': this.Active=!(this.Active);
            break;
            case 'BatchSize': this.BatchSize=event.target.value;
            break;
            case 'ByPassTrigger': this.ByPassTrigger=!(this.ByPassTrigger);
            break;
            case 'EmptyRecycleBin': this.EmptyRecycleBin=!(this.EmptyRecycleBin);
            break;
            case 'Type': this.Type=event.target.value;
            break;
            case 'Query': this.query=event.target.value;
            break;
            case 'ObjectName': this.objectName=event.target.value;
            break;

         }
    }
    get showEmptyRecycleBin(){
        if(this.Type === 'Identify') return false;
        else return true;
    }
    get showJobRecords(){
        return this.jobRecords.length>0 ;
    }

    //Call Apex method to update/create job
    handleClick(event) {

        if(this.validateRequiredFields(event)){
            console.log('validate');
            let temp = { 'sobjectType': 'DeleteJobDetail__mdt' };
            temp.Id=this.JobName;
            temp.DeveloperName=this.JobName;
            temp.MasterLabel = this.JobName;
            temp.Active__c = this.Active;
            temp.BatchSize__c=this.BatchSize;
            temp.BypassTrigger__c=this.ByPassTrigger;
            temp.EmptyRecycleBin__c=this.EmptyRecycleBin;
            temp.Type__c=this.Type;
            temp.Criteria__c=this.query;
            temp.Object__c=this.objectName;
            temp.SequenceNumber__c=(this.sequenceNumber)?this.sequenceNumber:null;
            this.jobRecords=[temp];
            upsertMetaDataRecord({newRecList: this.jobRecords})
            .then(result => {
                const evt = new ShowToastEvent({
                    title: 'Success!',
                    message: 'Delete Job Record Submitted Successfully',
                    variant: 'success',
                });
                this.dispatchEvent(evt);
                this.spinner=true;
                setTimeout(function () {
                    window.location.reload(1);
                }, 3000);
            })
            .catch(error => {
                const evt = new ShowToastEvent({
                    title: 'Error!',
                    message: 'Please contact Administrator',
                    variant: 'error',
                });
                this.dispatchEvent(evt);
            });
            
        }
    }

    //validate the inout field values
    validateRequiredFields(event){
        //validation Only if Job is new job
        if(!this.job){
            if(!this.JobName){
                this.nameRequired=true
            }else{
                this.nameRequired=false;
            }

            if (this.JobNameDetails.data) {
                this.jobNameUnique='Job Name needs to be Unique'
            }
            else if(this.jobRecords.findIndex(x => x.Id ===this.JobName)!=-1){
                this.jobNameUnique='Job Name needs to be Unique'
    
            }else{
                this.jobNameUnique=false;
            }
        }
        /*if(!this.objectName){
            this.objectNameRequired=true;
        }else{
            this.objectNameRequired=false;
        }*/

        if(!this.query){
            this.queryRequired=true;
        }
        else{
            this.queryRequired=false;
        }

        if(this.BatchSize > 2000 ){
            this.batchSizeError=true;
        }
        else{
            this.batchSizeError=false;
        }

        
       if( !this.nameRequired && !this.queryRequired  && !this.jobNameUnique && !this.batchSizeError)
       return true;
       else
       return false;
    }
    // Update the query when query is update from child component Modal box query builder
    handleQueryUpdate(event){
        console.log("event.detail"+event.detail);
        this.query = event.detail.query;
        this.objectName= event.detail.object;
    }

}