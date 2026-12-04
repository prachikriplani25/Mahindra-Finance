import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import PAN_REFERENCE from '@salesforce/schema/Applicant__c.PAN_Offer_DB_Name__c';
import PAN_SOURCE from '@salesforce/schema/Applicant__c.PAN_Source_Name__c';
import PAN_SCORE from '@salesforce/schema/Applicant__c.PAN_Name_Match_Percentage__c';
import KYC_REFERENCE from '@salesforce/schema/Applicant__c.KYC_Offer_DB_Name__c';
import KYC_SOURCE from '@salesforce/schema/Applicant__c.KYC_Source_Name__c';
import KYC_SCORE from '@salesforce/schema/Applicant__c.KYC_Name_Match_Percentage__c';
import BANK_REFERENCE from '@salesforce/schema/Applicant__c.Banking_Offer_DB_Name__c';
import BANK_SOURCE from '@salesforce/schema/Applicant__c.Banking_Source_Name__c';
import BANK_SCORE from '@salesforce/schema/Applicant__c.Banking_Name_Match_Percentage__c';
import ESIGN_REFERENCE from '@salesforce/schema/Applicant__c.eSign_Offer_DB_Name__c';
import ESIGN_SOURCE from '@salesforce/schema/Applicant__c.eSign_Source_Name__c';
import ESIGN_SCORE from '@salesforce/schema/Applicant__c.eSign_Name_Match_Percentage__c';

const STAGES = [
    { stage: 'PAN', reference: PAN_REFERENCE, source: PAN_SOURCE, score: PAN_SCORE },
    { stage: 'KYC', reference: KYC_REFERENCE, source: KYC_SOURCE, score: KYC_SCORE },
    { stage: 'Banking', reference: BANK_REFERENCE, source: BANK_SOURCE, score: BANK_SCORE }/*,
    { stage: 'eSign / eAgreement', reference: ESIGN_REFERENCE, source: ESIGN_SOURCE, score: ESIGN_SCORE }*/
];
const APPLICANT_FIELDS = STAGES.flatMap(({ reference, source, score }) => [reference, source, score]);

function displayValue(value) {
    return value === null || value === undefined || value === '' ? '-' : value;
}

export default class NameMismatchDetails extends LightningElement {
    @api recordId;
    @wire(getRecord, { recordId: '$recordId', fields: APPLICANT_FIELDS })
    applicant;

    get loadError() {
        return Boolean(this.applicant?.error);
    }

    get rows() {
        // Avoid showing an earlier applicant's results during record navigation.
        const record = this.applicant?.data?.id === this.recordId ? this.applicant.data : undefined;
        return STAGES.map(({ stage, reference, source, score }) => {
            const percentage = getFieldValue(record, score);
            return {
                stage,
                reference: displayValue(getFieldValue(record, reference)),
                source: displayValue(getFieldValue(record, source)),
                // UI API returns Percent values on the stored 0-100 scale.
                score: percentage === null || percentage === undefined || percentage === ''
                    ? '-' : `${percentage}%`
            };
        });
    }
}