import { LightningElement ,api,track} from 'lwc';

export default class ObjectDetailSubSectionCmp extends LightningElement {

    @api rec;
    @api childRec;
    @api displayField;
    @api editable;
    @api errormessage;
    @track NewMap = new Map();
    sectionLabel;
    activeSections = [];

    connectedCallback(){
        this.sectionLabel = this.childRec.record[this.displayField];
        this.activeSections.push(this.rec.Section_Label_2__c);
        this.activeSections.push(this.sectionLabel);
    }


    handleChange(event){
        let recordId = event.target.dataset.recordId;
        let fieldName = event.target.fieldName;
        let value = event.target.value;
        console.log('Map : ',recordId,fieldName,value);
        const selectedEvent = new CustomEvent("selecteddata", 
            { 
               detail : { 
                recordId: recordId,
                fieldName: fieldName,
                value: value
               }
            }
        );
        // Dispatches the event.
        this.dispatchEvent(selectedEvent);
    }

    handleEdit(event){
        this.editable = true;
        const selectedEvent = new CustomEvent("editclick", 
            { 
               detail : { 
                editable :  this.editable
               }
            }
        );
        // Dispatches the event.
        this.dispatchEvent(selectedEvent);
        
    }

    handleCancel(event){
        this.editable = false;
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
            console.log('divElement',divElement);
            if (divElement) {
                divElement.remove();
            }else{
                flag = false;
            }
        }
    }
}