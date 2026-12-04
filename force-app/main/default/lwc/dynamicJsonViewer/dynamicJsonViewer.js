import { LightningElement, api, track } from 'lwc';
import parseConfiguredFields from '@salesforce/apex/DynamicJsonDisplayController.parseConfiguredFields';
import parseConfiguredFieldsFromMetadata from '@salesforce/apex/DynamicJsonDisplayController.parseConfiguredFieldsFromMetadata';

export default class DynamicJsonViewer extends LightningElement {
    @api cardTitle = 'JSON Details';
    @api showEmptyValues = false;
    @api displayColumns = '1';

    @track rows = [];
    @track errorMessage;
    isLoading = false;

    _jsonData;
    _fieldConfig;
    _configName;
    _settingName;
    parseRequestId = 0;

    @api
    get jsonData() {
        return this._jsonData;
    }

    set jsonData(value) {
        this._jsonData = value;
        this.parseResponse();
    }

    @api
    get fieldConfig() {
        return this._fieldConfig;
    }

    set fieldConfig(value) {
        this._fieldConfig = value;
        this.parseResponse();
    }

    @api
    get configName() {
        return this._configName;
    }

    set configName(value) {
        this._configName = value;
        this.parseResponse();
    }

    @api
    get settingName() {
        return this._settingName;
    }

    set settingName(value) {
        this._settingName = value;
        this.parseResponse();
    }

    get hasRows() {
        return this.rows && this.rows.length > 0;
    }

    get hasError() {
        return !!this.errorMessage;
    }

    get displayRows() {
        return (this.rows || []).map((row) => ({
            ...row,
            rowClass: this.getRowClass(row),
            valueClass: `slds-form-element__static json-detail-value ${row.cssClass || ''}`.trim()
        }));
    }

    getRowClass(row) {
        const baseClass = 'slds-form-element slds-form-element_readonly json-detail-row slds-col slds-size_1-of-1';
        if (row.isTable || String(this.displayColumns) !== '2') {
            return baseClass;
        }
        return `${baseClass} slds-large-size_1-of-2 json-detail-row_half`;
    }

    parseResponse() {
        if (!this._jsonData || (!this._fieldConfig && !this.metadataSettingName)) {
            this.rows = [];
            return;
        }

        const requestId = ++this.parseRequestId;
        this.isLoading = true;
        this.errorMessage = undefined;

        this.fetchRows()
            .then((result) => {
                if (requestId !== this.parseRequestId) {
                    return;
                }
                this.rows = (result || []).filter((row) => this.showEmptyValues || row.value || row.isTable);
                console.log('### rows:', this.rows);
            })
            .catch((error) => {
                if (requestId !== this.parseRequestId) {
                    return;
                }
                this.rows = [];
                this.errorMessage = this.reduceError(error);
            })
            .finally(() => {
                if (requestId === this.parseRequestId) {
                    this.isLoading = false;
                }
            });
    }

    fetchRows() {
        if (this.metadataSettingName) {
            return parseConfiguredFieldsFromMetadata({
                jsonBody: this._jsonData,
                configName: this.metadataSettingName
            });
        }

        return parseConfiguredFields({
            jsonBody: this._jsonData,
            fieldConfigJson: this._fieldConfig
        });
    }

    get metadataSettingName() {
        return this._settingName || this._configName;
    }

    reduceError(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map((e) => e.message).join(', ');
        }
        return error?.body?.message || error?.message || 'Unable to parse JSON response.';
    }
}