import { LightningElement, api, wire } from 'lwc';
import getColendingSummary from '@salesforce/apex/ColendingSummaryController.getColendingSummary';

const UI_CONFIG = {
    sectionNames: {
        detail: 'coLendingDetails',
        applicant: 'coLendingApplicantSummary'
    },
    icons: {
        detail: 'utility:record',
        applicant: 'utility:summary'
    },
    labels: {
        coLendingFlag: 'Co-Lending Flag',
        coLendingPartner: 'Co-Lending Partner',
        coLenderStatus: 'Co-Lender Status',
        detailSectionTitle: 'Co-Lending Details',
        applicantSectionTitle: 'Co-Lending Applicant Summary',
        fieldColumnHeader: 'Field',
        valueColumnHeader: 'Value',
        applicantTypeRowLabel: 'Applicant Type',
        noDetailMessage: 'No co-lending details available.',
        noApplicantMessage: 'No co-lending applicant summary available.',
        defaultErrorMessage: 'Failed to load co-lending summary.',
        notAvailable: 'NA'
    }
};

export default class ColendingSummaryComponent extends LightningElement {
    @api recordId;
    @api loanApplicationId;

    labels = UI_CONFIG.labels;
    sectionNames = UI_CONFIG.sectionNames;
    icons = UI_CONFIG.icons;
    activeSections = [UI_CONFIG.sectionNames.detail, UI_CONFIG.sectionNames.applicant];

    coLendingFlag;
    coLendingPartner;
    coLenderStatus;

    detailRows = [];
    applicants = [];
    applicantColumns = [];
    applicantTableRows = [];
    error;

    get resolvedLoanId() {
        return this.loanApplicationId || this.recordId;
    }

    get hasHeaderSummary() {
        return Boolean(this.coLendingFlag || this.coLendingPartner || this.coLenderStatus);
    }

    get hasDetailRows() {
        return Array.isArray(this.detailRows) && this.detailRows.length > 0;
    }

    get hasApplicantRows() {
        return Array.isArray(this.applicantTableRows) && this.applicantTableRows.length > 0;
    }

    get errorMessage() {
        return this.error?.body?.message || this.labels.defaultErrorMessage;
    }

    @wire(getColendingSummary, { loanApplicationRecordId: '$resolvedLoanId' })
    wiredColendingSummary({ error, data }) {
        if (data) {
            this.error = undefined;

            this.coLendingFlag = data.coLendingFlag || this.labels.notAvailable;
            this.coLendingPartner = data.coLendingPartner || this.labels.notAvailable;
            this.coLenderStatus = data.coLenderStatus || this.labels.notAvailable;

            this.detailRows = (data.detailRows || []).map((row, idx) => ({
                id: `detail-row-${idx}`,
                label: row.label,
                value: row.value || ''
            }));

            this.applicants = (data.applicantSummaries || []).map(appl => ({
                ...appl,
                rows: Array.isArray(appl.rows) ? appl.rows : []
            }));

            this.buildApplicantTable();
        } else if (error) {
            this.error = error;
            this.detailRows = [];
            this.applicants = [];
            this.applicantColumns = [];
            this.applicantTableRows = [];
        }
    }

    buildApplicantTable() {
        if (!this.applicants || this.applicants.length === 0) {
            this.applicantColumns = [];
            this.applicantTableRows = [];
            return;
        }

        const primaryApplicant = this.applicants.find(
            a => a.applicantType === 'Applicant' || !a.applicantType
        );
        const coApplicants = this.applicants.filter(
            a => a.applicantType === 'Co-applicant' || a.applicantType === 'Co-Applicant'
        );
        const guarantors = this.applicants.filter(
            a => a.applicantType === 'Guarantor'
        );

        this.applicantColumns = [];
        if (primaryApplicant) {
            this.applicantColumns.push({
                id: primaryApplicant.applicantId || 'applicant-0',
                type: primaryApplicant.applicantType || 'Applicant',
                name: primaryApplicant.applicantName || '',
                data: primaryApplicant
            });
        }

        coApplicants.forEach((coApp, index) => {
            this.applicantColumns.push({
                id: coApp.applicantId || `co-applicant-${index}`,
                type: coApp.applicantType || 'Co-Applicant',
                name: coApp.applicantName || '',
                data: coApp
            });
        });

        guarantors.forEach((guar, index) => {
            this.applicantColumns.push({
                id: guar.applicantId || `guarantor-${index}`,
                type: guar.applicantType || 'Guarantor',
                name: guar.applicantName || '',
                data: guar
            });
        });

        const fieldMap = new Map();
        const typeLabelLower = this.labels.applicantTypeRowLabel.toLowerCase();

        this.applicantColumns.forEach(col => {
            if (col.data && Array.isArray(col.data.rows)) {
                col.data.rows.forEach(row => {
                    if (row && row.label && row.label.toLowerCase() !== typeLabelLower) {
                        if (!fieldMap.has(row.label)) {
                            const fieldData = {};
                            this.applicantColumns.forEach(c => {
                                fieldData[c.id] = '';
                            });
                            fieldMap.set(row.label, {
                                label: row.label,
                                values: fieldData
                            });
                        }
                        fieldMap.get(row.label).values[col.id] = row.value || '';
                    }
                });
            }
        });

        this.applicantTableRows = [
            {
                id: 'row-applicant-type',
                label: this.labels.applicantTypeRowLabel,
                values: this.applicantColumns.map((col, index) => ({
                    value: col.type,
                    index,
                    type: col.type
                }))
            }
        ];

        fieldMap.forEach((field, label) => {
            this.applicantTableRows.push({
                id: `row-${label.replace(/\s+/g, '-').toLowerCase()}`,
                label,
                values: this.applicantColumns.map((col, index) => ({
                    value: field.values[col.id] || '',
                    index,
                    type: col.type
                }))
            });
        });
    }
}