import { LightningElement, wire, track, api } from 'lwc';
import getAllJobs from '@salesforce/apex/DataDeletionUIClass.getAllJobs';
import reoderJobs from '@salesforce/apex/DataDeletionUIClass.reoderJobs';
import runJob from '@salesforce/apex/DataDeletionUIClass.runJob';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';


export default class DeleteJobMainComp extends  LightningElement{

    @track elementList=[];

    //To get all the jobs
    @wire(getAllJobs) 
    records({ error, data }) {
       
        if (data) {
            data.forEach(element=>{
                this.elementList=[...this.elementList,element];
            })
        }
        else{

        }
    }

    //Drag and drop functionality
    DragStart(event) {
        event.target.classList.add('drag')
    }

    DragOver(event) {
        event.preventDefault()
        return false
    }

    Drop(event) {
        event.stopPropagation()
        const Element = this.template.querySelectorAll('.Items')
        const DragValName = this.template.querySelector('.drag').id.split('-')[0];
        const DropValName = event.target.id.split('-')[0];

        if(DragValName === DropValName){ 
            Element.forEach(element => {
                element.classList.remove('drag')
            })
            return false }
       

        Element.forEach(element => {
            element.classList.remove('drag')
        })

       
        var dragIndex = this.elementList.findIndex(x => x.Id ===DragValName);
        var dropIndex = this.elementList.findIndex(x => x.Id ===DropValName);
        var temp=this.elementList[dragIndex];
        this.elementList.splice(dragIndex,1);
        
        this.elementList.splice(dropIndex,0,temp);
        return this.elementList;
    }

    //Logic to reorder jobs
    updateJobs(event){
        reoderJobs({newRecList: this.elementList})
            .then(result => {
                const evt = new ShowToastEvent({
                    title: 'Success!',
                    message: 'Reorder Delete Jobs Submitted ',
                    variant: 'success',
                });
                this.dispatchEvent(evt);
                //this.spinner=true;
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

    //Logic to execute the job
    executeJob(event){
        console.log(JSON.stringify(event.target.value));
        runJob({deleteJobDetailRecord:event.target.value})
        .then(result => {
            const evt = new ShowToastEvent({
                title: 'Success!',
                message: result,
                variant: 'success',
            });
            this.dispatchEvent(evt);
            
            
        })
        .catch(error => {
            //
        });
    
    }
    

 
}