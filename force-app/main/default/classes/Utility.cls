/**
** @author        Abdul
** @date          09/05/2025
** @description   Utility Class used to get the records across the org
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer                 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            08/05/2023                    Initial Version
**
*/
public without sharing class Utility {
    
    private static Map<String, DescribeSObjectResult> sObjectDescribeResults = new Map<String, DescribeSObjectResult>();
    private static Id orgWideEmailId;
    private static Map<String,String> oppIdAndApplicationIdMap = new Map<String,String>();
    public final static String ORG_WIDE_EMAIL_ADDRESS = 'Mahindra Address';
    
    /**
    * @description : To get org wide email
    * @return : OrgWideEmailAddress Id
    */
    public static Id getOrgWideEmailId(){
        if(orgWideEmailId == null){
            List<OrgWideEmailAddress> orgWideEmailList = [select id from OrgWideEmailAddress 
                                                          where DisplayName =: Label.Org_Wide_Email_based_on_Display_Name
                                                          And IsVerified = true WITH SYSTEM_MODE];
            if(!orgWideEmailList.isEmpty()){
               orgWideEmailId = orgWideEmailList[0].Id;
            }
        }
        return orgWideEmailId;
    }
    
    /**
    * @description : return all the fields of passed sobject
    * @param sObjType
    * @return list of fields
    */ 
    public static List<String> getFields(SObjectType sObjType){
        String objectName = String.Valueof(sObjType);
        DescribeSObjectResult result = sObjectDescribeResults.get(objectName);
        if(result == null){
            result = sObjType.getDescribe();
            sObjectDescribeResults.put(objectName, result);
        }
        List<String> fields = new List<String>(result.fields.getMap().KeySet());
        return fields;
    }
    
    /*******************************************************************************************************
    * @description : To get BankingDetail Records
    * @param recordIds : Set of BankingDetail  Id
    * @return : list of banking detail records
    */  
    public static List<Banking_Detail__c> getBankingDetailRecords(Set<Id> recordIds){
        return [SELECT Id,Account_Number__c,Bank_Branch_Master__r.Bank_Code__c,
                       IFSC_Code__c 
                FROM Banking_Detail__c
                WHERE Id IN:recordIds WITH SYSTEM_MODE];
    }
    
    /*******************************************************************************************************
    * @description : To get BankingDetail Records
    * @param loanApplicationIds : Set of BankingDetail  Id
    * @return List<Repayment_Detail__c> : list of banking detail records
    */  
    public static List<Repayment_Detail__c> getRelatedRepaymentDetailRecords(Set<Id> loanApplicationIds){
        return [SELECT Id,First_Installment_Month__c,Installment_End_Date__c, Tenure_in_months__c, Due_Day__c, Loan_Application__c,Repayment_Frequency__c,Installments__c  
                FROM Repayment_Detail__c
                WHERE Loan_Application__c IN:loanApplicationIds WITH SYSTEM_MODE];
    }
    
     /*******************************************************************************************************
    * @description To get Loan Application Records
    * @param applicationIds  Set of application record Id's
    * @return List<Opportunity>
    */
    public static List<Opportunity> getLoanApplicationRecords(Set<String> applicationIds){
        return [SELECT Id,Name, Application_Id__c, StageName,Sub_Stage__c, Repayment_Mode__c, Contract_Type__c , Total_No_of_Units__c,Assets_to_be_Disbursed__c
                FROM Opportunity
                WHERE Application_Id__c  IN:applicationIds WITH SYSTEM_MODE];
    }
    
     /*******************************************************************************************************
    * @description To get Loan Application Records
    * @param applicationIds  Set of application record Id's
    * @return List<Opportunity>
    */
    public static List<Repayment_Schedule__c> getActiveRepaymentSchedules(Set<String> applicationIds){
        return [SELECT Id, Installment_Number__c, Amount__c 
                FROM Repayment_Schedule__c 
                WHERE Is_Active__c = TRUE 
                AND Repayment_Detail__r.Loan_Application__c IN:applicationIds WITH SYSTEM_MODE];
    }
    
    /*******************************************************************************************************
    * @description To get Loan Application Records
    * @param loanIds  Set of loan record Id's
    * @return List<Opportunity>
    */
    public static List<Opportunity> getLoanRecords(Set<String> loanIds){
        return [SELECT Id,Application_Id__c,Name,Branch__r.Name, Branch__r.Branch_State__c, Branch__r.Branch_State_Code__c , BE_Code__c,TOLabel(EMI_Frequency__c),Disbursement_To__c,
                        Sanctioned_Loan_Amount__c,TA_Ref_No__c,Sector__c,MMFSL_Executive_Name__c ,Gross_Finance_Amount__c,Cash_Flow_Collectible__c,CPC_TVR_Task_Status__c,RC_Limit_Check_Date__c,Offer_EMI__c,Interest_rate__c,
                        DateTimeCreated__c,Net_Disbursement_Amount__c,Disbursement_Type__c,Repayment_Mode__c,Branch__r.Branch_City__c,Margin_Collectible__c ,Asset_finance_Amount__c,
                        Margin_Amount__c,Total_IHM__c,Total_Add_On_Finance_Amount__c,Gross_Amount__c,Insurance_Premium__c,Loan_Sanction_Date__c,Branch__r.Branch_Pincode__c,Application_Number__c,
                		Branch__r.Branch_Flat__c,Branch__r.Branch_Code__c,Branch__r.Branch_Address_Line_2__c,Branch__r.Branch_Address_Line_3__c,STageName,Sub_Stage__c,Assets_to_be_Disbursed__c,
                        Loan_Account_Number__c,DO_Number__c,toLabel(Contract_Type__c),Total_Add_on_Asset_Cost__c,Requested_Loan_Amount__c,RC_Limit_Status__c,FOS_Stage__c,Total_No_of_Units__c,Vertical__c,Cumulative_Sanctioned_Loan_Amount__c, Zero_RC_Limit_Dealer__c,
                        WL_Product_Type__c, //MT-17959
                        (SELECT Id,Name,Add_on_Product_Type__c ,Add_on_Funding_Amount__c,Cost__c,Premium__c, Add_to_Loan__c
                          FROM Add_On_Products__r
                         WHERE Add_to_Loan__c ='Yes' and Is_Active__c = true)
                FROM Opportunity
                WHERE Id  IN:loanIds WITH SYSTEM_MODE];
    }
    /*******************************************************************************************************
    * @description To get Loan Application Records
    * @param loanIds  Set of loan record Id's
    * @return List<Opportunity>
    */
    public static List<Opportunity> getLoanAndOtherAddOnRecords(Set<String> loanIds){
        Id otherRecordTypeID = Schema.SObjectType.Add_on_Product__c.getRecordTypeInfosByDeveloperName().get('Other').getRecordTypeId();
        return [SELECT Id,Application_Id__c,Name,Branch__r.Name, Branch__r.Branch_State__c,
                        Sanctioned_Loan_Amount__c,TA_Ref_No__c,Branch__r.Branch_State_Code__c,
                        DateTimeCreated__c,Net_Disbursement_Amount__c,Disbursement_Type__c,
                        Margin_Amount__c,Total_IHM__c,DO_Number__c,Loan_Account_Number__c,
                        DO_Issuance_Date__c,DO_Issuance_DateTime__c,Lead_Source_Type__c,
                		Margin_Collectible__c, Cash_Flow_Collectible__c,Total_Cash_Flow__c,Dealer_Subvention__c,
                        (SELECT Id,Name ,Add_on_Funding_Amount__c,Cost__c  
                          FROM Add_On_Products__r
                         WHERE Add_to_Loan__c ='Yes' and RecordTypeId=:otherRecordTypeID and Is_Active__c = true)
                FROM Opportunity
                WHERE Id  IN:loanIds WITH SYSTEM_MODE];
    }
   /*******************************************************************************************************
    * @description To get Loan Asset Records
    * @param loanIds  Set of loan record Id's
    * @return List<Loan_Asset__c>
    */
    public static List<Loan_Asset__c> getLoanAssetRecords(Set<String> loanIds){
        return [SELECT Id,Name,Asset_Cost__c, Add_on_Asset_Requirement__c, Asset_Finance_Amount__c,Asset_Usage__c,
                        Dealer_Broker_Code__c,Dealer_Broker_Name__r.Dealer_Code__c,Dealer_Broker_Name__r.Name,Dealer_Broker_Name__r.Credit_Days_Period__c,
                       Variant__r.Name,Variant__r.Model__r.Name,Dealer_Location__r.Dealer_Location_Code__c,Variant__r.Model__r.Make_Manufacturer__c,
                       Variant__r.Model__r.Make_Manufacturer__r.Name,Loan__c, Variant__r.Asset_Type__c,Engine_No__c,Chassis_No__c,
                	   Variant__r.Manufacturer_Name__c,Variant__r.Manufacturer_Code__c,Variant__r.Variant_Name__c,Registration_No__c,
                       Dealer_Location__r.Branch__r.Branch_Flat__c,Dealer_Location__r.Branch__r.Branch_Address_Line_2__c,
                       Dealer_Location__r.Branch__r.Branch_Address_Line_3__c,Dealer_Location__r.Branch__r.Branch_City__c,
                       Dealer_Location__r.Branch__r.Branch_Country__c,Dealer_Location__r.Branch__r.Branch_District__c,
                       Dealer_Location__r.Branch__r.Branch_State__c, Dealer_Location__r.Branch__r.Branch_Pincode__c,
                       Dealer_Broker_Name__r.Dealer_Address__c,
                	   Dealer_Broker_Name__r.GST_Number__c,Serial_No__c,Asset_Registrable__c,(Select Id,Insuarance_Available__c, MMFSL_endorsement_in_Insurance__c from Valuations_Insurances__r where Is_Active__c = true)
                FROM Loan_Asset__c WHERE Loan__c IN :loanIds WITH SYSTEM_MODE];
    }
    
    /*******************************************************************************************************
    * @description To get Loan Charge Records
    * @param loanIds  Set of loan record Id's
    * @return List<Loan_Charge__c>
    */
    public static List<Loan_Charge__c> getLoanChargeRecords(Set<String> loanIds){
        String filterCondition; 
        String queryTemplate;
        String chargeIdforGST = App_Constants__mdt.getInstance('ChargeIdsForGSTCalculation').Value__c;
        
        if(chargeIdforGST == GlobalConstants.GST_CHARGEMETADATA_ALL){
            queryTemplate = ' SELECT Id, Charge_Amount__c, Charge_excluding_GST__c, GST_Amount__c, Loan__c, External_Id__c, Loan_Charge_Master__r.Charge_Id__c '+                     
                                ' FROM Loan_Charge__c '+
                				' WHERE Is_Active__c = true AND {0} '+ 
                                ' WITH SYSTEM_MODE';
            filterCondition = 'Loan__c IN:loanIds';
        	
        }else{
            List<String> chargeIdforGSTList = chargeIdforGST.split(','); 
            queryTemplate = ' SELECT Id, Charge_Amount__c, Charge_excluding_GST__c, GST_Amount__c, Loan__c, External_Id__c, Loan_Charge_Master__r.Charge_Id__c '+                     
                                ' FROM Loan_Charge__c '+
                				' WHERE Is_Active__c = true AND {0} '+ 
                                ' WITH SYSTEM_MODE';
            filterCondition = 'Loan__c IN:loanIds AND Loan_Charge_Master__r.Charge_Id__c in: chargeIdforGSTList';
        }
        return Database.query(String.format(queryTemplate, 
                                            new List<String>{filterCondition}));
    }
    /*******************************************************************************************************
    * @description To get Loan Applicant Records
    * @param applicantsIds  Set of applicant record Id's
    * @return List<Applicant__c>
    */
    public static List<Applicant__c> getApplicantRecords(Set<String> applicantsIds){
        return [SELECT Id,Name, Applicant_Full_Name__c,Applicant_Id__c
                FROM Applicant__c
                WHERE Applicant_Id__c IN:applicantsIds WITH SYSTEM_MODE];
    }
    
    /*******************************************************************************************************
    * @description To get Loan Primary Applicant Records
    * @param loanIds  Set of Loan record Id's
    * @return List<Applicant__c>
    */
    public static List<Applicant__c> getPrimaryApplicantRecords(Set<String> loanIds){
        return [SELECT Id,Name, Applicant_Full_Name__c, Loan__c
                FROM Applicant__c
                WHERE Loan__c IN:loanIds and Applicant_Type__c =: GlobalConstants.APPLICANT WITH SYSTEM_MODE];
    }
    
     /*******************************************************************************************************
    * @description To get Communication Address Records
    * @param applicantsIds  Set of applicant record Id's
    * @return List<Address__c>
    */
    public static List<Address__c> getCommunicationAddressRecords(Set<String> applicantsIds){
        return [SELECT Id,State__c 
                FROM Address__c where Applicant__c IN:applicantsIds  and Communication_Address__c =: GlobalConstants.COMMUNICATION_ADDRESS_YES AND Is_Active__c =true
                WITH SYSTEM_MODE];
    }
    
    /*******************************************************************************************************
    * @description To get get BankingDetail Records
    * @param bankDetailIds  Set of BankingDetail external Id's
    * @return List<Banking_Detail__c>
    */
    public static List<Banking_Detail__c> getBankingDetailRecordsByBankingDetailIds(Set<String> bankDetailIds){
        return [SELECT Id, Penny_Drop_Status__c, Mandate_Status__c,
                	   Banking_Detail_Id__c, Applicant__r.Applicant_Id__c,
                       ENach_Authentication_Mode__c, Applicant__c,Applicant__r.Loan__c, 
                        Applicant__r.Mobile_Number__c ,Bank_Branch_Master__r.Bank_Code__c, Account_Number__c,
                        IFSC_Code__c, Account_Holders_Name__c,
                        Account_Type__c,Mode_for_ACH_Mandate__c,
                		Applicant__r.Loan__r.Loan_Account_Number__c
                FROM Banking_Detail__c
                WHERE Banking_Detail_Id__c IN:bankDetailIds WITH SYSTEM_MODE];
    }

    /**====================================================================================
    Method Name: getIntegrationMasterRecord
    Author Name: Abdul Hussain
    * @description To get IntegrationMaste rRecord
    * @param applicantId
    * @param intgMasterName
    * @return List<Integration_Master__c>
    * ===========================================================================================
    */  
    public static List<Integration_Master__c> getIntegrationMasterRecord(Id applicantId, String intgMasterName){
        if(applicantId==null || String.isBlank(intgMasterName)){
            return null;
        }
        return [SELECT Id, Http_Method__c, 
                      End_Point_URL__c, 
                      Content_Type__c,
                      (Select Id, Status__c, Is_Latest__c, Applicant__c, Loan__c
                       FROM Integration_Checklists__r
                       WHERE Is_Latest__c = true 
                       AND Applicant__c =:applicantId)
               FROM Integration_Master__c
               WHERE Name =:intgMasterName WITH SYSTEM_MODE] ;
    }
    
    /**====================================================================================
    Method Name: getSystemDocumentMasterRecord
    Author Name: Abdul Hussain
    * @description  To get IntegrationMaste rRecord
    * @return List<Document_Master__c>
    * ===========================================================================================
    */  
    public static List<Document_Master__c> getSystemDocumentMasterRecord(){
        
        return [SELECT Id,Document_Name__c,Name,Order__c                      
                FROM Document_Master__c
                WHERE Is_System_Generated__c =true AND Active__c = true
                WITH SYSTEM_MODE] ;
    }
    
    /**
    * @description : To get IntegrationMaste rRecord
    * @param filterCondition Document Master additional filter condition
    * @return List<Document_Master__c>
    *
    */  
    public static List<Document_Master__c> getDocumentMasters(String filterCondition){
        String queryTemplate = ' SELECT Id,Document_Name__c,Name,Order__c '+                     
                                ' FROM Document_Master__c '+
                                ' WHERE Active__c = true AND {0} '+ 
                                ' WITH SECURITY_ENFORCED';
        return Database.query(String.format(queryTemplate, 
                                            new List<String>{filterCondition}));
    }
    
    /**====================================================================================
    Method Name: getDocumentCheckListRecords
    Author Name: Abdul Hussain
    * @description : To get DocumentCheckList rRecord
    * @param recordIds Set of document checklist Id's
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getDocumentCheckListRecords(Set<Id> recordIds){
        
        return [SELECT Id,Document_Name__c,Checklist_ID__c, Loan__r.Application_Id__c,
                	   Stage__c, Document_Generation_Status__c,Is_Physical_Signed__c,
                	   Integration_Stage_Message__c,Only_Mahindra_Rep_Signature__c,
                	   eStamp_Status__c, eSign_Status__c, Content_Type__c
                FROM Document_Checklist__c
                WHERE Id IN:recordIds WITH SYSTEM_MODE] ;
    }
    
    /**====================================================================================
    Method Name: getDocumentCheckListRecordsApplication
    Author Name: Apoorva
    * @description : To get DocumentCheckList rRecord
    * @param recordIds Set of document checklist Id's
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getDocumentCheckListRecordsApplication(Set<Id> recordIds){
        
        return [SELECT Id,Document_Name__c,DMS_Identifier__c,ECM_Identifier__c ,Checklist_ID__c, Loan__r.Application_Id__c,
                	   Stage__c, Document_Generation_Status__c,Only_Mahindra_Rep_Signature__c,
                	   eStamp_Status__c, eSign_Status__c, Content_Type__c
                FROM Document_Checklist__c
                WHERE Loan__c IN:recordIds and  DMS_Identifier__c != null and Active__c = true  WITH SYSTEM_MODE] ;
    }

    /********************************************************
    * @description To create Intg checklist and capture request and response
    * @param request RestRequest received
    * @param response RestResponse
    * @param intgChecklist Integration_Checklist__c
    * @param callbackSetting Integration_Callback_Setting__mdt
    */
    public static void createIntgChecklist(RestRequest request, 
                                           RestResponse response,
                                           Integration_Checklist__c intgChecklist,
                                           Integration_Callback_Setting__mdt callbackSetting
                                            ){
        intgChecklist.Is_Latest__c = true;
        if(callbackSetting!=null && !callbackSetting.Capture_Response_In_Attachment__c ){
            intgChecklist.Response__c = response.responseBody.toString();
        }else{
            intgChecklist.Is_Response_In_Attachment__c = true;
        }
        intgChecklist.Direction__c = 'Inbound';
        intgChecklist.Status__c = 'Completed';
        if(callbackSetting!=null && !callbackSetting.Capture_Request_In_Attachment__c){
            intgChecklist.Request__c = request.requestBody.toString();
        }else{
            intgChecklist.Is_Request_in_Attachment__c = true;
        }
        if(Schema.sObjectType.Integration_Checklist__c.isCreateable()){
            Upsert AS SYSTEM intgChecklist;
        }else{
            throw new GenericException('ER0016',true);
        }
        
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        if(callbackSetting!=null && callbackSetting.Capture_Request_In_Attachment__c){           
            contentVersionList.add(new ContentVersion(VersionData = Blob.valueof(request.requestBody.toString()), 
                                                      Title = 'Request', Document_Type__c = 'CallIn Request', 
                                                      PathOnClient = 'Request.txt', 
                                                      FirstPublishLocationId = intgChecklist.Id));    
        }
        if(callbackSetting!=null && callbackSetting.Capture_Response_In_Attachment__c ){
            contentVersionList.add(new ContentVersion(VersionData = Blob.valueof(response.responseBody.toString()), 
                                                      Title = 'Response', Document_Type__c = 'CallIn Response', 
                                                      PathOnClient = 'Response.txt', 
                                                      FirstPublishLocationId = intgChecklist.Id));    
        } 
        if(Schema.sObjectType.ContentVersion.isCreateable()){
            Insert AS SYSTEM contentVersionList;
        }else{
            throw new GenericException('ER0013',true);
        }  
    } 
    
    
    /*******************************************************************************************************
    Method Name: getLoanApplicationExternalId
    Author Name: Ashok Reddy
    * @description  To get Loan Application external Id
    * @param applicationId
    * @return List<Opportunity>
    */

    public static List<Opportunity> getLoanApplicationExternalId(Id applicationId){
        return [SELECT Id,Name, Application_Id__c, Environment__c, Sector__c,Contract_Type__c
                FROM Opportunity
                WHERE Id =:applicationId WITH SYSTEM_MODE];
    }
  
    /**
    * @description To get action 
    * @param url
    * @return actionName
    */  
    public static String getAction(String url){
        String action = '';
        if(url !=null && (url.length() >= url.lastIndexOf('/') + 1)){
            action = url.substring(url.lastIndexOf('/')+1);    
        }
        return action;
    }

     /**
    * @description To get contentversion record
    * @param documentChecklistId
    * @param fileTitle
    * @return List<ContentVersion>
    */  
    public static List<ContentVersion> getContentVersion(Id documentChecklistId,String fileTitle){
		Set<Id> contentDocIds = new Set<Id>();
        for(ContentDocumentLink link: [Select ContentDocumentId 
                                       from ContentDocumentLInk 
                                       where LinkedEntityId =: documentChecklistId 
                                       and ContentDocument.Title =: fileTitle
                                      WITH SYSTEM_MODE]){
         contentDocIds.add(link.ContentDocumentId);                                  
       }
        
       return [SELECT Id,ContentDocumentId,Title,VersionData,
                      PathOnClient,FirstPublishLocationId 
               FROM ContentVersion
               WHERE ContentDocumentId in:contentDocIds
               AND IsLatest = true
               WITH SYSTEM_MODE
               ORDER BY CreatedDate DESC];
    }

     /**
    * @description To create a new version of file using existing content version
    * @param base64Encode
    * @param existingContentVersion
    */ 
    public static void createFileVersion(String base64Encode, ContentVersion existingContentVersion){
        if(!String.isBlank(base64Encode) && existingContentVersion != null){
            Blob blobContent = EncodingUtil.base64Decode( base64Encode );
            ContentVersion newContVersion = new ContentVersion(
                Title = existingContentVersion.Title,
                PathOnClient = existingContentVersion.PathOnClient,
                VersionData = blobContent,
                ContentDocumentId = existingContentVersion.ContentDocumentId
            );
            if(Schema.sObjectType.ContentVersion.isCreateable()){
                Insert AS SYSTEM newContVersion;
            }else{
                throw new GenericException('Insufficient previliges to create ContentVersion records');
            }
        }
    }
    
     /**
    * @description To create content version of file
    * @param data
    * @param title
    * @param name
    * @param firstPublishLocationId
    */ 
    public static void createContentVersion(String data, String title, String name, Id firstPublishLocationId){
        Blob blobContent = EncodingUtil.base64Decode( data );
    	List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = blobContent, 
                                                      Title = title, 
                                                      Document_Type__c='Callout Request',
                                                      PathOnClient = name, 
                                                      FirstPublishLocationId = firstPublishLocationId));
		if(Schema.sObjectType.ContentVersion.isCreateable()){
            Insert AS SYSTEM contentVersionList;
        }else{
            throw new GenericException('Insufficient previliges to create ContentVersion records');
        }            
    }
	
    /**
     * @description This method return integration user record id
     * @return user id
     */
    public static Id getIntegrationUser(){
        List<User> userlist = [SELECT id 
                               FROM user 
                               WHERE username =: App_Constants__mdt.getInstance('IntegrationUser').Value__c
                              WITH SYSTEM_MODE];
        if(!userlist.isEmpty()){
            return userlist[0].Id;
        }
        return null;
    }
    
    /**
     * @description This method shares content version with passed user id
     * @param userId
     * @param contentversionId
     */
    public static void shareContent(Id userId, Id contentversionId){
        List<ContentVersion> contentVersionList = [SELECT ContentDocumentId 
                                                   FROM contentversion 
                                                   WHERE id =:  contentversionId
                                                   WITH SYSTEM_MODE];
        if(!contentVersionList.isEmpty() && userId != null){
            ContentDocumentLink link = new ContentDocumentLink();
            link.LinkedEntityId = userId;
            link.ContentDocumentId = contentVersionList[0].ContentDocumentId;
            link.ShareType = 'C';
            if(Schema.sObjectType.ContentDocumentLink.isCreateable()){
                insert AS SYSTEM link;
            }
        }
    }
    
        /*******************************************************************************************************
    Method Name: getApplicantExternalId
    Author Name: Pragya Awasthi
    * @description  To get Applicant external Id
    * @param applicantId
    * @return List<Applicant__c>
    */
    public static List<Applicant__c> getApplicantExternalId(Id applicantId){
        return [SELECT Id,Name, Applicant_Id__c, POI_Type__c ,POI_ID__c, POA_Type__c ,POA_ID__c
                FROM Applicant__c
                WHERE Id =:applicantId WITH SYSTEM_MODE];
    }
    
   /*******************************************************************************************************
    Method Name: getBankingDetailExternalId
    Author Name: Pragya Awasthi
    * @description  To get BankingDetail external Id
    * @param bankingDetailId
    * @return List<Banking_Detail__c>
    */
    public static List<Banking_Detail__c> getBankingDetailExternalId(Id bankingDetailId){
        return [SELECT Id,Name, Banking_Detail_Id__c, ENach_Authentication_Mode__c 
                FROM Banking_Detail__c
                WHERE Id =:bankingDetailId WITH SYSTEM_MODE];
    }

     /**
     * @description : To get BrachBusinessHours Mapping
     * @param branchStageMapping
     * @return Map<Id,Id>
    */
    public static Map<Id,Id> getStateBusinessHoursMapping( Map<Id,String> branchStageMapping){


        Map<Id,Id> branchBusinessHourMapping = new  Map<Id,Id>();

        MAP<String,String> stateBusinessHourMapping = new Map<String,String>();
        List<TAT_Business_Hours_State_Mapping__mdt> businessHoursList = [SELECT Business_Hours_Id__c,
                                                                                State_Name__c
                                                                            FROM TAT_Business_Hours_State_Mapping__mdt 
                                                                            WHERE State_Name__c IN:branchStageMapping.values()
                                                                            WITH SYSTEM_MODE
                                                                        ];
        for(TAT_Business_Hours_State_Mapping__mdt mapping : businessHoursList){
            stateBusinessHourMapping.put(mapping.State_Name__c,mapping.Business_Hours_Id__c);
        }  

        for(Id branchId : branchStageMapping.keySet()){
            String state = branchStageMapping.get(branchId);
            if(stateBusinessHourMapping.containsKey(state)){
                branchBusinessHourMapping.put(branchId,stateBusinessHourMapping.get(state));
            }
        }     
       return branchBusinessHourMapping;
    }

    /**
     * @description : To get default business hour id
     * @return Id
    */ 
    public static Id getDefaultBusinessHoursId(){
        Id businessHourId;
        List<BusinessHours> businessHoursList = [SELECT Id 
                                                    FROM BusinessHours 
                                                    WHERE IsDefault=true 
                                                    WITH SYSTEM_MODE
                                                    LIMIT 1];

        if(businessHoursList!=null && !businessHoursList.isEmpty()){
            businessHourId = businessHoursList[0].Id;
        }  
        return businessHourId;
    }
    /**
    * @description Created a function for e-mandate
    * @author Rohit Goel | 08-09-2023 
    * @param id 
    * @return List<Opportunity> 
    **/
    public static List<Opportunity> getLoanAppRecord(String id){
        // RG UDBTEY-3819: Changed field in query from EMI_Due_Date__c to EMI_Dues_Date__c
            return [SELECT Id,Name, Application_Id__c,StageName,EMI_Dues_Date__c  ,EMI_Frequency__c,Offer_EMI__c,DateTimeCreated__c,
                           Sanctioned_Loan_Amount__c,Branch__r.Branch_Code__c
                FROM Opportunity
                WHERE Application_Id__c  =:id OR Application_Number__c =: id OR Id=: id WITH SYSTEM_MODE];
        
    }
     /**
    * @description To get the parent field value from sobject
    * @author Abdul Hussain | 30-08-2023 
    * @param sobj 
    * @param fieldAPIName 
    * @return Object
    **/
    public static Object getParentFieldValue(Sobject sobj,String fieldAPIName){
        Object fieldValue;
        if(fieldAPIName.contains('.')){
            List<string> splitedFields = fieldAPIName.split('\\.');
                for(integer i=0;i<splitedFields.size()-1;i++){
                    sobj=sobj.getSobject(splitedFields[i]);   
                }
                fieldValue = sobj.get(splitedFields[splitedFields.size()-1]);
        }else{
            fieldValue = sobj.get(fieldAPIName);
        }
        return fieldValue;
    }

    /**
     * @description To get the sharing instance records
     * @param sharingObjectName
     * @param userIds
     * @param recordId
     * @param accessLevel
     * @param rowCause
     * @return List<SObject>
     */
    public static List<SObject> getSharingRecords(String sharingObjectName,
                                    Set<Id> userIds,
                                    Id recordId,
                                    String accessLevel,
                                    String rowCause){
        List<SObject> sharingObjectRecords = new List<SObject>();
        SobjectType sharingObjectType = ((Sobject)Type.forName(sharingObjectName).newInstance()).getSobjectType();
        for(Id userId :userIds){
            SObject sharingObject = sharingObjectType.newSObject();
            sharingObject.put('ParentId', recordId);
            sharingObject.put('UserOrGroupId', userId);
            sharingObject.put('AccessLevel', accessLevel);
            if(String.isNotBlank(rowCause)){
                sharingObject.put('RowCause', rowCause);
            }
            sharingObjectRecords.add(sharingObject);
        }
        return sharingObjectRecords;
    }
     /**
     * @description To get the DO number based on LoanApplication Product
     * @param applicationId
     * @return Integer
    */
    public static Long getDONumber(Id applicationId){

        Integer todaysDate =  Integer.valueOf((System.now()).format('yyyyMMdd'));
        Opportunity latestLoanApplication;
        String currentDoNumber;
        

        Opportunity loanApplication = [SELECT Id,RecordTypeId,RecordType.DeveloperName 
                                     FROM Opportunity
                                     WHERE Id=:applicationId
                                     WITH SYSTEM_MODE];

        String partitionInput = App_Constants__mdt.getInstance('DO_Number_Cache_Partition_Name')?.Value__c;
        String doNumberCounterKey = App_Constants__mdt.getInstance('DO_Number_Counter_Cache_Key_Name')?.Value__c+loanApplication.RecordType.DeveloperName?.replaceAll('_','');
        Cache.OrgPartition orgPartition = Cache.Org.getPartition(partitionInput);

        // get the exiting product opportunity records
         List<Opportunity> existingOpportunityList = [SELECT Id,DO_Number__c FROM Opportunity
                                                     WHERE RecordTypeId=:loanApplication.RecordTypeId AND
                                                     DO_Number__c != null AND Id != :applicationId
                                                     WITH SYSTEM_MODE
                                                     Order By DO_Number__c DESC
                                                     LIMIT 1];


        Product_Level_Setting__mdt productSetting = Product_Level_Setting__mdt.getInstance(loanApplication.RecordType.DeveloperName);
        // populate values from Product level settings                                             
        Integer prefixLength = (String.valueOf(productSetting.Product_DO_Prefix__c.setScale(0))).length();   
        // this is used to extract the counter from the DO number                                          
        Integer actualNumberIndex = prefixLength + 8;
        Integer zeroPadding = Integer.valueOf(productSetting.Number_of_Zero_Padding__c);
        Long doCounter;
        String productPrefix = (productSetting != null && productSetting.Product_DO_Prefix__c !=null) ? 
                                            String.valueOf(productSetting.Product_DO_Prefix__c.setScale(0)) : '';
        // get the latest DO number from cache                                   
        if (orgPartition?.contains(doNumberCounterKey)) {
            String currentDoNumberCounter = (String)orgPartition.get(doNumberCounterKey);
            Integer currentdoNumberDate = Integer.valueOf(currentDoNumberCounter.subString(prefixLength,actualNumberIndex));
            if(currentdoNumberDate == todaysDate){
                doCounter = Integer.valueOf(currentDoNumberCounter.substring(actualNumberIndex)); 
                doCounter +=1;
                currentDoNumber = currentDoNumberCounter.substring(0,actualNumberIndex) + String.valueOf(doCounter).leftPad(zeroPadding, '0');
            }else{
                currentDoNumber = productPrefix + todaysDate + String.valueOf(1).leftPad(zeroPadding, '0');
            }
        }else{ //   if the cache is not present, get the latest DO number from the opportunity
            if(existingOpportunityList != null && !existingOpportunityList.isEmpty()){
                latestLoanApplication = existingOpportunityList[0];
                String latestDoNumber = String.valueOf(latestLoanApplication.DO_Number__c);
                // to get the latest DO number date so that we can reset the counter if its not todays date
                Integer doNumberDate = Integer.valueOf(latestDoNumber.subString(prefixLength,actualNumberIndex));
                if(doNumberDate == todaysDate){
                    doCounter = Integer.valueOf(latestDoNumber.substring(actualNumberIndex)); 
                    doCounter +=1;
                    currentDoNumber = latestDoNumber.substring(0,actualNumberIndex) + String.valueOf(doCounter).leftPad(zeroPadding, '0');
                }else{
                    currentDoNumber = productPrefix + todaysDate + String.valueOf(1).leftPad(zeroPadding, '0');    
                }
                
            }else{
                currentDoNumber = productPrefix + todaysDate + String.valueOf(1).leftPad(zeroPadding, '0');
            }  
        }
        orgPartition?.put(doNumberCounterKey,currentDoNumber);

        return Long.valueOf(currentDoNumber);
    }
    
   /**
     * @description To get list of characters from String
     * @param str
     * @return List
    */
    public static List<String> getCharacterList(String str){
        Integer temp = 0;
        List<String> characterList = new List<String>();
        if(String.isNotBlank(str)){
           For(Integer i=0; i<str.length(); i++){
               temp = str.charAt(i);
               characterList.add(String.fromCharArray( new List<integer> { temp } ));
           }
       }
        
        return characterList;
    }
    
    /**
     * @description To get list of LoanApplication record  from Application Extrnl Id
     * @param str
     * @return List
    */
    public static List<Opportunity> getLoanApplication(String applicationExtrnlId){
        return [Select Id, Application_Id__c FROM Opportunity WHERE Application_Id__c=:applicationExtrnlId WITH SYSTEM_MODE];
    }
    /**
     * @description Method to get the Applicant Id map with Applicant_Id__c externalId and key and Applicant record as value.
     * @param Set<Str>
     * @return Map<String,Applicant__c>
    */
    public Static Map<String,Applicant__c> getApplicantIdMap(Set<String> idSet){
        List<Applicant__c> applicantList =[SELECT Id,Applicant_Id__c,Loan__c,BE_Selected_UCIC__c,
                                                    Applicant_Full_Name__c, Posidex_Output__c, Applicant_Type__c
                                            FROM Applicant__c 
                                            WHERE Applicant_Id__c IN :idSet WITH SYSTEM_MODE];
        Map<String, Applicant__c> appIdMap =new Map<String, Applicant__c>();
        if(applicantList.size()>0){
            for(Applicant__c applicantRec : applicantList){
                appIdMap.put(applicantRec.Applicant_Id__c,applicantRec);
            }
        }
        return appIdMap;
    }

    /**
     * @description Method to get the Dedupe Match Result Records related to Applicant.
     * @param Set<Str>
     * @return Map<String,Dedupe_Match_Result__c>
    */
    public Static Map<String,List<Dedupe_Match_Result__c>> getDedupeMatchResultsOfApplicant(Set<String> idSet){
        List<Dedupe_Match_Result__c> dedupeRecordsList =[SELECT Id,Name,Applicant__r.Applicant_Id__c,Is_Active__c,External_Id__c 
                                            FROM Dedupe_Match_Result__c 
                                            WHERE Applicant__r.Applicant_Id__c IN :idSet WITH SYSTEM_MODE];
        Map<String, List<Dedupe_Match_Result__c>> appIdMap = new Map<String, List<Dedupe_Match_Result__c>>();
        if(dedupeRecordsList.size()>0){
            for(Dedupe_Match_Result__c dedupeRec : dedupeRecordsList){
                if(appIdMap.keySet().contains(dedupeRec.Applicant__r.Applicant_Id__c)){
                     appIdMap.get(dedupeRec.Applicant__r.Applicant_Id__c).add(dedupeRec);
                }else{
                    appIdMap.put((String)dedupeRec.Applicant__r.Applicant_Id__c,new List<Dedupe_Match_Result__c>{dedupeRec});
                }
                
            }
        }
        return appIdMap;
    }

     /**
     * @description To compare the values dynamically based on given type
     * @param actualValue
     * @param valueToCompare
     * @param type
     * @return Boolean
    */
    public static Boolean isMatch(Object actualValue,Object valueToCompare,String type){
        Boolean result = false;
        type = type?.toLowerCase();
        switch on type {
            when 'string' {	
                result = (String.valueOf(actualValue) == String.valueOf(valueToCompare));
            }	
            when 'integer' {
                result = (Integer.valueOf(actualValue) == Integer.valueOf(valueToCompare));
            }
            when 'decimal' {
                result = Decimal.valueOf(String.valueOf((actualValue))) == Decimal.valueOf(String.valueOf((valueToCompare)));
            }
            when 'boolean' {
                result = Boolean.valueOf(actualValue) == Boolean.valueOf(valueToCompare);
            }
        }
        return result;
    }

    /**
     * @description To get list of LoanApplication record  from Opportunity Id
     * @param str
     * @return List
    */
    public static List<Opportunity> getOpportunityById(String oppId){
        return [Select Id, Application_Id__c, Name, Contract_Type__c, Loan_Sanction_Date__c,DateTimeCreated__c,RecordType.Name,RecordType.DeveloperName, SOH_Stock_on_Hand__c,Loan_Account_Number__c,Parent_Contract_Branch__c,
                          parent_contract_vertical__c,Parent_Closure_Value__c,Parent_Contract_Number__c, Sector__c, BE_Code__c,Parent_Contract_Status__c,
                          Loan_Asset__r.Variant__r.Asset_MIS__c, StageName, Sub_Stage__c,Pre_DO_Validation_Success__c,ECC_Parent_Instalment_Amount__c,
                		  ECC_Parent_Instalment_Frequency__c,ECC_Parent_Sanction_Amount__c,RecordTypeId,Pre_DO_Validation_Send_Back__c, Zero_RC_Limit_Dealer__c,
                		  RC_Limit_Check_Date__c,RC_Limit_Amount__c,RC_Limit_Count__c,RC_Limit_Days__c,RC_Utilisation_Amount__c,RC_Utilisation_Count__c,
                		  RC_Utilisation_Days__c,RC_Dealer_End_Date__c,RC_Limit_Status__c, Vehicle_Type__c, Sanctioned_Loan_Amount__c,Process_for_the_Application__c,
                          CPC_Post_Sanction_Task_Status__c,CPC_TVR_Task_Status__c,CPC_Pre_DO_Verification_Task_Status__c, FCU_Skipped__c,Branch__r.Custodian_Code__c,
                          CPC_Disbursement_Task_Status__c, CPC_Dedupe_Tasks_Status__c ,CPC1_Entry_TimeStamp__c,FCU_Status__c,FCU_Sampled_Status__c,FCU_Required__c,
                          CPC2_Entry_Timestamp__c,Repayment_Account_From__c, Loan_Asset__r.Asset_Registrable__c,
                          Hold_Disbursement__c,Hold_Disbursement_Amount__c,Cash_Flow_Collectible__c,Insurance_Premium__c,Total_Cash_Flow__c,Dealer_Subvention__c,Vertical__c
                          ,PL_Product_Type__c // SN-12726
                FROM Opportunity 
                WHERE Id =: oppId WITH SYSTEM_MODE];
    }
    
     /**
     * @description To get ApplicationId from Opportunity through Id
     * @param oppId
     * @return String
    */
    public static String storeAndGetLoanApplicationId(String oppId){
        
        String applicationId = '';
        if(!String.isBlank(oppId)){
            if(oppIdAndApplicationIdMap.keyset().contains(oppId)){
                applicationId = oppIdAndApplicationIdMap.get(oppId);             
            }else{
                List<Opportunity> oppList = getOpportunityById(oppId);
                oppIdAndApplicationIdMap.put(oppId,oppList[0].Application_Id__c);
                applicationId = oppList[0].Application_Id__c;
            }
        }
        return applicationId;
      				
    }

    /**
     * @description To update the opportunity and retry incase if the failure is due to duplicate DO Number
     * @param loanApplication
     * @param retryCounter
    */
    public static void updateLoanApplication(List<Opportunity> loanApplications,Integer retryCounter){
		
        Integer maxRetryCounter = Integer.valueOf(App_Constants__mdt.getInstance('Update_Application_Retry_Count').Value__c);
        Boolean logError = false;
        List<Opportunity> loansToRetry = new List<Opportunity>();

        try{
           
            List<Database.SaveResult> saveResults = Database.update(loanApplications, false,AccessLevel.SYSTEM_MODE); 

            for (Integer i = 0; i < saveResults.size(); i++) {
                
                Database.SaveResult result = saveResults[i];
                System.debug('result'+ JSON.serialize(result));
                Opportunity loanApplication = loanApplications[i];
                if (!result.isSuccess()) {

                    for (Database.Error err : result.getErrors()) {
                        if (err.getMessage().contains(App_Constants__mdt.getInstance('DO_Number_Duplicate_Error')?.Value__c) ||
                           err.getStatusCode() == StatusCode.DUPLICATE_VALUE) {
                            if (retryCounter < maxRetryCounter) {
                                loanApplication.DO_Number__c = Utility.getDONumber(loanApplication.id);
                                loansToRetry.add(loanApplication);  // Track for retrying
                            } else {
                                Log.error(err.getMessage(), Log.SeverityType.High);
                            }
                        } else {
                            Log.error(err.getMessage() + '-' +loanApplication.Id, Log.SeverityType.High);
                        }
                    }
                }
            }
            if(!loansToRetry.isEmpty()){
                retryCounter++;
                updateLoanApplication(loansToRetry,retryCounter);
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            logError = true;
        }finally{
            if (retryCounter >= maxRetryCounter || logError) {
                Log.saveLogs();
            }
        }
    }
    /** 
     * Retrieves a set of retry error codes from the custom metadata type 'Retry_Error_Code'.
     * @param void
     * @return Set<Integer> 
    */
    public static Set<Integer> getRetryErrorCodes() {
        Set<Integer> retryErrorCodes = new Set<Integer>();
        String retryErrorCodesValue = App_Constants__mdt.getInstance('Retry_Error_Code').Value__c;
        if(String.isNotBlank(retryErrorCodesValue)){
            for (String code : retryErrorCodesValue.split(':')) {
                retryErrorCodes.add(Integer.valueOf(code.trim()));
            }
        }
        return retryErrorCodes;
    }

    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Abdul Hussain | 29-09-2025 
     * @param instanceName 
     * @return String 
     **/
    public static String getLMSMappingMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }

    /**
     * @description Created this function to Call Partial Update and Get Repayment API and Return the Details without Making a DML.
     * @author Deepesh Bansal | 16-10-2025 
     * @param loanApplicationId 
     * @return RepaymentResponseWrapper 
     **/
    public static RepaymentResponseWrapper getRepaymentScheduleNoDML(String loanApplicationId) {
        RepaymentResponseWrapper response = new RepaymentResponseWrapper();
        IntegrationUtility.ResponseWrapper responseGetRepayment;
        IntegrationUtility.ResponseWrapper  responsePartialUpdate;
        if(String.isNotBlank(loanApplicationId)){
            LMSSetRepaymentScheduleHandler.allowOpportunityUpdate = FALSE;
            LMSSetRepaymentScheduleHandler.allowLoanAssetUpdate = FALSE;
            LMSSetRepaymentScheduleHandler.deferDML();
            LMSSetRepaymentScheduleHandler.deferValidationCharges();
            LMSSetRepaymentScheduleHandler lmsSetRepHandler = new LMSSetRepaymentScheduleHandler(loanApplicationId,false);
            responsePartialUpdate = lmsSetRepHandler.updateApplication();
            if (responsePartialUpdate!=null && responsePartialUpdate.statusCode == 200) {
                LMSGetRepaymentScheduleHandler.allowOpportunityUpdate = FALSE;
                LMSGetRepaymentScheduleHandler.deferDML(); 
                LMSGetRepaymentScheduleHandler repaymentSchedules = new LMSGetRepaymentScheduleHandler(loanApplicationId);
                responseGetRepayment = repaymentSchedules.getRepaymentSchedule();
                if(responseGetRepayment != NULL && responseGetRepayment.statusCode == 200){
                    LMSGetRepaymentScheduleHandler.responseWrapper repaymentResponse = LMSGetRepaymentScheduleHandler.parse(responseGetRepayment.response);
                    response.status = GlobalConstants.SUCCESS;
                    response.message = 'Repayment Schedule Fetched Successfully';
                    response.rawRepaymentScheduleJson = responseGetRepayment.response;
                    response.repaymentSchdeduleDetails = getRepaymentScheduleMap(repaymentResponse);
                } else{
                    LMSGetRepaymentScheduleHandler.responseWrapper repaymentResponse = LMSGetRepaymentScheduleHandler.parse(responseGetRepayment.response);
                    response.status = GlobalConstants.FAILED;
                    response.message = repaymentResponse?.errorDesc;
                    response.rawRepaymentScheduleJson = responseGetRepayment.response;
                }
            } else{
                response.status = GlobalConstants.FAILED;
                response.message = 'Partial Update API Failed';
            }
        } else{
            response.status = GlobalConstants.FAILED;
            response.message = 'Loan Application Id is blank';
        }
        return response;
    }

    /**
     * @description Created this function to Deserialize the response and return the map.
     * @author Deepesh Bansal | 16-10-2025 
     * @param repaymentResponse 
     * @return Map<Integer, String> 
     **/
    public static Map<Integer, Decimal> getRepaymentScheduleMap(LMSGetRepaymentScheduleHandler.responseWrapper repaymentResponse) {
        Map<Integer, Decimal> repaymentSchdeduleDetails = new Map<Integer, Decimal>();
        for(LMSGetRepaymentScheduleHandler.repaymentScheduleAPIDetail installment : repaymentResponse.repaymentScheduleAPIResponse.repaymentScheduleAPIDetails){
            if(!repaymentSchdeduleDetails.containsKey(Integer.valueOf(installment.installmentNo))){
                repaymentSchdeduleDetails.put(Integer.valueOf(installment.installmentNo), Decimal.valueOf(installment.installmentAmount.substringAfter (' ').replace(',','')));
            }
        } 
        return repaymentSchdeduleDetails;
    }

    public class RepaymentResponseWrapper{
        public String status;
        public String message;
        public Map<Integer, Decimal> repaymentSchdeduleDetails;
        public String rawRepaymentScheduleJson;
    }

    /**
     * @description  Created this function to Notify DO Issued and Update Sub Stage to DO Issued.
     * @author Abdul Hussain | 23-10-2025 
     * @param opportunityId 
     **/
    public static void notifyAndUpdateDOIssued(Id opportunityId){
        
       List<Opportunity> loanApplicationList = [SELECT Id, BE_Code__c, Application_Id__c, Loan_Account_Number__c,
                                                        Sector__c, Contract_Type__c, Assets_to_be_Disbursed__c
                                                 FROM Opportunity 
                                                 WHERE Id=:opportunityId
                                                 WITH SYSTEM_MODE];
        if(loanApplicationList != null && !loanApplicationList.isEmpty()){
            
            Opportunity loanApplication = loanApplicationList[0];
            
            if(PLUtility.isPersonalLoanApplication(loanApplication)){
             
            CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(loanApplication.Application_Id__c, GlobalConstants.REQUEST_INFO_DO_ISSUED);     
            CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo, GlobalConstants.REQUEST_INFO_DO_ISSUED_SUCCESSFULLY);
            CustomAPIResponse notifyRequest = new CustomAPIResponse(GlobalConstants.SUCCESS,data);
            
            FOSAPIIntegrationHandler.deferDML();
            FOSAPIIntegrationHandler.sendNotification(loanApplication.Id, notifyRequest);
            FOSAPIIntegrationHandler.performDML();
            // Update the Sub Stage to Disbursement Done
            Update as system new Opportunity(id = opportunityId, Sub_Stage__c = GlobalConstants.SUB_STAGE_DISBURSEMENT_DONE);
            
            }else{
                // Notify that DO has been issued
                DOIssuedNotificationHandler.InputVariables inputVariables = new DOIssuedNotificationHandler.InputVariables();
                inputVariables.currentLoanApplicationId = opportunityId;
                DOIssuedNotificationHandler.notifyDOIssued(new List<DOIssuedNotificationHandler.InputVariables>{inputVariables});
            }
        }
       

        
        
    }

}