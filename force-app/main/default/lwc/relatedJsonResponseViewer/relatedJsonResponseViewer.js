import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import LOAN_FIELD         from '@salesforce/schema/Applicant__c.Loan__c';
import APPLICANT_ID_FIELD from '@salesforce/schema/Applicant__c.Applicant_Id__c';
import getApplicantDocumentVersions      from '@salesforce/apex/DynamicJsonDisplayController.getApplicantDocumentVersions';
import parseConfiguredFieldsFromMetadata from '@salesforce/apex/DynamicJsonDisplayController.parseConfiguredFieldsFromMetadata';

/**
 * Displays API response versions for the current Applicant__c record.
 *
 * - Wires Loan__c and Applicant_Id__c from the Applicant record automatically.
 * - Derives the file name from settingName (underscores → spaces).
 * - card mode : accordion — one collapsible section per version.
 * - table mode: comparison table — rows = fields, columns = versions.
 */
export default class RelatedJsonResponseViewer extends LightningElement {

    // Public API

    @api recordId;

    @api
    get settingName() { return this._settingName; }
    set settingName(value) { this._settingName = value; this._load(); }

    @api
    get responseCount() { return this._responseCount; }
    set responseCount(value) { this._responseCount = value; this._load(); }

    @api
    get mode() { return this._mode; }
    set mode(value) { this._mode = value; this._load(); }

    @api cardTitle;
    @api showEmptyValues = false;
    @api displayColumns  = '1';

    // Reactive state

    /**
     * card mode  : [{key, name, sectionLabel, rows:[{label,value,isTable,...}]}]
     * table mode : same, but tableHeaders/tableRows are also built from rows
     */
    @track versions     = [];
    @track tableHeaders = [];
    @track tableRows    = [];

    errorMessage;
    isLoading  = false;
    _hasLoaded = false;

    // Private state

    _settingName;
    _responseCount = '2';
    _mode          = 'card';
    _loanId;
    _applicantExtId;
    _loadRequestId = 0;

    // Wire

    @wire(getRecord, { recordId: '$recordId', fields: [LOAN_FIELD, APPLICANT_ID_FIELD] })
    wiredApplicant({ data, error }) {
        if (data) {
            this._loanId         = getFieldValue(data, LOAN_FIELD);
            this._applicantExtId = getFieldValue(data, APPLICANT_ID_FIELD);
            this._load();
        } else if (error) {
            this.errorMessage = 'Could not load applicant record. Please refresh the page.';
            this.isLoading    = false;
        }
    }

    // Lifecycle

    connectedCallback() { this._load(); }

    @api refresh() { this._load(); }

    // Computed getters

    /** File title derived from settingName: "KYC_Verification" → "KYC Verification". */
    get _fileName() {
        return this._settingName ? this._settingName.replace(/_/g, ' ') : null;
    }

    get computedCardTitle() {
        return this.cardTitle || this._fileName || 'Document Viewer';
    }

    get isCardMode()  { return (this._mode || 'card') !== 'table'; }
    get isTableMode() { return (this._mode || 'card') === 'table'; }

    get hasVersions()  { return this.versions.length > 0; }
    get hasTableData() { return this.tableRows.length > 0; }
    get hasError()     { return !!this.errorMessage; }

    get isMissingConfiguration() {
        return !this._loanId || !this._applicantExtId || !this._settingName;
    }

    get missingConfigurationMessage() {
        if (!this._settingName)    return 'Setting Name is required. Configure it in App Builder.';
        if (!this._loanId)         return 'Loan Application not found on this Applicant record.';
        if (!this._applicantExtId) return 'Applicant Id field is blank on this record.';
        return 'Required configuration is missing.';
    }

    get hasNoData() {
        return this._hasLoaded && !this.isLoading && !this.hasError
            && !this.isMissingConfiguration
            && (this.isCardMode ? !this.hasVersions : !this.hasTableData);
    }

    /** First section open by default when accordion renders. */
    get defaultOpenSections() {
        return this.versions.length > 0 ? [this.versions[0].name] : [];
    }

    /** Row class for accordion field grid — respects displayColumns. */
    get fieldRowClass() {
        const base = 'slds-form-element slds-form-element_readonly slds-col slds-size_1-of-1';
        return String(this.displayColumns) === '2'
            ? `${base} slds-large-size_1-of-2`
            : base;
    }

    // Data loading

