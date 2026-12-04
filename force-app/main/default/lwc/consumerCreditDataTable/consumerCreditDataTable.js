import { LightningElement, api, track } from 'lwc';
import getConsumerCreditData from '@salesforce/apex/ConsumerCreditDataController.getConsumerCreditData';
import getAccountTypeMappings from '@salesforce/apex/ConsumerCreditDataController.getAccountTypeMappings';

const COLUMNS = [
    { label: 'Index', fieldName: 'index' },
    { label: 'Name of Financer', fieldName: 'memberShortName' },
    { label: 'Loan Type', fieldName: 'accountType' },
    { label: 'Loan Amount/Limit (In Rs.)', fieldName: 'highCreditAmount', type: 'number' },
    { label: 'POS (In Rs)', fieldName: 'currentBalance', type: 'number' },
    { label: 'EMI (In Rs)', fieldName: 'emiAmount', type: 'number' },
    { label: 'EMI to be considered for obligation', fieldName: 'manual' },
    { label: 'No. of EMI Paid', fieldName: 'noOfEmiPaid', type: 'number' },
    { label: 'Interest Rate', fieldName: 'interestRate' },
    { label: 'Repayment Tenure', fieldName: 'paymentTenure', type: 'number' },
    { label: 'Overdue Amount (In Rs)', fieldName: 'amountOverdue', type: 'number' },
    { label: 'Account Open Date', fieldName: 'dateOpened' },
    { label: 'Contract Status', fieldName: 'contractStatus' }
];

export default class ConsumerCreditDataTable extends LightningElement {
    @api recordId;
    @track rows = [];
    @track summaryRows = [];
    @track errorMessage;
    @track source;
    @track rawJson;
    accountTypeMap = {};
    isLoading = true;

    columns = COLUMNS;

    connectedCallback() {
        this.loadData();
    }

    async loadData() {
        this.isLoading = true;
        this.errorMessage = undefined;
        try {
            const [response, accountTypeMap] = await Promise.all([
                getConsumerCreditData({ recordId: this.recordId }),
                getAccountTypeMappings()
            ]);
            this.accountTypeMap = accountTypeMap || {};
            this.source = response?.source;
            this.rawJson = response?.jsonPayload;
            const payload = JSON.parse(this.rawJson);
            this.summaryRows = this.extractSummaryRows(payload);
            this.rows = this.extractRows(payload);
        } catch (error) {
            this.summaryRows = [];
            this.rows = [];
            this.errorMessage = this.resolveError(error);
        } finally {
            this.isLoading = false;
        }
    }

    extractSummaryRows(payload) {
        const summary = payload?.consumerSummaryData?.accountSummary || {};
        const fields = [
            { label: 'Total Accounts', value: summary.totalAccounts ?? 0 },
            { label: 'Overdue Accounts', value: summary.overdueAccounts ?? 0 },
            { label: 'Zero Balance Accounts', value: summary.zeroBalanceAccounts ?? 0 },
            { label: 'High Credit Amount', value: summary.highCreditAmount ?? 0 },
            { label: 'Current Balance', value: summary.currentBalance ?? 0 },
            { label: 'Overdue Balance', value: summary.overdueBalance ?? 0 },
            { label: 'Recent Date Opened', value: this.formatDdMmYyyy(summary.recentDateOpened) },
            { label: 'Oldest Date Opened', value: this.formatDdMmYyyy(summary.oldestDateOpened) }
        ];

        const pairedRows = [];
        for (let index = 0; index < fields.length; index += 2) {
            pairedRows.push({
                key: `summary-${index}`,
                leftLabel: fields[index].label,
                leftValue: fields[index].value,
                rightLabel: fields[index + 1]?.label || '',
                rightValue: fields[index + 1]?.value || ''
            });
        }
        return pairedRows;
    }

