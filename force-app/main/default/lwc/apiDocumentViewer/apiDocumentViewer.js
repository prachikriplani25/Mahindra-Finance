import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { loadStyle } from 'lightning/platformResourceLoader';
import modal from '@salesforce/resourceUrl/BureauSummaryCss';
import APPLICATION_ID from '@salesforce/schema/Opportunity.Application_Id__c';
import getJsonFileVersions from '@salesforce/apex/DynamicJsonDisplayController.getJsonFileVersions';
import getApplicantsForRecord from '@salesforce/apex/DynamicJsonDisplayController.getApplicantsForRecord';
import getComponentSettings from '@salesforce/apex/DynamicJsonDisplayController.getComponentSettings';
import parseConfiguredFieldsFromMetadata from '@salesforce/apex/DynamicJsonDisplayController.parseConfiguredFieldsFromMetadata';

// Shows API verification files per applicant with a side-by-side comparison table.
// Document types are driven by App_Constants__mdt — no page-level config needed for quick actions.
export default class ApiDocumentViewer extends LightningElement {

    // ─── Public API ──────────────────────────────────────────────────────────

    // Optional card title; auto-generated from document type names when blank.
    @api cardTitle;

    // Comma-separated document file names (e.g. "AML,KYC Verification").
    // Falls back to App_Constants__mdt.API_Document_File_Names when not set.
    @api
    get fileNames() { return this._fileNames; }
    set fileNames(value) { this._fileNames = value; this.loadAllFiles(); }

    // Injected automatically by the platform on record pages and quick actions.
    @api
    get recordId() { return this._recordId; }
    set recordId(value) { this._recordId = value; this.loadAllFiles(); }

    // ── Backward-compat stubs — kept so existing record page layouts do not break ──

    /** @deprecated Use fileNames instead. */
    @api
    get fileName() { return this._fileName; }
    set fileName(value) { this._fileName = value; this.loadAllFiles(); }

    /** @deprecated Config name overrides are now auto-derived from the document type name. */
    @api configNameOverrides;
    @api configNameOverride;

    /** @deprecated Not used in table-view mode. */
    @api showEmptyValues = false;
    @api displayColumns = '2';

    // ─── Reactive state ───────────────────────────────────────────────────────

    @track applicantTabs = [];
    errorMessage;
    isLoading = false;

    // ─── Private fields ───────────────────────────────────────────────────────

    _recordId;
    _fileNames;
    _fileName;
    _metaFileNames = null;     // loaded from App_Constants__mdt when @api fileNames is blank
    _settingsLoading = false;  // guard against concurrent settings requests
    _loadRequestId = 0;        // stale responses are dropped when this increments
    _applicationId;

    // Fetches the Loan Application's Application_Id__c to display as a header link.
    @wire(getRecord, { recordId: '$recordId', fields: [APPLICATION_ID] })
    wiredRecord({ data }) {
        if (data) {
            this._applicationId = getFieldValue(data, APPLICATION_ID);
        }
    }

    // ─── Lifecycle ────────────────────────────────────────────────────────────

    connectedCallback() {
        loadStyle(this, modal);
        this.loadAllFiles();
    }

    // Required no-op hook for lightning__RecordAction screen actions.
    @api invoke() {}

    // Clears cached settings and reloads. Can be called by a parent component.
    @api
    refresh() {
        this._metaFileNames = null;
        this._settingsLoading = false;
        this.loadAllFiles();
    }

    // ─── Computed getters ────────────────────────────────────────────────────

    get hasApplicants()   { return this.applicantTabs && this.applicantTabs.length > 0; }
    get hasError()        { return !!this.errorMessage; }
    get isMissingConfig() { return !this._recordId; }

    get hasNoApplicants() {
        return !this.isLoading && !this.hasError && !this.hasApplicants && !this.isMissingConfig;
    }

    get activeTab() {
        return this.applicantTabs.length > 0 ? this.applicantTabs[0].key : '';
    }

    // Card title from @api prop, or joined file names, or a sensible default.
    get computedCardTitle() {
        if (this.cardTitle) return this.cardTitle;
        const rawNames = this._fileNames || this._fileName || this._metaFileNames || '';
        const names = rawNames.split(',').map((n) => n.trim()).filter(Boolean);
        return names.length > 0 ? names.join(' / ') : 'Document Verification';
    }

    // Application_Id__c value displayed as a hyperlink in the card header.
    get applicationId()  { return this._applicationId; }
    get recordPageUrl()  { return this._recordId ? '/' + this._recordId : null; }
    get applicationLabel() { return this._applicationId ? 'Loan Application - ' + this._applicationId : null; }

    // ─── Data loading ─────────────────────────────────────────────────────────

