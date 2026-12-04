/**
 * @description SN-12726. Synchronous getOffer integration using the existing integration framework.
 * Request/response wrappers and field mapping are provisional until the provider contract is supplied.
 * The offer service persists the deferred integration checklists after the callout sequence.
 */
public with sharing class BREIntegrationHandler extends IntegrationHandler {
    public static final String INTEGRATION_MASTER_NAME = 'BREGetOffer';
    private static final String SUCCESS_STATUS = 'SUCCESS';

    /**
     * @description Build the provisional request from the application passed by the offer service.
     * @param requestRecords Application used to generate the offer request.
     * @return Serialized request for the integration framework.
     */
    public List<Object> generateRequest(List<Object> requestRecords) {
        Opportunity application = (Opportunity) requestRecords[0];
        GetOfferRequest offerRequest = new GetOfferRequest();
        offerRequest.applicationId = application.Application_Id__c;
        offerRequest.applicationRecordId = application.Id;
        offerRequest.productType = application.PL_Product_Type__c;
        return new List<Object>{JSON.serialize(offerRequest)};
    }

    /**
     * @description Call BRE, validate its response and insert a fresh offer after the final callout.
     * @param loanApplication Application requesting the offer.
     * @param remainingCalloutTime Remaining combined callout budget, in milliseconds.
     * @return Newly inserted offer Id.
     */
    public Id generateOffer(Opportunity loanApplication, Integer remainingCalloutTime) {
        IntegrationUtility integration = new IntegrationUtility(INTEGRATION_MASTER_NAME);
        if (!integration.requestInstance.masterRecord.Active__c || remainingCalloutTime <= 0) {
            throw new SALPLOfferService.OfferException(Label.SALPL_Offer_BRE_Failure);
        }
        // SN-12726: The utility reads timeout from this in-memory master; no configuration DML is performed.
        Decimal configuredTimeout = integration.requestInstance.masterRecord.Timeout__c;
        integration.requestInstance.masterRecord.Timeout__c = configuredTimeout == null
            ? remainingCalloutTime : Math.min(configuredTimeout, remainingCalloutTime);
        integration.deferDML();
        integration.requestInstance.checklistRecord = new Integration_Checklist__c(
            Loan__c = loanApplication.Id,
            Reference_ID__c = new Uuid().getValue(),
            Is_Latest__c = true
        );
        integration.requestInstance.request = (String) generateRequest(new List<Object>{loanApplication})[0];

        try {
            IntegrationUtility.ResponseWrapper response = integration.initiateCallout();
            GetOfferData responseData = readResponse(response);
            BRE_Output__c offer = mapOffer(loanApplication.Id, responseData.offer);
            // SN-12726: responseData.verificationRequirements holds CPV/RCU flags; field/workflow mapping awaits the contract.
            insert as system offer;
            return offer.Id;
        } catch (Exception processingException) {
            integration.requestInstance.checklistRecord.Status__c = GlobalConstants.FAILED;
            integration.requestInstance.checklistRecord.Error_Description__c = processingException.getMessage();
            if (processingException instanceof SALPLOfferService.OfferException) {
                throw processingException;
            }
            throw new SALPLOfferService.OfferException(Label.SALPL_Offer_BRE_Failure, processingException);
        }
    }

    /**
     * @description Validate transport and provisional business status before accepting an offer.
     * @param response Actual integration response and configured HTTP success code.
     * @return Nested offer and verification data from a successful BRE response.
     */
    private static GetOfferData readResponse(IntegrationUtility.ResponseWrapper response) {
        if (response.statusCode == null || response.statusCode != response.masterRecord.Success_Code__c) {
            throw new GenericException(String.isNotBlank(response.calloutErrorMessage)
                ? response.calloutErrorMessage : 'HTTP ' + String.valueOf(response.statusCode));
        }
        GetOfferResponse offerResponse = (GetOfferResponse) JSON.deserialize(response.response, GetOfferResponse.class);
        if (offerResponse == null || !SUCCESS_STATUS.equalsIgnoreCase(offerResponse.status)) {
            throw new SALPLOfferService.OfferException(offerResponse != null && String.isNotBlank(offerResponse.message)
                ? offerResponse.message : Label.SALPL_Offer_BRE_Failure);
        }
        if (offerResponse.data == null) {
            throw new SALPLOfferService.OfferException(Label.SALPL_Offer_BRE_Failure);
        }
        return offerResponse.data;
    }

    /**
     * @description Isolate provisional mapping and require all mandatory BRE Output values from the provider.
     * @param loanApplicationId Application receiving the offer.
     * @param offer Actual BRE offer values; no financial defaults are supplied.
     * @return Unsaved offer record.
     */
    private static BRE_Output__c mapOffer(Id loanApplicationId, OfferDetails offer) {
        if (offer == null) {
            throw new SALPLOfferService.OfferException(Label.SALPL_Offer_BRE_Failure);
        }
        for (Decimal requiredPositiveValue : new List<Decimal>{offer.loanAmount, offer.tenureMonths, offer.emi, offer.maxEligibleAmount}) {
            if (requiredPositiveValue == null || requiredPositiveValue <= 0) {
                throw new SALPLOfferService.OfferException(Label.SALPL_Offer_BRE_Failure);
            }
        }
        for (Decimal requiredNonNegativeValue : new List<Decimal>{offer.interestRate, offer.processingFee, offer.stampDuty}) {
            if (requiredNonNegativeValue == null || requiredNonNegativeValue < 0) {
                throw new SALPLOfferService.OfferException(Label.SALPL_Offer_BRE_Failure);
            }
        }
        return new BRE_Output__c(
            Loan__c = loanApplicationId,
            Sanctioned_Loan_Amount__c = offer.loanAmount,
            Rate__c = offer.interestRate,
            Tenure__c = offer.tenureMonths,
            Installment_Final_EMI__c = offer.emi,
            Processing_Fee__c = offer.processingFee,
            Stamp_Duty__c = offer.stampDuty,
            You_can_avail_upto__c = offer.maxEligibleAmount,
            Final_BRE_Output__c = true
        );
    }

    /** @description Provisional getOffer request; replace field names when the contract is supplied. */
    public class GetOfferRequest {
        public String applicationId;
        public Id applicationRecordId;
        public String productType;
    }

    /** @description Provisional response envelope; HTTP success alone does not mean an offer was generated. */
    public class GetOfferResponse {
        public String status;
        public String message;
        public GetOfferData data;
    }

    /** @description Provisional response nodes; verification requirements are independent of offer financial values. */
    public class GetOfferData {
        public OfferDetails offer;
        public VerificationRequirements verificationRequirements;
    }

    /** @description Provisional Y/N requirement flags. Null means not supplied, never an assumed N. */
    public class VerificationRequirements {
        public String cpvRequired;
        public String rcuRequired;
    }

    /** @description Provisional offer values mapped only from the actual BRE response. */
    public class OfferDetails {
        public String offerId;
        public Decimal loanAmount;
        public Decimal interestRate;
        public Integer tenureMonths;
        public Decimal emi;
        public Decimal processingFee;
        public Decimal stampDuty;
        public Decimal maxEligibleAmount;
    }
}