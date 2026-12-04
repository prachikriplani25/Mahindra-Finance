import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue }           from 'lightning/uiRecordApi';
import { CurrentPageReference }               from 'lightning/navigation';
/* Using direct fields — cross-object fields don't work in community context. */
import DOC_NAME          from '@salesforce/schema/Document_Checklist__c.Document_Name__c';
import APPLICANT_NAME    from '@salesforce/schema/Document_Checklist__c.Applicant__r.Name';
import LOAN_ID           from '@salesforce/schema/Document_Checklist__c.Loan__c';
import LOAN_NAME         from '@salesforce/schema/Document_Checklist__c.Loan__r.Name';

import getDocChecklistViewerConfig        from '@salesforce/apex/DynamicJsonDisplayController.getDocChecklistViewerConfig';
import getJsonFileVersions                from '@salesforce/apex/DynamicJsonDisplayController.getJsonFileVersions';
import getDocChecklistApplicantVersions   from '@salesforce/apex/DynamicJsonDisplayController.getDocChecklistApplicantVersions';
import parseFieldsByDocChecklistConfig    from '@salesforce/apex/DynamicJsonDisplayController.parseFieldsByDocChecklistConfig';
import checkUserAuthorization             from '@salesforce/apex/DynamicJsonDisplayController.checkUserAuthorization';

const GROUP_ICONS = {
    request  : 'utility:upload',
    response : 'utility:download',
    default  : 'utility:rows'
};

/* Shows verification response data for a Document Checklist record.
   Config is loaded from Document_Checklist_Viewer_Config__mdt by Document Master name. */
export default class DocChecklistResponseViewer extends LightningElement {

    @api recordId;
    /* Default true so empty fields are always visible unless explicitly turned off via the page property. */
    _showEmptyValues = true;
    @api get showEmptyValues() { return this._showEmptyValues; }
    set showEmptyValues(value)  { this._showEmptyValues = value; }

    /* Set by genericURLAddressableComponent when opened via new tab. */
    @api get genericParameter() {
        return this._genericParameter;
    }
    set genericParameter(value) {
        this._genericParameter = value;
        if (value && value.c__recordId) {
            this.recordId       = value.c__recordId;
            this._showBackLinks = true;
        }
    }

    connectedCallback() {
        /* Stop the spinner after 2s if recordId never arrives (e.g. Experience Builder preview). */
        setTimeout(() => {
            if (this._initializing) this._initializing = false;
        }, 2000);
    }

    /* Gets recordId from the page reference — community pages use attributes, URL-addressable use c__recordId state. */
    @wire(CurrentPageReference)
    _handlePageRef(pageRef) {
        if (!pageRef) return;

        if (pageRef.attributes?.recordId && !this.recordId) {
            this.recordId = pageRef.attributes.recordId;
        }

        if (pageRef.state?.c__recordId && !this.recordId) {
            this.recordId       = pageRef.state.c__recordId;
            this._showBackLinks = true;
        }
    }

    @track versions     = [];
    @track tableHeaders = [];
    @track tableRows    = [];

    errorMessage;
    isLoading      = false;
    _hasLoaded     = false;
    _initializing  = true;   // true until the record wire returns
    _showBackLinks = false;  // true when opened in a new tab or quick action
    _isAuthorized  = null;   // null = checking, true = allowed, false = denied

    /* Profile-based access check. */
    @wire(checkUserAuthorization)
    _handleAuthCheck({ data, error }) {
        if (data !== undefined) {
            this._isAuthorized = data;
        } else if (error) {
            this._isAuthorized = false;
            console.error('[auth] checkUserAuthorization error:', JSON.stringify(error));
        }
    }

    _documentMasterName;
    _applicantName;
    _loanId;
    _loanName;
    _config;
    _loadRequestId = 0;

