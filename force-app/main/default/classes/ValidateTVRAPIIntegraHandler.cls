/**
** @author        Nikhil kulkarni
** @date          29/Jan/20254
** @description   This class is used to call PCL API
** Test class :   ValidateTVRAPIHandlerTest
** --------------------------------------------------------------------------------------------
** Developer          Date            Story          Description
** --------------------------------------------------------------------------------------------
** Nikhil kulkarni    29/Jan/20254    MT-5745      Initial Version
**
*/
public without sharing class ValidateTVRAPIIntegraHandler extends IntegrationHandler{
    
    //Maps for Integration Cheecklists and associated Request/Response Files/Content Versions
    public static Map<String,Integration_Checklist__c> integrationChecklistMap = new Map<String,Integration_Checklist__c>();
    public static Map<String,List<ContentVersion>> contentVersionMap = new Map<String,List<ContentVersion>>();
    
	private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Calling Validate TVR API
    * @param loanApplication
    * @return ResponseWrapper
    */
    public static IntegrationUtility.ResponseWrapper callTVRAPI(Opportunity loanApplication) {
        IntegrationUtility.ResponseWrapper response;
        
        utilityInstance = new IntegrationUtility(GlobalConstants.TVR_API);
           
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(Reference_ID__c = uuId.getValue(),
                                                                                             Is_Latest__c = true,
                                                                                             Loan__c = loanApplication.Id);
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
                
            ValidateTVRAPIIntegraHandler handler = new ValidateTVRAPIIntegraHandler();
            utilityInstance.requestInstance.request = JSON.serialize(handler.generateRequest(new List<Object>{loanApplication}).get(0));
                
            response = utilityInstance.initiateCallout();
        	
        	if(response!=null && response.response != null && String.isNotBlank(response.response)){
             //map for Contentversion and Checklist  
             integrationChecklistMap.put(response.checklistRecord.Reference_ID__c,response.checklistRecord);
             contentVersionMap.put(response.checklistRecord.Reference_ID__c,response.versionList);
                            
             //insert integration Checklist record
             IntegrationUtility.createChecklist();
             //updateChecklistAndContentVersion();
            }
        
        return response;
    }
    
    /** 
    * 
    * @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
    * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
    */
    public List<Object> generateRequest(List<Object> recordList){
        Opportunity loanRec;
        TVRAPIRequestWrapper tvrApiRequestWrapper = new TVRAPIRequestWrapper();
        List<Object> requestList = new List<Object>();
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Opportunity) {
                    loanRec = (Opportunity) objParam;
                }
            }
            // query to Get data from Opportunity, Applicant, address, Replayment Details, IHM reciepts, Cases.
            Opportunity OpportunityRec = [SELECT Id,Application_Id__c,Offer_EMI__c,EMI_Dues_Date__c,EMI_Frequency__c,Margin_Amount__c,Tenure__c,
                                        Cash_Flow_Collectible__c,Total_Cash_Flow__c,Branch__r.Branch_Code__c,
                                        (SELECT id,Applicant_Full_Name__c,Alternate_Mobile_Number__c,Party_Relationship__c,Applicant_Type__c,
                                                Customer_Sub_Segment__c,Date_of_Birth__c,Father_Name__c,
                                                (SELECT id,Address_Line_1__c,Address_Line_2__c,	Address_Line_3__c,City__c,District__c,Zip_Code_Value__c,State__c,Taluk__c,Address_Type__c FROM Addresses__r)
                                        FROM Applicants__r),
                                          (SELECT Id,Name,Asset_Finance_Amount__c,Dealer_Location__r.Dealer__r.Name FROM Loan_Assets__r),
                                        (SELECT id,Type,Owner.Name,OwnerId FROM Cases__r WHERE Type =:GlobalConstants.TVR_CASE_TYPE Limit 1),
                                          (SELECT Id,Installments__c FROM Repayment_Details__r LIMIT 1),
                                          (SELECT id,Receipt_Number__c,Total_Receipt_Amount__c,Receipt_Id__c from IHM_Receipts__r)
                                        FROM opportunity where id=:loanRec.Id WITH SYSTEM_MODE];
            System.debug('OpportunityRec : '+OpportunityRec);
            attributes reqattributes = new attributes();
            data requestData = new data();
			//Attribute node
            if(!OpportunityRec.Cases__r.isEmpty()){
                list<user> caseOwner = [SELECT id,SAP_ID__c FROM user WHERE Id=:OpportunityRec.Cases__r[0].OwnerId];
                if(!caseOwner.isEmpty()){
                     reqattributes.user_id = caseOwner[0].SAP_ID__c;
                }
                //data node
                requestData.employee_visit = OpportunityRec.Cases__r[0].Owner.Name;
            }else{
                 reqattributes.user_id = '';
                requestData.employee_visit = '';
            }
            if(!OpportunityRec.Loan_Assets__r.isEmpty()){
                requestData.vehicle_name = OpportunityRec.Loan_Assets__r[0].Name;
                requestData.amount_financed = String.valueOf(OpportunityRec.Loan_Assets__r[0].Asset_Finance_Amount__c);
                requestData.downpayment_dealer_name = OpportunityRec.Loan_Assets__r[0].Dealer_Location__r.Dealer__r.Name;
            }
            if(!OpportunityRec.Repayment_Details__r.isEmpty()){
                requestData.total_number_of_installments = String.valueOf(OpportunityRec.Repayment_Details__r[0].Installments__c);
                requestData.remaining_number_of_installments =  String.valueOf(OpportunityRec.Repayment_Details__r[0].Installments__c);
            }
            
            //Attribute node
            reqattributes.branch_code = OpportunityRec.Branch__r.Branch_Code__c;
            reqattributes.los_environment = GlobalConstants.LOS_ENVIRONMENT;
            reqattributes.module_code = GlobalConstants.MODULE_CODE;
            reqattributes.purpose = GlobalConstants.PURPOSE;
            reqattributes.reference_number = OpportunityRec.Application_Id__c;

           
            //Data node
            requestData.emi_amount = string.valueOf(OpportunityRec.Offer_EMI__c);
            requestData.emi_due_date = OpportunityRec.EMI_Dues_Date__c;
            requestData.due_date_frequency = OpportunityRec.EMI_Frequency__c;
            requestData.downpayment = string.valueOf(OpportunityRec.Margin_Amount__c);
            requestData.tenure = string.valueOf(OpportunityRec.Tenure__c);
            requestData.ihm_paid = OpportunityRec.Cash_Flow_Collectible__c;
            requestData.ihm_paid_amount = string.valueOf(OpportunityRec.Total_Cash_Flow__c);
            for(IHM_Receipt__c ihm : OpportunityRec.IHM_Receipts__r){
                requestData.ihm_receipt_received ='Yes';
                break;
            }
			
            if(OpportunityRec.Applicants__r != null) {
                for (Applicant__c applicant : OpportunityRec.Applicants__r) {
                    if(applicant.Applicant_Type__c == GlobalConstants.APPLICANT){
                        requestData.name = applicant.Applicant_Full_Name__c;
                        requestData.father_name = applicant.Father_Name__c;
                        requestData.dob = applicant.Date_of_Birth__c;
                        requestData.profession = applicant.Customer_Sub_Segment__c;
                        requestData.coapplicant_relationship_with_customer = applicant.Party_Relationship__c;
                        requestData.alternate_number = string.valueOf(applicant.Alternate_Mobile_Number__c);
                        for(Address__c address :applicant.Addresses__r){
                            if(address.Address_Type__c == GlobalConstants.PERMANENT){
                                requestData.permanent_address = (address.Address_Line_1__c != null ? address.Address_Line_1__c + ' ' : '') +
                                (address.Address_Line_2__c != null ? address.Address_Line_2__c + ' ' : '') +
                                (address.Address_Line_3__c != null ? address.Address_Line_3__c + ' ' : '') +
                                (address.Taluk__c != null ? address.Taluk__c + ' ' : '') +
                                (address.City__c != null ? address.City__c + ' ' : '') +
                                (address.District__c != null ? address.District__c + ' ' : '') +
                                (address.State__c != null ? address.State__c + ' ' : '') +
                                (address.Zip_Code_Value__c != null ? address.Zip_Code_Value__c : '');

                                // Trim any trailing spaces
                                requestData.permanent_address = requestData.permanent_address.trim();
                            }
                        }
                    }
                    if(applicant.Applicant_Type__c == GlobalConstants.CO_APPLICANT){
                        requestData.coapplicant = applicant.Applicant_Full_Name__c;
                        for(Address__c address :applicant.Addresses__r){
                            if(address.Address_Type__c == GlobalConstants.PERMANENT){
                                requestData.permanent_address = (address.Address_Line_1__c != null ? address.Address_Line_1__c + ' ' : '') +
                                (address.Address_Line_2__c != null ? address.Address_Line_2__c + ' ' : '') +
                                (address.Address_Line_3__c != null ? address.Address_Line_3__c + ' ' : '') +
                                (address.Taluk__c != null ? address.Taluk__c + ' ' : '') +
                                (address.City__c != null ? address.City__c + ' ' : '') +
                                (address.District__c != null ? address.District__c + ' ' : '') +
                                (address.State__c != null ? address.State__c + ' ' : '') +
                                (address.Zip_Code_Value__c != null ? address.Zip_Code_Value__c : '');

                                // Trim any trailing spaces
                                requestData.permanent_address = requestData.permanent_address.trim();                            }
                        }
                    }
                    if(applicant.Applicant_Type__c == GlobalConstants.GUARANTOR){
                        requestData.guarantor = applicant.Applicant_Full_Name__c;
                    }
                }
            }


            //Assignment of nodes
            tvrApiRequestWrapper.attributes = reqattributes;
            tvrApiRequestWrapper.data = requestData;
            requestList.add(tvrApiRequestWrapper);
        }
        return requestList;
    }
    
     /**
    * @description This method is created to insert/update Integration Checklists and related ContentVersions.
    * @author Nikhil Kulkarni | 25-Oct-2024 
    * @return void
    **/
  /*  public static void updateChecklistAndContentVersion(){

        Map<String,Id> tempMap = new Map<String,Id>();  
        
        //Inserting Integration Checklist
        List<ContentVersion> contentVersionsToBeInserted = new List<ContentVersion>();
        if(!integrationChecklistMap.values().isEmpty()){
            upsert integrationChecklistMap.values();
        }
        //Inserting Content Versions
        if(!contentVersionMap.keySet().isEmpty()){
            List<ContentVersion> tempContentVersionList = new List<ContentVersion>();
            for(String tempMapKey : contentVersionMap.keySet()){
                tempContentVersionList = contentVersionMap.get(tempMapKey);
                for(ContentVersion tempContentVersion : tempContentVersionList){
                    tempContentVersion.FirstPublishLocationId = integrationChecklistMap.get(tempMapKey).Id;
                    contentVersionsToBeInserted.add(tempContentVersion);
                }
            }
        }
         if(!contentVersionsToBeInserted.isEmpty()){
              insert contentVersionsToBeInserted;
         }
         //Clearing MAP after Insert.
        integrationChecklistMap.clear();
        contentVersionsToBeInserted.clear();
    }*/
    
    /**
    * @description wrapper for Request
    */
    public class TVRAPIRequestWrapper{
        public attributes attributes;
        public data data;
    }   

    /**
    * @description wrapper for Request attribute
    */
    public class attributes{
        public String user_id;
        public String branch_code;
        public String reference_number;
        public String module_code;
        public String purpose;
        public String los_environment;
    }

    /**
    * @description wrapper for Request data
    */
    public class data{
        public String name;
        public String father_name;
        public String permanent_address;
        public date   dob;
        public String profession;
        public String vehicle_name;
        public String amount_financed;
        public String emi_amount;
        public string emi_due_date;
        public String due_date_frequency;
        public String downpayment;
        public String downpayment_dealer_name;
        public String downpayment_receipt_received;
        public String tenure;
        public String total_number_of_installments;
        public string remaining_number_of_installments;
        public String ihm_paid;
        public String ihm_paid_amount;
        public String ihm_receipt_received;
        public String employee_visit;
        public String guarantor;
        public string alternate_number;
        public String coapplicant;
        public String coapplicant_address;
        public String coapplicant_relationship_with_customer;
    }
    
}