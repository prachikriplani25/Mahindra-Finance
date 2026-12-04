/**
** @author        Apoorva
** @date          28/09/2023
** @description   Whenever Disbursement Type is updated , GST API should be called
** Test Class : GSTIntegrationHandlerTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Apoorva                03/10/2023      UDBTEY-3241      Initial Version
** 
*/ 
public without sharing class GSTIntegrationHandler extends IntegrationHandler{
    private static boolean skipDML = false;
    private static boolean blnSuccess = false;
    private static IntegrationUtility utilityInstance;
    public static List<Integration_Checklist__c> lstIntegChecklist = new List<Integration_Checklist__c>();
    public static Map<String, State_GST__c> stageGstMap;
    
    /**
	* @description Skip DML
	* @author Apoorva | 10-03-2023 
	**/
    public static void deferDML(){
        skipDML = true;
    }
    
    /**
	* @description To call GST
	* @param objLoanCharge
	* @param currentLoanApplicationId
	* @param blnSuccess
	* @return Loan_Charge__c
	*/ 
    public static Loan_Charge__c getGSTDetailsCallout(Loan_Charge__c objLoanCharge, Id currentLoanApplicationId,Boolean blnSuccess) {
        
        deferDML();
        IntegrationUtility.ResponseWrapper response ;
        Set<String> setLoanApplication = new Set<String>{currentLoanApplicationId};
        Set<String> setLoanCharge = new Set<String>{objLoanCharge.Id};
        Loan_Charge__c objLoanUpdate = new Loan_Charge__c(Id = objLoanCharge.Id); 
        List<Loan_Charge__c> lstLoanCharge = new  List<Loan_Charge__c>{objLoanCharge};
        List<Opportunity> lstOpportunity = Utility.getLoanRecords(setLoanApplication);
        List<Applicant__c> lstApplicant = Utility.getPrimaryApplicantRecords(setLoanApplication);
        Set<String> setApplicant = new Set<String>{lstApplicant[0].Id};
        List<Address__c> lstAddress = Utility.getCommunicationAddressRecords(setApplicant);
        IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.GST_API);
        
        GSTIntegrationHandler handler = new GSTIntegrationHandler();  
        
        Uuid uuId = new Uuid();    
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(),  
                                                                                     Is_Latest__c = true,
                                                                                     Loan__c = currentLoanApplicationId) ;
        
        utilityInstance.requestInstance.checklistRecord = integrationChecklist; 
        List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
  
       if(!currentUser.isEmpty() && String.isNotBlank(currentUser[0].SAP_ID__c)){
            utilityInstance.requestInstance.headersMap = new Map<String,String>{'userId'=>currentUser[0].SAP_ID__c};
       }

        utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{integrationChecklist,lstLoanCharge[0],
                                                                                        lstOpportunity[0],lstAddress[0],lstApplicant[0] }).get(0);

        if(skipDML){
            utilityInstance.deferDML();
        }
       
        response = utilityInstance.initiateCallout();
        if(response.statusCode == 200){
            GSTCalculationResponseWrapper  gstResponseWrapper = GSTCalculationResponseWrapper.parse(response.response);  
            if(gstResponseWrapper.result.GSTOnlyWebServiceV14Response.returnData.gsttaxamount  != null) {                
                objLoanUpdate.GST_Amount__c = Decimal.valueOf(String.valueOf(gstResponseWrapper.result.GSTOnlyWebServiceV14Response.returnData.gsttaxamount));
                if(gstResponseWrapper.result.GSTOnlyWebServiceV14Response.returnData.gsttaxamount != null || gstResponseWrapper.result.GSTOnlyWebServiceV14Response.returnData.gsttaxamount != 'undefined'){
                    objLoanUpdate.Charge_excluding_GST__c = lstLoanCharge[0].Charge_Amount__c - Decimal.valueOf(String.valueOf(gstResponseWrapper.result.GSTOnlyWebServiceV14Response.returnData.gsttaxamount));
                } 
            }
            lstIntegChecklist.add(integrationChecklist);
            
        }else{
            lstIntegChecklist.add(integrationChecklist);
            throw new GenericException(GlobalConstants.GST_FAILURE + ' '+response.statusCode);
        }
        
        if(blnSuccess && lstIntegChecklist != null){
            //createChecklist(lstIntegChecklist);  
            IntegrationUtility.createChecklist();
        }
        return objLoanUpdate;
    }

    /**
	* @description To create integration checklist records in a bulkified manner. The creation of Integration checklist is currently not bulkified.
	* @param lstIntegChecklist
	*/   
    
    public static void createChecklist( List<Integration_Checklist__c> lstIntegChecklist) {
        if(lstIntegChecklist != null){
            Database.upsert(lstIntegChecklist,false, AccessLevel.SYSTEM_MODE);
        }
    }
    
    /** 
	* @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
	* @param  recordList pass a list of objects
	* @return : List<sObject>
	*/
    public List<Object> generateRequest(List<Object> recordList){
       Applicant__c applicantRec;
       Integration_Checklist__c intgChecklistRec;
       Address__c objAddress;
       Loan_Charge__c objLoanCharge;
       Opportunity objOpportunity;
       
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Applicant__c) {
                    applicantRec = (Applicant__c) objParam;
                } else if (objParam instanceof Integration_Checklist__c) {
                    intgChecklistRec = (Integration_Checklist__c) objParam;
                } else if (objParam instanceof Address__c) {
                    objAddress = (Address__c) objParam;
                }else if (objParam instanceof Loan_Charge__c) {
                    objLoanCharge = (Loan_Charge__c) objParam;
                }else if (objParam instanceof Opportunity) {
                    objOpportunity = (Opportunity) objParam;
                }
            }
        }
        if(objOpportunity != null && stageGstMap == null){
            stageGstMap = new Map<String, State_Gst__c>();
            List<State_Gst__c> stateGstList = [Select Id,  State_Code__c, GST_State_Code__c 
                                               From State_Gst__c ];
            if(stateGstList.size() > 0){
                for(State_Gst__c stateG: stateGstList){
                    stageGSTMap.put(stateG.State_Code__c, stateG);
                }
            }
        }
        return new List<String>{
             dataGenerator(applicantRec, intgChecklistRec, objAddress, objLoanCharge,objOpportunity)
        };
    } 
    
     /**
    * @description This method generated request body
    * @param applicant
    * @param intChecklist
    * @param objAddress
    * @param objLoanCharge
    * @param objOpportunity
    * @return String request
    */
    public String dataGenerator(Applicant__c applicant, Integration_Checklist__c intChecklist, Address__c objAddress, Loan_Charge__c objLoanCharge,Opportunity objOpportunity){
        GSTCalculationRequestWrapper requestbody = new GSTCalculationRequestWrapper();  
        GSTInput gstInput = new GSTInput();
        GSTIntegrationHandler handler = new GSTIntegrationHandler();
        gstInput.transactionuid = intChecklist.Reference_ID__c;
        DateTime myDateTime = DateTime.now(); 
        String iso8601FormattedDateTime = myDateTime.format('yyyy-MM-dd\'T\'HH:mm:ss.SSSXXX');
        
        gstInput.transactionpricedcharge  = objLoanCharge.Charge_Amount__c;
        App_Constants__mdt  gstMode = App_Constants__mdt.getInstance('GST_MODE');
        if(gstMode != null && gstMode.Value__c != null){
            requestbody.mode =  gstMode.Value__c;
        }
        
        App_Constants__mdt  gstOfficeCode = App_Constants__mdt.getInstance('GST_OFFICE_CODE');
        if(gstOfficeCode != null && gstOfficeCode.Value__c != null){
            requestbody.officeCode = gstOfficeCode.Value__c;
        }
        
        App_Constants__mdt  gstRequestType = App_Constants__mdt.getInstance('GST_request_type');
        
        if(gstRequestType != null && gstRequestType.Value__c != null){
            gstInput.requesttype = gstRequestType.Value__c;
        }
        
        App_Constants__mdt  gstChargeInclusive = App_Constants__mdt.getInstance('GST_CHARGE_INCLUSIVE');
        
        if(gstChargeInclusive != null && gstChargeInclusive.Value__c != null){
            gstInput.chargeinclusiveoftax = gstChargeInclusive.Value__c;
        }
        gstInput.transactiondate = iso8601FormattedDateTime;
        
        App_Constants__mdt  gstCurrency = App_Constants__mdt.getInstance('GST_CURRENCY_CODE');   
        
        if(gstCurrency != null && gstCurrency.Value__c != null){
            gstInput.currencycode = gstCurrency.Value__c;
        }
        
        App_Constants__mdt  gstSourceSystem = App_Constants__mdt.getInstance('GST_SOURCE_SYSTEM');   
        if(gstSourceSystem != null && gstSourceSystem.Value__c != null){
            gstInput.sourcesystem = gstSourceSystem.Value__c;
        }
        
        App_Constants__mdt  gstSAC = App_Constants__mdt.getInstance('GST_SAC');   
        if(gstSAC != null && gstSAC.Value__c != null){
            gstInput.sac = gstSAC.Value__c;
        }
        
        App_Constants__mdt  gstRelatedEntity = App_Constants__mdt.getInstance('GST_RELATED_ENTITY'); 
        if(gstRelatedEntity != null && gstRelatedEntity.Value__c != null){
            gstInput.relatedentity = gstRelatedEntity.Value__c;
        }
        
        App_Constants__mdt  gstReversal = App_Constants__mdt.getInstance('GST_REVERSAL_FLAG'); 
        if(gstReversal != null && gstReversal.Value__c != null){
            gstInput.reversaltransactionflag = gstReversal.Value__c;
        }
        
        gstInput.requestdate = iso8601FormattedDateTime;
        
        if(objOpportunity != null){
            gstInput.sourcestate = stageGSTMap.get(objOpportunity.Branch__r.Branch_State_Code__c)?.GST_State_Code__c;
        }
        if(objAddress != null){
            gstInput.destinationstate = stageGSTMap.get(objAddress.State__c)?.GST_State_Code__c;
        }
        if(applicant != null){
            gstInput.customername = applicant.Applicant_Full_Name__c;
        }
     
        requestbody.GSTOnlyInputObjV14 = gstInput;
        
          if(gstMode.Value__c != null ||   gstOfficeCode.Value__c != null || gstReversal.Value__c != null ||  gstRelatedEntity.Value__c != null
           || gstSAC.Value__c != null || gstSourceSystem.Value__c != null || gstCurrency.Value__c != null || gstChargeInclusive.Value__c != null
           || gstRequestType.Value__c != null){
              
               String requestBodyString  = JSON.serialize(requestbody);
               return requestBodyString; 
               
           }else{
               String strError = GlobalConstants.GST_MANDATORY;
             return strError;
           }
           
    }
    /**
	* @description       : Wrapper Class for GST Request
	**/    
    public class GSTCalculationRequestWrapper{
        public gstInput GSTOnlyInputObjV14;
        public String officeCode;
        public String mode;
    }
    
    /**
	* @description       : Wrapper Class for GST Input parameter
	**/
    public class GSTInput{
        public String requesttype;
        public String sac;
        public Decimal transactionpricedcharge;
        public String chargeinclusiveoftax;
        public String transactiondate;
        public String transactionuid;
        public String sourcestate;
        public String destinationstate;
        public String currencycode;
        public String sourcesystem;
        public String relatedentity;
        public String reversaltransactionflag;
        public String requestdate;
        public String customername;
    }
    
    /**
	* @description       : Wrapper Class for GST Response
	**/
    public class GSTCalculationResponseWrapper{
        public Boolean success;
        public String statusCode;
        public String message;
        public responseResult result;
    }
    
    /**
	* @description : Wrapper Class for GST Response parameter
	**/
    public class ResponseResult {
        public gstResponse GSTOnlyWebServiceV14Response;
    }
    
    /**
	* @description : Wrapper Class for GST Response parameter
	**/
    public class GSTResponse{
        public returnResponse returnData;
    }
    
    /**
	* @description  : Wrapper Class for GST Response parameter
	**/
    public class ReturnResponse{
        
        public String transactionuid;
        public String failurereason;
        public String invoicetype;
        public String gsttaxamount;        
    }
    
    /**
	* @description  : To parse the JSON
	* @param json
	* @return GSTCalculationResponseWrapper
	**/
    public static GSTCalculationResponseWrapper parse(String json) {
        return (GSTCalculationResponseWrapper) System.JSON.deserialize(json, GSTCalculationResponseWrapper.class);
    }
 
}