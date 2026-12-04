import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getDeviationsByOpportunityVertical from '@salesforce/apex/ManualDeviationSelectorController.getDeviationsByOpportunityVertical';
import insertDeviationConditions from '@salesforce/apex/ManualDeviationSelectorController.insertDeviationConditions';
import removeDeviationConditions from '@salesforce/apex/ManualDeviationSelectorController.removeDeviationConditions';
import updateDeviationRemarks from '@salesforce/apex/ManualDeviationSelectorController.updateDeviationRemarks';

/** Max characters allowed in the Remarks field */
const REMARKS_MAX_LENGTH = 1000;

/** Characters shown in the table cell before truncation */
const DISPLAY_TRUNCATE_LENGTH = 80;

const COLUMNS = [
    { label: 'Vertical',          fieldName: 'vertical',               type: 'text',    sortable: true, cellAttributes: { class: { fieldName: 'rowCss' } } },
    { label: 'Code',              fieldName: 'code',               type: 'text',    sortable: true, cellAttributes: { class: { fieldName: 'rowCss' } } },
    // descriptionDisplay is truncated; full text is set as native browser tooltip via cellAttributes.title
    { label: 'Description',       fieldName: 'descriptionDisplay', type: 'text',    cellAttributes: { title: { fieldName: 'description' }, class: { fieldName: 'rowCss' } } },
    // remarksDisplay is truncated; full text shown on hover. Not editable inline — use the row action to open the full modal editor
    { label: 'Remarks',           fieldName: 'remarksDisplay',     type: 'text',    cellAttributes: { title: { fieldName: 'remarksTooltip' }, class: { fieldName: 'rowCss' } } },
    { label: 'Credit Auth Level', fieldName: 'creditAuthLevel',    type: 'text',    wrapText: true, cellAttributes: { class: { fieldName: 'rowCss' } } },
    { label: 'Sales Auth Level',  fieldName: 'salesAuthLevel',     type: 'text',    wrapText: true, cellAttributes: { class: { fieldName: 'rowCss' } } },
    { label: 'Already Added',     fieldName: 'alreadyAdded',       type: 'boolean',                 cellAttributes: { class: { fieldName: 'rowCss' } } },
    // Row action to open the full remarks modal editor
    { type: 'action', typeAttributes: { rowActions: [{ label: 'Edit Remarks', name: 'edit_remarks', iconName: 'utility:edit' }] } }
];

export default class DeviationSelector extends LightningElement {

    @api recordId;

    @track deviations     = [];
    @track selectedRowIds = [];
    @track draftValues    = [];   // pending remarks for not-yet-added rows
    @track searchTerm     = '';
    @track isLoading      = false;
    @track hasError       = false;
    @track errorMessage   = '';

    // ── Remarks modal state ───────────────────────────────────────────────────
    @track showRemarksModal   = false;
    @track modalDevId         = null;
    @track modalDevName       = '';
    @track modalRemark        = '';
    @track modalIsAlreadyAdded = false;

    _wiredResult;
    columns = COLUMNS;

    // ─── Wire ────────────────────────────────────────────────────────────────

    @wire(getDeviationsByOpportunityVertical, { opportunityId: '$recordId' })
    wiredDeviations(result) {
        this._wiredResult = result;
        if (result.data) {
            this.hasError = false;
            this.deviations = result.data;
        } else if (result.error) {
            this.hasError = true;
            this.errorMessage = result.error.body?.message || 'Error loading deviations.';
        }
    }

    // ─── Computed ─────────────────────────────────────────────────────────────

