/**
** @author        Apoorva
** @date          28/09/2023
** @description   Whenever Disbursement Type is updated , TA Enquiry API should be called
** Test Class : TAEnquiryIntegrationHandlerTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Apoorva                03/10/2023      UDBTEY-3241      Initial Version
** 
*/ 
public with sharing class TAEnquiryIntegrationHandler extends IntegrationHandler{
    private static boolean skipDML = false;
    private static boolean blnSuccess = false;
    private static IntegrationUtility utilityInstance;
    public static List<Integration_Checklist__c> lstIntegChecklist = new List<Integration_Checklist__c>();
    Id relatedLoanApplicationId;
    private static LMSService lmsServiceClass;

    /**
    * @description To call TA Enquiry API
    * @param currentLoanApplicationId
    * @return Opportunity
    */ 
    public static Sobject getTAEnquiryDetailsCallout(Id currentLoanApplicationId) {
        return getTAEnquiryDetailsCallout(currentLoanApplicationId, null);
    }
    
    /**
    * @description To call TA Enquiry API
    * @param currentLoanApplicationId
    * @param relatedLoanApplicationId
    * @return Opportunity
    */ 
    public static Sobject getTAEnquiryDetailsCallout(Id currentLoanApplicationId, Id relatedLoanApplicationId) {
      

        IntegrationUtility.ResponseWrapper response ;
        List<Related_Loan_Application__c> relatedLoanApplicationList;
        if(relatedLoanApplicationId != null){
            String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
            relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
        }
        Set<String> setLoanApplication = new Set<String>{currentLoanApplicationId};
        Sobject updateRecord;
        List<Opportunity> lstOpportunity = Utility.getLoanRecords(setLoanApplication);
        List<Loan_Asset__c> lstAsset = Utility.getLoanAssetRecords(setLoanApplication);
       
        // Query body funding add-on for BCV/BAU/BLM vertical body funding deduction logic - added as part of MT-14509 story
         /*
        List<Add_On_Product__c> bodyFundingAddOns = [
            SELECT Id, Add_On_Funding_Amount__c, Disbursement_To__c, Disbursement_Type__c, 
                   Vendor_Same_as_Dealer__c, Body_Vendor__c, Product__c
            FROM Add_On_Product__c
            WHERE Loan__c = :currentLoanApplicationId
            AND Is_Active__c = true
            AND Product__c = :GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING
            AND Add_On_Funding_Amount__c > 0
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        */
        lmsServiceClass = new LMSService(currentLoanApplicationId);

        List<Add_On_Product__c> bodyFundingAddOns = lmsServiceClass.getBodyFundingHoldAddOnProducts();

        Add_On_Product__c bodyFundingAddOn = bodyFundingAddOns.isEmpty() ? null : bodyFundingAddOns[0];
       
        IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.TA_ENQUIRY_API);
        
        TAEnquiryIntegrationHandler handler = new TAEnquiryIntegrationHandler();  
        
        Uuid uuId = new Uuid();    
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(),  
                                                                                     Is_Latest__c = true,
                                                                                     Related_Loan_Application__c = relatedLoanApplicationId,
                                                                                     Loan__c = currentLoanApplicationId) ;
        
        
        utilityInstance.requestInstance.checklistRecord = integrationChecklist; 
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
         if(!currentUser.isEmpty() && String.isNotBlank(currentUser[0].SAP_ID__c)){
            utilityInstance.requestInstance.headersMap = new Map<String,String>{'userId'=>currentUser[0].SAP_ID__c};
                }
       
        utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{ 
                                                                                        integrationChecklist,
                                                                                        lstOpportunity[0],
                                                                                        lstAsset[0], 
                                                                                        relatedLoanApplicationList,
                                                                                        bodyFundingAddOn}).get(0);
        
   
          response = utilityInstance.initiateCallout();
      
            
        if(response.statusCode == 201){
            
            TAEnquiryResponseWrapper  taEnquiryResponseWrapper = TAEnquiryResponseWrapper.parse(response.response);  
            if(taEnquiryResponseWrapper.data.taAdjustmentEnquiryId != null) {
                if(relatedLoanApplicationId != null){
                    updateRecord = new Related_Loan_Application__c(Id = relatedLoanApplicationId,
                                                                    TA_Adjustment_Enquiry_ID__c =  taEnquiryResponseWrapper.data.taAdjustmentEnquiryId);
                } else{
                    updateRecord = new Opportunity(Id = currentLoanApplicationId, TA_Adjustment_Enquiry_ID__c = taEnquiryResponseWrapper.data.taAdjustmentEnquiryId);
                }
                
            }
         
            
        }else{
            
            throw new GenericException(GlobalConstants.TA_Enquiry_FAILURE + ' '+response.statusCode);
        }
     
 
        return updateRecord;
    }
    
      
    /** 
    * @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
    * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
    */
    public List<Object> generateRequest(List<Object> recordList){
       
    
        Integration_Checklist__c intgChecklistRec;
        Loan_Asset__c objAsset;
        Opportunity objOpportunity;
        List<Related_Loan_Application__c> objRelatedLoanApplicationList;
        Add_On_Product__c objBodyFundingAddOn;
        
       
       
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Integration_Checklist__c) {
                    intgChecklistRec = (Integration_Checklist__c) objParam;
                }else if (objParam instanceof Opportunity) {
                    objOpportunity = (Opportunity) objParam;
                }else if (objParam instanceof Loan_Asset__c) {
                    objAsset = (Loan_Asset__c) objParam;
                } else if (objParam instanceof List<Related_Loan_Application__c>){
                    objRelatedLoanApplicationList = (List<Related_Loan_Application__c>) objParam;
                } else if (objParam instanceof Add_On_Product__c){
                    objBodyFundingAddOn = (Add_On_Product__c) objParam;
                }
             
            }
        }
        return new List<String>{
             dataGenerator(intgChecklistRec,objOpportunity,objAsset, objRelatedLoanApplicationList, objBodyFundingAddOn)
        };
    } 
     /**
    * @description This method generated request body
    * @param intChecklist
    * @param objOpportunity
    * @param objAsset
    * @param relatedLoanApplicationList
    * @param bodyFundingAddOn
    * @return String request
    */
    public String dataGenerator( Integration_Checklist__c intChecklist,Opportunity objOpportunity,Loan_Asset__c objAsset,List<Related_Loan_Application__c> relatedLoanApplicationList, Add_On_Product__c bodyFundingAddOn){
          TAEnquiryRequestWrapper requestbody = new TAEnquiryRequestWrapper();  
      
         TAEnquiryIntegrationHandler handler = new TAEnquiryIntegrationHandler();
        

        Datetime myDateTime = objOpportunity.DateTimeCreated__c;
        String formattedDateTime = myDateTime.format('dd-MM-yyyy HH:mm:ss');
         
        App_Constants__mdt  taEnquiryDoType = App_Constants__mdt.getInstance('TAENQUIRY_DOTYPE');
        if(taEnquiryDoType != null && taEnquiryDoType.Value__c != null){
             requestbody.doType =  taEnquiryDoType.Value__c;
        }
      
       App_Constants__mdt  taEnquiryChannel = App_Constants__mdt.getInstance('TAENQUIRY_CHANNEL');
        if(taEnquiryChannel != null && taEnquiryChannel.Value__c != null){
             requestbody.channel =  taEnquiryChannel.Value__c;
        }
        
      
        requestbody.dealerCode = objAsset.Dealer_Broker_Name__r.Dealer_Code__c;
        
        //Calculating amount to be sent to TAEnquiry API 
        if(objOpportunity.Requested_Loan_Amount__c < objOpportunity.Sanctioned_Loan_Amount__c){
            requestbody.amount = objOpportunity.Requested_Loan_Amount__c;
        }else if(objOpportunity.Requested_Loan_Amount__c == objOpportunity.Sanctioned_Loan_Amount__c){
            requestbody.amount = objOpportunity.Requested_Loan_Amount__c;
        }else{
            if(objOpportunity.Margin_Collectible__c == 'Yes'){
                requestbody.amount = objOpportunity.Sanctioned_Loan_Amount__c + objOpportunity.Margin_Amount__c;
            }else{
                requestbody.amount = objOpportunity.Sanctioned_Loan_Amount__c;
            }
            
        }

        // BCV Body Funding Logic: added as part of MT-14509 story
        // For BCV vertical, when body funding add-on is added and:
        // - Disbursement Type of Asset is TA Adjustment
        // Then add the Finance Amount of Body Add-On from the amount sent to DO Enquiry API
        if(shouldAddBodyFundingAmount(objOpportunity, bodyFundingAddOn)){
            requestbody.amount = requestbody.amount + bodyFundingAddOn.Add_On_Funding_Amount__c;
        }
       
        requestbody.applicationDate =  formattedDateTime;
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            requestbody.applicationNumber = relatedLoanApplicationList[0].Loan_Account_Number__c;
        } else{
            requestbody.applicationNumber = objOpportunity.Application_Number__c; //Application_Number__c
        }
        requestbody.taReferenceId = objOpportunity.TA_Ref_No__c;
   
           if(requestbody.doType != null && requestbody.channel != null && requestbody.dealerCode != null && requestbody.amount != null
           && requestbody.applicationDate != null && requestbody.applicationNumber != null && requestbody.taReferenceId != null ){
               String requestBodyString  = JSON.serialize(requestbody);
               return requestBodyString; 
               
           }else{
             String strError = GlobalConstants.TA_Enquiry_MANDATORY;
             return strError; 
           }
             
           
           
    }
    /**
    * @description Determines if body funding amount should be added in TA Enquiry amount.
    *              Conditions: BCV/BAU/BLM vertical + New contract + Body funding exists + 
    *              + Asset Disbursement Type is TA Adjustment
    * @param objOpportunity Loan Application record
    * @param bodyFundingAddOn Body funding add-on record (can be null)
    * @return Boolean true if body funding amount should be deducted
    */
    private Boolean shouldAddBodyFundingAmount(Opportunity objOpportunity, Add_On_Product__c bodyFundingAddOn){

        return lmsServiceClass.hasBodyFundingDisbursal() &&
               GlobalConstants.TA_DEALER_TA_ADJUSTMENT.equalsIgnoreCase(objOpportunity.Disbursement_Type__c);
    }
    
    /**
    * @description       : Wrapper Class for TA Enquiry Request
    **/    
    public class TAEnquiryRequestWrapper{
     
        public String doType;
        public String dealerCode;
        public Decimal amount;
        public String applicationDate;
        public String applicationNumber;
        public String channel;
        public Decimal taReferenceId;
    }
   
    
    /**
    * @description       : Wrapper Class for TA Enquiry Response
    **/
    
    public class TAEnquiryResponseWrapper{
        public Boolean success;
        public String statusCode;
        public String message;
        public Data data ;
    }
   
    /**
    * @description  : Wrapper Class for TA Enquiry Response parameter
    **/
    
    
     public class Data {
        public String taAdjustmentEnquiryId;
        public String dealerCode ;
        public Decimal amount ;
        public String applicationDate ;
        public String applicationNumber;
        public String channel ;
        public String taReferenceId ;
    }
    /**
    * @description  : To parse the JSON
    * @param json
    * @return TAEnquiryResponseWrapper
    **/
    public static TAEnquiryResponseWrapper parse(String json) {
        return (TAEnquiryResponseWrapper) System.JSON.deserialize(json, TAEnquiryResponseWrapper.class);
    }
 
}