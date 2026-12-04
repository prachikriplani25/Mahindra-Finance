/**
* @author Apoorva Agrawal
* @date 24/04/2023
* @description Test class for setting up data
*/
@isTest
public class TestDataFactory {
    
    static boolean isAssignmentDone = false;
    static Id bankBranchMasterId;
    /**
     * @description this method assign permission set to current user
     */
    public static void assignPermission(){
        System.runas(new User(Id = Userinfo.getuserId())){
            if(!isAssignmentDone){
                List<PermissionSetAssignment> permissionSetAssignmentList = new List<PermissionSetAssignment>();
                List<PermissionSet> permissionSets = [Select Id from PermissionSet where Name in ('All_Objects_Fields_Write_Access',
                                                                                                 'Master_Data_Write_Permission',
                                                                                                 'Admin_Permissions',
                                                                                                                                                                                                   'Apex_Metadata_Permission_Set')];
                for(PermissionSet pSet: permissionSets){
                    PermissionSetAssignment assignment = new PermissionSetAssignment();
                    assignment.AssigneeId = Userinfo.getUserId();
                    assignment.PermissionSetId = pSet.Id;
                    permissionSetAssignmentList.add(assignment);
                }
              
                Database.SaveResult[] srList = Database.insert(permissionSetAssignmentList, false);
                System.debug(LoggingLevel.INFO,'srList : ' + srList);
                isAssignmentDone = true;
            }
        }
    }
    /*******************************************************************************************************
    * @description To test the GenerateRequest method in the main class 
    * @param count
    * @return List<Opportunity>
    */
    public static List<Opportunity> createFCULoanApplication(Integer count)
    {
        assignPermission();
        List<Branch__c> branches = createBranch(1);
        upsert branches Branch_Code__c; // external id changed from branch_id 
        //Id recordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByName().get(GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_LABEL).getRecordTypeId();
        Id RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get(GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_ONEAPP_LABEL).getRecordTypeId();
        List<Opportunity> lstOpportunity = new List<Opportunity>();
        for (Integer i = 0; i < count; i++) {
            Opportunity objOpportunity = new Opportunity();
            objOpportunity.RecordTypeId = recordTypeId;
            objOpportunity.Application_Id__c = 'ApplicationId-122' + new UUID().getValue();
            objOpportunity.BE_Code__c = 'BE-122';
            objOpportunity.Lead_Source_Type__c = '78';
            objOpportunity.Sector__c = 'BAU';
            objOpportunity.Contract_Type__c = 'New';
            objOpportunity.Requested_Loan_Amount__c = 2340;
            objOpportunity.Tenure__c = 12;
            objOpportunity.EMI_Frequency__c = '2';
            // objOpportunity.EMI_Due_Date__c = System.today();
            objOpportunity.EMI_Dues_Date__c = '05th';  // RG UDBTEY-3819
            objOpportunity.Dealer_Subvention__c = 54;
            objOpportunity.Credit_Days__c = 12;
            objOpportunity.Sanctioned_Loan_Amount__c = 200000;
            objOpportunity.CloseDate = System.today();
            objOpportunity.Lead_Id__c = 'Lead-122';
            objOpportunity.Cash_Flow_Collectible__c = 'No';
            objOpportunity.Margin_Collectible__c = 'Yes';
            objOpportunity.Margin_Amount__c =  2340;
            objOpportunity.MMFSL_Executive_Name__c = 'MMMFSL Executive';
            objOpportunity.Name = 'Opportunity 122';
            objOpportunity.StageName = 'Login';
            objOpportunity.Sub_Stage__c = 'Consent Triggered';
            objOpportunity.DateTimeCreated__c = System.now();
            objOpportunity.LastModifiedDate__c = System.now();
            objOpportunity.Loan_Sanction_Date__c = System.today();
            objOpportunity.Branch__c =  branches[0].Id;
            lstOpportunity.add(objOpportunity);
        }
        return lstOpportunity;
    }
    
    /*******************************************************************************************************
    * @description To test the GenerateRequest method in the main class 
    * @param count
    * @return List<Opportunity>
    */
    public static List<Opportunity> createLoanApplication(Integer count)
    {
        assignPermission();
        List<Branch__c> branches = createBranch(1);
        upsert branches Branch_Code__c; // external id changed from branch_id 
        //Id recordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByName().get(GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_LABEL).getRecordTypeId();
        Id RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get(GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_API_NAME).getRecordTypeId();
        List<Opportunity> lstOpportunity = new List<Opportunity>();
        for (Integer i = 0; i < count; i++) {
            Opportunity objOpportunity = new Opportunity();
            objOpportunity.RecordTypeId = recordTypeId;
            objOpportunity.Application_Id__c = 'ApplicationId-122' + new UUID().getValue();
            objOpportunity.BE_Code__c = 'BE-122';
            objOpportunity.Lead_Source_Type__c = '88';
            objOpportunity.Sector__c = 'BAU';
            objOpportunity.Contract_Type__c = 'New';
            objOpportunity.Requested_Loan_Amount__c = 2340;
            objOpportunity.Tenure__c = 12;
            objOpportunity.EMI_Frequency__c = '2';
            // objOpportunity.EMI_Due_Date__c = System.today();
            objOpportunity.EMI_Dues_Date__c = '05th';  // RG UDBTEY-3819
            objOpportunity.Dealer_Subvention__c = 54;
            objOpportunity.Credit_Days__c = 12;
            objOpportunity.Sanctioned_Loan_Amount__c = 200000;
            objOpportunity.CloseDate = System.today();
            objOpportunity.Lead_Id__c = 'Lead-122';
            objOpportunity.Cash_Flow_Collectible__c = 'No';
            objOpportunity.Margin_Collectible__c = 'Yes';
            objOpportunity.Margin_Amount__c =  2340;
            objOpportunity.MMFSL_Executive_Name__c = 'MMMFSL Executive';
            objOpportunity.Name = 'Opportunity 122';
            objOpportunity.StageName = 'Login';
            objOpportunity.Sub_Stage__c = 'Consent Triggered';
            objOpportunity.DateTimeCreated__c = System.now();
            objOpportunity.LastModifiedDate__c = System.now();
            objOpportunity.Loan_Sanction_Date__c = System.today();
            objOpportunity.Branch__c =  branches[0].Id;
            lstOpportunity.add(objOpportunity);
        }
        return lstOpportunity;
    }

    /*******************************************************************************************************
    * @description This method is to create Integration Master records for ENach
    * @param count
    * @return List<Employer_Master__c>
    */
    // public static List<Employer_Master__c> createEmployerMaster(Integer count)
    // {
    //     List<Employer_Master__c> lstEmployerMaster = new List<Employer_Master__c>();
    //     for (Integer i = 0; i < count; i++) {
    //         Employer_Master__c objEmpMaster = new Employer_Master__c();
    //         objEmpMaster.Employer_Code__c = '1234';
    //         lstEmployerMaster.add(objEmpMaster);
    //     }
    //     return lstEmployerMaster;
    // } 