    @wire(getRecord, { recordId: '$recordId', fields: [DOC_NAME, APPLICANT_NAME, LOAN_ID, LOAN_NAME] })
    wiredRecord({ data, error }) {
        if (data) {
            this._applicantName      = getFieldValue(data, APPLICANT_NAME);
            this._loanId             = getFieldValue(data, LOAN_ID);
            this._loanName           = getFieldValue(data, LOAN_NAME);
            this._documentMasterName = getFieldValue(data, DOC_NAME) || null;
            this._initializing       = false;
            this._fetchConfig();
        } else if (error) {
            console.error('[record] wiredRecord error:', JSON.stringify(error));
            this._initializing = false;
            this.errorMessage  = 'Could not load the Document Checklist record. Please refresh.';
            this.isLoading     = false;
        }
    }

    @api refresh() { this._fetchConfig(); }

    get computedCardTitle() {
        if (this._config?.cardTitle) return this._config.cardTitle;
        if (this._config?.fileName)  return this._config.fileName;
        return 'Document Viewer';
    }

    get headerApplicantName() { return this._applicantName || null; }

    get loanRecordUrl() {
        return (this._showBackLinks && this._loanId)
            ? `/${this._loanId}/view`
            : null;
    }
    get loanName() { return this._loanName || 'Loan Application'; }

    get isTableMode() { return (this._config?.displayMode || 'table') !== 'card'; }
    get isCardMode()  { return (this._config?.displayMode || 'table') === 'card'; }

    get showTableMode() { return this.isAuthorized && !this.hasNoRecordId && this.isTableMode && !this.hasError && !this.isMissingConfiguration; }
    get showCardMode()  { return this.isAuthorized && !this.hasNoRecordId && this.isCardMode  && !this.hasError && !this.isMissingConfiguration; }

    get showSpinner() { return (this._isAuthorized === null || this._initializing || this.isLoading) && !!this.recordId; }

    get hasNoRecordId() { return !this._initializing && !this.recordId; }

    get isAuthorized()    { return this._isAuthorized === true; }
    get isNotAuthorized() { return this._isAuthorized === false && !this.hasNoRecordId; }

    get hasVersions()  { return this.versions.length > 0; }
    get hasTableData() { return this.tableRows.length > 0; }
    get hasError()     { return !!this.errorMessage; }
    get hasVersionCount() { return this.tableHeaders.length > 0; }

    get versionCountLabel() {
        const n = this.tableHeaders.length;
        return n === 1 ? '1 Response' : `${n} Responses`;
    }

    get isMissingConfiguration() {
        return !this.hasNoRecordId && !this._initializing && !this.isLoading && !this.hasError
            && (!this._documentMasterName || !this._config);
    }

    get missingConfigurationMessage() {
        if (!this._documentMasterName) {
            return 'No Document Master is linked to this record.';
        }
        if (!this._config) {
            return `No active viewer configuration found for "${this._documentMasterName}". Contact your administrator to set up a Document_Checklist_Viewer_Config__mdt record.`;
        }
        return 'Required configuration is missing.';
    }

    get hasNoData() {
        return this._hasLoaded && !this.isLoading && !this.hasError
            && !this.isMissingConfiguration
            && (this.isCardMode ? !this.hasVersions : !this.hasTableData);
    }

    get noDataMessage() {
        if (this._config?.useApplicantFilter) {
            return 'No verification data found for this applicant on the linked Loan Application.';
        }
        return 'No verification data found for this document.';
    }

    get noDataHint() {
        if (this._config?.useApplicantFilter) {
            return 'Check that a verification file has been uploaded to the Loan Application and the Document Checklist is linked to an Applicant.';
        }
        return 'Check that a verification file has been uploaded and linked to this record.';
    }

    get defaultOpenSections() {
        return this.versions.length > 0 ? [this.versions[0].name] : [];
    }

    get fieldRowClass() {
        const base = 'slds-form-element slds-form-element_readonly slds-col slds-size_1-of-1';
        return (this._config?.displayColumns || 1) === 2
            ? `${base} slds-large-size_1-of-2`
            : base;
    }

    get totalColumnsSpan() {
        return 1 + this.tableHeaders.length;
    }

