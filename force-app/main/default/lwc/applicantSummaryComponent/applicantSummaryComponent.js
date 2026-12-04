import { LightningElement, api, wire } from 'lwc';
import getLoanApplicantsSummary from '@salesforce/apex/ApplicantSummaryController.getLoanApplicantsSummary';

export default class ApplicantSummaryComponent extends LightningElement {
	@api recordId; // Opportunity Id when placed on record page
	@api loanApplicationId; // explicit Loan Application Id input
	applicants; // list of applicant summaries
	tableRows; // transformed data for table display
	applicantColumns; // ordered list of applicants for table columns
	fcuwaiver;
	fcuStatus;
	fcuSampledStatus;
	error;

	get resolvedLoanId() {
		return this.loanApplicationId || this.recordId;
	}

	@wire(getLoanApplicantsSummary, { loanApplicationRecordId: '$resolvedLoanId' })
	wiredApplicants({ error, data }) {
		console.log('inside wired'+'$resolvedLoanId');
		if (data) {
			console.log('Applicant Summary Data:', JSON.stringify(data));
			// Expecting data to be an array of applicants with a 'rows' array of { label, value }
			this.applicants = (data || []).map(appl => {
				const rows = Array.isArray(appl.rows) ? appl.rows : [];

				// Derive applicantType from provided rows if not present directly from Apex
				// Looks for a row with label 'Applicant Type' or api 'Applicant_Type__c'
				let applicantType = appl.applicantType;
				if (!applicantType) {
					const typeRow = rows.find(
						r =>
							(r && typeof r === 'object') &&
							(
								r.apiName === 'Applicant_Type__c' ||
								r.fieldApiName === 'Applicant_Type__c' ||
								r.label === 'Applicant Type' ||
								r.label === 'Applicant type'
							)
					);
					if (typeRow) {
						applicantType = typeRow.value;
					}
				}

				return {
					...appl,
					applicantType,
					rows
				};
			});
			
			// Transform data into table structure
			this.buildTableRows();
			this.error = undefined;
		} else if (error) {
			this.error = error;
			this.applicants = undefined;
			this.tableRows = undefined;
			this.applicantColumns = undefined;
		}
	}

	buildTableRows() {
		if (!this.applicants || this.applicants.length === 0) {
			this.tableRows = [];
			this.applicantColumns = [];
			return;
		}

		// Group applicants by type and create ordered list
		// First find the primary applicant
		const primaryApplicant = this.applicants.find(a => 
			a.applicantType === 'Applicant' || 
			!a.applicantType || 
			(a.applicantName && !a.applicantType)
		);

		// Find all co-applicants
		const coApplicants = this.applicants.filter(a => 
			a.applicantType === 'Co-applicant' || 
			a.applicantType === 'Co-Applicant'
		);

		// Find all guarantors
		const guarantors = this.applicants.filter(a => 
			a.applicantType === 'Guarantor'
		);

		// Build ordered list of applicants: Primary Applicant, then Co-applicants, then Guarantors
		this.applicantColumns = [];
		if (primaryApplicant) {
			this.fcuwaiver = primaryApplicant.fcuWaiver;
			this.fcuStatus =  primaryApplicant.fcuStatus;
			this.fcuSampledStatus =  primaryApplicant.fcuSampledStatus;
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

		// Collect all unique field labels across all applicants (excluding Applicant Type)
		const fieldMap = new Map();
		
		// Process each applicant's rows
		this.applicantColumns.forEach((col) => {
			if (col.data && Array.isArray(col.data.rows)) {
				col.data.rows.forEach(row => {
					if (row && row.label) {
						const label = row.label;
						// Skip Applicant Type field as it will be handled separately
						if (label !== 'Applicant Type' && label !== 'Applicant type') {
							if (!fieldMap.has(label)) {
								// Initialize field with empty values for all applicants
								const fieldData = {};
								this.applicantColumns.forEach(c => {
									fieldData[c.id] = '';
								});
								fieldMap.set(label, {
									label: label,
									values: fieldData
								});
							}
							const field = fieldMap.get(label);
							field.values[col.id] = row.value || '';
						}
					}
				});
			}
		});

		// Build table rows array
		this.tableRows = [];

		// Second row: Applicant Types
		const typeValues = this.applicantColumns.map((col, index) => ({
			value: col.type,
			index: index,
			type: col.type
		}));
		this.tableRows.push({
			id: 'row-applicant-type',
			label: 'Applicant Type',
			values: typeValues
		});

		// Add all other fields
		fieldMap.forEach((field, label) => {
			const fieldValues = this.applicantColumns.map((col, index) => ({
				value: field.values[col.id] || '',
				index: index,
				type: col.type
			}));
			this.tableRows.push({
				id: `row-${label.replace(/\s+/g, '-').toLowerCase()}`,
				label: label,
				values: fieldValues
			});
		});
	}

	get errorMessage() {
		return this.error?.body?.message || 'Failed to load summary.';
	}
}