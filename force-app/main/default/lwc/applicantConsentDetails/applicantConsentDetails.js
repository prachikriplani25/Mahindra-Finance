/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Description     : This component is implemented to show the cpc user - the consent section details.
 *  
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Nov 17, 2026  │ Ashwin   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Story: PL-2191/PL-2184
 */
import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import getConsentMessages from '@salesforce/apex/ApplicantConsentController.getConsentMessages';

import PERSONAL_CONSENT_FIELD from '@salesforce/schema/Applicant__c.Personal_Data_Consent__c';
import MARKETING_CONSENT1_FIELD from '@salesforce/schema/Applicant__c.Marketing_Message_C1__c';
import MARKETING_CONSENT2_FIELD from '@salesforce/schema/Applicant__c.Marketing_Message_C2__c';
import MARKETING_CONSENT3_FIELD from '@salesforce/schema/Applicant__c.Marketing_Message_C3__c';
import PRODUCT_ONBOARDING_FIELD from '@salesforce/schema/Applicant__c.Onboarding_consent__c';
import getConsentDetails from '@salesforce/apex/ApplicantConsentController.getConsentDetails';
const FIELDS = [PERSONAL_CONSENT_FIELD,MARKETING_CONSENT1_FIELD, MARKETING_CONSENT2_FIELD, MARKETING_CONSENT3_FIELD, PRODUCT_ONBOARDING_FIELD];

export default class ApplicantConsentDetails extends LightningElement {
    @api recordId; 

    privacyConsent = false;
    marketingConsent1 = false;
    marketingConsent2 = false;
    marketingConsent3 = false;
    productOnboarding = false;

    consentMessages = {
        Privacy_Consent: '',
        Marketing_Consent: '',
        Marketing_Description: '',
        Marketing_Option_A: '',
        Marketing_Option_B: '',
        Product_Onboarding: ''
    };

    connectedCallback() {
        console.log('Record ID:', this.recordId);
    }
    @track applicants;

    @wire(getConsentMessages)
    wiredMessages({ error, data }) {

        if (data) {
            
            this.consentMessages = {
                Privacy_Consent: data.Privacy_Consent || '',
                Marketing_Consent: data.Marketing_Consent || '',
                Marketing_Description: data.Marketing_Description || '',
                Marketing_Option_A: data.Marketing_Option_A || '',
                Marketing_Option_B: data.Marketing_Option_B || '',
                Product_Onboarding: data.Product_Onboarding || ''
            };

        } else if (error) {

            console.error(
                'Error fetching consent messages:',
                error
            );

            this.consentMessages = {
                Privacy_Consent: '',
                Marketing_Consent: '',
                Marketing_Description: '',
                Marketing_Option_A: '',
                Marketing_Option_B: '',
                Product_Onboarding: ''
            };
        }
    }

    @wire(getConsentDetails, { oppId: '$recordId' })
    wiredApplicant({ error, data }) {

    if (error) {
        console.error('Error fetching Applicant consent details:', error);
        this.applicants = [];
        return;
    }

    if (Array.isArray(data)) {

        console.log('Applicant Consent Records:', JSON.stringify(data));

        this.applicants = data.map(applicant => ({
            ...applicant,

            privacyConsent:
                applicant.Personal_Data_Consent__c ?? false,

            marketingConsent1:
                applicant.Marketing_Message_C1__c ?? false,

            marketingConsent2:
                applicant.Marketing_Message_C2__c ?? false,

            marketingConsent3:
                applicant.Marketing_Message_C3__c ?? false,

            productOnboarding:
                applicant.Onboarding_consent__c ?? false
        }));

    } else {

        console.log('No applicant records found:', data);
        this.applicants = [];

    }
}



    handleCheckboxChange(event) {
        const field = event.target.dataset.name;
        this[field] = event.target.checked;
    }

    toggleSection(event) {
    const sectionContainer = this.template.querySelector('[data-id="consentSection"]');
    const iconElement = this.template.querySelector('[data-id="sectionIcon"]');
    
    if (sectionContainer && iconElement) {
        sectionContainer.classList.toggle('slds-is-open');
        
        if (sectionContainer.classList.contains('slds-is-open')) {
            iconElement.iconName = 'utility:chevrondown';
        } else {
            iconElement.iconName = 'utility:chevronright';
        }
    }
}

}