    get filteredDeviations() {
        let result = [...this.deviations];

        // ── Text search (comma-separated terms, OR logic) ─────────────────────
        if (this.searchTerm) {
            const terms = this.searchTerm.toLowerCase().split(',')
                .map(t => t.trim())
                .filter(t => t.length > 0);
            if (terms.length > 0) {
                result = result.filter(d => {
                    const code = d.code        ? d.code.toLowerCase()        : '';
                    const name = d.name        ? d.name.toLowerCase()        : '';
                    const desc = d.description ? d.description.toLowerCase() : '';
                    return terms.some(term => code.includes(term) || name.includes(term) || desc.includes(term));
                });
            }
        }

        // ── Already-added rows float to the top ───────────────────────────────
        result.sort((a, b) => {
            if (a.alreadyAdded === b.alreadyAdded) return 0;
            return a.alreadyAdded ? -1 : 1;
        });

        // ── Build display fields for each row ─────────────────────────────────
        return result.map(d => {
            // For the remarks display, prefer any pending draft over the saved value
            const draft = this.draftValues.find(dv => dv.id === d.id);
            const currentRemarks = (draft && draft.remarks !== undefined) ? draft.remarks : (d.remarks || '');

            return {
                ...d,
                // Truncated display values — full text is shown on hover via cellAttributes.title
                descriptionDisplay : this._truncate(d.description, DISPLAY_TRUNCATE_LENGTH),
                remarksDisplay     : this._truncate(currentRemarks, DISPLAY_TRUNCATE_LENGTH),
                // Tooltip fields — set as native title attribute on each cell
                remarksTooltip     : currentRemarks || '(no remarks)',
                // Row highlight for already-added rows
                rowCss             : d.alreadyAdded ? 'row-already-added' : ''
            };
        });
    }

    get totalCount()    { return this.deviations.length; }
    get selectedCount() { return this.selectedRowIds.length; }

    // ── Remarks modal computed ─────────────────────────────────────────────────

    get modalCharCount()     { return (this.modalRemark || '').length; }
    get modalCharRemaining() { return REMARKS_MAX_LENGTH - this.modalCharCount; }
    get modalCharCountLabel(){ return `${this.modalCharCount} / ${REMARKS_MAX_LENGTH}`; }

    /** Turns the counter red when fewer than 100 chars remain */
    get modalCharCountClass() {
        return this.modalCharRemaining < 100
            ? 'mds-char-count mds-char-count--warning'
            : 'mds-char-count';
    }

    get modalTitle() {
        return `Edit Remarks — ${this.modalDevName}`;
    }

    // ── Split selected rows into add vs remove groups ─────────────────────────

    get _selectedDevs() {
        return this.deviations.filter(d => this.selectedRowIds.includes(d.id));
    }

    /** Ids of selected rows that are NOT yet added — will be inserted */
    get toAddIds() {
        return this._selectedDevs.filter(d => !d.alreadyAdded).map(d => d.id);
    }

    /** Ids of selected rows that ARE already added — will be removed */
    get toRemoveIds() {
        return this._selectedDevs.filter(d => d.alreadyAdded).map(d => d.id);
    }

    /** Show the single action button whenever anything is selected */
    get showActionButton() {
        return this.selectedRowIds.length > 0;
    }

    get isActionDisabled() {
        return this.selectedRowIds.length === 0 || this.isLoading;
    }

    /**
     * Smart label that reflects exactly what will happen:
     *  - pure add   → "Add 2 Deviation(s)"
     *  - pure remove → "Remove 2 Deviation(s)"
     *  - mixed       → "Add 1 + Remove 1"
     */
    get actionButtonLabel() {
        const addCount    = this.toAddIds.length;
        const removeCount = this.toRemoveIds.length;
        if (addCount > 0 && removeCount === 0) return `Add ${addCount} Deviation(s)`;
        if (removeCount > 0 && addCount === 0) return `Remove ${removeCount} Deviation(s)`;
        return `Add ${addCount} + Remove ${removeCount}`;
    }

    /**
     * Button colour:
     *  - pure add    → brand (blue)
     *  - pure remove → destructive (red)
     *  - mixed       → mixed (teal) to signal dual action
     */
    get actionButtonClass() {
        const addCount    = this.toAddIds.length;
        const removeCount = this.toRemoveIds.length;
        if (addCount > 0 && removeCount === 0) return 'mds-btn mds-btn--brand';
        if (removeCount > 0 && addCount === 0) return 'mds-btn mds-btn--destructive';
        return 'mds-btn mds-btn--mixed';
    }

