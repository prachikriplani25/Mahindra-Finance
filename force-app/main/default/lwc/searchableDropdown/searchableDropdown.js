import { LightningElement, api, track } from 'lwc';

export default class SearchableDropdown extends LightningElement {

    // ─── Public API Properties ───────────────────────────────────────────────

    /**
     * Map<string, string> or plain object { key: value } of options to display.
     * Setter normalises both formats into an internal array.
     */
    @api
    get optionsMap() {
        return this._optionsMap;
    }
    set optionsMap(val) {
        this._optionsMap = val;
        this._buildOptions(val);
    }

    /** Text label rendered above the dropdown trigger. */
    @api label = '';

    /** Placeholder text when nothing is selected. */
    @api placeholder = 'Select an option...';

    /** Placeholder text inside the search box. */
    @api searchPlaceholder = 'Search...';

    /** Pre-select an option by key. */
    @api
    get selectedKey() {
        return this._selectedKey;
    }
    set selectedKey(key) {
        this._selectedKey = key;
        const match = this._allOptions.find(o => o.key === key);
        this._selectedValue = match ? match.value : '';
    }

    // ─── Private Tracked State ───────────────────────────────────────────────

    @track isOpen       = false;
    @track searchTerm   = '';
    @track _hoveredIdx  = -1;

    _optionsMap     = null;
    _allOptions     = [];        // [{ key, value }]
    _selectedKey    = '';
    _selectedValue  = '';

    // ─── Lifecycle ────────────────────────────────────────────────────────────

    connectedCallback() {
        // Close on Escape globally
        this._handleEscBound = this._handleEscGlobal.bind(this);
        document.addEventListener('keydown', this._handleEscBound);
    }

    disconnectedCallback() {
        document.removeEventListener('keydown', this._handleEscBound);
    }

    // ─── Internal Helpers ─────────────────────────────────────────────────────

    /**
     * Normalise Map or plain object into _allOptions array.
     */
    _buildOptions(val) {
        if (!val) {
            this._allOptions = [];
            return;
        }
        if (val instanceof Map) {
            this._allOptions = Array.from(val.entries()).map(([k, v]) => ({
                key:   String(k),
                value: String(v)
            }));
        } else if (typeof val === 'object') {
            this._allOptions = Object.entries(val).map(([k, v]) => ({
                key:   String(k),
                value: String(v)
            }));
        } else {
            this._allOptions = [];
        }
    }

    _handleEscGlobal(evt) {
        if (evt.key === 'Escape' && this.isOpen) {
            this.closeDropdown();
        }
    }

    // ─── Computed Getters ─────────────────────────────────────────────────────

    get filteredOptions() {
        const term = (this.searchTerm || '').toLowerCase().trim();
        return this._allOptions
            .filter(o => !term || o.value.toLowerCase().includes(term))
            .map((o, idx) => ({
                ...o,
                isSelected: o.key === this._selectedKey,
                cssClass:   this._optionClass(o.key, idx)
            }));
    }

    get hasFilteredOptions() {
        return this.filteredOptions.length > 0;
    }

    get hasSelection() {
        return !!this._selectedKey;
    }

    get displayValue() {
        return this._selectedValue || this.placeholder;
    }

    get selectedTextClass() {
        return this._selectedValue ? 'trigger-text' : 'trigger-placeholder';
    }

    get triggerClass() {
        let cls = 'dropdown-trigger';
        if (this.isOpen)       cls += ' is-open';
        if (this.hasSelection) cls += ' has-value';
        return cls;
    }

    get chevronClass() {
        return this.isOpen ? 'chevron chevron-up' : 'chevron chevron-down';
    }

    get resultCountLabel() {
        const total    = this._allOptions.length;
        const filtered = this.filteredOptions.length;
        if (!this.searchTerm) return `${total} option${total !== 1 ? 's' : ''}`;
        return `${filtered} of ${total} match${filtered !== 1 ? 'es' : ''}`;
    }

    _optionClass(key, idx) {
        let cls = 'option-item';
        if (key === this._selectedKey) cls += ' is-selected';
        if (idx === this._hoveredIdx)  cls += ' is-hovered';
        return cls;
    }

    // ─── Event Handlers ───────────────────────────────────────────────────────

    toggleDropdown(evt) {
        // Ignore if the clear-btn was clicked
        if (evt.target.classList.contains('clear-btn')) return;
        this.isOpen = !this.isOpen;
        if (this.isOpen) {
            this.searchTerm  = '';
            this._hoveredIdx = -1;
            // Focus search input on next tick
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => {
                const input = this.template.querySelector('.search-input');
                if (input) input.focus();
            }, 50);
        }
    }

    closeDropdown() {
        this.isOpen = false;
    }

    handleSearch(evt) {
        this.searchTerm  = evt.target.value;
        this._hoveredIdx = -1;
    }

    clearSearch(evt) {
        evt.stopPropagation();
        this.searchTerm  = '';
        this._hoveredIdx = -1;
        const input = this.template.querySelector('.search-input');
        if (input) input.focus();
    }

    clearSelection(evt) {
        evt.stopPropagation();
        this._selectedKey   = '';
        this._selectedValue = '';
        this.isOpen         = false;

        this.dispatchEvent(new CustomEvent('optionselect', {
            detail: { key: null, value: null },
            bubbles:  true,
            composed: true
        }));
    }

    handleOptionSelect(evt) {
        const li  = evt.currentTarget;
        const key = li.dataset.key;
        const val = li.dataset.value;

        this._selectedKey   = key;
        this._selectedValue = val;
        this.isOpen         = false;
        this.searchTerm     = '';

        /**
         * @event optionselect
         * Fired when user selects an option.
         * event.detail = { key: string, value: string }
         */
        this.dispatchEvent(new CustomEvent('optionselect', {
            detail:   { key, value: val },
            bubbles:  true,
            composed: true
        }));
    }

    handleOptionHover(evt) {
        this._hoveredIdx = parseInt(evt.currentTarget.dataset.index, 10);
    }

    /** Keyboard navigation: ArrowUp / ArrowDown / Enter */
    handleKeydown(evt) {
        if (!this.isOpen) return;
        const opts = this.filteredOptions;

        if (evt.key === 'ArrowDown') {
            evt.preventDefault();
            this._hoveredIdx = Math.min(this._hoveredIdx + 1, opts.length - 1);
        } else if (evt.key === 'ArrowUp') {
            evt.preventDefault();
            this._hoveredIdx = Math.max(this._hoveredIdx - 1, 0);
        } else if (evt.key === 'Enter' && this._hoveredIdx >= 0) {
            evt.preventDefault();
            const opt = opts[this._hoveredIdx];
            if (opt) {
                this._selectedKey   = opt.key;
                this._selectedValue = opt.value;
                this.isOpen         = false;
                this.searchTerm     = '';
                this.dispatchEvent(new CustomEvent('optionselect', {
                    detail:   { key: opt.key, value: opt.value },
                    bubbles:  true,
                    composed: true
                }));
            }
        }
    }
}