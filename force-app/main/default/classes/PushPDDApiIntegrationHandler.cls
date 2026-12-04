/**
 * @author        Abinash Moharana
 * @date          13/08/2026
 * @description   This class PushPDDApiIntegrationHandler is Push PDD details
 * Modification Log:
 * Test class :     PushPDDApiIntegrationHandlerTest
 * --------------------------------------------------------------------------------------------
 * Developer               Date            Description
 * --------------------------------------------------------------------------------------------
 * Abinash Moharana       13/08/2026      Initial Version
 * Krishna                02/11/2026      MT-18032 - VAHAN RC details mapped to PDD request,
 *                                        merged nonMandatoryHelper into mandatoryHelper
 * Krishna                04/11/2026      MT-18032 - rto, state, city from VAHAN fields (fallback to masters)
 */
public without sharing class PushPDDApiIntegrationHandler extends IntegrationHandler {
    
    public Id loanId;
    public Opportunity loanRec;
    public Applicant__c applicantRec;
    public Loan_Asset__c assetRec;

    /**
     * @description Constructor to initialize the integration handler with a specific Loan ID
     * @param loanId The Id of the Opportunity (Loan) being processed
     */
    public PushPDDApiIntegrationHandler(Id loanId) {
        this.loanId = loanId;
    }

    /** 
     * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
     * @param recordList List of generic objects required for payload generation
     * @return List of JSON string payloads
     */
    public List<Object> generateRequest(List<Object> recordList) {
        if (recordList == null || recordList.isEmpty()) {
            return null;
        } 
        
        Integration_Master__c intgMasterRec;

        for (Object objParam : recordList) {
            if (objParam instanceof Integration_Master__c) {
                intgMasterRec = (Integration_Master__c) objParam;
            } else if (objParam instanceof Opportunity) {
                this.loanRec = (Opportunity) objParam;
            } else if (objParam instanceof Applicant__c) {
                this.applicantRec = (Applicant__c) objParam;
            } else if (objParam instanceof Loan_Asset__c) {
                this.assetRec = (Loan_Asset__c) objParam;
            }
        }

        return new List<String>{
             dataGenerator(this.loanRec, this.applicantRec, this.assetRec, intgMasterRec)
        };
    }

    /**
     * @description This method generates the request body with all JSON fields mapped
     * @param loan Opportunity record
     * @param app Applicant__c record
     * @param loanasset Loan_Asset__c record
     * @param intMaster Integration_Master__c configuration record
     * @return String JSON payload
     */
    private String dataGenerator(Opportunity loan, Applicant__c app, Loan_Asset__c loanasset, Integration_Master__c intMaster) {
        Valuation_Insurance__c valIns = new Valuation_Insurance__c();
        if(loanasset.Valuations_Insurances__r != null && !loanasset.Valuations_Insurances__r.isEmpty()){
            valIns = loanasset.Valuations_Insurances__r[0];
        }

        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();

        // MANDATORY FIELDS
        jsonObj.writeStringField('contractNumber', mandatoryHelper(loan.Loan_Account_Number__c));
        jsonObj.writeStringField('assetNumber', mandatoryHelper(loanasset.Variant__r?.Variant_Code__c));
        jsonObj.writeStringField('customerName', mandatoryHelper(app.Applicant_Full_Name__c));
        jsonObj.writeStringField('engineNumber', mandatoryHelper(loanasset.Engine_No__c));
        jsonObj.writeStringField('vertical', mandatoryHelper(loan.Sector__c));
        jsonObj.writeStringField('chassisNumber', mandatoryHelper(loanasset.Chassis_No__c));
        jsonObj.writeStringField('rcNumber', mandatoryHelper(loanasset.Registration_No__c));
        
        jsonObj.writeStringField('contractType', mandatoryHelper(getMappedContractType(loan.Contract_Type__c)));
        jsonObj.writeStringField('assetDescription', mandatoryHelper(loanasset.Variant__r?.Variant_Name__c));
        jsonObj.writeStringField('assetCost', mandatoryHelper(loanasset.Asset_Cost__c));
        jsonObj.writeStringField('doDate', dateHelper(loan.DO_Issuance_Date__c));
        jsonObj.writeStringField('yearOfMfg', mandatoryHelper(loanasset.Manufacturing_Year__c));
        jsonObj.writeStringField('status', getMetadataValue('InsuranceStatus'));
        jsonObj.writeStringField('insuranceCompany', mandatoryHelper(valIns.Insurance_Company_Name__c));
        jsonObj.writeStringField('insuranceValidity', dateHelper(valIns.Policy_End_date__c));
        jsonObj.writeStringField('insurancePolicyNumber', mandatoryHelper(valIns.Insurance_Policy_Number__c));
        jsonObj.writeStringField('insuranceType', getMetadataValue('InsuranceType'));
        jsonObj.writeStringField('sourceType', getMetadataValue('SourceType_Finnone'));
        jsonObj.writeStringField('approver', mandatoryHelper('SFDC'));
        jsonObj.writeStringField('contractStatus', mandatoryHelper('A'));
        jsonObj.writeStringField('agreementDate', dateHelper(loan.DO_Issuance_Date__c));
        jsonObj.writeStringField('regnAuthority', mandatoryHelper(loanasset.VAHAN_Registration_Authority__c)); //MT-18032
        jsonObj.writeStringField('regnPlace', mandatoryHelper(loanasset.VAHAN_Registration_Place__c)); //MT-18032
        jsonObj.writeStringField('endoresementInd', mandatoryHelper(null));
        jsonObj.writeStringField('remarks', mandatoryHelper(null));
        jsonObj.writeStringField('mode', mandatoryHelper('Mtezz'));
        jsonObj.writeStringField('regnDate', dateHelper(loanasset.VAHAN_Registration_Date__c)); //MT-18032
        jsonObj.writeStringField('expDate', dateHelper(loanasset.VAHAN_Registration_Expiry_Date__c)); //MT-18032
        jsonObj.writeStringField('fitUpto', dateHelper(loanasset.VAHAN_Fitness_Upto__c)); //MT-18032
        jsonObj.writeStringField('financerName', mandatoryHelper(loanasset.VAHAN_Financer_Name__c)); //MT-18032
        jsonObj.writeStringField('userId', mandatoryHelper(loan.BE_Code__c));

        // NON-MANDATORY FIELDS
        jsonObj.writeStringField('purDate', dateHelper(loanasset.VAHAN_Purchase_Date__c)); //MT-18032
        jsonObj.writeStringField('subStatus', mandatoryHelper(null));
        jsonObj.writeStringField('state', mandatoryHelper(String.isNotBlank(loanasset.VAHAN_State__c) ? loanasset.VAHAN_State__c : loanasset.Dealer_Location__r?.Branch__r?.Branch_State__c)); //MT-18032
        jsonObj.writeStringField('rto', mandatoryHelper(String.isNotBlank(loanasset.VAHAN_RTO__c) ? loanasset.VAHAN_RTO__c : loanasset.Dealer_Location__r?.Dealer_Location_Code__c)); //MT-18032
        jsonObj.writeStringField('vehClass', mandatoryHelper(loanasset.Variant__r?.Asset_Type__c));
        jsonObj.writeStringField('dealer', mandatoryHelper(loanasset.Dealer_Broker_Name__r?.Name));
        jsonObj.writeStringField('bodyType', mandatoryHelper(loanasset.Variant__r?.Body_Type__c)); //MT-18032
        jsonObj.writeStringField('manufacturer', mandatoryHelper(loanasset.Variant__r?.Manufacturer_Name__c));
        jsonObj.writeStringField('model', mandatoryHelper(null)); //loanasset.Variant__r?.Model__r?.Name
        jsonObj.writeNumberField('ownerSrNo', nonMandatoryHelperNum(loanasset.Number_of_Owners__c));
        jsonObj.writeNumberField('seatingCap', nonMandatoryHelperNum(loanasset.VAHAN_Seating_Capacity__c)); //MT-18032
        jsonObj.writeNumberField('standingCap', nonMandatoryHelperNum(loanasset.VAHAN_Standing_Capacity__c)); //MT-18032
        jsonObj.writeStringField('wtUnladen', mandatoryHelper(loanasset.VAHAN_Unladen_Weight__c)); //MT-18032
        jsonObj.writeStringField('gvw', mandatoryHelper(loanasset.VAHAN_Gross_Vehicle_Weight__c)); //MT-18032
        jsonObj.writeStringField('fuel', mandatoryHelper(loanasset.Fuel_Type__c));
        jsonObj.writeNumberField('cubicCap', nonMandatoryHelperNum(loanasset.VAHAN_Cubic_Capacity__c)); //MT-18032
        jsonObj.writeNumberField('wheelBase', nonMandatoryHelperNum(loanasset.VAHAN_Wheel_Base__c)); //MT-18032
        jsonObj.writeStringField('panGirNo', mandatoryHelper(null));
        jsonObj.writeNumberField('noOfCylinders', nonMandatoryHelperNum(loanasset.VAHAN_No_of_Cylinders__c)); //MT-18032
        jsonObj.writeNumberField('horsePower', nonMandatoryHelperNum(0));
        jsonObj.writeStringField('color', mandatoryHelper(loanasset.Colour__c));
        jsonObj.writeNumberField('saleAmount', nonMandatoryHelperNum(0));
        jsonObj.writeStringField('ownerName', mandatoryHelper(loanasset.Owners_Name_as_per_VAHAN__c)); //MT-18032
        jsonObj.writeStringField('ownerFatherName', mandatoryHelper(loanasset.VAHAN_Owner_Father_Name__c)); //MT-18032
        jsonObj.writeStringField('presentAddress', mandatoryHelper(loanasset.VAHAN_Present_Address__c)); //MT-18032
        jsonObj.writeStringField('permanentAddress', mandatoryHelper(loanasset.VAHAN_Permanent_Address__c)); //MT-18032
        jsonObj.writeStringField('city', mandatoryHelper(String.isNotBlank(loanasset.VAHAN_City__c) ? loanasset.VAHAN_City__c : loanasset.Dealer_Location__r?.Branch__r?.Branch_City__c)); //MT-18032
        jsonObj.writeNumberField('processedTime', nonMandatoryHelperNum(0));
        jsonObj.writeStringField('financerAddress', mandatoryHelper(null));
        jsonObj.writeStringField('withEffectFrom', mandatoryHelper(null));
        jsonObj.writeStringField('headerKey', mandatoryHelper(null));
        jsonObj.writeStringField('applNo', mandatoryHelper(loan.Application_Id__c));
        jsonObj.writeStringField('hpMatchFlag', mandatoryHelper(null));
        jsonObj.writeStringField('sourceFlag', getMetadataValue('SourceFlag'));
        jsonObj.writeStringField('bytecode', mandatoryHelper(null));
        jsonObj.writeStringField('yearOfManufacturing', mandatoryHelper(loanasset.Manufacturing_Year__c));
        jsonObj.writeNumberField('docIndex', nonMandatoryHelperNum(0));

        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }

    /**
     * @description Helper to format a standard Date into dd/MM/yyyy format for the JSON payload
     * @param val The Date field to format
     * @return String Formatted date or blank string if null
     */
    private String dateHelper(Date val) {
        if (val != null) {
            Datetime dt = Datetime.newInstance(val.year(), val.month(), val.day());
            return dt.format('dd/MM/yyyy');
        }
        return '';
    }

    /**
     * @description Helper to format a Datetime into dd/MM/yyyy format for the JSON payload
     * @param val The Datetime field to format
     * @return String Formatted date or blank string if null
     */
    private String dateHelper(Datetime val) {
        if (val != null) {
            return val.format('dd/MM/yyyy');
        }
        return '';
    }

    /**
     * @description Helper to safely parse and return a String for mapped fields (mandatory and non-mandatory)
     * @param val The dynamic Object value to convert
     * @return String Safely converted string or blank if null
     */
    private String mandatoryHelper(Object val) {
        return val != null ? String.valueOf(val) : '';
    }

    /**
     * @description Overload helper to safely return Integers and prevent null values in numeric JSON fields
     * @param val The Integer value
     * @return Integer Provided value or 0 if null
     */
    private Integer nonMandatoryHelperNum(Integer val) {
        return val != null ? val : 0;
    }

    /**
     * @description Overload helper to safely return Decimals and prevent null values in numeric JSON fields
     * @param val The Decimal value
     * @return Decimal Provided value or 0 if null
     */
    private Decimal nonMandatoryHelperNum(Decimal val) {
        return val != null ? val : 0;
    }

    /**
     * @description Retrieves the API mapped value for Contract Type from a JSON custom metadata record
     * @param sfdcContractType 
     * @return String
     */
    public String getMappedContractType(String sfdcContractType) {
        String mappedContractType = sfdcContractType; 
        if (String.isNotBlank(sfdcContractType)) {
            String mappingJson = App_Constants__mdt.getInstance('ContractType_Mapping_PDD_API').Value__c;
            if (String.isNotBlank(mappingJson)) {
                try {
                    Map<String, Object> typeMap = (Map<String, Object>) JSON.deserializeUntyped(mappingJson);
                    if (typeMap.containsKey(sfdcContractType)) {
                        mappedContractType = (String) typeMap.get(sfdcContractType);
                    }
                } catch (Exception e) {
                    System.debug(LoggingLevel.ERROR, 'Invalid JSON format in ContractType_Mapping_PDD_API metadata.');
                }
            }
        }
        return mappedContractType;
    }

    /**
     * @description This method initiates the HTTP Callout and processes the DML update on the Opportunity based on the response
     * @return IntegrationUtility.ResponseWrapper containing the status and body of the callout
     */  
    public IntegrationUtility.ResponseWrapper initiatePDDDetailsCallout(){
        IntegrationUtility.ResponseWrapper response;
        fetchRelatedRecords();        
        
        if(this.loanRec != null){            
            List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster('PDD_DETAILS_API'); 
            if(masterList.size() > 0){
                Integration_Master__c masterRecord = masterList[0];
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                Uuid uuId = new Uuid();    
                Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(
                    Reference_ID__c = uuId.getValue(),                                                                              
                    Is_Latest__c = true,
                    Loan__c = this.loanId
                );
                
                if(this.applicantRec != null){
                    integrationChecklist.Applicant__c = this.applicantRec.Id;
                }
                
                utilityInstance.requestInstance.checklistRecord = integrationChecklist; 
                utilityInstance.requestInstance.request = (String)generateRequest(new List<Object>{ 
                    masterRecord, this.loanRec, this.applicantRec, this.assetRec }).get(0);
                
                response = utilityInstance.initiateCallout();
                utilityInstance = null;
                
                if (response != null && String.isNotBlank(response.response)) {
                    PDDResponseWrapper pddRes;
                    try {
                        pddRes = (PDDResponseWrapper) JSON.deserialize(response.response, PDDResponseWrapper.class);
                        System.debug(LoggingLevel.INFO, 'PDD Response Payload: ' + response.response);
                    } catch (Exception e) {
                        throw new CalloutException('Failed to parse PDD API response.');
                    }
                    if (pddRes != null && pddRes.status != null && pddRes.status.equalsIgnoreCase('success')) {
                        System.debug(LoggingLevel.INFO, 'Push PDD API Success. Returning response to Queueable.');
                    } else {
                        String badStatus = (pddRes != null && pddRes.status != null) ? pddRes.status : 'null';
                        System.debug(LoggingLevel.ERROR, 'API rejected the request. Status: ' + badStatus);
                        throw new CalloutException('Push PDD API Failed with status: ' + badStatus);
                    }
                } else {
                    throw new CalloutException('Push PDD API returned a null or empty response.');
                }
            } else {
                throw new CalloutException('Integration Master record for PDD_DETAILS_API not found.');
            }
        } else {
            throw new CalloutException('Loan details not available for PDD API callout.');
        }
        return response;
    }

    /**
     * @description : Separate method to execute SOQL and fetch Loan, Applicant, and Asset
     * @param currentLoanId : Loan Record Id
     * @return : void (populates class-level variables)
     */
    private void fetchRelatedRecords() {
        List<Applicant__c> appList = [
            SELECT Id, Name, Applicant_Full_Name__c, Loan__c 
            FROM Applicant__c 
            WHERE Loan__c = :this.loanId 
            AND Applicant_Type__c = :GlobalConstants.APPLICANT 
            LIMIT 1
        ];
        this.applicantRec = !appList.isEmpty() ? appList[0] : new Applicant__c();

        List<Loan_Asset__c> assetList = [
            SELECT Id, Name, Asset_Cost__c,
                   Engine_No__c, Chassis_No__c, Registration_No__c, Number_of_Owners__c, 
                   Fuel_Type__c, Colour__c, Manufacturing_Month_Year__c, Manufacturing_Year__c,
                   Owners_Name_as_per_VAHAN__c,
                   //MT-18032 - VAHAN RC details
                   VAHAN_Registration_Authority__c, VAHAN_Registration_Place__c,
                   VAHAN_Registration_Date__c, VAHAN_Registration_Expiry_Date__c,
                   VAHAN_Fitness_Upto__c, VAHAN_Financer_Name__c, VAHAN_Purchase_Date__c,
                   VAHAN_Owner_Father_Name__c, VAHAN_Present_Address__c, VAHAN_Permanent_Address__c,
                   VAHAN_Seating_Capacity__c, VAHAN_Standing_Capacity__c, VAHAN_Cubic_Capacity__c,
                   VAHAN_Wheel_Base__c, VAHAN_No_of_Cylinders__c,
                   VAHAN_Unladen_Weight__c, VAHAN_Gross_Vehicle_Weight__c,
                   VAHAN_RTO__c, VAHAN_State__c, VAHAN_City__c,
                   //Loan__c fields
                   Loan__c, Loan__r.Name, Loan__r.StageName, Loan__r.Loan_Account_Number__c, 
                   Loan__r.Sector__c, Loan__r.Contract_Type__c, Loan__r.DO_Issuance_Date__c, 
                   Loan__r.Application_Id__c,Loan__r.BE_Code__c,
                   //Variant__c fields
                   Variant__r.Name, Variant__r.Variant_Code__c,//Variant__r.Model__r.Name,
                   Variant__r.Asset_Type__c, Variant__r.Manufacturer_Name__c, Variant__r.Variant_Name__c,
                   Variant__r.Body_Type__c, //MT-18032
                   //Dealer_Location__c fields:
                   Dealer_Location__r.Dealer_Location_Code__c, Dealer_Broker_Name__r.Name, 
                   Dealer_Location__r.Branch__r.Branch_City__c, Dealer_Location__r.Branch__r.Branch_State__c,
                   // Subquery fields with ORDER BY optimization
                   (SELECT Id, Insuarance_Available__c, Insurance_Company_Name__c, Insurance_CompanyName__c,
                           Policy_End_date__c, Insurance_Policy_Number__c,
                           //Insurance Company Master
                           Insurance_Company__r.Insurance_Company_Name__c, Insurance_Company__r.End_Date__c
                    FROM Valuations_Insurances__r 
                    WHERE Is_Active__c = true 
                    ORDER BY CreatedDate DESC 
                    LIMIT 1)
            FROM Loan_Asset__c 
            WHERE Loan__c = :this.loanId
            LIMIT 1
        ];

        if(!assetList.isEmpty()){
            this.assetRec = assetList[0];
            if(assetList[0].Loan__r != null){
                this.loanRec = assetList[0].Loan__r;
            }
        } else {
            this.assetRec = new Loan_Asset__c(); 
        }
    }

    /**
     * @description Fetches and sanitizes a custom metadata value from LMS_Mappings__mdt based on the provided instance name
     * @param instanceName The unformatted string parameter used to match the metadata record
     * @return String The safely extracted Value__c from the metadata record, or null if not found
     */
    private String getMetadataValue(String instanceName) {
        String instance = instanceName.left(40);
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }

    /**
     * @description Inner wrapper class to handle the JSON deserialization of the API Response
     */
    public class PDDResponseWrapper {
        public String status;
        public String data;
    }
}