    /**
     * Footer meta breakdown label:
     *  - nothing selected       → "0 selected"
     *  - pure add / pure remove → "N selected"
     *  - mixed                  → "N selected  ·  X to add  ·  Y to remove"
     */
    get selectionSummary() {
        const addCount    = this.toAddIds.length;
        const removeCount = this.toRemoveIds.length;
        if (addCount > 0 && removeCount > 0) {
            return `${this.selectedCount} selected  ·  ${addCount} to add  ·  ${removeCount} to remove`;
        }
        return `${this.selectedCount} selected`;
    }

    // ─── Handlers ─────────────────────────────────────────────────────────────

    handleSearch(event) {
        this.searchTerm = event.target.value;
    }

    handleRowSelection(event) {
        this.selectedRowIds = event.detail.selectedRows.map(row => row.id);
    }

    /**
     * Opens the remarks modal for the row whose "Edit Remarks" action was clicked.
     * Pre-populates with any pending draft value first, falling back to saved remarks.
     *
     * NOTE: We intentionally look up the remark from this.deviations (raw wire data)
     * rather than event.detail.row.remarks. The datatable row object comes from the
     * computed filteredDeviations getter which only carries remarksDisplay (truncated).
     * Reading directly from the source guarantees we get the full saved remark text.
     */
    handleRowAction(event) {
        const action = event.detail.action.name;
        if (action !== 'edit_remarks') return;

        const row = event.detail.row;

        // Look up the full remark from the raw wire data — not the datatable row —
        // to avoid any truncation or stale data from the computed display layer.
        const rawDev = this.deviations.find(d => d.id === row.id);
        const savedRemarks = rawDev ? (rawDev.remarks || '') : '';

        // Prefer any unsaved draft over the saved remark
        const draft = this.draftValues.find(dv => dv.id === row.id);
        const currentRemarks = (draft && draft.remarks !== undefined)
            ? draft.remarks
            : savedRemarks;

        this.modalDevId          = row.id;
        this.modalDevName        = `[${row.code}] ${row.name}`;
        this.modalRemark         = currentRemarks;
        this.modalIsAlreadyAdded = row.alreadyAdded;
        this.showRemarksModal    = true;
    }

    /** Tracks the remark value as the user edits.
     *  lightning-textarea fires onchange (on blur) with event.detail.value.
     *  We also read the DOM value directly at save time as a safety net. */
    handleModalRemarkChange(event) {
        const raw = event.detail.value || '';
        // Hard-enforce max length (lightning-textarea max-length is the primary guard,
        // but we also clamp here defensively)
        this.modalRemark = raw.length > REMARKS_MAX_LENGTH
            ? raw.slice(0, REMARKS_MAX_LENGTH)
            : raw;
    }