    _load() {
        if (!this._loanId || !this._applicantExtId || !this._settingName) {
            this.versions     = [];
            this.tableHeaders = [];
            this.tableRows    = [];
            this.errorMessage = undefined;
            return;
        }
        const maxCount = Math.max(1, parseInt(this._responseCount, 10) || 2);

        const requestId = ++this._loadRequestId;

        this.isLoading    = true;
        this.errorMessage = undefined;
        this.versions     = [];
        this.tableHeaders = [];
        this.tableRows    = [];
        this._hasLoaded   = false;

        getApplicantDocumentVersions({
            loanApplicationId:   this._loanId,
            applicantExternalId: this._applicantExtId,
            fileName:            this._fileName,
            maxCount
        })
        .then((result) => {
            if (requestId !== this._loadRequestId) return;

            const data        = JSON.parse(result || '{}');
            const rawVersions = Array.isArray(data.versions) ? data.versions : [];

            if (!rawVersions.length) {
                this._hasLoaded = true;
                return;
            }

            // Parse every version's detail JSON through the metadata config in parallel.
            const parsePromises = rawVersions.map((v) =>
                parseConfiguredFieldsFromMetadata({
                    jsonBody:   v.detailJson,
                    configName: this._settingName
                }).then((rows) => ({
                    createdDate: v.createdDate,
                    source: v.source, //MT-18881-AML
                    rows: (rows || []).filter((r) => this.showEmptyValues || r.value || r.isTable)
                }))
            );

            return Promise.all(parsePromises).then((results) => {
                if (requestId !== this._loadRequestId) return;

                // Versions used by accordion (card mode) — also available for table mode.
                this.versions = results.map((r, i) => ({
                    key:          `ver_${i}`,
                    name:         `ver_${i}`,
                    //MT-18881-AML                                
                    // sectionLabel: i === 0
                    //     ? `Latest  ·  ${this._formatDate(r.createdDate)}`
                    //     : `Previous ${i}  ·  ${this._formatDate(r.createdDate)}`,
                    sectionLabel: this._formatVersionLabel(
                        i, r.createdDate
                    ), 
                    //MT-18881-AML
                    rows: r.rows.map((row) => ({
                        ...row,
                        rowKey: `${i}_${row.label || row.path || String(Math.random())}`
                    }))
                }));

                // Build comparison table for table mode.
                if (this.isTableMode) {
                    this.tableHeaders = results.map((r, i) => ({
                        key:   `h_${i}`,
                        //MT-18881-AML
                        // label: i === 0
                        //     ? `Latest (${this._formatDate(r.createdDate)})`
                        //     : `Previous ${i} (${this._formatDate(r.createdDate)})`
                        label: this._formatVersionLabel(
                            i, r.createdDate, true
                        )
                        //MT-18881-AML
                    }));

                    const labels = (results[0]?.rows || []).map((r) => r.label);
                    this.tableRows = labels
                        .map((label) => {
                            const values = results.map((r, vi) => {
                                const match = (r.rows || []).find((x) => x.label === label);
                                return { key: `c_${vi}`, value: match?.value ?? '—' };
                            });
                            return { key: label, label, values };
                        })
                        .filter((r) =>
                            this.showEmptyValues || r.values.some((v) => v.value && v.value !== '—')
                        );
                }

                this._hasLoaded = true;
            });
        })
        .catch((error) => {
            if (requestId !== this._loadRequestId) return;
            this.versions     = [];
            this.tableHeaders = [];
            this.tableRows    = [];
            this.errorMessage = error?.body?.message || error?.message || 'Unable to load data.';
            this._hasLoaded   = true;
        })
        .finally(() => {
            if (requestId === this._loadRequestId) this.isLoading = false;
        });
    }

    // Helpers
    //MT-18881-AML
    _formatVersionLabel(index, createdDate, comparison = false) {
        const prefix = index === 0 ? 'Latest' : `Previous ${index}`;
        const detail = this._formatDate(createdDate);

        return comparison
            ? `${prefix} (${detail})`
            : `${prefix}  ·  ${detail}`;
    }
    //MT-18881-AML

    _formatDate(isoString) {
        if (!isoString) return '—';
        try {
            return new Date(isoString).toLocaleString('en-IN', {
                day: '2-digit', month: 'short', year: 'numeric',
                hour: '2-digit', minute: '2-digit'
            });
        } catch (e) { return isoString; }
    }
}