    // Fetches file versions and applicants in parallel, then builds applicantTabs.
    // If file names are not yet known, first loads them from metadata and retries.
    loadAllFiles() {
        if (!this._recordId) return;

        const rawNames = this._fileNames || this._fileName || this._metaFileNames || '';

        if (!rawNames) {
            if (this._settingsLoading) return;
            this._settingsLoading = true;
            this.isLoading = true;
            getComponentSettings()
                .then((result) => {
                    const settings = JSON.parse(result || '{}');
                    this._metaFileNames = settings.fileNames || '';
                    this._settingsLoading = false;
                    this.loadAllFiles();
                })
                .catch(() => {
                    this._settingsLoading = false;
                    this.isLoading = false;
                    this.errorMessage = 'Could not load component settings. Please contact your administrator.';
                });
            return;
        }

        const names = rawNames.split(',').map((n) => n.trim()).filter(Boolean);
        if (names.length === 0) return;

        const requestId = ++this._loadRequestId;
        this.isLoading = true;
        this.errorMessage = undefined;
        this.applicantTabs = [];

        const overridesMap = this._parseConfigOverrides(this.configNameOverrides);

        const filePromises = names.map((name) =>
            getJsonFileVersions({ recordId: this._recordId, fileName: name })
                .then((result) => {
                    const parsed = JSON.parse(result || '{}');
                    return {
                        fileName:     name,
                        maxResponses: parsed.maxResponses || 3,
                        versions:     Array.isArray(parsed.versions) ? parsed.versions : [],
                        error:        null
                    };
                })
                .catch((err) => ({ fileName: name, maxResponses: 3, versions: [], error: err }))
        );

        const applicantsPromise = getApplicantsForRecord({ recordId: this._recordId })
            .then((result) => JSON.parse(result || '[]'))
            .catch(() => []);

        Promise.all([Promise.all(filePromises), applicantsPromise])
            .then(([fileResults, sfApplicants]) => {
                if (requestId !== this._loadRequestId) return; // discard stale response
                this._processAllResponses(fileResults, overridesMap, sfApplicants, names);
            })
            .catch((err) => {
                this.isLoading = false;
                this.errorMessage = `Unexpected error loading data: ${err.message || err}`;
            });
    }

    // ─── Response processing ──────────────────────────────────────────────────

