import { LightningElement, api } from "lwc";
import getFCUApproverUsers from '@salesforce/apex/FCUAddVendorController.getFCUApproverUsers';

export default class SearchableCombobox extends LightningElement {
    @api selectedUserId;
    @api sampledStatusBasedUserRole;
    
    isListening = false;

    pickListOrdered;
    searchResults;
    selectedSearchResult;

    get selectedValue() {
        return this.selectedSearchResult?.label ?? null;
    }

    connectedCallback() {
        getFCUApproverUsers({ sampledStatusBasedUserRole: this.sampledStatusBasedUserRole}).then((result) => {
            this.pickListOrdered = result;
        });
    }

    renderedCallback() {
        if (this.isListening) return;

        window.addEventListener("click", (event) => {
            console.log('---->>hideDropdown');
            this.hideDropdown(event);
        });
        this.isListening = true;
    }

    /**
     * This function compares the name of the component (`cmpName`) with the name of the clicked element (`clickedElementSrcName`).
     * If the clicked element is outside the component, the dropdown (search results) is hidden by calling `clearSearchResults()`.
     *
     * - `cmpName` is the tag name of the host element of this component (e.g., 'C-SEARCHABLE-COMBOBOX').
     * - `clickedElementSrcName` is the tag name of the element that was clicked on the page.
     * - `isClickedOutside` is a boolean that is true if the clicked element is outside the component.
     */
    hideDropdown(event) {
        
    }

    search(event) {
        const input = event.detail.value.toLowerCase();
        const result = this.pickListOrdered.filter((pickListOption) =>
            pickListOption.label.toLowerCase().includes(input)
        );
        this.searchResults = result;
    }

    selectSearchResult(event) {
        const selectedValue = event.currentTarget.dataset.value;
        this.selectedUserId = event.currentTarget.dataset.value;
        console.log('-->>' + selectedValue);
        this.selectedSearchResult = this.pickListOrdered.find(
            (pickListOption) => pickListOption.value === selectedValue
        );
        console.log('-->>' + selectedValue);
        this.clearSearchResults();
    }

    clearSearchResults() {
        this.searchResults = null;
    }

    showPickListOptions() {
        if (!this.searchResults) {
            this.searchResults = this.pickListOrdered;
        }
    }
    
    handleClear(event) {
        if (!event.target.value.length) {
            console.log('clear');
            this.selectedUserId = null;
        }
    }

}