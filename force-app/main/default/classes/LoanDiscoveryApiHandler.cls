/**
* @author        Neha Nagpure
* @date          27/07/2026
* @description   Handler class to call the Loan Discovery API. Validates that Mobile Number and
*                at least one identifier (PAN, DL, Passport, Voter ID, Cluster ID) are present
*                on the Applicant__c record BEFORE the callout fires, then parses the
*                Success / Warning / Allowed / Error response shapes into one wrapper and
*                writes decision/decisionReason back onto Applicant__c. MT-17364 - MT-17419
* Modification Log:
  --------------------------------------------------------------------------------------------
  Developer            Date            Description
  --------------------------------------------------------------------------------------------
  Neha Nagpure         27/07/2026      Initial Version
*/
public without sharing class LoanDiscoveryApiHandler extends IntegrationHandler {
    private static final String ID_TYPE_VOTER    = 'Voter_ID';
    private static final String ID_TYPE_PASSPORT = 'Passport';
    private static final String ID_TYPE_DRIVING  = 'Driving_Licence';
    private static final String TIMESTAMP_FORMAT = 'yyyy-MM-dd\'T\'HH:mm:ss\'Z\'';
    private Applicant__c instanceApplicant;
    private Loan_Discovery_API_Config__mdt lddConfig;

    /**
    * @description : Validates that at least one of the six accepted identifiers is present on
    * the Applicant__c record before an interface is initiated. Called explicitly by
    * callLoanDiscoveryAPI() prior to the callout
    * @param  recordList  expected to contain a single Applicant__c record
    * @return List<String> validation error messages (empty list = valid)
    */
    public override List<String> validateInputData(List<Object> recordList) {
        List<String> validationErrorList = new List<String>();

        if (recordList == null || recordList.isEmpty()) {
            validationErrorList.add(GlobalConstants.LOAN_DISCOVERY_APPLICANT_RECORD_MANDATORY);
            return validationErrorList;
        }

        for (Object recordObj : recordList) {
            Applicant__c app = (Applicant__c) recordObj;

            if (String.isBlank(app.Mobile_Number__c)) {
                validationErrorList.add(GlobalConstants.LOAN_DISCOVERY_MOBILE_NUMBER_MANDATORY);
            }

            Boolean hasIdentifier = String.isNotBlank(app.PAN_ID__c)
                || String.isNotBlank(app.POI_ID__c)
                || String.isNotBlank(app.POA_ID__c)
                || String.isNotBlank(app.CIF_Number__c);

            if (!hasIdentifier) {
                validationErrorList.add(GlobalConstants.LOAN_DISCOVERY_IDENTIFIER_MANDATORY);
            }
        }

        return validationErrorList;
    }

    /**
    * @description : Implements the IntegrationHandlerInterface contract.
    * @param recordList  Applicant__c record
    * @return List<Object> single-element list containing the serialized JSON request body
    */
    public List<Object> generateRequest(List<Object> recordList) {
        if (recordList == null || recordList.isEmpty()) {
            return null;
        }        
        for (Object objParam : recordList) {
            if (objParam instanceof Applicant__c) {
                this.instanceApplicant = (Applicant__c) objParam;
                break; 
            }
        }

        return new List<Object>{ dataGenerator() };
    }

    /**
    * @description This method generates the Loan Discovery request body
    * @return String    serialized JSON request body
    */
    public String dataGenerator() {
        if (this.instanceApplicant == null) {
            return '{}';
        }
        LoanDiscoverWrapper payload = new LoanDiscoverWrapper();
        Uuid uuId = new Uuid();    
        String referenceNumber = uuId.getValue().substring(0, 36);

        payload.requestId            = referenceNumber;        
        payload.channel              = this.lddConfig.Channel__c;
        payload.mobileNumber         = this.instanceApplicant?.Mobile_Number__c;
        payload.pan                  = this.instanceApplicant?.PAN_ID__c;
        payload.voterId              = getIdentifierByType(this.instanceApplicant, ID_TYPE_VOTER);
        payload.passportNumber       = getIdentifierByType(this.instanceApplicant, ID_TYPE_PASSPORT);
        payload.drivingLicenseNumber = getIdentifierByType(this.instanceApplicant, ID_TYPE_DRIVING);        
        payload.clusterId            = this.instanceApplicant?.CIF_Number__c;
        payload.applicationId        = this.instanceApplicant?.Loan__r?.Name;
        payload.requestTimestamp     = Datetime.now().formatGMT(TIMESTAMP_FORMAT);
        if (this.lddConfig.sendParentContractNo__c) {
            payload.parentContractNo = this.instanceApplicant.Loan__r.Parent_Contract_Number__c;
        }

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(payload));
        if (String.isBlank(payload.parentContractNo)){
            body.remove('parentContractNo');
        }
        
        return JSON.serialize(body);
    }

    /**
    * @description Calls the Loan Discovery API for a given Applicant, after validating that
    * Mobile Number and at least one other identifier are populated. If validation fails, or the
    * Integration_Master__c record can't be found, no callout is made and a FAILED wrapper is
    * returned immediately.
    * @param oppId      Opportunity ID to fetch Applicant from
    * @return LoanDiscoveryResponseWrapper
    */
    public static LoanDiscoveryResponseWrapper callLoanDiscoveryAPI(Id oppId, Loan_Discovery_API_Config__mdt lddConfig) {
        LoanDiscoveryResponseWrapper parsedResponse = new LoanDiscoveryResponseWrapper();
        LoanDiscoveryApiHandler handlerInstance = new LoanDiscoveryApiHandler();
        handlerInstance.lddConfig = lddConfig;

        Applicant__c applicant = getPrimaryApplicant(oppId);
        
        if (applicant == null) {
            return buildErrorResponse(parsedResponse, 'LDD-NO-APPLICANT', GlobalConstants.LOAN_DISCOVERY_APPLICANT_RECORD_MANDATORY);
        }

        Boolean doSendBack = evaluateDoSendBack(oppId);

        List<String> validationErrors = handlerInstance.validateInputData(new List<Object>{ applicant });
        if (!validationErrors.isEmpty()) {
            return buildErrorResponse(parsedResponse, 'LDD-VALIDATION', String.join(validationErrors, '; '));
        }

        parsedResponse = executeAndParseCallout(applicant, handlerInstance, parsedResponse);

        if (parsedResponse.status == GlobalConstants.SUCCESS) {
            processSuccessfulResponse(oppId, parsedResponse, doSendBack);
        }

        return parsedResponse;
    }

    // --- HELPER METHODS ---

    private static Applicant__c getPrimaryApplicant(Id oppId) {
        List<Applicant__c> applicants = [
            SELECT Id, Name, Applicant_Type__c, Mobile_Number__c, PAN_ID__c, POI_ID__c, POI_Type__c, 
                   POA_ID__c, POA_Type__c, Loan__c, Loan__r.Name, Loan__r.Sector__c, Loan__r.RecordType.DeveloperName, 
                   Loan__r.Contract_Type__c, CIF_Number__c, Loan__r.Parent_Contract_Number__c 
            FROM Applicant__c 
            WHERE Applicant_Type__c = :GlobalConstants.APPLICANT 
            AND Loan__c = :oppId 
            WITH SYSTEM_MODE 
            LIMIT 1
        ];
        
        return applicants.isEmpty() ? null : applicants[0];
    }

    private static Boolean evaluateDoSendBack(Id oppId) {
        List<Deviations_Conditions__c> lddDeviations = [
            SELECT Id 
            FROM Deviations_Conditions__c 
            WHERE Loan__c = :oppId 
            AND Deviation_Code__c = :GlobalConstants.LOAN_DISCOVERY_DEVIATION_CODE 
            AND Type_of_Deviation__c = :GlobalConstants.LOAN_DISCOVERY_DEVIATION_TYPE 
            AND Is_Active__c = TRUE 
            WITH SYSTEM_MODE 
            ORDER BY CreatedDate DESC 
            LIMIT 1
        ];
        return lddDeviations.isEmpty(); // Returns false if deviations exist, true otherwise
    }

    private static LoanDiscoveryResponseWrapper buildErrorResponse(LoanDiscoveryResponseWrapper response, String errorCode, String errorMessage) {
        response.status = 'FAILED';
        response.errorCode = errorCode;
        response.errorMessage = errorMessage;
        return response;
    }

    private static LoanDiscoveryResponseWrapper executeAndParseCallout(Applicant__c applicant, LoanDiscoveryApiHandler handlerInstance, LoanDiscoveryResponseWrapper parsedResponse) {
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.LOAN_DISCOVERY_API);
        if (masterList.isEmpty()) {
            return parsedResponse;
        }

        Integration_Master__c masterRecord = masterList[0];
        String referenceNumber = (new Uuid()).getValue();
        
        Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
            Applicant__c = applicant.Id,
            Loan__c = applicant.Loan__c,
            Integration_Master__c = masterRecord.Id,
            Is_Latest__c = true,
            Reference_ID__c = referenceNumber
        );

        IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
        utilityInstance.requestInstance.request = (String) handlerInstance.generateRequest(new List<Object>{ applicant }).get(0);
        utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
        utilityInstance.requestInstance.externalSystem = GlobalConstants.APIGEE_EXTERNAL_SYSTEM_NAME;
        utilityInstance.requestInstance.captureResponseInAttachment = true;
        
        IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();

        if (response != null && response.statusCode == 200) {
            try {
                // Properly strip or safely translate literal control codes that break JSON parsers
                String sanitizedJson = response.response != null ? response.response.replace('\r\n', ' ').replace('\n', ' ').replace('\r', ' ') : '{}';
                parsedResponse = (LoanDiscoveryResponseWrapper) JSON.deserialize(sanitizedJson, LoanDiscoveryResponseWrapper.class);
            } catch (Exception ex) {
                return buildErrorResponse(parsedResponse, 'LDD-PARSE', GlobalConstants.LOAN_DISCOVERY_RESPONSE_PARSE_FAILED);
            }
        } else {
            return buildErrorResponse(parsedResponse, 'LDD-NO-RESPONSE', GlobalConstants.LOAN_DISCOVERY_NO_RESPONSE);
        }

        return parsedResponse;
    }

    private static void processSuccessfulResponse(Id oppId, LoanDiscoveryResponseWrapper parsedResponse, Boolean doSendBack) {
        Opportunity oppToBeUpdated = new Opportunity(
            Id = oppId, 
            Loan_Discovery_Decision__c = parsedResponse?.decision, 
            Loan_Discovery_Decision_Reason__c = parsedResponse?.decisionReason
        );        
        try {
            update as system oppToBeUpdated;
        } catch(DmlException e) {
            throw new AuraHandledException(e.getMessage());
        }        
        if (parsedResponse.loans != null && !parsedResponse.loans.isEmpty()) {
            upsertLoanDiscoveryRecords(oppId, parsedResponse.loans);
        }
        if (parsedResponse.decision == GlobalConstants.LOAN_DISCOVERY_DECISION_ALLOWED) {
            parsedResponse.decisionReason = GlobalConstants.NO_SEND_BACK;
        }        
        if (!doSendBack && parsedResponse.decision == GlobalConstants.LOAN_DISCOVERY_DECISION_WARNING) {
            parsedResponse.decisionReason = GlobalConstants.NO_SEND_BACK;
            parsedResponse.decision = GlobalConstants.LOAN_DISCOVERY_DEVIATION_DETAILS + parsedResponse.decision;
        } else if (parsedResponse.decision == GlobalConstants.LOAN_DISCOVERY_DECISION_BLOCKED || 
                  (doSendBack && parsedResponse.decision == GlobalConstants.LOAN_DISCOVERY_DECISION_WARNING)) { 
            parsedResponse.decisionReason = GlobalConstants.SEND_BACK_ACTION;
            parsedResponse.decision = GlobalConstants.LOAN_DISCOVERY_DEVIATION_DETAILS + parsedResponse.decision;
        }
    }

    private static void upsertLoanDiscoveryRecords(Id oppId, List<LoanDetailWrapper> loans) {
        Set<String> loanNumbers = new Set<String>();
        for (LoanDetailWrapper loan : loans) {
            if (loan.loanNumber != null) {
                loanNumbers.add(loan.loanNumber);
            }
        }

        if (loanNumbers.isEmpty()) {
            return;
        }

        Map<String, Loan_Discovery__c> existingLddMap = new Map<String, Loan_Discovery__c>();
        for (Loan_Discovery__c existingRec : [
            SELECT Id, Loan_Number__c 
            FROM Loan_Discovery__c 
            WHERE Loan_Application__c = :oppId 
            AND Loan_Number__c IN :loanNumbers 
            WITH SYSTEM_MODE
        ]) {
            existingLddMap.put(existingRec.Loan_Number__c, existingRec);
        }

        List<Loan_Discovery__c> lddListToUpsert = new List<Loan_Discovery__c>();

        for (LoanDetailWrapper loan : loans) {
            if (loan.loanNumber == null) continue;
            
            Loan_Discovery__c lddRecord = new Loan_Discovery__c();
            if (existingLddMap.containsKey(loan.loanNumber)) {
                lddRecord.Id = existingLddMap.get(loan.loanNumber).Id;
            } else {
                lddRecord.Loan_Application__c = oppId;
            }

            lddRecord.Loan_Number__c        = loan.loanNumber;
            lddRecord.Customer_Id__c        = loan.customerId;
            lddRecord.Customer_Name__c      = loan.customerName;
            lddRecord.Mobile_Number__c      = loan.mobileNumber;
            lddRecord.Source_System__c      = loan.sourceSystem;
            lddRecord.Product_Type__c       = loan.productType;
            lddRecord.Contract_Status__c    = loan.contractStatus;
            lddRecord.Sanction_Amount__c    = loan.sanctionAmount;
            lddRecord.Disbursed_Amount__c   = loan.disbursedAmount;
            lddRecord.Outstanding_Amount__c = loan.outstandingAmount;
            lddRecord.EMI_Amount__c         = loan.emiAmount;
            lddRecord.Branch__c             = loan.branch;
            lddRecord.Dealer_Name__c        = loan.dealerName;
            
            try {
                lddRecord.Loan_Booking_Date__c = String.isNotBlank(loan.loanBookingDate) ? Date.valueOf(loan.loanBookingDate) : null;
                lddRecord.EMI_Due_Date__c      = String.isNotBlank(loan.emiDueDate) ? Date.valueOf(loan.emiDueDate) : null;
            } catch (Exception ex) {
                throw new AuraHandledException(ex.getMessage());
            }

            lddRecord.Is_Active__c = true;
            lddListToUpsert.add(lddRecord);
        }

        if (!lddListToUpsert.isEmpty()) {
            try {
                upsert as system lddListToUpsert;
            } catch (DmlException e) {
                throw new AuraHandledException(e.getMessage());
            }
        }
    }

    /**
    * @description Pulls the identifier value off Applicant__c when its POI_Type__c or
    * POA_Type__c matches the given type label (used for voterId/passportNumber/drivingLicenseNumber,
    * which all share the same two ID/Type field pairs on the object).
    * @param applicant   Applicant__c record to inspect
    * @param typeLabel   the POI_Type__c/POA_Type__c value to match against
    * @return String     the matching ID value, or null if neither pair matches
    */
    private static String getIdentifierByType(Applicant__c applicant, String typeLabel) {
        if (applicant == null || String.isBlank(typeLabel)) {
            return null;
        }
        if (typeLabel.equalsIgnoreCase(applicant.POI_Type__c)) {
            return applicant.POI_ID__c;
        }
        if (typeLabel.equalsIgnoreCase(applicant.POA_Type__c)) {
            return applicant.POA_ID__c;
        }
        return null;
    }

    /**
    * @description wrapper covering Success / Warning / Allowed / Error response shapes
    */
    public class LoanDiscoveryResponseWrapper {
        public String requestId;
        public String status;               // SUCCESS | FAILED
        public String customerMatchStatus;  // MATCHED | NOT_FOUND
        public String decision;             // BLOCKED | WARNING | ALLOWED
        public String decisionReason;
        public Integer totalLoans;
        public List<String> systemsQueried;
        public List<String> systemsFailed;
        public List<String> warnings;
        public List<LoanDetailWrapper> loans;

        // populated only on the FAILED / error payload
        public String errorCode;
        public String errorMessage;
        public String timestamp;

        public LoanDiscoveryResponseWrapper() {
            systemsQueried = new List<String>();
            systemsFailed = new List<String>();
            warnings = new List<String>();
            loans = new List<LoanDetailWrapper>();
        }
    }

    /**
    * @description wrapper for each existing loan returned in the loans[] array
    */
    public class LoanDetailWrapper {
        public String loanNumber;
        public String customerId;
        public String customerName;
        public String mobileNumber;
        public String sourceSystem;
        public String productType;
        public String contractStatus;
        public Decimal sanctionAmount;
        public Decimal disbursedAmount;
        public Decimal outstandingAmount;
        public Decimal emiAmount;
        public String emiDueDate;
        public String loanBookingDate;
        public String branch;
        public String dealerName;
    }
    /**
     * * @description wrapper for request payload to Loan Discovery API
     */
    public class LoanDiscoverWrapper {
        public String requestId;
        public String channel;
        public String mobileNumber;
        public String pan;
        public String voterId;
        public String passportNumber;
        public String drivingLicenseNumber;
        public String clusterId;
        public String applicationId;
        public String requestTimestamp;
        public String parentContractNo;
    }
}