    /* Flattens tableRows, inserting a group header row whenever the group changes. */
    get groupedTableRows() {
        if (!this.tableRows.length) return [];

        const hasGroups = this.tableRows.some((r) => r.displayGroup);
        const result    = [];
        let lastGroup   = undefined;

        for (const row of this.tableRows) {
            const g = row.displayGroup || '';

            if (hasGroups && g !== lastGroup) {
                lastGroup = g;
                if (g) {
                    result.push({
                        key:           `grp_${g}`,
                        isGroupHeader: true,
                        label:         g,
                        iconName:      GROUP_ICONS[g.toLowerCase()] || GROUP_ICONS.default,
                        rowClass:      'group-header-row',
                        values:        []
                    });
                }
            }

            result.push({ ...row, isGroupHeader: false, rowClass: 'data-row' });
        }

        return result;
    }

    /* ── Config / data loading ── */

    _fetchConfig() {
        if (!this._documentMasterName) {
            this._config = null;
            this._reset();
            return;
        }

        this.isLoading    = true;
        this.errorMessage = undefined;

        getDocChecklistViewerConfig({ documentMasterName: this._documentMasterName })
            .then((result) => {
                this._config = result ? JSON.parse(result) : null;
                this._load();
            })
            .catch((err) => {
                console.error('[config] fetch error:', JSON.stringify(err));
                this._config = null;
                this.errorMessage = 'Could not load viewer configuration. Please contact your administrator.';
                this.isLoading    = false;
            });
    }

    _load() {
        if (!this._config?.fileName || !this._config?.configDeveloperName) {
            this._reset();
            return;
        }

        const requestId = ++this._loadRequestId;
        this.isLoading    = true;
        this.errorMessage = undefined;
        this._resetData();
        this._hasLoaded   = false;

        const useApplicantFilter = this._config.useApplicantFilter === true;
        const maxCount           = this._config.maxResponses || 3;

        const fetchPromise = useApplicantFilter
            ? this._fetchByApplicant(maxCount)
            : this._fetchByRecord(maxCount);

        fetchPromise
            .then((versionEntries) => {
                if (requestId !== this._loadRequestId) return;
                if (!versionEntries.length) {
                    this._hasLoaded = true;
                    return;
                }
                return this._parseAndBuild(requestId, versionEntries);
            })
            .catch((error) => {
                console.error('[load] fetch error:', JSON.stringify(error));
                if (requestId !== this._loadRequestId) return;
                this._resetData();
                this.errorMessage = error?.body?.message || error?.message || 'Unable to load verification data.';
                this._hasLoaded   = true;
            })
            .finally(() => {
                if (requestId === this._loadRequestId) {
                    this.isLoading = false;
                }
            });
    }

    /* Fetches versions for the applicant on the linked Loan Application. */
    _fetchByApplicant(maxCount) {
        return getDocChecklistApplicantVersions({
            checklistId: this.recordId,
            fileName:    this._config.fileName,
            maxCount
        }).then((result) => {
            const data = JSON.parse(result || '{}');
            return (data.versions || []).map((v) => ({ jsonBody: v.detailJson, createdDate: v.createdDate }));
        });
    }

    /* Fetches versions linked directly to this record (e.g. AML, no applicant filter). */
    _fetchByRecord(maxCount) {
        return getJsonFileVersions({ recordId: this.recordId, fileName: this._config.fileName })
            .then((result) => {
                const data = JSON.parse(result || '{}');
                return (data.versions || []).slice(0, maxCount).map((v) => ({ jsonBody: v.body, createdDate: v.createdDate }));
            });
    }

