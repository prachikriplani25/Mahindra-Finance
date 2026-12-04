import { LightningElement,api} from 'lwc';

export default class RecordItemLwc extends LightningElement {
    @api record;
    @api fieldName;
    @api sObjectName;
    @api label ;
   
    
    get recordId(){
        return this.record.Id;
    }

}