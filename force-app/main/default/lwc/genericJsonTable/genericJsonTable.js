import { LightningElement, api, track } from 'lwc';
import deserializeForTable from '@salesforce/apex/GenericJsonTableController.deserializeForTable';
import getApplicantJsonTable from '@salesforce/apex/ApplicantJsonPocController.getApplicantJsonTable';

export default class GenericJsonTable extends LightningElement {
    @api jsonString;
    @api mappingApiName;
    @api title = 'JSON Data';
    @api useApplicantPoc = false;
    @api recordId;

    @track columns = [];
    @track rows = [];
    @track errorMessage;
    isLoading = false;

    connectedCallback() {
        this.loadTable();
    }

    async loadTable() {
        this.isLoading = true;
        this.errorMessage = null;
        try {
            let result;
            if (this.useApplicantPoc) {
                result = await getApplicantJsonTable({ applicantId: this.recordId });
            } else {
                result = await deserializeForTable({
                    jsonString: this.jsonString,
                    mappingApiName: this.mappingApiName
                });
            }
            this.columns = result?.columns || [];
            this.rows = result?.rows || [];
        } catch (error) {
            this.errorMessage =
                error?.body?.message || error?.message || 'Failed to deserialize JSON.';
            this.columns = [];
            this.rows = [];
        } finally {
            this.isLoading = false;
        }
    }

    get hasData() {
        return this.rows.length > 0 && this.columns.length > 0;
    }
}