    /* Parses all versions and builds tableHeaders + tableRows for comparison view.
       Uses allSettled so one bad entry doesn't break the rest. */
    _parseAndBuild(requestId, versionEntries) {
        const validEntries = versionEntries.filter((v) => !!v.jsonBody);

        if (!validEntries.length) {
            this._hasLoaded = true;
            this.isLoading  = false;
            return Promise.resolve();
        }

        const parsePromises = validEntries.map((v) =>
            parseFieldsByDocChecklistConfig({
                jsonBody:            v.jsonBody,
                configDeveloperName: this._config.configDeveloperName
            })
            .then((rows) => ({
                status:      'ok',
                createdDate: v.createdDate,
                rows:        (rows || []).filter((r) => this.showEmptyValues || r.value || r.isTable)
            }))
            .catch(() => ({ status: 'error', createdDate: v.createdDate, rows: [] }))
        );

        return Promise.all(parsePromises).then((settled) => {
            const results = settled.filter((r) => r.status === 'ok' && r.rows.length > 0);
            if (requestId !== this._loadRequestId) return;

            if (!results.length) {
                this._hasLoaded = true;
                return;
            }

            // --- 1. UPDATE CARD MODE ---
            this.versions = results.map((r, i) => ({
                key:          `ver_${i}`,
                name:         `ver_${i}`,
                sectionLabel: i === 0
                    ? `Latest  ·  ${this._formatDate(r.createdDate)}`
                    : `Previous ${i}  ·  ${this._formatDate(r.createdDate)}`,
                rows: r.rows.map((row) => {
                    const hasTableData = row.isTable === true && this._hasRealTableData(row.tableRows);
                    const isConfiguredAsTable = row.type === 'table' || row.isTable === true;
                    
                    let val = row.value ?? '—';
                    
                    // IF IT IS AN EMPTY TABLE, FORCE IT TO BE COMPLETELY BLANK
                    if (isConfiguredAsTable && !hasTableData) {
                        val = ''; 
                    }

                    return {
                        ...row,
                        isTable: hasTableData,
                        value:   val,
                        rowKey:  `${i}_${row.label || row.path || String(Math.random())}`
                    };
                })
            }));

            this.tableHeaders = results.map((r, i) => ({
                key:      `h_${i}`,
                title:    i === 0 ? 'Latest' : `Previous ${i}`,
                subtitle: this._formatDate(r.createdDate),
                thClass:  i === 0 ? 'th-version th-version_latest' : 'th-version',
                isLatest: i === 0
            }));
            const refRows = results[0]?.rows || [];
            this.tableRows = refRows
                .map((refRow) => {
                    // Check if the Master Row is configured as a table in Metadata
                    const isConfiguredAsTable = refRow.type === 'table' || refRow.isTable === true;

                    const values = results.map((r, vi) => {
                        const match = (r.rows || []).find((x) => x.label === refRow.label);
                        
                        const tableRows = match?.tableRows || [];
                        const hasTableData = match?.isTable === true && this._hasRealTableData(tableRows);
                        
                        let val = match?.value ?? '—';
                        
                        // IF IT IS AN EMPTY TABLE, FORCE IT TO BE COMPLETELY BLANK (Removes the dash)
                        if (isConfiguredAsTable && !hasTableData) {
                            val = ''; 
                        }
                        
                        return {
                            key:          `c_${vi}`,
                            value:        val,
                            isTable:      hasTableData, 
                            tableRows:    tableRows,
                            tableColumns: match?.tableColumns || [],
                            tdClass:      vi === 0 ? 'td-latest' : '',
                            valueClass:   (!val || val === '—') ? 'value-empty' : 'value-text'
                        };
                    });
                    
                    return {
                        key:          refRow.label,
                        label:        refRow.label,
                        displayGroup: refRow.displayGroup || '',
                        values
                    };
                })
                .filter((r) =>
                    this.showEmptyValues || r.values.some((v) => (v.value && v.value !== '—') || v.isTable)
                );

            this._hasLoaded = true;
        });
    }

    /* ── Helpers ── */
    _hasRealTableData(tableRows) {
        if (!Array.isArray(tableRows) || tableRows.length === 0) return false;
        
        return tableRows.some(row => {
            return Object.keys(row).some(key => {
                if (key === 'id') return false; // Ignore the internal row ID
                
                const val = row[key] != null ? String(row[key]).trim() : '';
                return val !== '' && val !== '—' && val !== '{}' && val !== '[]' && val !== 'null';
            });
        });
    }
    _reset() {
        this._resetData();
        this.errorMessage = undefined;
        this._hasLoaded   = false;
        this.isLoading    = false;
    }

    _resetData() {
        this.versions     = [];
        this.tableHeaders = [];
        this.tableRows    = [];
    }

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