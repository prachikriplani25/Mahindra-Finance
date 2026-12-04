import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue, notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import PRODUCT from '@salesforce/schema/Opportunity.PL_Product_Type__c';
import generateOffer from '@salesforce/apex/SALPLOfferController.generateOffer';
import TITLE from '@salesforce/label/c.SALPL_Offer_Title';
import COMPLETED from '@salesforce/label/c.SALPL_Offer_Completed';
import FAILURE from '@salesforce/label/c.SALPL_Offer_Failure';
import IN_PROGRESS from '@salesforce/label/c.SALPL_Offer_In_Progress';

/** SN-12726. One synchronous offer request per click; no saved checkpoints or polling. */
export default class SalplGenerateOffer extends LightningElement {
    recordIdValue;
    recordVersion = 0;
    connected = false;
    eligible = false;
    loading = false;
    errorMessage;
    labels = { title: TITLE };

    @api
    get recordId() {
        return this.recordIdValue;
    }

    set recordId(value) {
        if (value === this.recordIdValue) {
            return;
        }
        this.recordVersion += 1;
        this.recordIdValue = value;
        this.eligible = false;
        this.loading = false;
        this.errorMessage = undefined;
        this.publishState();
    }

    connectedCallback() {
        this.connected = true;
        this.publishState();
    }

    disconnectedCallback() {
        this.connected = false;
        this.recordVersion += 1;
        this.loading = false;
    }

    @wire(getRecord, { recordId: '$recordId', fields: [PRODUCT] })
    application({ data, error }) {
        if (data?.id === this.recordId) {
            this.eligible = getFieldValue(data, PRODUCT) === 'SALPL_Web';
        } else if (error) {
            this.eligible = false;
        }
        this.publishState();
    }

    get showStatus() {
        return this.eligible && Boolean(this.loading || this.errorMessage);
    }

    get progress() {
        return this.loading ? IN_PROGRESS : '';
    }

    get message() {
        return this.errorMessage;
    }

    /** @description SN-12726. The parent owns the button; disable it only while this request runs. */
    publishState() {
        if (this.connected) {
            this.dispatchEvent(new CustomEvent('offerstatechange', {
                detail: { visible: this.eligible, disabled: this.loading }
            }));
        }
    }

    /** @description Start a new attempt, including after a prior successful generation. */
    @api
    async generate() {
        if (!this.connected || !this.eligible || this.loading) {
            return;
        }
        this.loading = true;
        this.errorMessage = undefined;
        this.publishState();
        const version = this.recordVersion;
        try {
            const result = await generateOffer({ loanApplicationId: this.recordId });
            if (!this.isCurrent(version)) {
                return;
            }
            if (result.success) {
                this.dispatchEvent(new ShowToastEvent({ title: TITLE, message: COMPLETED, variant: 'success' }));
            } else {
                this.errorMessage = result.failedApi
                    ? `${result.failedApi}: ${result.message || FAILURE}` : result.message || FAILURE;
            }
            try {
                await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
            } catch (refreshError) {
                // SN-12726: A refresh failure must not change the completed integration result.
            } finally {
                if (this.isCurrent(version)) {
                    this.dispatchEvent(new CustomEvent('offerrunsettled'));
                }
            }
        } catch (error) {
            if (this.isCurrent(version)) {
                this.errorMessage = error.body?.message || FAILURE;
            }
        } finally {
            if (this.isCurrent(version)) {
                this.loading = false;
                this.publishState();
            }
        }
    }

    /** @description Ignore responses belonging to an application already left by the user. */
    isCurrent(version) {
        return this.connected && this.eligible && version === this.recordVersion;
    }
}