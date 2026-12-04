import { api,track,LightningElement } from 'lwc';

export default class FlexiComboBoxCmp extends LightningElement {
    @api options;
    @api dynamicLabel;
    @track selectedValue;
    @track selectedUserId = '';
    @track searchResults;
    @track selectedSearchResult;
    @track showDropdown = true;
    @track displayValue = '';


    removeValue(event) {
        this.selectedValue = null;
        this.displayValue = '';
        console.log('this.selectedValue : ',this.selectedValue);
        const valueSelectedEvent = new CustomEvent('optionselected', {detail:   this.selectedValue });
        this.dispatchEvent(valueSelectedEvent);
        this.showDropdown = true;
    }

    /*get displayValue() {
        console.log('displayValue : ');
        console.log('------displayValue----');
        console.log(this.selectedSearchResult);
        console.log(this.selectedSearchResult?.label);
        console.log('------displayValue----');
        return this.selectedSearchResult?.label;
    }*/

    hideDropdown(event) {
       
        if (this.searchResults) {
            this.clearSearchResults();
        }
    }

    search(event) {
        const input = event.detail.value.toLowerCase();
        this.searchString = input;
        const valueSelectedEvent = new CustomEvent('typeahead', {detail:   this.searchString });
        this.dispatchEvent(valueSelectedEvent);
    }

    selectSearchResult(event) {
        console.log(JSON.stringify(this.options));
        const selectedValue = event.currentTarget.dataset.value;
        this.selectedSearchResult = this.options.find(
            (pickListOption) => pickListOption.value === selectedValue
        );
        console.log('selectedValue : ',selectedValue);
        this.displayValue = this.selectedSearchResult?.label;
        this.selectedValue = selectedValue;
        const valueSelectedEvent = new CustomEvent('optionselected', {detail:   this.selectedValue });
        this.dispatchEvent(valueSelectedEvent);

        this.clearSearchResults();
    }

    clearSearchResults() {
        this.searchResults = null;
        this.showDropdown = false;
        this.options = [];
    }

    showPickListOptions() {
        console.log('In Focus');
        if(this.options.length > 0){
            this.showDropdown = true;
            this.searchResults = this.options;
        }
        
    }

    hidePickListOptions(){
        console.log('off Focus',this.selectedValue);
         setTimeout(() =>  {
            if(this.selectedValue){
                const valueSelectedEvent = new CustomEvent('optionremoved', {detail:  this.selectedValue });
                this.dispatchEvent(valueSelectedEvent);
                console.log('off dispactchd',this.selectedValue);
                this.displayValue = '';
            }
             this.showDropdown = false;
            this.searchResults = [];
        }, 300);
            
    }
}