    // Builds applicantTabs from raw file payloads and Salesforce applicant records.
    async _processAllResponses(fileResults, overridesMap, sfApplicants, configuredFileNames) {
        try {
            // Index all detail entries by applicantId → docType.
            const fileDataMap = new Map();
            let maxResponses = Infinity;

            fileResults.forEach(({ fileName, maxResponses: fileMax, versions, error }) => {
                if (!versions || !versions.length || error) return;
                if (fileMax && fileMax > 0) maxResponses = Math.min(maxResponses, fileMax);

                versions.forEach((version) => {
                    if (!version.body) return;
                    let payload;
                    try { payload = JSON.parse(version.body); } catch { return; }

                    const docType = payload.type || fileName;
                    const configName =
                        overridesMap[docType] ||
                        overridesMap[fileName] ||
                        this.configNameOverride ||
                        docType.replace(/[\s-]+/g, '_');

                    (Array.isArray(payload.details) ? payload.details : []).forEach((detail) => {
                        const aid = detail.applicantId || 'Unknown';
                        if (!fileDataMap.has(aid)) fileDataMap.set(aid, new Map());
                        const dtMap = fileDataMap.get(aid);
                        if (!dtMap.has(docType)) dtMap.set(docType, { configName, entries: [] });

                        // Store the full detail object so both requestJson.* and responseJson.* paths work.
                        dtMap.get(docType).entries.push({
                            sortKey:       version.createdDate || '',
                            displayDate:   this._formatDateTime(version.createdDate),
                            detailJson:    this._toJsonString(detail),
                            hasDetailJson: true
                        });
                    });
                });
            });

            if (!isFinite(maxResponses)) maxResponses = 3;

            // Prefer the Salesforce applicant order; fall back to order of first appearance in files.
            const orderedApplicants = (sfApplicants && sfApplicants.length > 0)
                ? sfApplicants.map((a) => ({ applicantId: a.applicantId, name: a.name, sfType: a.type }))
                : Array.from(fileDataMap.keys()).map((aid) => ({ applicantId: aid, name: aid }));

            // Derive configName from file name (spaces/hyphens → underscores = Config_Name__c value).
            const docTypeMeta = configuredFileNames.map((fn) => ({
                type:       fn,
                configName: overridesMap[fn] || this.configNameOverride || fn.replace(/[\s-]+/g, '_')
            }));

            // Sort entries by file upload date and cap to maxResponses.
            const applicantList = orderedApplicants.map((sfApp) => {
                const dtMap = fileDataMap.get(sfApp.applicantId) || new Map();
                const docTypesList = docTypeMeta.map(({ type, configName: defaultCfg }) => {
                    const dtData       = dtMap.get(type) || dtMap.get(type.replace(/[\s-]+/g, '_'));
                    const configName   = dtData ? dtData.configName : defaultCfg;
                    const cappedEntries = dtData
                        ? dtData.entries
                              .slice()
                              .sort((a, b) => b.sortKey > a.sortKey ? 1 : b.sortKey < a.sortKey ? -1 : 0)
                              .slice(0, maxResponses)
                        : [];
                    return { type, configName, cappedEntries, parsedRows: [] };
                });
                return { applicantId: sfApp.applicantId, name: sfApp.name, sfType: sfApp.sfType, docTypesList };
            });

            // Fire all Apex field-parse calls in parallel.
            const parseJobs = [];
            applicantList.forEach((app, ai) => {
                app.docTypesList.forEach((dt, di) => {
                    dt.cappedEntries.forEach((entry, ei) => {
                        parseJobs.push({
                            ai, di, ei,
                            promise: entry.hasDetailJson
                                ? parseConfiguredFieldsFromMetadata({
                                      jsonBody:   entry.detailJson,
                                      configName: dt.configName
                                  }).catch(() => [])
                                : Promise.resolve([])
                        });
                    });
                });
            });

            const parsedResults = await Promise.all(parseJobs.map((j) => j.promise));

            // Write parsed rows back into the applicant list.
            parseJobs.forEach((job, idx) => {
                applicantList[job.ai].docTypesList[job.di].parsedRows[job.ei] = parsedResults[idx] || [];
            });

            // Build the final tabs with comparison-table headers and rows.
            this.applicantTabs = applicantList.map((applicant, ai) => {
                const docTypesArr = applicant.docTypesList.map((dt, di) => {
                    const entries    = dt.cappedEntries;
                    const parsedRows = dt.parsedRows;
                    const sectionKey = `${ai}_${applicant.applicantId}_dt_${di}`;

                    if (entries.length === 0) {
                    return {
                        key: sectionKey, type: dt.type, configName: dt.configName,
                        tableHeaders: [], tableRows: [],
                        hasTableData: false, hasNoData: true, columnCount: 0,
                        tabLabel: dt.type
                    };
                    }

                    // Collect unique field labels in the order they appear across all responses.
                    const fieldLabels = [];
                    const seen = new Set();
                    parsedRows.forEach((rows) => {
                        (rows || []).forEach((row) => {
                            if (!row.isTable && !seen.has(row.label)) {
                                seen.add(row.label);
                                fieldLabels.push(row.label);
                            }
                        });
                    });

                    const tableHeaders = [
                        { key: 'fld', label: 'Field', isFieldCol: true, colClass: 'tbl-col-field' },
                        ...entries.map((entry, i) => ({
                            key:        `col${i}`,
                            label:      i === 0 ? 'Latest' : 'Previous',
                            subLabel:   entry.displayDate,
                            isFieldCol: false,
                            colClass:   i === 0 ? 'tbl-col-latest' : 'tbl-col-prev'
                        }))
                    ];

                    const tableRows = fieldLabels.map((label, fi) => ({
                        key:        `${ai}_${di}_r${fi}`,
                        label,
                        valueCells: entries.map((entry, ci) => {
                            const match  = (parsedRows[ci] || []).find((r) => r.label === label);
                            const rawVal = match ? match.value : null;
                            return {
                                key:       `${ai}_${di}_r${fi}_c${ci}`,
                                value:     rawVal != null && rawVal !== '' ? String(rawVal) : '—',
                                isEmpty:   rawVal == null || rawVal === '',
                                cellClass: ci === 0 ? 'tbl-cell-value tbl-cell-latest' : 'tbl-cell-value'
                            };
                        })
                    }));

                    return {
                        key: sectionKey, type: dt.type, configName: dt.configName,
                        tableHeaders, tableRows,
                        hasTableData: tableRows.length > 0, hasNoData: false,
                        columnCount: entries.length,
                        tabLabel: `${dt.type} (${entries.length})`
                    };
                });

                const typeLabel = applicant.sfType ? ` (${applicant.sfType})` : '';
                return {
                    key:         `tab_${ai}_${applicant.applicantId}`,
                    applicantId: applicant.applicantId,
                    name:        applicant.name,
                    tabLabel:    `${applicant.name || applicant.applicantId}${typeLabel}`,
                    docTypes:    docTypesArr
                };
            });

            this.errorMessage = undefined;
        } catch (err) {
            this.errorMessage = `Failed to process responses: ${err.message}`;
            this.applicantTabs = [];
        } finally {
            this.isLoading = false;
        }
    }

    // ─── Private helpers ─────────────────────────────────────────────────────

    // Parses "Type:ConfigName,Type2:ConfigName2" into a lookup object.
    _parseConfigOverrides(str) {
        if (!str) return {};
        return str.split(',').reduce((map, pair) => {
            const idx = pair.indexOf(':');
            if (idx > 0) {
                const key = pair.slice(0, idx).trim();
                const val = pair.slice(idx + 1).trim();
                if (key && val) map[key] = val;
            }
            return map;
        }, {});
    }

    // Safely converts any value to a JSON string; returns null on failure.
    _toJsonString(value) {
        if (!value) return null;
        if (typeof value === 'string') return value;
        try { return JSON.stringify(value); } catch { return null; }
    }

    // Formats an ISO date string into a readable locale date-time.
    _formatDateTime(isoString) {
        if (!isoString) return '—';
        try {
            return new Date(isoString).toLocaleString('en-IN', {
                day: '2-digit', month: 'short', year: 'numeric',
                hour: '2-digit', minute: '2-digit'
            });
        } catch { return isoString; }
    }
}