import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import handleUpload from '@salesforce/apex/BureauReportUploadController.handleUpload'
export default class CreditBureauSection extends LightningElement {

    // ─── Public Properties (passed by parent) ────────────────────────────────

    /**
     * Persona type of the applicant, resolved from SFDC.
     * Accepted values: 'Private Limited Company' | 'Public Limited Company' |
     *                  'Partnership Firm' | 'LLP' | 'Trust' | 'Society' |
     *                  'Sole Proprietorship' | 'Individual'
     */
    @api personaType = '';

    /** Application or opportunity ID — stored on the submitted payload. */
    @api applicationId = '';

    /**
     * Override the static agency list via a JSON string from the parent / custom metadata.
     * E.g. '[{"label":"CIBIL","value":"CIBIL"},{"label":"CRIF","value":"CRIF"}]'
     * Falls back to the default static list when not supplied.
     */
    @api agencyOptionsJson = '';

    // ─── Tracked State ────────────────────────────────────────────────────────

    @track bureauAgency = '';
    @track bureauScore  = '';
    @track reportAvailable = '';   // 'Yes' | 'No' | ''
    @track uploadedFile  = null;

    @track showReportRadioError = false;
    @track showUploadError      = false;
    @track showSuccess          = false;

    // ─── Static / Configurable Agency List ───────────────────────────────────
    connectedCallback(){
        console.log('applicationId',this.applicationId);
    }
    /**
     * Default agency options — static, configurable via Custom Metadata in SFDC.
     * When agencyOptionsJson is provided by the parent it takes precedence.
     */
    get bureauAgencyOptions() {
        if (this.agencyOptionsJson) {
            try {
                return JSON.parse(this.agencyOptionsJson);
            } catch {
                // Fall through to default
            }
        }
        return [
            { label: 'CIBIL', value: 'CIBIL' },
            { label: 'CRIF',  value: 'CRIF'  }
        ];
    }

    // ─── Persona / Visibility Logic ──────────────────────────────────────────

    /**
     * Personas that are ineligible for the bureau section.
     * AC #1: Non-Individual excluding Sole Proprietor → eligible.
     *        Individual and Sole Proprietor → not applicable.
     */
    get ineligiblePersonas() {
        return ['Individual', 'Sole Proprietorship'];
    }

    /** True when the bureau section should be rendered. */
    get isBureauApplicable() {
        if (!this.personaType) return false;
        return !this.ineligiblePersonas.includes(this.personaType);
    }

    /** Message shown in the not-applicable state card. */
    get notApplicableMessage() {
        if (this.personaType === 'Sole Proprietorship') {
            return 'Bureau section is not applicable for Sole Proprietorship applicants.';
        }
        if (this.personaType === 'Individual') {
            return 'Bureau section is not applicable for Individual applicants.';
        }
        return 'Bureau section is not applicable for this applicant type.';
    }

    // ─── Derived State ────────────────────────────────────────────────────────

    get isReportYes() { return this.reportAvailable === 'Yes'; }
    get isReportNo()  { return this.reportAvailable === 'No';  }
    get showUpload()  { return this.reportAvailable === 'Yes'; }

    get uploadedFileSizeLabel() {
        if (!this.uploadedFile) return '';
        const kb = this.uploadedFile.size / 1024;
        return kb >= 1024
            ? `${(kb / 1024).toFixed(2)} MB`
            : `${kb.toFixed(0)} KB`;
    }

    // CSS helpers
    get reportRadioClass() {
        return this.showReportRadioError ? 'slds-has-error' : '';
    }
    get uploadZoneClass() {
        return this.showUploadError ? 'slds-has-error' : '';
    }
    get agencyClass() {
        return '';   // lightning-combobox handles its own error state
    }

    // ─── Event Handlers ───────────────────────────────────────────────────────

    handleAgencyChange(event) {
        this.bureauAgency = event.detail.value;
        this.bureauScore  = '';           // reset score on agency change
        this.showSuccess  = false;
    }

    handleScoreChange(event) {
        this.bureauScore = event.detail.value;
        this.showSuccess = false;
    }

    handleScoreBlur() {
        // Trim whitespace on blur
        this.bureauScore = (this.bureauScore || '').trim();
    }

    handleReportAvailChange(event) {
        this.reportAvailable      = event.target.value;
        this.showReportRadioError = false;
        this.showUploadError      = false;
        this.showSuccess          = false;

        // Clear upload when user switches to No
        if (this.reportAvailable === 'No') {
            this.uploadedFile = null;
        }
    }