    extractRows(payload) {
        const consumerCreditData = payload?.consumerCreditData || [];
        const firstConsumerData = consumerCreditData.length > 0 ? consumerCreditData[0] : {};
        const accounts = firstConsumerData?.accounts || [];

        return accounts.map((account) => ({
            ...account,
            manual: this.isLiveLoan(account) ? '✓' : '',
            noOfEmiPaid: this.calculateNoOfEmiPaid(account.dateOpened, account.paymentFrequency),
            accountType: this.resolveAccountTypeLabel(account.accountType),
            dateOpenedFormatted: this.formatDdMmYyyy(account.dateOpened),
            dateReportedFormatted: this.formatDdMmYyyy(account.dateReported),
            dateClosedFormatted: this.formatDdMmYyyy(account.dateClosed),
            lastPaymentDateFormatted: this.formatDdMmYyyy(account.lastPaymentDate),
            dateOpened: this.formatDdMmYyyy(account.dateOpened),
            cashLimit: account.cashLimit ?? 0,
            contractStatus: account.dateClosed == undefined || account.dateClosed == null ? 'Live' : 'Closed'
        }));
    }

    isLiveLoan(account) {
        const currentBalance = Number(account?.currentBalance ?? 0);
        return currentBalance > 0;
    }

    resolveAccountTypeLabel(accountTypeCode) {
        const key = accountTypeCode != null ? String(accountTypeCode).trim() : '';
        if (!key) {
            return '';
        }
        const paddedKey = key.padStart(2, '0');
        return this.accountTypeMap[key] || this.accountTypeMap[paddedKey] || key;
    }

    formatDdMmYyyy(rawDate) {
        if (!rawDate || rawDate.length !== 8) {
            return '';
        }
        const day = rawDate.substring(0, 2);
        const month = rawDate.substring(2, 4);
        const year = rawDate.substring(4, 8);
        return `${day}/${month}/${year}`;
    }

    parseDdMmYyyy(rawDate) {
        if (!rawDate || rawDate.length !== 8) {
            return null;
        }
        const day = Number(rawDate.substring(0, 2));
        const month = Number(rawDate.substring(2, 4));
        const year = Number(rawDate.substring(4, 8));
        const parsedDate = new Date(year, month - 1, day);
        if (
            parsedDate.getFullYear() !== year ||
            parsedDate.getMonth() !== month - 1 ||
            parsedDate.getDate() !== day
        ) {
            return null;
        }
        return parsedDate;
    }

    calculateNoOfEmiPaid(dateOpenedRaw, paymentFrequencyCode) {
        const dateOpened = this.parseDdMmYyyy(dateOpenedRaw);
        if (!dateOpened) {
            return 0;
        }

        const today = new Date();
        if (dateOpened > today) {
            return 0;
        }

        const frequency = String(paymentFrequencyCode || '').trim();
        const elapsedDays = Math.floor((today - dateOpened) / (1000 * 60 * 60 * 24));
        const elapsedMonths =
            (today.getFullYear() - dateOpened.getFullYear()) * 12 +
            (today.getMonth() - dateOpened.getMonth()) -
            (today.getDate() < dateOpened.getDate() ? 1 : 0);

        switch (frequency) {
            case '01':
                return Math.max(0, Math.floor(elapsedDays / 7));
            case '02':
                return Math.max(0, Math.floor(elapsedDays / 14));
            case '03':
                return Math.max(0, elapsedMonths);
            case '04':
                return Math.max(0, Math.floor(elapsedMonths / 3));
            case '05':
                return 0;
            case '06':
                return Math.max(0, elapsedDays);
            case '07':
                return Math.max(0, Math.floor(elapsedMonths / 6));
            case '08':
                return Math.max(0, Math.floor(elapsedMonths / 12));
            case '09':
                return 0;
            default:
                return 0;
        }
    }

    resolveError(error) {
        return error?.body?.message || error?.message || 'Something went wrong while loading consumer credit data.';
    }

    get hasRows() {
        return this.rows.length > 0;
    }

    get hasSummaryRows() {
        return this.summaryRows.length > 0;
    }
}