    /**
     * Saves the remark from the modal:
     *  - Already-added deviation → calls Apex directly, then refreshes wire
     *  - New (not-yet-added) deviation → stores in draftValues for inclusion
     *    when the user clicks "Add X Deviation(s)"
     *
     *  At save time we always read the current textarea value directly from the DOM.
     *  This guards against the case where the user edits the text and clicks Save
     *  before the onchange event fires (e.g. clicking Save without blurring first).
     */
    async handleModalSave() {
        if (!this.modalDevId) return;

        // ── Read current value directly from the DOM at save time ────────────
        // This is the single source of truth — it catches edits that happened
        // between the last onchange and the Save click.
        const textareaEl = this.template.querySelector('lightning-textarea');
        if (textareaEl) {
            const domValue = textareaEl.value || '';
            this.modalRemark = domValue.length > REMARKS_MAX_LENGTH
                ? domValue.slice(0, REMARKS_MAX_LENGTH)
                : domValue;
        }

        if (this.modalIsAlreadyAdded) {
            // ── Direct Apex save for already-added deviations ─────────────────
            this.isLoading = true;
            try {
                const payload = [{ devId: this.modalDevId, remarks: this.modalRemark }];
                const result  = await updateDeviationRemarks({
                    opportunityId : this.recordId,
                    remarksJSON   : JSON.stringify(payload)
                });

                const hasErrors = result.errors && result.errors.length > 0;
                this.dispatchEvent(new ShowToastEvent({
                    title  : hasErrors ? 'Warning' : 'Success',
                    message: result.message,
                    variant: hasErrors ? 'warning' : 'success'
                }));

                await refreshApex(this._wiredResult);
            } catch (error) {
                this.dispatchEvent(new ShowToastEvent({
                    title  : 'Error',
                    message: error.body?.message || 'Failed to update remark.',
                    variant: 'error'
                }));
            } finally {
                this.isLoading = false;
            }
        } else {
            // ── Store in draftValues for new deviations ───────────────────────
            const copy  = [...this.draftValues];
            const index = copy.findIndex(dv => dv.id === this.modalDevId);
            if (index !== -1) {
                copy[index] = { ...copy[index], remarks: this.modalRemark };
            } else {
                copy.push({ id: this.modalDevId, remarks: this.modalRemark });
            }
            this.draftValues = copy;
        }

        this._closeModal();
    }

    /** Discards any unsaved edits and closes the modal */
    handleModalCancel() {
        this._closeModal();
    }

    /**
     * Single handler for the unified action button.
     * Fires insert and remove in parallel when both groups are selected,
     * then does a single refreshApex and shows a combined toast.
     */
    async handleApplyChanges() {
        if (this.selectedRowIds.length === 0) return;
        this.isLoading = true;

        const addIds    = [...this.toAddIds];
        const removeIds = [...this.toRemoveIds];

        try {
            const promises = [];
            const messages = [];

            // ── Add new deviations ───────────────────────────────────────────
            if (addIds.length > 0) {
                const inputData = addIds.map(devId => {
                    const draft = this.draftValues.find(d => d.id === devId);
                    return { devId, remarks: draft ? draft.remarks : '' };
                });
                promises.push(
                    insertDeviationConditions({
                        opportunityId        : this.recordId,
                        selectedDeviationsJSON: JSON.stringify(inputData)
                    }).then(r => { messages.push(r.message); return r; })
                );
            }

            // ── Remove already-added deviations ──────────────────────────────
            if (removeIds.length > 0) {
                promises.push(
                    removeDeviationConditions({
                        opportunityId      : this.recordId,
                        selectedDeviationIds: removeIds
                    }).then(r => { messages.push(r.message); return r; })
                );
            }

            // ── Run both in parallel, wait for all ───────────────────────────
            const results   = await Promise.all(promises);
            const hasErrors = results.some(r => r.errors && r.errors.length > 0);

            this.selectedRowIds = [];
            this.draftValues    = [];

            this.dispatchEvent(new ShowToastEvent({
                title  : hasErrors ? 'Warning' : 'Success',
                message: messages.join(' '),
                variant: hasErrors ? 'warning' : 'success'
            }));

            await refreshApex(this._wiredResult);

        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title  : 'Error',
                message: error.body?.message || 'Failed to apply changes.',
                variant: 'error'
            }));
        } finally {
            this.isLoading = false;
        }
    }

    // ─── Private helpers ──────────────────────────────────────────────────────

    /** Truncates text to maxLen chars and appends an ellipsis if needed */
    _truncate(text, maxLen) {
        if (!text) return '';
        return text.length > maxLen ? text.slice(0, maxLen) + '…' : text;
    }

    _closeModal() {
        this.showRemarksModal  = false;
        this.modalDevId        = null;
        this.modalDevName      = '';
        this.modalRemark       = '';
        this.modalIsAlreadyAdded = false;
    }
}