/**
 * @description TVR-specific Searchable Combobox Component
 * @author Snehil Jaiswal
 * @date [9/10/2025]
 * @group LWC Components
 * 
 * This component provides searchable combobox functionality specifically designed
 * for TVR Regional User Search in the tvrQuestionair component.
 * 
 * Features:
 * - Real-time search with debouncing
 * - Keyboard navigation (Arrow keys, Enter, Escape)
 * - Accessibility compliance (WCAG 2.1 AA)
 * - Integration with BranchOpsUserController
 * - Loading states and error handling
 * - Custom event dispatching
 * 
 * Usage:
 * <c-tvr-searchable-combobox
 *     label="Select Branch Operations User"
 *     placeholder="Search users..."
 *     options={userOptions}
 *     loading={isLoading}
 *     onselection={handleUserSelection}>
 * </c-tvr-searchable-combobox>
 * 
 * Events Dispatched:
 * - selection: When user selects an option
 * - search: When user types in search (for server-side search)
 * - focus/blur: For parent component state management
 */

import { LightningElement, api, track } from 'lwc';

// Constants for component behavior
const SEARCH_DELAY = 300; // Debounce delay in milliseconds
const MIN_SEARCH_LENGTH = 2; // Minimum characters to trigger search
const MAX_VISIBLE_OPTIONS = 10; // Maximum options to show in dropdown

export default class TvrSearchableCombobox extends LightningElement {
    
    // ========================================
    // PUBLIC PROPERTIES (API)
    // ========================================
    
    /**
     * @description Label for the combobox
     */
    @api label = 'Select Option';
    
    /**
     * @description Placeholder text
     */
    @api placeholder = 'Search...';
    
    /**
     * @description Whether field is required
     */
    @api required = false;
    
    /**
     * @description Help text displayed below field
     */
    @api fieldLevelHelp;
    
    /**
     * @description Error message to display
     */
    @api errorMessage;
    
    /**
     * @description Current selected value
     */
    @api value;
    
    /**
     * @description Whether component is in loading state
     */
    @api loading = false;
    
    /**
     * @description Message when no results found
     */
    @api noResultsMessage = 'No users found matching your search';
    
    // ========================================
    // TRACKED PROPERTIES
    // ========================================
    
    @track searchTerm = '';
    @track displayValue = '';
    @track isOpen = false;
    @track filteredOptions = [];
    @track highlightedIndex = -1;
    @track selectedOption = null;
    
    // ========================================
    // PRIVATE PROPERTIES
    // ========================================
    
    _options = [];
    _allOptions = [];
    _searchTimeout;
    _hasFocus = false;
    
    // ========================================
    // PUBLIC METHODS (API)
    // ========================================
    
    /**
     * @description Set options for the combobox
     */
    @api
    set options(value) {
        this._allOptions = value || [];
        this._options = [...this._allOptions];
        this.filterOptions();
    }
    
    get options() {
        return this._allOptions;
    }
    
    /**
     * @description Clear current selection
     */
    @api
    clearSelection() {
        this.value = '';
        this.displayValue = '';
        this.searchTerm = '';
        this.selectedOption = null;
        this.isOpen = false;
        this.highlightedIndex = -1;
        this.filteredOptions = [];
        this.filterOptions();
    }
    
    /**
     * @description Focus the input field
     */
    @api
    focus() {
        const input = this.template.querySelector('input');
        if (input) {
            input.focus();
        }
    }
    
    /**
     * @description Check validity of the field
     */
    @api
    checkValidity() {
        if (this.required && !this.value) {
            return false;
        }
        return true;
    }
    
    /**
     * @description Get currently selected user data
     */
    @api
    getSelectedUser() {
        return this.selectedOption;
    }
    
    // ========================================
    // GETTERS
    // ========================================
    
    /**
     * @description Generate unique input ID
     */
    get inputId() {
        return 'tvr-combobox-' + Math.random().toString(36).substr(2, 9);
    }
    
    /**
     * @description Generate help text ID for accessibility
     */
    get helpTextId() {
        return this.inputId + '-help';
    }
    
