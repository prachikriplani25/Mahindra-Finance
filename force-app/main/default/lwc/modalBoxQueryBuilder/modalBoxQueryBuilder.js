import { LightningElement,api } from 'lwc';
import validateQuery from '@salesforce/apex/DataDeletionUIClass.validateQuery';

export default class ModalBoxQueryBuilder extends LightningElement {
    @api query;
    @api objectName;

    showQueryBuilder;
    showDoneButton;

    //To show error message in child component when query is wrong
    showMessage;
    message;

    openModalBox(){
        this.showQueryBuilder=true;
    }

    closeModalBox(){
        this.showQueryBuilder=false;
        this.message="Undefined";
        this.showMessage=false;
    }

    

    updateQuery(){
        const selectedEvent = new CustomEvent("updatequery", {
          detail: 
          {query: this.template.querySelector("c-query-builder").query,
            object:this.template.querySelector("c-query-builder").objectName}
        });
    
        this.dispatchEvent(selectedEvent);
        this.showQueryBuilder=false;
    }

    //Validate Query logic
    validateQuery(event){
        var updatedQuery=this.template.querySelector("c-query-builder").query
        if(!updatedQuery){
            this.message='Complete this field';
            this.showMessage=true;
        }
        else{
        validateQuery({query:updatedQuery})
        .then(result => {
            if(result==='Success'){
                this.showMessage=false;
                this.message=undefined;
                this.updateQuery();
            }else {
                this.message=result;
                this.showMessage=true;
                
            }
            
        })
        .catch(error => {
            //
        });
        }
    
    }

   
}