    /*******************************************************************************************************
    * @description This method is to create Loan Applicant records 
    * @param count
    * @param oppId
    * @return List<Applicant__c>
    */
    public static List<Applicant__c> createLoanApplicant(Integer count,Id oppId)
    {
        List<Opportunity> lstOpportunity = new List<Opportunity>();
        List<Applicant__c> lstApplicant = new List<Applicant__c>();
        // List<Employer_Master__c> emList = createEmployerMaster(1);
        // upsert emList Employer_Code__c;
        if(oppId == null){
            lstOpportunity = createLoanApplication(1);
            insert lstOpportunity;
            oppId =  lstOpportunity[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Applicant__c objApplicant = new Applicant__c();
            objApplicant.Constitution__c = 'Indiv';
            objApplicant.First_Name__c = 'Nikhil';
            objApplicant.Last_Name__c = 'Dwivedi';
            objApplicant.Middle_Name__c = 'Kumar';
            objApplicant.Applicant_Type__c = 'Applicant';
            objApplicant.Mobile_Number__c = '9234567890';
            objApplicant.Category__c = 'General';
            objApplicant.Marital_Status__c = 'Married';
            objApplicant.Mode_of_Consent__c = 'Link';
            objApplicant.Title__c = 'MR';
            objApplicant.POI_Type__c = 'Voter_ID';
            objApplicant.Customer_Segment__c = 'Salaried';
            objApplicant.Employment_Type__c = 'Contract';
            // objApplicant.Employer_Code__c = emList[0].Id;
            objApplicant.Industry__c = 'Others';
            // objApplicant.Department_Name__c = 'Loans'; 
            // objApplicant.Designation__c = 'Staff';
            objApplicant.Nature_of_Employment__c = 'Manufacturing';
            // objApplicant.Organization_Name__c = 'Salesforce';
            objApplicant.Mahindra_Staff__c = 'No';
            objApplicant.Total_Experience__c = 11;
            objApplicant.Mobile_Number__c = '8947919739';
            objApplicant.Aadhar_Card_Vault_Reference__c = '12345';
            objApplicant.Loan__c = oppId;
            objApplicant.Consent_Language_Preference__c = 'English';
            objApplicant.Email_Id__c = 'test@test.com';
            objApplicant.Consider_for_Financial_Eligibility__c = true;
            objApplicant.Date_of_Birth__c = Date.newInstance(1994, 12, 9);
            objApplicant.POA_ID__c = '367478264';
            objApplicant.POA_KYC_Vault_Reference__c = '78326487236';
            objApplicant.POA_KYC_Verification_Date__c = Date.newInstance(2023, 12, 9);
            objApplicant.POI_ID__c = '367478264';
            objApplicant.POI_KYC_Vault_Reference__c = '78326487236';
            objApplicant.POI_KYC_Verification_Date__c = Date.newInstance(2023, 12, 9);
            objApplicant.POA_Type__c = 'Voter_ID';
            objApplicant.PAN_KYC_Verification_Date__c = Date.newInstance(2023, 12, 9);
            objApplicant.Gender__c = 'MALE'; // RG : Updated as part of UDBTEY : 3819
            objApplicant.Customer_Sub_Segment__c = 'GovtEmp';
            objApplicant.Total_Employment__c = 5;
            objApplicant.Declared_Annual_Gross_Income__c = 1500000;
            objApplicant.Declared_Annual_Gross_Obligations__c = 10;
            objApplicant.Nationality__c = 'Indian';
            objApplicant.Politically_Exposed_Person__c = 'No';
            objApplicant.External_Fraud_Check_Score__c = 0;
            objApplicant.Fraud_Check_Threshold__c = 'Below Threshold';
            objApplicant.Use_Form_60__c = true;
            objApplicant.CIF_Number__c = '330011'; // RG 11/07 US-1799 Added required field
            objApplicant.Party_Relationship__c  = 'Son';
            objApplicant.ReKYC_Required__c = true;
            lstApplicant.add(objApplicant);
        }
        return lstApplicant;
    }

    /*******************************************************************************************************
    * @description This method is to create Integration Master records 
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMaster(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'eStamp';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/requestStampPaper';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.Log_Level__c ='Log with Request and Response';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 

    /*******************************************************************************************************
    * @description This method is to create Integration Master records for DMS
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterAddDMS(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'AddDMSDocuments';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dms/v1/addDocument';
            objIntMaster.Content_Type__c = 'application/xml';
            objIntMaster.User_Friendly_Label__c = 'Add DMS';
            objIntMaster.Mock_Response__c = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            objIntMaster.Is_Mocked_Response__c  = true;
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 

    /*******************************************************************************************************
    * @description This method is to create Integration Master records for ESign
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterEsign(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'Esign';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/EsignRequest';
            objIntMaster.Content_Type__c = 'application/json';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 

    /*******************************************************************************************************
    * @description This method is to create Integration Master records for ENach
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMastereNach(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'eNach';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/instanach';
            objIntMaster.Content_Type__c = 'application/json';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 
    /*******************************************************************************************************
    * @description This method is to create Integration Master records for ECM
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMastereECM(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'ECMAPI';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/upload/external';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.Encryption_Required__c =false ;
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }

    /*******************************************************************************************************
    * @description This method is to create Integration Master records for GST
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMastereGST(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.GST_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/gstCalculation';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"success":true,"statusCode":"S101","message":"","result":{"GSTOnlyWebServiceV14Response":{"returnData":{"servicecode":"","sgstaccountnumber":"","sourcebranch":"","sourcestate":38,"sourcesystem":1103,"successstatus":1,"systemcfield1":"","systemcfield2":"","systemcfield3":"","systemcfield4":"","systemcfield5":"","systemdfield1":"2023-10-03T13:17:10.339+05:30","taxsplitinsourcesystem":"","transactioncode":"R","transactiondate":"2023-10-03T13:17:10+05:30","transactionexempt":"N","transactionindicator":"C","transactionpricedcharge":100,"transactiontype":"INTRA","transactionuid":"b698216d-5627-4252-bfff-2655fb2096ac","usercfield1":"","usercfield2":"","usercfield3":"","usercfield4":"","usercfield5":"","userdepartment":"","utgstaccountnumber":"1780438UGST","utgstamount":7.63,"utgstrate":9,"totalinvoicevalue":100,"cessapplicableyn":"","businessunit":"","gstrfield1":"","gstrfield2":"","gstrfield3":"","gstrfield4":"","gstrfield5":"","gstrfield6":"","gstrfield7":"","gstrfield8":"","gstrfield9":1,"gstrfield10":"OTH","gstrfield11":1,"gstrfield12":"","gstrfield13":"","gstrfield14":"","gstrfield15":"N","usercfield6":"","usercfield7":"","usercfield8":"","usercfield9":"","usercfield10":"","usercfield11":"","usercfield12":"","accountexempt":"N","accountid":"","actualuserid":"","bankname":"MAHINDRA & MAHINDRA FINANCIAL SERVICES LTD, LEH","branchexempt":"N","cgstaccountnumber":"1780238CGST","cgstamount":7.63,"cgstrate":9,"cgstsgstutgststate":38,"channel":"","chargeinclusiveoftax":"Y","currencycode":"INR","customerexempt":"N","customerid":"","customername":"Srinivasan Ganamulla","destinationbranch":"","destinationstate":38,"failurereason":"","glaccountid":"","glbranch":"","gstexempted":"N","gstexemptreason":"GST Exemption is not applicable","gstin":"","gstinofbank":"38AAACM2931R1Z0","gstinvoicedate":"2023-10-03T13:17:10+05:30","gstinvoicenumber":"","gstrate":18,"gsttaxamount":15.26,"igstaccountnumber":"","invoicetype":"","originalinvoicenumber":"","originaltransactionid":"","relatedentity":"N","requestdate":"2023-10-03T13:17:10.229+05:30","requesttype":"E","revenueaccountnumber":"","reversaltransactionflag":"N","sac":997111,"sacdescription":"Central banking services","servicechargeexempt":"N","usercfield13":"","usercfield14":"","usercfield15":"","taxroundingdifference":0}}}}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=200;
             lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 
    
     /*******************************************************************************************************
    * @description This method is to create Integration Master records for TA Enquiry
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterTAEnquiry(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.TA_ENQUIRY_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/lms/ta/v1/do-enquiry';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"status": "success","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=201;
             lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 
    
    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for TA Enquiry
    * @param count
    * @param intMasterId
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklistTAEnquiry(Integer count, Id intMasterId)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMasterTAEnquiry(1);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '123445'+i;
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    } 

     /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for GST
    * @param count
    * @param intMasterId
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklisteGST(Integer count, Id intMasterId)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMastereGST(1);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '123445'+i;
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    } 
    
    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for Sherlock Internal API
    * @param count
    * @param intMasterId
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createICLSherlockInternal(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = GlobalConstants.FCU_SHERLOCKS_INTERNAL_API;
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:Sherlock_Named_Credential/services/v2.1/internal';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.Is_Mocked_Response__c = false;
            objIntMaster.Active__c = TRUE;
            objIntMaster.Success_Code__c = 200;
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 

    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for ENach
    * @param count
    * @param intMasterId
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklisteNach(Integer count, Id intMasterId)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMastereNach(1);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '12344';
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    } 

    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for ECM
    * @param count
    * @param intMasterId
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklistECM(Integer count, Id intMasterId)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMastereECM(1);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '12344';
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    } 
    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for EStamp
    * @param count
    * @param intMasterId
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklist(Integer count, Id intMasterId)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMaster(1);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '12344';
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    } 

    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for ESign
    * @param count
    * @param intMasterId
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklistEsign(Integer count, Id intMasterId)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMasterEsign(1);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '12344';
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    } 

    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for DMS
    * @param count
    * @param intMasterId
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklistAddDMS(Integer count, Id intMasterId)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMasterAddDMS(1);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '123445';
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    } 

    /*******************************************************************************************************
    * @description This method is to create District records
    * @param count
    * @return List<District__c>
    */
    public static List<District__c> createDistrict(Integer count)
    {
        List<District__c> lstDistrict = new List<District__c>();
        for (Integer i = 0; i < count; i++) {
            District__c objDistrict = new District__c();
            objDistrict.Country__c = 'IN';
            objDistrict.District_Abbreviation__c = 'MH';
            objDistrict.District_Code__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
            objDistrict.District_Name__c = 'DST0241';
            objDistrict.Name = 'Ahmednagar';
            objDistrict.State__c = '38';
            lstDistrict.add(objDistrict);
        }
        return lstDistrict;
    }
    /*******************************************************************************************************
* @description This method is to create City records
* @param count
* @return List<City_Village_Taluk__c>
*/
    public static List<City_Village_Taluk__c> createCity(Integer count)
    {
        List<District__c> lstDistrict = createDistrict(1);
        insert lstDistrict;
        List<City_Village_Taluk__c> lstCity = new List< City_Village_Taluk__c>();
        for (Integer i = 0; i < count; i++) {
            City_Village_Taluk__c objCity = new City_Village_Taluk__c();
            objCity.Code__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
            objCity.District__c = lstDistrict[0].Id;
            objCity.Name = 'Ahmednagar';
            lstCity.add(objCity);
        }
        return lstCity;
    }

    /*******************************************************************************************************
    * @description This method is to create Zip code records
    * @param count
    * @return List of Zip code
    */
    public static List<Zip_Code__c> createZipCode(Integer count)
    {
        List<Zip_Code__c> lstZipCode = new List<Zip_Code__c>();
        List<City_Village_Taluk__c> lstCity = createCity(1);
        insert lstCity;
        for (Integer i = 0; i < count; i++) {
            Zip_Code__c objZipCode = new Zip_Code__c();
            objZipCode.City_Village__c = lstCity[0].Id;
            objZipCode.Name = '414001';
            objZipCode.Area_Code__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
            lstZipCode.add(objZipCode);
        }
        return lstZipCode;
    }

    /*******************************************************************************************************
    * @description This method is to create Address records with a Loan Applicant
    * @param count
    * @param applicantId
    * @return List<Address__c>
    */
    public static List<Address__c> createLoanApplicantAdd(Integer count,Id applicantId)
    {
        List<Address__c> lstAddress = new List<Address__c>();
        List<Applicant__c> lstApplicant = new List<Applicant__c>();
        List<Zip_Code__c> lstZipCode = createZipCode(1);
        insert lstZipCode;
        if(applicantId == null){
            
            lstApplicant = createLoanApplicant(1,null);
            insert lstApplicant;
            applicantId =  lstApplicant[0].Id;
        }
        City_Village_taluk__c cityRec = [Select Id from City_Village_taluk__c limit 1];
        Id recordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByName().get('Address').getRecordTypeId();
        for (Integer i = 0; i < count; i++) {
            Address__c objAddress = new Address__c();
            objAddress.Address_Line_1__c = 'Address Line 1';
            objAddress.Address_Line_2__c = 'Address Line 2';
            objAddress.Address_Line_3__c = 'Address Line 3';
            objAddress.Address_Type__c = 'Current';
            objAddress.Applicant__c = applicantId;
            objAddress.Communication_Address__c = 'Yes';
            objAddress.No_of_Years_in_Current_Address__c = 5;
            objAddress.Ownership__c = 'RENTED';
            objAddress.Rented_Resi_cum_Office__c = false;
            objAddress.Residential_Status__c = 'SELF';
            objAddress.Same_as_Permanent_address__c = true;
            objAddress.Same_as_Residence_Address__c = true;
            objAddress.Residence_Type__c = 'Row House';
            objAddress.Zip_Code_Value__c = '123132';
            objAddress.Related_City__c = cityRec.id;
            objAddress.RecordTypeId = recordTypeId;
            // RG : Added below 
            // objAddress.No_of_Years_In_Current_City__c  = 6;
            // objAddress.No_of_Months_In_Current_City__c=  2;
            // objAddress.No_of_Months_in_Current_Address__c = 3;
            // objAddress.Landmark__c = 'Test Landmark';
            lstAddress.add(objAddress);
        }
        return lstAddress;
    }
    
    /*******************************************************************************************************
    * @description This method is to create Address records with a Loan Applicant
    * @param count
    * @param applicantId
    * @return List<Address__c>
    */
    public static List<Address__c> createLoanApplicantAddress(Integer count,Id applicantId)
    {
        List<Address__c> lstAddress = new List<Address__c>();
        List<Applicant__c> lstApplicant = new List<Applicant__c>();
        List<Zip_Code__c> lstZipCode = createZipCode(1);
        insert lstZipCode;
        if(applicantId == null){
            lstApplicant = createLoanApplicant(1,null);
            insert lstApplicant;
            applicantId =  lstApplicant[0].Id;
        }
        City_Village_taluk__c cityRec = [Select Id from City_Village_taluk__c limit 1];
        Id recordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('FCU_OneApp').getRecordTypeId();
        for (Integer i = 0; i < count; i++) {
            Address__c objAddress = new Address__c();
            objAddress.Residence_Type__c = 'MULTITENENT HOUSE';
            objAddress.Ownership__c = 'Family Owned';
            objAddress.Applicant__c = applicantId;
            objAddress.Communication_Address__c = 'Permanent Address';
            objAddress.Zip_Code_Value__c = '123132';
            objAddress.Residential_Status__c = 'RESIDENT AND ORDINARILY RESIDENT';
            objAddress.Address_Type__c = 'Permanent Address';
            objAddress.Address_Proof_Number__c = '12345678';
            objAddress.Address_Proof_Type__c = 'Voter ID Card';
            objAddress.Landmark__c = 'Near Fruit Market';
            objAddress.Post_Office__c = 'Thane';
            objAddress.Premises_Name_and_No__c = 'Torrey Pines';
            objAddress.Road_Name__c = 'Express Way';
            objAddress.Geo_Coordinates__c = '22.704565,76.94075';
            objAddress.Related_City__c = cityRec.id;
            objAddress.RecordTypeId = recordTypeId;
            
            lstAddress.add(objAddress);
        }
        return lstAddress;
    }

    /*******************************************************************************************************
    * @description This method is to create file with Integration Checklist
    * @param count
    * @param integChecklistId
    * @return List<ContentVersion>
    */
    public static List<ContentVersion> createContentIntegCheck(Integer count,Id integChecklistId)
    {
        List<ContentVersion> lstContentVersion = new List<ContentVersion>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(integChecklistId == null){
            lstIntegrationChecklist = createIntegrationChecklistAddDMS(1,null);
            insert lstIntegrationChecklist;
            integChecklistId = lstIntegrationChecklist[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            ContentVersion file = new ContentVersion();
            file.Title = 'Test File';
            file.PathOnClient = 'TestFile.txt';
            file.VersionData = Blob.valueOf('Test file contents');
            file.FirstPublishLocationId = integChecklistId;
            lstContentVersion.add(file);
        }
        return lstContentVersion;
    }

    /*******************************************************************************************************
    * @description This method is to create file with Integration Checklist of Esign
    * @param count
    * @param integChecklistId
    * @return List<ContentVersion>
    */
    public static List<ContentVersion> createContentIntegCheckEsign(Integer count,Id integChecklistId)
    {
        List<ContentVersion> lstContentVersion = new List<ContentVersion>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(integChecklistId == null){
            lstIntegrationChecklist = createIntegrationChecklistEsign(1,null);
            insert lstIntegrationChecklist;
            integChecklistId = lstIntegrationChecklist[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            ContentVersion file = new ContentVersion();
            file.Title = 'Test File';
            file.PathOnClient = 'TestFile.pdf';
            file.VersionData = Blob.valueOf('Test file contents');
            file.FirstPublishLocationId = integChecklistId;
            lstContentVersion.add(file);
        }
        return lstContentVersion;
    }

    /*******************************************************************************************************
    * @description This method is to create Document Checklist with a Loan Applicant
    * @param count
    * @param applicantId
    * @param documentMasterId
    * @return List<Document_Checklist__c>
    */
    public static List<Document_Checklist__c> createDocumentChecklist(Integer count,Id applicantId, Id documentMasterId)
    {
        List<Document_Checklist__c> lstDocChecklist = new List<Document_Checklist__c>();
        List<Applicant__c> lstApplicant = new List<Applicant__c>();
        if(applicantId == null){
            lstApplicant = createLoanApplicant(1,null);
            insert lstApplicant;
            applicantId =  lstApplicant[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Document_Checklist__c objDocChecklist = new Document_Checklist__c();
            objDocChecklist.Document_Name__c = 'eStamp';
            objDocChecklist.Remarks__c = 'DMS';
            objDocChecklist.Applicant__c = applicantId;
            objDocChecklist.DMS_Identifier__c = '4630862'+i;
            objDocChecklist.Document_Master__c = documentMasterId;
            objDocChecklist.Content_Type__c = 'application/pdf';
            lstDocChecklist.add(objDocChecklist);
        }
        return lstDocChecklist;
    }
     /*******************************************************************************************************
    * @description This method is to create Document Checklist with a Loan Applicant and Content Type as image/jpeg or image/png or text/html
    * @param count
    * @param applicantId
    * @param documentMasterId
    * @param contentType
    * @return List<Document_Checklist__c>
    */
    public static List<Document_Checklist__c> createDocumentChecklist2(Integer count,Id applicantId, Id documentMasterId, String contentType)
    {
        List<Document_Checklist__c> lstDocChecklist = new List<Document_Checklist__c>();
        List<Applicant__c> lstApplicant = new List<Applicant__c>();
        if(applicantId == null){
            lstApplicant = createLoanApplicant(1,null);
            insert lstApplicant;
            applicantId =  lstApplicant[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Document_Checklist__c objDocChecklist = new Document_Checklist__c();
            objDocChecklist.Document_Name__c = 'eStamp'+String.valueOf(Math.random());
            objDocChecklist.Remarks__c = 'DMS'+String.valueOf(Math.random());
            objDocChecklist.Applicant__c = applicantId;
            objDocChecklist.DMS_Identifier__c = String.valueOf(Math.random());
            objDocChecklist.Document_Master__c = documentMasterId;
            objDocChecklist.Content_Type__c = contentType;
            lstDocChecklist.add(objDocChecklist);
        }
        return lstDocChecklist;
    }

    /*******************************************************************************************************
    * @description This method is to create Document Master with a Loan Applicant
    * @param count
    * @return List<Document_Master__c>
    */
    public static List<Document_Master__c> createDocumentMasters(Integer count)
    {
        assignPermission();
        List<Document_Master__c> lstDocMasters = new List<Document_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Document_Master__c objDocMaster = new Document_Master__c();
            objDocMaster.Document_Name__c = 'eStamp';
            objDocMaster.Document_Id__c = 'DM_000' + i;
            lstDocMasters.add(objDocMaster);
        }
        return lstDocMasters;
    }

    /*******************************************************************************************************
    * @description This method is to create Integration Master records for DMS
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterGetDMS(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'GetDMSDocument';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dms/v1/getDocument';
            objIntMaster.Content_Type__c = 'application/xml';
            objIntMaster.User_Friendly_Label__c = 'GET DMS';
            objIntMaster.Mock_Response__c  = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"TEST","documentName":"Combined Document","documentSize":"1213710","documentType":"I","message":"File downloaded successfully.","statusCode":"0"}}';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }    

    /*******************************************************************************************************
    * @description  This method is to create LMS Mapping metadata
    * @param count
    * @return List<LMS_Mappings__mdt>
    */
    public static List<LMS_Mappings__mdt> createLMSMetadata(Integer count){
        List<LMS_Mappings__mdt> metadatList=new List<LMS_Mappings__mdt>();
        for(Integer i=0;i<count;i++){
            LMS_Mappings__mdt mtd=new LMS_Mappings__mdt();
            mtd.Label='Product Processor';
            mtd.Value__c='Salesforce';
            metadatList.add(mtd);
        }
        return metadatList;
    }
    

    /*******************************************************************************************************
    * @description  This method is to create Banking Detail Object records
    * @param count
    * @param applicantId
    * @return List<Banking_Detail__c>
    */
    public static List<Banking_Detail__c> createBankingDetail(Integer count, Id applicantId)
    {
        List<Banking_Detail__c> bankingDetailsList = new List<Banking_Detail__c>();
        List<Applicant__c> applicantList = new List<Applicant__c>();
        if(applicantId == null){
            applicantList = createLoanApplicant(1,null);
            insert applicantList;
            applicantId = applicantList[0].Id;
        }
        if(bankBranchMasterId == null){
            Bank_Branch_Master__c bankBranchMaster = new Bank_Branch_Master__c();
            bankBranchMaster.Bank_Code__c = '1234';
            bankBranchMaster.Branch_Code__c = '1234';
            bankBranchMaster.Bank_Name__c = 'YES Bank';
            bankBranchMaster.Branch_Name__c = 'Test';
            insert bankBranchMaster;
            bankBranchMasterId = bankBranchMaster.Id;
        }
        for (Integer i = 0; i < count; i++) {
            Banking_Detail__c bankingDetail = new Banking_Detail__c();
            bankingDetail.Bank_Name__c='ABC Bank '+i;
            bankingDetail.Account_Holders_Name__c='Nawal kumar '+i;
            bankingDetail.Account_Type__c='Savings';
            bankingDetail.IFSC_Code__c='ABC000'+i;
            bankingDetail.Account_Number__c='98765432'+i;
            bankingDetail.Applicant__c = applicantId;
            bankingDetail.Bank_details_for__c = 'Borrower';
            bankingDetail.UMRN_Number__c =  '1231'+i; // RG : Added
            bankingDetail.Bank_Branch_Master__c = bankBranchMasterId;
            bankingDetail.Mode_for_ACH_Mandate__c = 'E-Mandate'; // RG : UDBTEY-3819 added field during creation of instance.
            bankingDetailsList.add(bankingDetail);
        }
        return bankingDetailsList;
    } 

    /*******************************************************************************************************
    * @description  This method is to create Integration Master record for PennyDropAPI
    * @return Integration_Master__c
    */
    public static Integration_Master__c createIntegrationMasterPennyDrop()
    {
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'PennyDropAPI';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/kyc/v1/validate_bank_account';
        objIntMaster.Content_Type__c = 'application/json';
        return objIntMaster;
    } 

   
    /**
    * @description This method is to create Integration Master record for LMS create Application and update Application
    * @author Rohit Goel | 07-31-2023 
    * @param createApplication 
    * @return Integration_Master__c 
    **/
    public static Integration_Master__c createIntegrationMasterLMS(Boolean createApplication)
    {
        Boolean flag = createApplication;
        String url = flag ? 'cretApp' : 'apdateApp';
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = flag ? 'LMS' : 'LMSUpdateAPI';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/kyc/v1/'+url;
        objIntMaster.Content_Type__c = 'application/json';
        return objIntMaster;
    }
    public static Integration_Master__c createIntegrationMasterExternalSync()
    {
        
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'Master_Sync';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/mfservices/v1/masterData';
        objIntMaster.Content_Type__c = 'application/json';
        return objIntMaster;
    } 

    /*******************************************************************************************************
    * @description  This method is to create test user for the given profile
    * @param profileName
    * @param userName
    * @return User
    */
    public static User createTestUser(String profileName,String userName)
    {
        Profile prof = [select id from profile where Name=:profileName];
        User user = new User();
        user.firstName = 'test';
        user.lastName = 'user';
        user.profileId = prof.id;
        user.username = userName;
        user.email = 'test@test.com'; 
        user.EmailEncodingKey='UTF-8';
        user.LanguageLocaleKey='en_US';
        user.LocaleSidKey='en_US';
        user.TimeZoneSidKey='America/Los_Angeles';
        user.Alias='testUser';
        user.User_Level__c = 'L1';
        user.SAP_ID__c = '1233';
        return user;
    }
    
    
    /*******************************************************************************************************
    * @description  This method is to assign permissionset to user
    * @param permissionSetName
    * @param userId
    * @return PermissionSetAssignment
    */
    public static PermissionSetAssignment assignPermissionSet(String permissionSetName,Id userId)
    {
        PermissionSet permSet = [SELECT Id       
                                 From PermissionSet
                                 WHERE Name =:permissionSetName
                                 LIMIT 1];
        PermissionSetAssignment permiAssign = new PermissionSetAssignment();
        permiAssign.AssigneeId = userId;
        permiAssign.PermissionSetId = permSet.id;
        return permiAssign;
    } 
    /*******************************************************************************************************
* @description This method is to create Integration Master records for ENach initiation
* @param count
* @param endUrl
* @author Pragya Awasthi
* @return List<Integration_Master__c>
*/
    public static List<Integration_Master__c> createIntegrationMastereNachforEMandateRegister(Integer count, String endUrl)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'eNach';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/'+endUrl;
            objIntMaster.Content_Type__c = 'application/json';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 
    /*******************************************************************************************************
    * @description This method is to create Integration Master records for Leegality Integration Handler
    * @param count
    * @author Snehil Jaiswal
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterLeegalityIntegration(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'EsignLeegality';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/eSign/v1/request';
            objIntMaster.Content_Type__c = 'application/json';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }
    /*******************************************************************************************************
    * @description This method is to create Integration Master records to get Leegality signed document
    * @param count
    * @author Snehil Jaiswal
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterGetLeegalityDoc(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'LeegalityEsignGetDocumentAPI';
            objIntMaster.Http_Method__c = 'GET';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/eSign/v1/request?documentId=';
            objIntMaster.Content_Type__c = 'application/json';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }

    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for ENach initiation
    * @param count
    * @param intMasterId
    * @param endUrl
    * @author Pragya Awasthi
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklistforEMandateRegister(Integer count, Id intMasterId, String endUrl)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMastereNachforEMandateRegister(1, endUrl);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '12344';
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    } 
    /*******************************************************************************************************
* @description  This method is to create Repayment Detail Object records
* @param count
* @param oppId
* @author Pragya Awasthi
* @return List<Repayment_Detail__c>
*/
    public static List<Repayment_Detail__c> createRepaymentDetailRecords(Integer count, Id oppId){
        List<Repayment_Detail__c> repaymentDetailRecords=new List<Repayment_Detail__c>();
        List<Opportunity> lstOpportunity = new List<Opportunity>();
        if(oppId == null){
            lstOpportunity = createLoanApplication(1);
            insert lstOpportunity;
            oppId = lstOpportunity[0].Id;
        }
        for(Integer i=0;i<count;i++){
            Repayment_Detail__c repaymentDetail = new Repayment_Detail__c();
            repaymentDetail.Finance_Amount__c = 40000;
            repaymentDetail.Repayment_Frequency__c = 'Yearly';
            repaymentDetail.Tenure_in_months__c = 60;
            repaymentDetail.Rate__c = 10;
            repaymentDetail.Installment_Mode__c = 'Arrear';
            repaymentDetail.Broken_Period_Adjustment__c = 'Yes';
            repaymentDetail.Moratorium__c = 'No';
            repaymentDetail.Due_Day__c = 25;
            repaymentDetail.First_Installment_Month__c = System.today()+1;
            repaymentDetail.Finance_Charges__c = 4000;
            repaymentDetail.Installment_Type__c = 'Equated installment/Rentals';
            repaymentDetail.Interest_Charge_Type__c = 'Adjust in first installment/rental'; 
            repaymentDetail.Installment_Based_On__c = 'REPAYMENT_RATE_BASED';
            repaymentDetail.Loan_Application__c = oppId;
            repaymentDetailRecords.add(repaymentDetail);
        }
        return repaymentDetailRecords;
    }

    /*******************************************************************************************************
    * @description  This method is to create Account Object records
    * @param count
    * @author Ashok Reddy
    * @return List<account>
    */
    public static List<Account> createAccountRecords(Integer count){
        List<Account> accountRecords = new List<Account>();
        String dealerAddress = 'PREMISES/PLACE : Test Place\n' +
                          'POST OFFICE NAME : 1057883\n' +
                          'ROAD NAME :\n' +
                          'LANDMARK : Test Landmark\n' +
                          'CITY/TOWN/VILLAGE : 2447603803360022002\n' +                   
                          'STATE : GUJARAT\n' +
                          'DISTRICT : Rajkot\n' +
                          'TALUK : 2447603803\n' +
                          'PIN CODE : 360022\n' +
                          'Residence Number :\n' +
                          'Mobile Number :\n' +
                          'Pager Number :\n' +
                          'RAYAUTO2023@GMAIL.COM\n' +
                          'Office Phone No :\n' +
                          'Email ID :\n' +
                          'Website address :';
        for(Integer i=0;i<count;i++){
            Account acc = new Account();
            acc.Dealer_Code__c = 'M001';
            acc.Dealer_Type__c = 'M&M  Dealer';
            acc.Name = 'Mahindra Ltd - Dealer';
            acc.Dealer_Address__c = dealerAddress;
            //acc.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Dealer').getRecordTypeId();
            acc.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Dealer').getRecordTypeId();
            accountRecords.add(acc);
        }
        return accountRecords;
    }
    
    /**
    * @description  This method creates manufacturer
    * @param count
    * @return List<account>
    */
    public static List<Account> createManufacturer(Integer count){
        List<Account> accountRecords = new List<Account>();
        for(Integer i=0;i<count;i++){
            Account acc = new Account();
            acc.Business_Partner_Code__c = 'M002';
            acc.Business_Partner_ID__c = 'M004';
            acc.Business_Partner_Type__c = 'Self';
            acc.Name = 'Mahindra Ltd - Man';
            //acc.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Manufacturer').getRecordTypeId();
            acc.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Manufacturer').getRecordTypeId();
            accountRecords.add(acc);
        }
        return accountRecords;
    }

    /*******************************************************************************************************
    * @description  This method is to create Repayment Schedule records
    * @param count
    * @param repaymentId
    * @author Apoorv
    * @return List<Repayment_Schedule__c>
    */
    public static List<Repayment_Schedule__c> createRepaymentScheduleRecords(Integer count,Id repaymentId){
        List<Repayment_Schedule__c> lstRepayment = new List<Repayment_Schedule__c>();
        for(Integer i=0;i<count;i++){
            Repayment_Schedule__c objRepayment = new Repayment_Schedule__c();
            objRepayment.Repayment_Detail__c = repaymentId;
            objRepayment.Installment_Number__c = i+1;
            objRepayment.Interest_Amount__c = 450.50;
            objRepayment.Amount__c = 5436;
            objRepayment.Principal_Amount__c = 1234;
            objRepayment.Interest_Amount__c = 3421;
            objRepayment.Date__c = System.today()+30;
            lstRepayment.add(objRepayment);
        }
        return lstRepayment;
    }

    /*******************************************************************************************************
    * @description  This method is to create Charge Master Object records
    * @param count
    * @author Ashok Reddy
    * @return List<Charge_Master__c>
    */
    public static List<Charge_Master__c> createChargemasterRecords(Integer count){
        List<Charge_Master__c> chargeMasterRecords = new List<Charge_Master__c>();
        for(Integer i=0;i<count;i++){
            Charge_Master__c chargeMaster = new Charge_Master__c();
            chargeMaster.Transaction_Type__c = 'Disbursal Initiation';
            chargeMaster.Status__c = 'Active';
            chargeMaster.Module_Type__c = 'CAS';
            chargeMaster.Minimum_Charge_Amount__c = 1000;
            chargeMaster.Maximum_Charge_Amount__c = 2000;
            chargeMaster.Is_Tax_Applicable__c = true;
            chargeMaster.Deduct_From_Disbursal_If_Not_Paid__c = true;
            chargeMaster.Charge_Type__c = 'Payable';
            chargeMaster.Charge_Id__c = '001';
            chargeMaster.Charge_Code_Id__c = '001';
            chargeMasterRecords.add(chargeMaster);
        }
        return chargeMasterRecords;
    }

    /*******************************************************************************************************
    * @description  This method is to create Loan Charge Object records
    * @param count
    * @param oppId
    * @param chargeMasterId
    * @author Ashok Reddy
    * @return List<Loan_Charge__c>
    */
    public static List<Loan_Charge__c> createLoanCharRecords(Integer count, Id oppId, Id chargeMasterId){
        List<Loan_Charge__c> loanChargeRecords = new List<Loan_Charge__c>();
        for(Integer i=0;i<count;i++){
            Loan_Charge__c loanCharge = new Loan_Charge__c();
            loanCharge.External_Id__c = 'LC-9900APP29042029' + i;
            loanCharge.Loan__c = oppId;
            loanCharge.Charge_Amount__c = 10.25;
            loanCharge.Loan_Charge_Master__c = chargeMasterId;
            loanChargeRecords.add(loanCharge);
        }
        return loanChargeRecords;
    }
    
    /*******************************************************************************************************
* @description  This method is to create BRE Output records
* @param count
* @param oppId
* @author Apoorva
* @return List<BRE_Output__c>
*/
    public static List<BRE_Output__c> createBREOutputRecords(Integer count, Id oppId){
        List<BRE_Output__c> breOutputList = new List<BRE_Output__c>();
        for(Integer i=0;i<count;i++){ 
            BRE_Output__c objBRE = new BRE_Output__c();
            objBRE.Loan__c = oppId;
            objBRE.Sanctioned_Loan_Amount__c = 4000000;
            objBRE.Tenure__c = 15;
            objBRE.Rate__c = 10;
            objBRE.Processing_Fee__c = 1000;
            objBRE.Stamp_Duty__c = 50000;
            objBRE.Service_Charges__c = 245;
            objBRE.Documentation_Charge__c = 1000;
            objBRE.Installment_Final_EMI__c = 500;
            objBRE.You_can_avail_upto__c = 1000;
            objBRE.LTV__c = 10;
            breOutputList.add(objBRE);
        }
        return breOutputList;
    }

    /*******************************************************************************************************
    * @description  This method is to create Add-On Product records
    * @param count
    * @param oppId
    * @param appId
    * @author Apoorva
    * @return List<Add_On_Product__c>
    */
    public static List<Add_On_Product__c> createAddOnRecords(Integer count, Id oppId,Id appId){
        List<Add_On_Product__c> addOnList = new List<Add_On_Product__c>();
        for(Integer i=0;i<count;i++){ 
            Add_On_Product__c obAddOn = new Add_On_Product__c();
            obAddOn.Loan__c = oppId;
            obAddOn.Applicant__c = appId;
            obAddOn.Name = 'MAS';
            obAddOn.Add_On_Product_Type__c = 'Insurance';
            obAddOn.Nominee_Name__c = 'Test';
            obAddOn.Add_on_Funding_Amount__c = 450.50;
            obAddOn.Relation_with_Applicant__c = 'Son';
            addOnList.add(obAddOn);
        }
        return addOnList;
    }
    /*******************************************************************************************************
* @description  This method is to create Repayment Detail Object records
* @param count
* @author Pragya Awasthi
* @return List<Repayment_Detail__c>
*/
    public static List<Loan_Asset__c> createloanAssetRecords(Integer count){
        Asset_Category__c category = new Asset_Category__c();
        category.Name = 'G80 K2';
        category.Category_Code__c = '12345';
        insert category;
        
        List<Account> manufacturerList = createManufacturer(1);
        insert manufacturerList;
            
        Model__c model = new Model__c();
        model.Make_Manufacturer__c = manufacturerList[0].Id;
        model.Category__c = category.Id;
        model.Model_Code__c  = '123123';
        insert model;
        
       
        Variant__c var = new Variant__c();
        var.Name = 'G80 K2 (Petrol)';
        var.Variant_Name__c = 'G80 K2 (Petrol)';
        var.State__c = '08';
        var.Model__c = model.Id;
        var.Asset_Master_Code__c = '33333'; // RG : Added as part of UDBTEY-3819
        insert var;
        
        List<Loan_Asset__c> loanAssetRecords = new List<Loan_Asset__c>();
       
        for(Integer i=0;i<count;i++){
            Loan_Asset__c loanAsset = new Loan_Asset__c();
            loanAsset.Name = 'ASSET-0000000'+i;
            loanAsset.Variant__c = var.Id;
            loanAsset.Asset_Cost__c = 1809767;
            loanAssetRecords.add(loanAsset);
        }
        return loanAssetRecords;
    }
    /**
* @description Added method to create branch records
* @author Rohit Goel | 06-21-2023 
* @param count 
* @return List<Branch__c> 
**/
    public static List<Branch__c> createBranch(Integer count){
        List<Branch__c> lstBranch = new List<Branch__c>();
        for (Integer i = 0; i < count; i++) {
            Branch__c branch = new Branch__c();
            branch.name = 'Ambikapur ' + i ;
            branch.Branch_Code__c  = 'BAN' + i; // external ID changed on Branch Master
            branch.Head_Office_ID__c = '121'+ i ; 
            branch.Head_Office__c = 'Bilaspur';
            branch.Zonal_Office_ID__c = '11' + i;
            branch.Zonal_Office__c = 'CZ1-Bhopal';
            branch.Branch_Pincode__c = '20100'+i;
            branch.Regional_Office_ID__c = '123' + i;
            branch.Branch_State__c = 'Chhattisgarh';
         
            lstBranch.add(branch);
        }
        return lstBranch;
    }
    /**
    * @description Added method to create Viability Template Agriculture records
    * @author Abdul Hussain | 06-22-2023 
    * @param count 
    * @param applicantId
    * @return List<Branch__c> 
    **/
    public static List<Viability_Template__c> createAgrViabilityTemplate(Integer count, Id applicantId){
        List<Viability_Template__c> viabilityTempList = new List<Viability_Template__c>();
        for (Integer i = 0; i < count; i++) {
            Viability_Template__c vt = new Viability_Template__c(
                Applicant__c= applicantId,
                Customer_Segment_Type__c= 'Agriculture',
                Sub_Type__c= 'Dairy',
                PD_Outcome__c= 'Negative',
                Reason_for_PD_Outcome__c= '',
                Date_of_PD_Submission__c= Date.valueOf('2023-04-01'),
                Number_of_earning_family_members__c= '2',
                Number_of_family_members__c= '2',
                PD_Done_by_Name__c= 'Karthik Kumar',
                Land_Holding_In_Applicant_Name__c= 1234.23,
                Land_Holding_in_Family_Name_Acres__c= 1234.23,
                Irrigated_Land__c= 1234.23,
                No_of_Crops_cultivated_in_a_year__c= 1234,
                Area_under_crop__c= 1234.23,
                Estimated_Yield_quintals_per_acre__c= 1234.23,
                Expected_Rate_per_Quintal__c= 1234.23,
                Total_Estimated_Expenses__c= 1234.23,
                Crop_Category__c= 'FOOD_CROPS',//'Plantation',
                Crop_Name__c= 'COTTON'
            );
            viabilityTempList.add(vt);
        }
        return viabilityTempList;
    }
    
    /**
	* @description Added method to create Approval records
	* @Bhavesh Sharma | 07-07-2023 
	* @param count 
    * @param applicantId 
    * @param loanId 
	* @return List<Approval__c> 
	**/
    public static List<Approval__c> createApprovals(Integer count, Id applicantId, Id loanId){
        List<Approval__c> approvals = new List<Approval__c>();
        for (Integer i = 0; i < count; i++) {
            Approval__c approval = new Approval__c(
                Type__c = 'Disbursement',
                Stage__c = 'Sanction',
                Sub_Stage__c = 'Credit Decision',
                Referred_To__c = UserInfo.getUserId(),
                Loan__c = loanId,
                Approving_Authority_Level__c = 'L1',
                Approval_Status__c = 'Submitted',
                Approved_Annual_Interest_Rate__c = 23,
                Approved_LTV__c = 75,
                Approved_Processing_Charges__c = 2000,
                Approved_Tenure__c = 2,
                Offered_Sanctioned_Loan_Amount__c = 2000000,
                Requested_Sanctioned_Loan_Amount__c = 2000000,
                Approved_Sanctioned_Loan_Amount__c = 2000000,
                Offered_Stamp_Duty_fees__c = 200,
                Requested_Documentation_Charges__c = 200,
                Requested_Stamp_Duty_fees__c = 200,
                Approved_Documentation_Charges__c = 200,
                Approved_Stamp_Duty_fees__c = 200,
                Credit_Underwriting__c = true
            );
            approvals.add(approval);
        }
        return approvals;
    }
    
        /*******************************************************************************************************
* @description This method is to create Integration Master records for LMS LAN Number
* @param count
* @param endUrl
* @author Pragya Awasthi
* @return List<Integration_Master__c>
*/
    public static List<Integration_Master__c> createIntegrationMasterLMSLANNumber(Integer count, String endUrl)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'LMSLoanAccountNumber';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/'+endUrl;
            objIntMaster.Content_Type__c = 'application/json';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 
    
    
        /*******************************************************************************************************
* @description This method is to create Approval Matrix records
* @param count
* @param userId
* @param strBranch
* @param strRecordType
* @param strAuthorityLevel
* @param strVertical
* @param strMinExp
* @param strMaxExp
* @author Pragya Awasthi
* @return List<Integration_Master__c>
*/
    public static List<Approval_Matrix__c> createApprovalMatrix(Integer count,Id userId, 
                                                                String strBranch , String strRecordType , 
                                                                String strAuthorityLevel , String strVertical , 
                                                                Decimal strMinExp , Decimal strMaxExp)
    {
        List<Approval_Matrix__c> lstApprovalMatrix = new List<Approval_Matrix__c>();
        for (Integer i = 0; i < count; i++) {
            Approval_Matrix__c objApprovalMatrix = new Approval_Matrix__c();
            objApprovalMatrix.Branch__c = strBranch;
            objApprovalMatrix.User__c = userId;
            objApprovalMatrix.RecordTypeId = Schema.SObjectType.Approval_Matrix__c.getRecordTypeInfosByName().get(strRecordType).getRecordTypeId();
            objApprovalMatrix.Approving_Authority_Level__c = strAuthorityLevel;
            objApprovalMatrix.Minimum_Exposure__c = strMinExp;
            objApprovalMatrix.Maximum_Exposure__c = strMaxExp;
            objApprovalMatrix.Vertical_Sector__c = strVertical;
            objApprovalMatrix.Number_of_Units__c = 1;
            objApprovalMatrix.Product__c = 'PV';
            lstApprovalMatrix.add(objApprovalMatrix);
        }
        return lstApprovalMatrix;
    } 
    
 /*******************************************************************************************************
* @description To Create test users
* @param profileName
* @param count
* @author Pragya Awasthi
* @return  List<User>
*/
    public static List<User> createTestUsers(String profileName, Integer count)
    {
        Profile prof = [select id from profile where Name=:profileName];
        List<User> users = new List<User>();
        for(Integer i = 0; i < count; i++)
        {
            User user = new User();
            user.firstName = 'test';
            user.lastName = 'user';
            user.profileId = prof.id;
            if(profileName.containsWhitespace()){
               profileName = profileName.replace(' ','');
            }
            user.IsActive = true;
            if(profileName != 'FCU Portal User'){
            UserRole objRole = [Select Id from UserRole where Name = 'COO'];
            user.UserRoleId = objRole.Id;
            }
            user.username = 'test@test' + i + 'mahfin' + profileName + '.com';
            user.email = 'test@test' + i + '.com'; 
            user.EmailEncodingKey='UTF-8';
            user.LanguageLocaleKey='en_US';
            user.LocaleSidKey='en_US';
            //user.TimeZoneSidKey='America/Los_Angeles';
            user.TimeZoneSidKey='Asia/Kolkata';
            user.Alias='testUser';
            user.User_Level__c = 'L1';
            user.SAP_ID__c = '12233';
            users.add(user);
        }
        
        return users;
    }
    
     /*******************************************************************************************************
    * @description To Create Applicant_Financials__c record
    * @param count
    * @param applicantId
    * @return  List<Applicant_Financials__c>
    */
    public static List<Applicant_Financials__c> createApplicantFinancials(Integer count,Id applicantId)
    {
        List<Applicant_Financials__c> applicantFinancials = new List<Applicant_Financials__c>();
        for(Integer i = 0; i < count; i++)
        {
           Applicant_Financials__c aplifinancial = new Applicant_Financials__c();
           aplifinancial.Applicant__c  = applicantId;
           aplifinancial.Assessment_year__c = '2020';
           aplifinancial.Tax_paid__c = 10000;
           aplifinancial.Repayment_Account_from__c ='Borrower';
           aplifinancial.Customer_Segment_Type__c ='Salaried';
           aplifinancial.Gross_Total_Income__c = 100000;
           applicantFinancials.add(aplifinancial);
        }      
        return applicantFinancials;
    }
    
    /*******************************************************************************************************
    * @description To Create Bureau Response record
    * @param ApplicantId
    * @return  Bureau_Response__c
    */
	public static Bureau_Response__c createBureauResponse(Id ApplicantId)
    {
         Bureau_Response__c  bureauResponse= new Bureau_Response__c();
        
           bureauResponse.Name = 'Test Bureau';
           bureauResponse.Applicant__c = ApplicantId;
           bureauResponse.Total_Loan_Accounts__c = 1;
           bureauResponse.Active_Loan_Accounts__c = 1;
           bureauResponse.Peak_Delay_Days__c = 0;
        	bureauResponse.FTU__c = 'Yes';
        	bureauResponse.Total_current_balance__c = 3500000;
        	
        return bureauResponse;
    }
    
    /*******************************************************************************************************
    * @description To Create Payout record
    * @param LoanId
    * @return  Payout__c
    */
    public static Payout__c createPayout(Id LoanId)
    {	
        Payout__c payout = new Payout__c();
        payout.Loan__c = loanId;
        payout.Payout_Amount__c = 2500000;
        payout.Payout_Type__c = 'Dealer';
        return payout;
    }
     /*******************************************************************************************************
    * @description To Create Loan Approval Comments record
    * @param LaonId
    * @return  Loan_Approval_Comments__c
    */
    public static Loan_Approval_Comments__c createLoanApprovalComments(Id LoanId,Id apprId){
        Loan_Approval_Comments__c loanComments = new Loan_Approval_Comments__c();
        loanComments.Loan__c = loanId;
        loanComments.Comments__c = 'test comments';
        loanComments.Approval__c = apprId;
        
        return loanComments;
    }
    /*******************************************************************************************************
    * @description To Create Loan Approval Comments record
    * @param LaonId
    * @return  Loan_Approval_Comments__c
    */
    public static Loan_Approval_Comments__c createLoanApprovalComments(Id LoanId){
        Loan_Approval_Comments__c loanComments = new Loan_Approval_Comments__c();
        loanComments.Loan__c = loanId;
        loanComments.Comments__c = 'test comments';
        
        return loanComments;
    }
    
    
    /*******************************************************************************************************
    * @description To Create Division record
    * @param BranchId
    * @param vertical
    * @return  Division__c
    */
    public static Division__c createDivision(Id branchId, String vertical){
        Division__c division = new Division__c();
        division.Branch__c = branchId;
        division.Vertical_Code__c = vertical;
        division.Circle_Name__c = 'Lucknow';
        division.Circle_Head__c = 'Vinay Gupta';
        division.Division_Name__c = 'Lucknow';
        division.Area_Name__c = 'Brahampuri';
        
        return division;
    }

    /*******************************************************************************************************
    * @description To Create Query Verification record
    * @param AddressId
    * @param ApplicantId
    * @return  Query_Verification__c
    */
    public static Query_Verification__c createQueryVerification(Id addressId, Id applicantId){
        Query_Verification__c qv = new Query_Verification__c();
        qv.Address__c = addressId;
        qv.Applicant__c = applicantId;
        qv.FI_Outcome__c = 'Positive';
        qv.FI_Remarks__c = 'Approved';
        qv.Name_of_Person_met_during_FI__c = 'Yogesh Aidasani';
        qv.Relationship_of_person_met_during_FI__c = 'Brother';
        qv.Reference_Name_1__c = 'Rakesh Kalyani';
        qv.Reference_Name_2__c = 'Gautum Parwani';
        qv.Reference_Mobile_Number_1__c = '7336677231';
        qv.Reference_Mobile_Number_2__c = '8233222070';
        qv.Relationship_with_Customer_1__c = 'Friend';
        qv.Relationship_with_Customer_2__c = 'Friend';
        return qv;
    }
    
    /*******************************************************************************************************
    * @description This method is to create Document Checklist with Query Verification
    * @param queryVerificationId
    * @param documentMasterId
    * @return List<Document_Checklist__c>
    */
    public static List<Document_Checklist__c> createDocumentChecklistWithQueryVerification(Integer count, Id queryVerificationId, Id documentMasterId)
    {
        List<Document_Checklist__c> lstDocChecklist = new List<Document_Checklist__c>();
        for (Integer i = 0; i < count; i++) {
            Document_Checklist__c objDocChecklist = new Document_Checklist__c();
            objDocChecklist.Document_Name__c = 'Residential Proof';
            objDocChecklist.Remarks__c = 'DMS';
            objDocChecklist.Query_Verification__c = queryVerificationId;
            objDocChecklist.DMS_Identifier__c = '4630862';
            objDocChecklist.Document_Master__c = documentMasterId;
            objDocChecklist.Content_Type__c = 'application/pdf';
            lstDocChecklist.add(objDocChecklist);
        }
        return lstDocChecklist;
    }
    
    /**
    * @description Created this method as part of UDBTEY4578 to create user allocation record instance
    * @author Rohit Goel | 04-12-2023
    * @param count
    * @return List<User_Allocation_Mapping__c>
    **/
    public static List<User_Allocation_Mapping__c> createUserAllocation(Integer count){
        List<User_Allocation_Mapping__c> lst = new  List<User_Allocation_Mapping__c>();
        for(Integer i =0;i < count ; i++){
            User_Allocation_Mapping__c ua = new User_Allocation_Mapping__c();
            ua.Start_Date__c = System.today()-1;
            ua.End_Date__c = System.today() + 1;
            ua.Status__c ='Active';
            lst.add(ua);
        }
        return lst;
    }
    
    /*******************************************************************************************************
    * @description  This method is to create Integration Master record for OneApp notification
    * @return Integration_Master__c
    */
    public static Integration_Master__c createIntegrationMasterOneAppNotification()
    {
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'OneAppNotification';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/e-database/v1/fcudetails';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Capture_Request_In_File__c = true;
        objIntMaster.Capture_Response_In_File__c = true;
        objIntMaster.Active__c = true;
        objIntMaster.Category__c = 'Digital Essentials';
        return objIntMaster;
    }
    
   /**
	* @description Added method to create Approval records
	* @Yogesh Aidasani | 14-12-2023 
    * @param loanId 
	* @return Approval__c
	**/
    public static Approval__c createFCUApproval(Id loanId){
            Approval__c approval = new Approval__c(
                Type__c = 'FCU',
                Stage__c = 'Sanction',
                Sub_Stage__c = 'RCU and CPV',
                Loan__c = loanId,
                Approving_Authority_Level__c = 'L1',
                Approval_Status__c = 'Approved'
            );
            
        return approval;
    } 

    /*******************************************************************************************************
    * @description This method is to create Integration Master records for RC Limit Update API
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterUpdatRCLimit(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'RCLimitUpdateAPI';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/updateRcLimitDetails';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.User_Friendly_Label__c = 'RC Limit Update API';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }
    /*******************************************************************************************************
    * @description This method is to create Integration Master records for PCL API
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterPCLAPI(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'PCLAPI';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/orc/v1/pcl';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.User_Friendly_Label__c = 'PCLAPI';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    } 
    
    /*******************************************************************************************************
    * @description This method is to create Integration Master records for PCL API
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterAssetDedupeAPI(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'AssetDedupeAPI';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/lms/pdd/v1/validate';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.User_Friendly_Label__c = 'AssetDedupeAPI';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }
    /*******************************************************************************************************
    * @description This method is to create Deviation Condition records
    * @param count
    * @param loanId
    * @return List<Deviations_Conditions__c>
    */
    public static List<Deviations_Conditions__c> createDeviationConditions(Integer count,Id loanId)
    {
        List<Deviations_Conditions__c> lstDeviations = new List<Deviations_Conditions__c>();
        for (Integer i = 0; i < count; i++) {
            Deviations_Conditions__c devConRecord = new Deviations_Conditions__c();
            devConRecord.Loan__c = loanId;
            devConRecord.Is_Active__c = True;
            devConRecord.Sanctioned_Conditions_Detail_CPCRemarks__c = 'Sanctioned Remark';
            lstDeviations.add(devConRecord);
        }
        return lstDeviations;
    }
    /*******************************************************************************************************
    * @description This method is to create Insurance Valuation records
    * @param count
    * @param assetId
    * @return List<Valuation_Insurance__c>
    */
    public static List<Valuation_Insurance__c> createInsuranceValuations(Integer count,Id assetId)
    {
        List<Valuation_Insurance__c> lstInsuranceValuations = new List<Valuation_Insurance__c>();
        for (Integer i = 0; i < count; i++) {
            Valuation_Insurance__c insuranceValuation = new Valuation_Insurance__c();
            insuranceValuation.Loan_Asset__c = assetId;
            insuranceValuation.Valuation_Type__c = 'CANDO Valuation';
            insuranceValuation.Valuation_Date__c = system.today();
            insuranceValuation.Valuation_Amount__c = 100000;
            insuranceValuation.Insurance_declared_value__c = 100000;
            insuranceValuation.Policy_End_date__c = system.today()+100;
            insuranceValuation.Number_of_Ownership__c = 1;
            lstInsuranceValuations.add(insuranceValuation);
        }
        return lstInsuranceValuations;
    }
    /*******************************************************************************************************
    * @description This method is to create Integration Master records for SOA Finone API
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterSOAFinone(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'SOAFinoneAPI';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/generate_report';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.User_Friendly_Label__c = 'SOA Finone API';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }
    /*******************************************************************************************************
    * @description This method is to create Integration Master records for SOA Autofin API
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterSOAAutofin(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'SOAAutoFinAPI';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/GetSOA';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.User_Friendly_Label__c = 'SOA AutoFin API';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }

    /*******************************************************************************************************
    * @description This method is to create Integration Master records for FCU Posidex API
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterFCUPosidexAPI(Integer count)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'FCUPosidexAPI';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dedupe/v1/addFraudRecord';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.User_Friendly_Label__c = 'FCUPosidexAPI';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }

    /*******************************************************************************************************
    * @description This method is to create Integration Checklist records for FCU Posidex API
    * @param count
    * @author Apoorva
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklistforFCUPosidexAPI(Integer count,Id intMasterId)
    {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        if(intMasterId == null){
            lstIntegrationMaster = createIntegrationMasterFCUPosidexAPI(1);
            insert lstIntegrationMaster;
            intMasterId = lstIntegrationMaster[0].Id;
        }
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '12344';
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    }

    /*******************************************************************************************************
    * @description This method creates Related Loan Application records
    * @param count
    * @param parentLoanId
    * @param lmsIntegrationStatus
    * @return List<Related_Loan_Application__c>
    */
    public static List<Related_Loan_Application__c> createRelatedLoanApplication(Integer count, Id parentLoanId, String lmsIntegrationStatus) {
        List<Related_Loan_Application__c> rlaList = new List<Related_Loan_Application__c>();
        for (Integer i = 0; i < count; i++) {
            Related_Loan_Application__c rla = new Related_Loan_Application__c();
            rla.Parent_Loan_Application__c = parentLoanId;
            rla.Loan_Account_Number__c = '001001273600';
            rla.LMS_Integration_Status__c = lmsIntegrationStatus;
            rla.LMS_Process_Started__c = false;
            rla.Do_Process_Started__c = false;
            rlaList.add(rla);
        }
        return rlaList;
    }

    /*******************************************************************************************************
    * @description This method creates Integration Master record for Check Disbursal Status API
    * @return Integration_Master__c
    */
    public static Integration_Master__c createIntegrationMasterCheckDisbursalStatus() {
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.CHECK_DISBURSAL_STATUS_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/checkDisbursalStatus';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Active__c = true;
        objIntMaster.Success_Code__c = 200;
        return objIntMaster;
    }

    /*******************************************************************************************************
    * @description This method creates Integration Checklist records for Check Disbursal Status API
    * @param count
    * @param intMasterId
    * @param loanId
    * @param relatedLoanApplicationId
    * @return List<Integration_Checklist__c>
    */
    public static List<Integration_Checklist__c> createIntegrationChecklistCheckDisbursalStatus(Integer count, Id intMasterId, Id loanId, Id relatedLoanApplicationId) {
        List<Integration_Checklist__c> lstIntegrationChecklist = new List<Integration_Checklist__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Integration_Master__c = intMasterId;
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = 'DISBCHK' + i;
            objIntChecklist.Loan__c = loanId;
            if (relatedLoanApplicationId != null) {
                objIntChecklist.Related_Loan_Application__c = relatedLoanApplicationId;
            }
            lstIntegrationChecklist.add(objIntChecklist);
        }
        return lstIntegrationChecklist;
    }

    /*******************************************************************************************************
    * @description This method creates Integration Master records for Revoke eStamp API
    * @param count
    * @return List<Integration_Master__c>
    */
    public static List<Integration_Master__c> createIntegrationMasterRevokeEStamp(Integer count) {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER;
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/revokeStamp';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.Log_Level__c = 'Log with Request and Response';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }

    public static List<Integration_Master__c> createIntegrationMasterRevokeESign(Integer count) {
        List<Integration_Master__c> lstIntegrationMaster = new List<Integration_Master__c>();
        for (Integer i = 0; i < count; i++) {
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name           = GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER;
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/revokeESign';
            objIntMaster.Content_Type__c  = 'application/json';
            objIntMaster.Log_Level__c     = 'Log with Request and Response';
            lstIntegrationMaster.add(objIntMaster);
        }
        return lstIntegrationMaster;
    }
}