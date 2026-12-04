import { LightningElement,api } from 'lwc';

export default class ModalBoxDelJobCreation extends LightningElement {
    @api label;
    @api job;
    @api variant;
    showPopup;
    openModalBox(){
        this.showPopup=true;
    }

    closeModalBox(){
        this.showPopup=false;
    }
}