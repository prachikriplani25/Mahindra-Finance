/**
 * @description       : Integration handler for Sending the InitiateEsign Details to SuperApp. 
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 05-05-2026
 * @last modified by  : Deepesh Bansal
**/
public inherited sharing class SuperAppInitiateEsignIntegrationHndler extends IntegrationHandler {
    private static Boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    public static List<IntegrationUtility> utilityInstanceList = new List<IntegrationUtility>();

    /**
    * @description Skip DML.
    **/
    public static void deferDML() {
        skipDML = true;
    }

    /**
    * @description Perform deferred DML.
    **/
    public static void performDML() {
        if (!utilityInstanceList.isEmpty()) {
            for (IntegrationUtility utility : utilityInstanceList) {
                utility.save();
            }
        }
    }

    /**
    * @description Fetch Initate Esign Details From Esign API.
    * @param bureauRespId Bureau_Response__c record id
    * @return IntegrationUtility.ResponseWrapper
    **/
    public IntegrationUtility.ResponseWrapper fetchEsignDetails(Id loanApplicationId, EsignResponseWrapper esignResponseDetails) {
        IntegrationUtility.ResponseWrapper response;
        String actionField = DocumentService.getIsRequiredFieldByAction(esignResponseDetails.action);
        List<Document_Checklist__c> docChecklist = DocumentService.getDocumentChecklistByActionSuperApp(loanApplicationId, actionField);
        Opportunity loanApplicationDetails = getOpportunityDetails(loanApplicationId);
        List<Integration_Master__c> masterList =
            IntegrationService.getIntegrationMaster(GlobalConstants.SUPERAPP_INITIATE_ESIGN);
        if (masterList.isEmpty()) {
            return null;
        }

        Integration_Master__c masterRecord = masterList[0];
        Uuid uuid = new Uuid();
        Integration_Checklist__c checklistRecord = new Integration_Checklist__c(
            Loan__c = docChecklist[0].Loan__c,
            Integration_Master__c = masterRecord.Id,
            Is_Latest__c = true,
            Reference_ID__c = uuid.getValue()
        );

        if (String.isBlank(masterRecord.End_Point_URL__c)) {
            throw new GenericException('Integration Master endpoint is blank.');
        }

        utilityInstance = new IntegrationUtility(masterRecord);
        utilityInstance.requestInstance.method = masterRecord.Http_Method__c;
        utilityInstance.requestInstance.endpointURL = masterRecord.End_Point_URL__c;
        utilityInstance.requestInstance.checklistRecord = checklistRecord;
        SuperAppInitiateEsignIntegrationHndler handler = new SuperAppInitiateEsignIntegrationHndler();
        utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{docChecklist, esignResponseDetails, loanApplicationDetails}).get(0);
        if (skipDML) {
            utilityInstance.deferDML();
        }

        response = utilityInstance.initiateCallout();
        utilityInstanceList.add(utilityInstance);
        return response;
    }

    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    This method is responsible for generating request if the minimal required inputs for that interface are already added into parameter
    This method will return request which is requared for the intigration
    * @author Rohit Goel | 07-19-2023 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList){
        Opportunity loanApplication;
        EsignResponseWrapper esignResponseDetails;
        List<Document_Checklist__c> docCheckList; 
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof List<Document_Checklist__c>) {
                    docCheckList = (List<Document_Checklist__c>) objParam;
                } else if (objParam instanceof EsignResponseWrapper) {
                    esignResponseDetails = (EsignResponseWrapper) objParam;
                } else if (objParam instanceof Opportunity) {
                    loanApplication = (Opportunity) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(docCheckList, esignResponseDetails, loanApplication)
        };
    }

    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method dataGenerator is responsible for generating request data if the minimal required inputs for that interface are already added into parameter
    * @author Rohit Goel | 07-19-2023 
    * @param docCheckList 
    * @return String 
    **/    
    public String dataGenerator(List<Document_Checklist__c> docCheckList, EsignResponseWrapper esignResponseDetails , Opportunity loanApplication){
        CustomAPIRequest request = new CustomAPIRequest();
        request.status = esignResponseDetails.status;
        request.sector = loanApplication.Sector__c;
        request.errorCode = esignResponseDetails.errorCode;
        request.errorMessages = esignResponseDetails.errorMessages;
        request.data = new Data();
        request.data.request = new Request();
        request.data.request.repayerName = loanApplication.Repayment_Account_From__r.Applicant_Full_Name__c;
        request.data.request.clmsApplicationId = loanApplication.CLMS_Application_Id__c;
        request.data.request.applicationId = loanApplication.Application_Id__c;
        request.data.request.action = esignResponseDetails.action;
        request.data.records = docCheckList;
        request.data.message = esignResponseDetails.message;
        return JSON.serialize(request);
    }

     public static Opportunity getOpportunityDetails(Id applicationId){
        List<String> loanApplicationFields = new List<String>();
        List<String> signerStatusFields = new List<String>();
        for(Schema.FieldSetMember fld : SObjectType.Opportunity.FieldSets.SuperApp_Esign_Initate_Request_Callback.getFields()) {
            loanApplicationFields.add(fld.getFieldPath());
        }
        String queryTemplate = 'SELECT {0} FROM Opportunity WHERE Id =:applicationId WITH SYSTEM_MODE';
		return Database.query(String.format(
                                        queryTemplate,
                                        new List<String> {
                                            String.join(loanApplicationFields, ',')
                                        }));
    }

    class CustomAPIRequest{
        public string status;
        public string sector;
        public string refId;
        public string errorMessages;
        public string errorCode;
        public Data data;
    }

    class Data{
        public Request request;
        public List<Document_Checklist__c> records;
        public string message;
    }
    
    class Request{
        public string repayerName;
        public string clmsApplicationId;
        public string applicationId;
        public string action;
    }

    public class EsignResponseWrapper{
        public string status;
        public string errorMessages;
        public string errorCode;
        public string action;
        public string message;
    }
}