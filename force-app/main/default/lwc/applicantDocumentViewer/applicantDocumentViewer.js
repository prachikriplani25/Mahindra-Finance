import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import LOAN_FIELD         from '@salesforce/schema/Applicant__c.Loan__c';
import APPLICANT_ID_FIELD from '@salesforce/schema/Applicant__c.Applicant_Id__c';
import getApplicantDocumentVersions from '@salesforce/apex/RelatedJsonResponseViewerController.getApplicantDocumentVersions';

/**
 * Standalone component for the Applicant__c record page.
 *
 * Wires the Applicant record to get:
 *   - Loan__c            → Loan Application Id (files are stored there)
 *   - Applicant_Id__c    → external applicant ID used to filter JSON entries
 *
 * Then fetches matching file versions from the Loan Application and renders each
 * version as a c-dynamic-json-viewer card placed side-by-side.
 *
 * All settings are configurable in App Builder — fully independent of apiDocumentViewer.
 */
export default class ApplicantDocumentViewer extends LightningElement {

    // ─── Public API (all configurable in App Builder) ─────────────────────────

    /** Auto-injected on the Applicant__c record page. */
    @api recordId;

    /** Title of the Salesforce File to load. e.g. "AML" or "KYC Verification". */
    @api
    get fileName() { return this._fileName; }
    set fileName(value) { this._fileName = value; this._load(); }

    /** Dynamic_JSON_Display_Field__mdt Config_Name__c used by c-dynamic-json-viewer. e.g. "AML". */
    @api settingName;

    /** Optional card header. Defaults to File Name when blank. */
    @api cardTitle;

    /**
     * Maximum number of response versions to display side-by-side.
     * Configured as a string in App Builder (e.g. "2").
     */
    @api responseCount = '2';

    /** When true, fields with empty values are also rendered. */
    @api showEmptyValues = false;

    /** Number of label/value columns inside each card — "1" or "2". */
    @api displayColumns = '1';

    // ─── Reactive state ───────────────────────────────────────────────────────

    @track versions = [];
    errorMessage;
    isLoading = false;
    _hasLoaded = false;

    // ─── Private ──────────────────────────────────────────────────────────────

    _fileName;
    _loanApplicationId;
    _applicantExternalId;
    _loadRequestId = 0;

    // ─── Wire: read Loan Application ID and Applicant External ID from the record ──

    @wire(getRecord, { recordId: '$recordId', fields: [LOAN_FIELD, APPLICANT_ID_FIELD] })
    wiredApplicant({ data, error }) {
        if (data) {
            this._loanApplicationId  = getFieldValue(data, LOAN_FIELD);
            this._applicantExternalId = getFieldValue(data, APPLICANT_ID_FIELD);
            this._load();
        } else if (error) {
            this.errorMessage = 'Could not load applicant details. Please refresh the page.';
            this.isLoading = false;
        }
    }

    // ─── Lifecycle ────────────────────────────────────────────────────────────

    connectedCallback() {
        this._load();
    }

    // ─── Computed getters ────────────────────────────────────────────────────

    get computedCardTitle() {
        return this.cardTitle || this._fileName || 'Document Verification';
    }

    get hasVersions()   { return this.versions && this.versions.length > 0; }
    get hasError()      { return !!this.errorMessage; }

    get isMissingConfig() {
        return !this._loanApplicationId || !this._applicantExternalId || !this._fileName;
    }

    get hasNoData() {
        return this._hasLoaded && !this.isLoading && !this.hasError
            && !this.hasVersions && !this.isMissingConfig;
    }

    // ─── Data loading ─────────────────────────────────────────────────────────

    _load() {
        // Wait until all three values are resolved before calling Apex.
        if (!this._loanApplicationId || !this._applicantExternalId || !this._fileName) return;

        const maxCount  = parseInt(this.responseCount, 10) || 2;
        const requestId = ++this._loadRequestId;

        this.isLoading    = true;
        this.errorMessage = undefined;
        this.versions     = [];
        this._hasLoaded   = false;

        getApplicantDocumentVersions({
            loanApplicationId:    this._loanApplicationId,
            applicantExternalId:  this._applicantExternalId,
            fileName:             this._fileName,
            maxCount
        })
        .then((result) => {
            if (requestId !== this._loadRequestId) return;
            const data = JSON.parse(result || '{}');
            const rawVersions = Array.isArray(data.versions) ? data.versions : [];

            this.versions = rawVersions.map((v, i) => ({
                key:        `ver_${i}`,
                cardTitle:  i === 0 ? 'Latest' : `Previous ${i}`,
                displayDate: this._formatDate(v.createdDate),
                detailJson: v.detailJson
            }));
            this._hasLoaded = true;
        })
        .catch((err) => {
            if (requestId !== this._loadRequestId) return;
            this.versions     = [];
            this.errorMessage = err?.body?.message || err?.message || 'Failed to load verification data.';
            this._hasLoaded   = true;
        })
        .finally(() => {
            if (requestId === this._loadRequestId) this.isLoading = false;
        });
    }

    // ─── Private helpers ─────────────────────────────────────────────────────

    _formatDate(isoString) {
        if (!isoString) return '—';
        try {
            return new Date(isoString).toLocaleString('en-IN', {
                day: '2-digit', month: 'short', year: 'numeric',
                hour: '2-digit', minute: '2-digit'
            });
        } catch { return isoString; }
    }
}