    // File upload — native input trigger
    triggerFileInput() {
        this.template.querySelector('[data-id="fileInput"]').click();
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            const validationError = this._validateFile(file);
            if (validationError) {
                this._showToast('error', 'Invalid File', validationError);
                event.target.value = '';
                return;
            }
            this.uploadedFile    = file;
            this.showUploadError = false;
            this.showSuccess     = false;
        }
    }

    // Drag-and-drop support
    handleDragOver(event) {
        event.preventDefault();
        event.currentTarget.classList.add('dragover');
    }

    handleDrop(event) {
        event.preventDefault();
        event.currentTarget.classList.remove('dragover');
        const file = event.dataTransfer.files[0];
        if (file) {
            const validationError = this._validateFile(file);
            if (validationError) {
                this._showToast('error', 'Invalid File', validationError);
                return;
            }
            this.uploadedFile    = file;
            this.showUploadError = false;
            this.showSuccess     = false;
        }
    }

    clearUpload() {
        this.uploadedFile = null;
        const fileInput = this.template.querySelector('[data-id="fileInput"]');
        if (fileInput) fileInput.value = '';
        this.showSuccess = false;
    }

    // ─── Submit & Reset ───────────────────────────────────────────────────────

    /** AC #5: Validate all fields before allowing submission. */
    handleSubmit() {
    this.showSuccess = false;
 
    if (!this._validateForm()) return;
 
    const reader = new FileReader();
    reader.onload = () => {
        const payload = {
            personaType    : this.personaType,
            applicationId  : this.applicationId,
            bureauAgency   : this.bureauAgency,
            bureauScore    : this.bureauScore,
            reportAvailable: this.reportAvailable,
            reportFile     : this.uploadedFile ? reader.result.split(',')[1] : null,
            fileName       : this.uploadedFile ? this.uploadedFile.name : null,
            contentType    : this.uploadedFile ? this.uploadedFile.type : null
        };

        console.log('payload',payload);
 
        handleUpload({ payload: JSON.stringify(payload) })
            .then(() => {
                this.showSuccess = true;
                this._showToast('success', 'Success', 'Bureau details captured successfully.');
                console.log('before');
                this.dispatchEvent(new CustomEvent('bureauvalidated', { detail: true }));
                console.log('After');
            })
            .catch(error => {
                this._showToast('error', 'Error', error?.body?.message || 'Error capturing Bureau details.');
            });
    };
 
    this.uploadedFile ? reader.readAsDataURL(this.uploadedFile) : reader.onload();
}

    handleReset() {
        this.bureauAgency         = '';
        this.bureauScore          = '';
        this.reportAvailable      = '';
        this.uploadedFile         = null;
        this.showReportRadioError = false;
        this.showUploadError      = false;
        this.showSuccess          = false;

        // Reset native file input
        const fileInput = this.template.querySelector('[data-id="fileInput"]');
        if (fileInput) fileInput.value = '';

        // Reset lightning-combobox and lightning-input validity
        this.template.querySelectorAll('lightning-input, lightning-combobox').forEach(el => {
            if (el.reportValidity) el.setCustomValidity('');
        });
    }

    // ─── Private Helpers ──────────────────────────────────────────────────────

    /**
     * Full form validation.
     * Returns true if the form is valid, false otherwise.
     * Sets error flags and reports field-level validity.
     */
    _validateForm() {
        let isValid = true;

        // 1. lightning-input / lightning-combobox built-in validation
        this.template.querySelectorAll('lightning-input, lightning-combobox').forEach(el => {
            if (!el.reportValidity()) isValid = false;
        });

        // 2. Bureau Report Available radio (not covered by lightning-* components)
        if (!this.reportAvailable) {
            this.showReportRadioError = true;
            isValid = false;
        } else {
            this.showReportRadioError = false;
        }

        // 3. Mandatory file upload when report is marked available (AC #4, AC #5)
        if (this.reportAvailable === 'Yes' && !this.uploadedFile) {
            this.showUploadError = true;
            isValid = false;
        } else {
            this.showUploadError = false;
        }

        if (!isValid) {
            this._showToast(
                'error',
                'Submission Blocked',
                'Please fix the highlighted errors before submitting for approval.'
            );
        }

        return isValid;
    }

    /**
     * File-level validation.
     * @param {File} file
     * @returns {string|null} Error message or null if valid.
     */
    _validateFile(file) {
        const allowedTypes = [
            'application/pdf',
            'application/msword',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            'application/vnd.ms-excel',
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
        ];
        const maxSizeBytes = 10 * 1024 * 1024;  // 10 MB

        if (!allowedTypes.includes(file.type)) {
            return 'Invalid file type. Please upload a PDF, DOC, or XLS file.';
        }
        if (file.size > maxSizeBytes) {
            return 'File size exceeds 10 MB. Please upload a smaller file.';
        }
        return null;
    }

    _showToast(variant, title, message) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}