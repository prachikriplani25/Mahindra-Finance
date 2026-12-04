import { LightningElement, api } from 'lwc';
export default class ExpandableSection extends LightningElement {
    @api id;
    @api label;
    @api currentClass = 'slds-section slds-is-close';
    sectionClass = "visibility:hidden;overflow:hidden;opacity:0;height: 0;";
    iconClass = 'transform:rotate(-90deg);';
    toggleSection() {
        if (this.currentClass === 'slds-section slds-is-open') {
            this.currentClass = 'slds-section slds-is-close';
            this.sectionClass = "visibility:hidden;overflow:hidden;opacity:0;height: 0;";
            this.iconClass = 'transform:rotate(-90deg);';
        } else {
            this.currentClass = 'slds-section slds-is-open';
            this.sectionClass = '';
            this.iconClass = '';
        }
    }

}