    /**
     * @description CSS classes for combobox container
     */
    get comboboxClass() {
        let classes = 'slds-combobox slds-dropdown-trigger slds-dropdown-trigger_click';
        
        if (this.isOpen) {
            classes += ' slds-is-open';
        }
        
        if (this.errorMessage) {
            classes += ' slds-has-error';
        }
        
        return classes;
    }
    
    /**
     * @description Whether to show dropdown
     */
    get showDropdown() {
        return this.isOpen && (this.loading || this.filteredOptions.length > 0 || this.showNoResults);
    }
    
    /**
     * @description Whether to show no results message
     */
    get showNoResults() {
        return !this.loading && 
               this.filteredOptions.length === 0 && 
               this.searchTerm.length >= MIN_SEARCH_LENGTH;
    }
    
    /**
     * @description Get loading state (API loading or internal)
     */
    get isLoading() {
        return this.loading;
    }
    
    // ========================================
    // EVENT HANDLERS
    // ========================================
    
    /**
     * @description Handle input changes
     */
    handleInput(event) {
        const inputValue = event.target.value;
        this.searchTerm = inputValue;
        this.displayValue = inputValue;
        
        // Clear selection if input doesn't match selected option
        if (this.selectedOption && inputValue !== this.selectedOption.label) {
            this.value = '';
            this.selectedOption = null;
        }
        
        // Open dropdown and filter options
        this.isOpen = true;
        this.highlightedIndex = -1;
        
        // Debounce search
        clearTimeout(this._searchTimeout);
        this._searchTimeout = setTimeout(() => {
            this.performSearch(inputValue);
        }, SEARCH_DELAY);
    }
    
    /**
     * @description Handle input focus
     */
    handleFocus() {
        this._hasFocus = true;
        this.isOpen = true;
        this.filterOptions();
        
        // Dispatch focus event
        this.dispatchEvent(new CustomEvent('focus'));
    }
    
    /**
     * @description Handle input blur
     */
    handleBlur() {
        // Delay blur to allow option selection
        setTimeout(() => {
            this._hasFocus = false;
            this.isOpen = false;
            this.highlightedIndex = -1;
            
            // If no selection made and input has text, clear it
            if (!this.selectedOption && this.displayValue) {
                this.displayValue = '';
                this.searchTerm = '';
            }
            
            // Dispatch blur event
            this.dispatchEvent(new CustomEvent('blur'));
        }, 150);
    }
    
    /**
     * @description Handle keyboard navigation
     */
    handleKeyDown(event) {
        const { keyCode, key } = event;
        
        switch (keyCode) {
            case 40: // Arrow Down
                event.preventDefault();
                this.navigateDown();
                break;
                
            case 38: // Arrow Up
                event.preventDefault();
                this.navigateUp();
                break;
                
            case 13: // Enter
                event.preventDefault();
                this.selectHighlightedOption();
                break;
                
            case 27: // Escape
                event.preventDefault();
                this.closeDropdown();
                break;
                
            case 9: // Tab
                this.closeDropdown();
                break;
        }
    }
    
