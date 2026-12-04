import { LightningElement, api, wire } from 'lwc';
import getPdfFiles from '@salesforce/apex/FCUAddVendorController.getPdfFiles';
import TIME_ZONE  from '@salesforce/i18n/timeZone';

const columns = [
    { label: 'File Name', fieldName: 'title', type: 'text' },
    {
        label: 'Date',
        fieldName: 'createdDate',
        type: 'date',
        cellAttributes: { alignment: 'left' },
        typeAttributes: {
            year: "numeric",
            month: "short",
            day: "2-digit",
            hour: "numeric",
            minute: "numeric",
            second: "numeric",
            timeZone: TIME_ZONE
        }
    },
    {
        label: 'Download Link',
        fieldName: 'fileLink',
        type: 'url',
        typeAttributes: { label: { fieldName: 'title' }, target: '_blank' }
    }
];

export default class PdfFiles extends LightningElement {
    @api recordId; // Automatically gets the Opportunity ID
    pdfFiles = [];
    isLoading = true;
    columns = columns;

    @wire(getPdfFiles, { opportunityId: '$recordId' })
    wiredFiles({ error, data }) {
        this.isLoading = false;
        if (data) {
            this.pdfFiles = data.map(file => ({
                title: file.ContentDocument.Title,
                createdDate: file.ContentDocument.CreatedDate,
                fileLink: `/sfc/servlet.shepherd/version/download/${file.ContentDocument.LatestPublishedVersionId}`
            }));
            console.log('PDF files:', this.pdfFiles);
        } else if (error) {
            console.error('Error fetching PDF files', error);
        }
    }
}