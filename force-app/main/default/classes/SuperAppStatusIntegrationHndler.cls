/**
 * @description       : Integration handler for Sending the esign staus to SuperApp. 
 * @author            : Nikhil Kulkarni
 * @group             :
 * @last modified on  : 03-06-2026
 * @last modified by  : Nikhil Kulkarni
**/
public class SuperAppStatusIntegrationHndler extends IntegrationHandler{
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
    * @description fech applicant details.
    * @param loanApplicationId
    * @return IntegrationUtility.ResponseWrapper
    **/
    public IntegrationUtility.ResponseWrapper fetchDetails(Id loanApplicationId){
        IntegrationUtility.ResponseWrapper response;
         Opportunity loanApplicationDetails = getApplicantDetails(loanApplicationId);
        List<Integration_Master__c> masterList =
            IntegrationService.getIntegrationMaster(GlobalConstants.SUPERAPP_STATUS_API);
        if (masterList.isEmpty()) {
            return null;
        }
        
        Integration_Master__c masterRecord = masterList[0];
        Uuid uuid = new Uuid();
        Integration_Checklist__c checklistRecord = new Integration_Checklist__c(
            Loan__c =loanApplicationDetails.Id,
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
        utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{ loanApplicationDetails}).get(0);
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
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                 if (objParam instanceof Opportunity) {
                    loanApplication = (Opportunity) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(loanApplication)
        };
    }
     /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method dataGenerator is responsible for generating request data if the minimal required inputs for that interface are already added into parameter
    * @author Rohit Goel | 07-19-2023 
    * @param docCheckList 
    * @return String 
    **/ 
    public String dataGenerator( Opportunity loanApplication){
        CustomAPIRequest request = new CustomAPIRequest();
       
        return JSON.serialize(request);
    }
    
    public static Opportunity getApplicantDetails(Id ApplicantId){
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
        public string eSignStatus;
        public string clmsApplicationId;
        public string mtezzApplicationId;
        
    }
}