    /**
     * @description Handle option click
     */
    handleOptionClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        this.selectOption(selectedValue);
    }
    
    /**
     * @description Handle option hover
     */
    handleOptionHover(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        this.highlightedIndex = index;
        this.updateHighlightedOptions();
    }
    
    // ========================================
    // PRIVATE METHODS
    // ========================================
    
    /**
     * @description Perform search and filter options
     */
    performSearch(searchTerm) {
        // Dispatch search event for parent component
        this.dispatchEvent(new CustomEvent('search', {
            detail: { searchTerm: searchTerm }
        }));
        
        // Perform client-side filtering
        this.filterOptions(searchTerm);
    }
    
    /**
     * @description Filter options based on search term
     */
    filterOptions(searchTerm = this.searchTerm) {
        if (!searchTerm || searchTerm.length < MIN_SEARCH_LENGTH) {
            this.filteredOptions = this.prepareOptionsForDisplay(
                this._allOptions.slice(0, MAX_VISIBLE_OPTIONS)
            );
            return;
        }
        
        const lowercaseSearch = searchTerm.toLowerCase();
        
        const filtered = this._allOptions.filter(option => {
            return option.label.toLowerCase().includes(lowercaseSearch) ||
                   (option.description && option.description.toLowerCase().includes(lowercaseSearch)) ||
                   (option.user && (
                       option.user.Name?.toLowerCase().includes(lowercaseSearch) ||
                       option.user.Email?.toLowerCase().includes(lowercaseSearch) ||
                       option.user.Username?.toLowerCase().includes(lowercaseSearch)
                   ));
        });
        
        this.filteredOptions = this.prepareOptionsForDisplay(
            filtered.slice(0, MAX_VISIBLE_OPTIONS)
        );
    }
    
    /**
     * @description Prepare options for display with CSS classes
     */
    prepareOptionsForDisplay(options) {
        return options.map((option, index) => ({
            ...option,
            cssClass: this.getOptionCssClass(index)
        }));
    }
    
    /**
     * @description Get CSS class for option based on state
     */
    getOptionCssClass(index) {
        let cssClass = 'slds-media slds-listbox__option slds-listbox__option_entity slds-listbox__option_has-meta';
        
        if (index === this.highlightedIndex) {
            cssClass += ' slds-has-focus';
        }
        
        if (this.selectedOption && this.selectedOption.value === this.filteredOptions[index]?.value) {
            cssClass += ' slds-is-selected';
        }
        
        return cssClass;
    }
    
    /**
     * @description Navigate down in options list
     */
    navigateDown() {
        if (this.filteredOptions.length === 0) return;
        
        this.highlightedIndex = (this.highlightedIndex + 1) % this.filteredOptions.length;
        this.updateHighlightedOptions();
        this.scrollToHighlighted();
    }
    
    /**
     * @description Navigate up in options list
     */
    navigateUp() {
        if (this.filteredOptions.length === 0) return;
        
        this.highlightedIndex = this.highlightedIndex <= 0 
            ? this.filteredOptions.length - 1 
            : this.highlightedIndex - 1;
        this.updateHighlightedOptions();
        this.scrollToHighlighted();
    }
    
    /**
     * @description Select highlighted option
     */
    selectHighlightedOption() {
        if (this.highlightedIndex >= 0 && this.filteredOptions[this.highlightedIndex]) {
            const option = this.filteredOptions[this.highlightedIndex];
            this.selectOption(option.value);
        }
    }
    
    /**
     * @description Select option by value
     */
    selectOption(optionValue) {
        const option = this._allOptions.find(opt => opt.value === optionValue);
        
        if (option) {
            this.value = option.value;
            this.displayValue = option.label;
            this.searchTerm = option.label;
            this.selectedOption = option;
            this.isOpen = false;
            this.highlightedIndex = -1;
            
            // Dispatch selection event
            this.dispatchEvent(new CustomEvent('selection', {
                detail: {
                    value: option.value,
                    selectedOption: option,
                    user: option.user
                }
            }));
        }
    }
    
    /**
     * @description Close dropdown
     */
    closeDropdown() {
        this.isOpen = false;
        this.highlightedIndex = -1;
        
        // Focus input
        const input = this.template.querySelector('input');
        if (input) {
            input.focus();
        }
    }
    
    /**
     * @description Update highlighted option styling
     */
    updateHighlightedOptions() {
        // Force re-render of filtered options with updated CSS classes
        this.filteredOptions = this.prepareOptionsForDisplay(
            this.filteredOptions.map(opt => ({ ...opt }))
        );
    }
    
    /**
     * @description Scroll to highlighted option in dropdown
     */
    scrollToHighlighted() {
        // This would require accessing the dropdown element
        // Implementation depends on specific scrolling requirements
    }
    
    // ========================================
    // LIFECYCLE METHODS
    // ========================================
    
    connectedCallback() {
        // Initialize component
        if (this.value && this._allOptions.length > 0) {
            const option = this._allOptions.find(opt => opt.value === this.value);
            if (option) {
                this.selectedOption = option;
                this.displayValue = option.label;
                this.searchTerm = option.label;
            }
        }
    }
    
    disconnectedCallback() {
        // Clean up timeouts
        if (this._searchTimeout) {
            clearTimeout(this._searchTimeout);
        }
    }
}