import { LightningElement,track ,wire, api} from 'lwc';
import getAllObjects from '@salesforce/apex/DataDeletionUIClass.getAllObjects';
import getAllFields from '@salesforce/apex/DataDeletionUIClass.getAllFields';


export default class QueryBuilder extends LightningElement {
    @track objects = [];
    
    @api objectName;
    fields=[];
    operator;
    fieldName;
    @api query;
    stringLit;
    
    @api showMessage;
    @api message;
        //get all the objects available
        @wire(getAllObjects)
        objectDetails({ error, data }) {
            if (data) {
                for(let key in data) {
                    if(data.hasOwnProperty(key)){
                    this.objects = [ ...this.objects, {value:key , label:data[key]} ];
                    }
                }
            }
            else{

            }
        }
        //get all the fields related to objects
        @wire(getAllFields,{objName:'$objectName'})
        fieldDetails({ error, data }) {
            this.fields=[];
            this.fieldName=undefined;
            if (data) {
                for(let key in data) {
                    if(data.hasOwnProperty(key)){
                    this.fields = [ ...this.fields, {value:key , label:data[key]} ];
                    }
                }
            }
            else{

            }
        }
    

    
    get operators(){
        return [
            { label: '=', value: '=' },
            { label: '≠', value: '!=' },
            { label: '<', value: '<' },
            { label: '>', value: '>' },
            { label: '≤', value: '<=' },
            { label: '≥', value: '>=' },
            { label: 'Starts with', value: 'Starts with' },
            { label: 'Ends with', value: 'Ends with' },
            { label: 'Contains', value: 'Contains' },
            { label: 'IN', value: 'IN' },
            { label: 'NOT IN', value: 'NOT IN' },
            { label: 'Includes', value: 'INCLUDES' },
            { label: 'Excludes', value: 'EXCLUDES' },
        ];
    }
        


    handleChange(event){
            
            switch (event.target.name) {
                case 'ObjectName': this.objectName=event.target.value;
                this.query='Select Id from '+this.objectName;
                break;
                case 'operator': this.operator=event.target.value;
                break;
                case 'fieldName': this.fieldName=event.target.value;
                break;
                case 'stringLit': this.stringLit=event.target.value;
                break;
                case 'query': this.query=event.target.value;
                break;
            }
    }
    //Update query based on filter operator
    updateQuery(event){
        var temp='';
        if(this.stringLit===undefined) this.stringLit='';
        if(this.operator==='Starts with')
        temp="LIKE  '"+this.stringLit+"%'";
        else if(this.operator==='Ends with')
        temp="LIKE  '%"+this.stringLit+"'";
        else if(this.operator==='Contains')
        temp="LIKE  '%"+this.stringLit+"%'";
        else if(this.stringLit.toLowerCase()==='true' || this.stringLit.toLowerCase()==='false' || this.stringLit.toLowerCase()==='null')
        temp=this.operator+' '+this.stringLit;
        else if(this.operator==='IN' || this.operator==='NOT IN' || this.operator==='INCLUDES' || this.operator==='EXCLUDES')
        temp=this.operator+" ('"+this.stringLit+"')";
        else temp=this.operator+" '"+this.stringLit+"'";
        if(!this.query.includes('where '))
        this.query+=' where '+this.fieldName+' '+temp;
        else this.query+=' and '+this.fieldName+' '+temp;
        this.fieldName=undefined;
        this.operator=undefined;
        this.stringLit=undefined;
    }
    //To disbale Add button in Query builder
    get disableButton(){
         if (this.fieldName && this.operator) return false;
         else  return true;
    }

    
    
}