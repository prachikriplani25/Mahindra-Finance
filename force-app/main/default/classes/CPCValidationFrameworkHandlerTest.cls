/**
** @author        Abdul Hussain
** @date          17/08/2023
** @description   Test class for CPCValidationFrameworkHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         17/08/2023        UDBTEY-2236      Initial Version
*/
@isTest
public with sharing class CPCValidationFrameworkHandlerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

     /********************************************************
	* @description To created test data
	*/
    @testSetup
    public static void testSetup(){
        // Create test data
        List<User> adminUser = [Select id from user where profile.name ='System Administrator' and isActive = true];
        System.runas(adminUser[0]){
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(10);
        oppList[0].StageName = 'Post Sanction';
        oppList[0].Sub_Stage__c = 'CPC Verification';
        oppList[0].Credit_Approver__c = UserInfo.getUserId();
        insert oppList;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
        loanapplicant[0].Nature_of_Employment__c = 'Manufacturing';
        loanapplicant[0].Loan__c = oppList[0].Id;
        Insert loanapplicant;
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, oppList[0].Id);
        insert applicantRD;
        List<Repayment_Schedule__c> schedule = TestDataFactory.createRepaymentScheduleRecords(1,applicantRD[0].Id);
        schedule[0].Date__c = (Date.today()).addDays(1);
        insert schedule;
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.CUSTOMER_SEARCH_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/get_data';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c = 200;
        insert objIntMaster;
            
        Integration_Master__c objIntMasterPCL = new Integration_Master__c();
        objIntMasterPCL.Name = GlobalConstants.PCL_API;
        objIntMasterPCL.Http_Method__c = 'POST';
        objIntMasterPCL.End_Point_URL__c = 'callout:APIGee_Credentials/mfservices/v1/pcl/topup';
        objIntMasterPCL.Content_Type__c = 'application/json';
        objIntMasterPCL.Is_Mocked_Response__c = true;
        objIntMasterPCL.Mock_Response__c = '[{"Status":"SUCCESS","NetSettlementAmount":"-25505","Settlement_Details":[{"value":"InstalmentArrear","amount":"4679"},{"value":"IncidentalArrear","amount":"-48900"},{"value":"PrincipalOutstanding-FutureInstalments","amount":"18716"}],"Contract_Details":[{"contract_Number":"9343972","contract_Status":"LIVE","customer_Name":"MR.VIKASHKUMAR","contract_Branch":"MOTIHARI","registration_No":"","asset_Description":"SAATHI","disposal_Contract":"NO","npa_Contract":"","noc_Number":"","noc_Branch":"","noc_Date":"","noc_Status":"","handOver_To":"","handOver_Date":"","handOver_To_Name":"","contract_Closure_Date":""}]},{"Status":"SUCCESS","NetSettlementAmount":"-717827.73","Settlement_Details":[{"value":"PenalCharges","amount":"44.38"},{"value":"InstalmentArrear","amount":"45000"},{"value":"PrincipalOutstanding-FuturePrincipal","amount":"647067.35"},{"value":"PrincipalOutstanding-InterveningCharges","amount":"5303"},{"value":"PrincipalOutstanding-PenaltyCharges","amount":"19413"},{"value":"Memo-ChequeReturnCharges","amount":"1000"}],"Contract_Details":[{"contract_Number":"8180305","contract_Status":"LIVE","customer_Name":"MR.VIKASHKUMAR","contract_Branch":"MOTIHARI","registration_No":"22BH5925B","asset_Description":"MAHINDRAXUV300W8D","disposal_Contract":"NO","npa_Contract":"NO","noc_Number":"","noc_Branch":"","noc_Date":"","noc_Status":"","handOver_To":"","handOver_Date":"","handOver_To_Name":"","contract_Closure_Date":""}]}]';
        objIntMasterPCL.Active__c = TRUE;
        objIntMasterPCL.Success_Code__c = 200;
        insert objIntMasterPCL;
        }
    }
     /********************************************************
	* @description To  testProceedAction method
	*/
    @IsTest
    public static void testProceedAction(){
		IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"data":[{"SOH":10.21,"HPA_NO":"6231038","CHILD_CONTRACT":null}]}';
        List<Opportunity> applications = [Select Id From Opportunity Where StageName = 'Post Sanction' and  Sub_Stage__c = 'CPC Verification' Limit 1];
        applications[0].Credit_Approver__c = UserInfo.getUserId();
        applications[0].Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        applications[0].SOH_Stock_on_Hand__c = 10.21;
        applications[0].Parent_Contract_Number__c = '6231038';
        update applications;
        
        List<Repayment_Detail__c> rpd = TestDataFactory.createRepaymentDetailRecords(1, applications[0].Id);
		insert rpd;
		
        ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
        inputvar.actionName ='Proceed';
        inputvar.recId = applications[0].Id;
        inputvar.stage = 'Post Sanction';
        inputvar.subStage = 'CPC Verification';

        List<ValidationFrameworkService.OutputVariables> outputvar;
        Set<String> objectList = new Set<String>{'Opportunity','Applicant__c'};
        Map<String,Set<String>> objectFeildsMap =getCPCValidations(new Set<String>{'Opportunity','Applicant__c'});
        Map<String, List<SObject>> sobjByType1 = new Map<String, List<SObject>>();
        for(String objectName :objectList){
           	String query = 'SELECT Id,';
            List<String> fieldList = new List<String>();
            fieldList.addAll(objectFeildsMap.get(objectName));
            query += String.join(fieldList,',');
            query += ' FROM '+objectName;
            if(objectName == 'Opportunity'){
           		 query +=' WHERE Id='+'\''+applications[0].Id+'\'';     
            }else{
                 query +=' WHERE Loan__c='+'\''+applications[0].Id+'\'';
            }
           
            System.debug(LoggingLevel.INFO,'query'+ query);
            System.runas(New User(Id = Userinfo.getUserId())){
                List<SObject> sobjList = Database.query(query);
                for(SObject sobj :sobjList){
                    for(String fieldName : fieldList){
                        if(!fieldName.contains('Remarks')){
                            sobj.put(fieldName,'No Send Back');
                        }
                    }
                }
                sobjByType1.put(objectName, sobjList);
            }
        }
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            if(sobjByType1.containsKey('Opportunity')) update sobjByType1.get('Opportunity');
            if(sobjByType1.containsKey('Applicant__c')) update sobjByType1.get('Applicant__c');
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        	IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        	Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{inputvar});  
            Test.stopTest();
           System.assert(outputvar.size() > 0 ,'Result should not be blank');
           //System.assert(outputvar[0].isSucsess == true ,'should be true');
        }
    }
         /********************************************************
	* @description To test intitiateAction method
	*/
    @IsTest
    public static void testSendBackNegative(){

        List<Opportunity> applications = [SELECT Id, Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];

        ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
        inputvar.actionName ='Send Back';
        inputvar.recId = applications[0].Id;
        inputvar.stage = 'Post Sanction';
        inputvar.subStage = 'CPC Verification';

        List<ValidationFrameworkService.OutputVariables> outputvar;
        Map<String,Set<String>> objectFeildsMap =getCPCValidations(new Set<String>{'Opportunity','Applicant__c'});
        String query = 'SELECT Id,';
        List<String> fieldList = new List<String>();
        fieldList.addAll(objectFeildsMap.get('Opportunity'));
        query += String.join(fieldList,',');
        query += ' FROM Opportunity';
        query +=' WHERE Id='+'\''+applications[0].Id+'\'';
        System.debug(LoggingLevel.INFO,'query'+ query);
        List<SObject> sobjList = Database.query(query);
        for(SObject sobj :sobjList){
            for(String fieldName : fieldList){
                if(!fieldName.contains('Remarks')){
                    sobj.put(fieldName,'No Send Back');
                }
            }
        }
        update sobjList;

        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{inputvar});  
            Test.stopTest();
           System.assert(outputvar.size() > 0 ,'Result should not be blank');
            System.assert(outputvar[0].isSucsess == false ,'should be false');
        }
    }
    
         /********************************************************
	* @description To  testProceedAction method
	*/
    @IsTest
    public static void testProceedActionNegative(){

        List<Opportunity> applications = [SELECT Id, Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];

        ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
        inputvar.actionName ='Proceed';
        inputvar.recId = applications[0].Id;
		inputvar.stage = 'Post Sanction';
        inputvar.subStage = 'CPC Verification';


        List<ValidationFrameworkService.OutputVariables> outputvar;
        Map<String,Set<String>> objectFeildsMap =getCPCValidations(new Set<String>{'Opportunity','Applicant__c'});
        String query = 'SELECT Id,';
        List<String> fieldList = new List<String>();
        fieldList.addAll(objectFeildsMap.get('Opportunity'));
        query += String.join(fieldList,',');
        query += ' FROM Opportunity';
        query +=' WHERE Id='+'\''+applications[0].Id+'\'';
        System.debug(LoggingLevel.INFO,'query'+ query);
        List<SObject> sobjList = Database.query(query);
        Schema.SObjectType objSobjectType = Schema.getGlobalDescribe().get('Opportunity');
        Schema.DescribeSObjectResult objDescribeSobject = objSobjectType.getDescribe() ;
        Map<String,Schema.SObjectField> fields = objDescribeSobject.fields.getMap() ;
        
        for(SObject sobj :sobjList){
            for(String fieldName : fieldList){
                if(!fieldName.contains('Remarks')){
                    Schema.DescribeFieldResult fieldResult = fields.get(fieldName).getDescribe();
        			List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
                    sobj.put(fieldName,ple[0].getValue()+';'+ 'No Send Back;');                      
                }              
            }
        }
        update sobjList;

        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{inputvar});  
            Test.stopTest();
           System.assert(outputvar.size() > 0 ,'Result should not be blank');
           System.assert(outputvar[0].isSucsess == false ,'should be false');
        }
    }
     
             /********************************************************
	* @description To  test SendBackActionNegative
	*/
    @IsTest
    public static void testSendBackAction(){

        List<Opportunity> applications = [SELECT Id, Application_Id__c From Opportunity  Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];

        ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
        inputvar.actionName ='Send Back';
        inputvar.recId = applications[0].Id;
        inputvar.stage = 'Post Sanction';
        inputvar.subStage = 'CPC Verification';

        List<ValidationFrameworkService.OutputVariables> outputvar;
        Map<String,Set<String>> objectFeildsMap =getCPCValidations(new Set<String>{'Opportunity','Applicant__c'});
        String query = 'SELECT Id,';
        List<String> fieldList = new List<String>();
        fieldList.addAll(objectFeildsMap.get('Opportunity'));
        query += String.join(fieldList,',');
        query += ' FROM Opportunity';
        query +=' WHERE Id='+'\''+applications[0].Id+'\'';
        System.debug(LoggingLevel.INFO,'query'+ query);
        List<SObject> sobjList = Database.query(query);
        Schema.SObjectType objSobjectType = Schema.getGlobalDescribe().get('Opportunity');
        Schema.DescribeSObjectResult objDescribeSobject = objSobjectType.getDescribe() ;
        Map<String,Schema.SObjectField> fields = objDescribeSobject.fields.getMap() ;
        
        for(SObject sobj :sobjList){
            for(String fieldName : fieldList){
                if(!fieldName.contains('Remarks')){
                    Schema.DescribeFieldResult fieldResult = fields.get(fieldName).getDescribe();
        			List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
                    sobj.put(fieldName,ple[0].getValue()+';'+ 'No Send Back;');                      
                }              
            }
        }
        update sobjList;

        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{inputvar});
            try{
                 // to handle catch block 
                outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{null});  
            }Catch(Exception e){
                System.assert(outputvar.size() > 0 ,'Result should not be blank');
           		System.assert(outputvar[0].isSucsess == false ,'should be false');
            }    
            Test.stopTest();
           
        }
    }
     /********************************************************
	* @description To get the CPC Validation metadata
	*/ 
    private static Map<String,Set<String>> getCPCValidations(Set<String> objectNames)
    {
       Map<String,Set<String>> objectFeildsMap = new Map<String,Set<String>>();
        
        List<CPC_QC_Validation_Object_Configuration__mdt >  cpcObjeValidationMetadata = [ SELECT Id,Object_API_Name__c,
                                                                      			Sub_Stage__c,
                                                                      			Application_Relationship_Field_API_Name__c,
            															    (SELECT DeveloperName,
                                                                            Multi_Picklist_Field_Api_Name__c, 
                                                                            Comment_Field_API_Name__c,
                                                                            Section_Name__c FROM 
                                                                      		CPC_Validations_Framework__r )
                                                                    FROM CPC_QC_Validation_Object_Configuration__mdt
                                                                    WHERE IsActive__c = true 
                                                                    AND Object_API_Name__c IN:objectNames
                                                                    AND Sub_Stage__c='CPC Verification'
                                                                    ];
        for(CPC_QC_Validation_Object_Configuration__mdt  objconfigMtd : cpcObjeValidationMetadata){
            Set<String> fieldList = new Set<String>();    
           /* if(String.isNotBlank(objconfigMtd.Application_Relationship_Field_API_Name__c)){
                    fieldList.add(objconfigMtd.Application_Relationship_Field_API_Name__c);
                }*/
           for(CPC_Validation_Framework__mdt validMetada : objconfigMtd.CPC_Validations_Framework__r){
                fieldList.add(validMetada.Multi_Picklist_Field_Api_Name__c);
                fieldList.add(validMetada.Comment_Field_API_Name__c);
        	}
            if(!objectFeildsMap.containsKey(objconfigMtd.Object_API_Name__c)){
                objectFeildsMap.put(objconfigMtd.Object_API_Name__c,fieldList);
            }else{
                objectFeildsMap.get(objconfigMtd.Object_API_Name__c).addAll(fieldList);
            }
        }
        
        return objectFeildsMap; 
    }
         /********************************************************
	* @description To test QC method
	*/
    @IsTest
    public static void testQCSendBack(){
        

        List<Opportunity> applications = [SELECT Id, Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];

        applications[0].QC_Status__c = 'QC Failed';
        applications[0].QC_Required__c =true;
        applications[0].Margin_Amount_Details_QC_SendBack__c = 'Margin_Amount__c';
        applications[0].Documents_QC_SendBack__c = 'Agreed With CPC';
        applications[0].Cash_Flow_Details_QC_SendBack__c = 'Agreed With CPC';
        applications[0].Margin_Amount_Details_QC_Remarks__c = 'Test Remark';
        update applications;
		List<Applicant__c> applicant=[SELECT id FROM Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        applicant[0].Address_Details_QC_SendBack__c='Current';
        applicant[0].Basic_Customer_Profile_QC_SendBack__c='Agreed With CPC';
        applicant[0].Documents_QC_SendBack__c='Agreed With CPC';
        applicant[0].KYC_Details_QC_SendBack__c='Agreed With CPC';
        applicant[0].Personal_Details_QC_SendBack__c='Agreed With CPC';
        applicant[0].PrioritySectorDetail_QCSendBack__c='Agreed With CPC';
        applicant[0].Address_Details_QCRemarks__c='Test';
        
        update applicant;
        
        ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
        inputvar.actionName ='Send Back';
        inputvar.recId = applications[0].Id;
        inputvar.stage = 'Post Sanction';
        inputvar.subStage = 'CPC Verification';

        List<ValidationFrameworkService.OutputVariables> outputvar;
        Map<String,Set<String>> objectFeildsMap =getCPCValidations(new Set<String>{'Opportunity','Applicant__c'});
        String query = 'SELECT Id,';
        List<String> fieldList = new List<String>();
        fieldList.addAll(objectFeildsMap.get('Opportunity'));
        query += String.join(fieldList,',');
        query += ' FROM Opportunity';
        query +=' WHERE Id='+'\''+applications[0].Id+'\'';
        System.debug(LoggingLevel.INFO,'query'+ query);
        List<SObject> sobjList = Database.query(query);
        Schema.SObjectType objSobjectType = Schema.getGlobalDescribe().get('Opportunity');
        Schema.DescribeSObjectResult objDescribeSobject = objSobjectType.getDescribe() ;
        Map<String,Schema.SObjectField> fields = objDescribeSobject.fields.getMap() ;
        
        for(SObject sobj :sobjList){
            for(String fieldName : fieldList){
                if(!fieldName.contains('Remarks')){
                    Schema.DescribeFieldResult fieldResult = fields.get(fieldName).getDescribe();
        			List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
                    sobj.put(fieldName,ple[0].getValue()+';'+ 'No Send Back;');                      
                }              
            }
        }
        update sobjList;

        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{inputvar});
            try{
                 // to handle catch block 
                outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{null});  
            }Catch(Exception e){
                System.assert(outputvar.size() > 0 ,'Result should not be blank');
           		System.assert(outputvar[0].isSucsess == false ,'should be false');
            }    
            Test.stopTest();
           
        }
    }
    
    @IsTest
    public static void testProceedActionAddValidation(){

        List<Opportunity> applications = [SELECT Id,StageName,Sub_Stage__c,
                                          	Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        Opportunity app = applications[0];
		app.Contract_Type__c = 'New';
		Update app;
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, app.Id);
        insert applicantRD;
        List<Repayment_Schedule__c> schedule = TestDataFactory.createRepaymentScheduleRecords(1,applicantRD[0].Id);
        schedule[0].date__c = Date.newInstance(2024, 10, 9);
        insert schedule;
        ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
        inputvar.actionName ='Proceed';
        inputvar.recId = applications[0].Id;
        inputvar.stage = 'Post Sanction';
        inputvar.subStage = 'CPC Verification';

        List<ValidationFrameworkService.OutputVariables> outputvar;
        Set<String> objectList = new Set<String>{'Opportunity','Applicant__c'};
        Map<String,Set<String>> objectFeildsMap =getCPCValidations(new Set<String>{'Opportunity','Applicant__c'});
        Map<String, List<SObject>> sobjByType2 = new Map<String, List<SObject>>();
        for(String objectName :objectList){
           	String query = 'SELECT Id,';
            List<String> fieldList = new List<String>();
            fieldList.addAll(objectFeildsMap.get(objectName));
            query += String.join(fieldList,',');
            query += ' FROM '+objectName;
            if(objectName == 'Opportunity'){
           		 query +=' WHERE Id='+'\''+applications[0].Id+'\'';     
            }else{
                 query +=' WHERE Loan__c='+'\''+applications[0].Id+'\'';
            }
           
            System.debug(LoggingLevel.INFO,'query'+ query);
            List<SObject> sobjList = Database.query(query);
            for(SObject sobj :sobjList){
                for(String fieldName : fieldList){
                    if(!fieldName.contains('Remarks')){
                        sobj.put(fieldName,'No Send Back');
                    }
                }
            }
            sobjByType2.put(objectName, sobjList);
        }
        if(sobjByType2.containsKey('Opportunity')) update sobjByType2.get('Opportunity');
        if(sobjByType2.containsKey('Applicant__c')) update sobjByType2.get('Applicant__c');
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{inputvar});  
            Test.stopTest();
           System.assert(outputvar.size() > 0 ,'Result should not be blank');
           System.assert(outputvar[0].isSucsess == false ,'should be false');
           System.assert(outputvar[0].errorMessage.containsIgnoreCase('There are Additional Validation Failures'),'should be Contain Date error');
        }
    }

    @IsTest
    public static void testSendBackActionAddValidation(){

        List<Opportunity> applications = [SELECT Id,StageName,Sub_Stage__c,
                                          	Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        Opportunity app = applications[0];
		app.Contract_Type__c = 'New';
		Update app;
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, app.Id);
        insert applicantRD;
        List<Repayment_Schedule__c> schedule = TestDataFactory.createRepaymentScheduleRecords(1,applicantRD[0].Id);
        schedule[0].date__c = Date.newInstance(2024, 10, 9);
        insert schedule;
        ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
        inputvar.actionName ='Send Back';
        inputvar.recId = applications[0].Id;
        inputvar.stage = 'Post Sanction';
        inputvar.subStage = 'CPC Verification';

        List<ValidationFrameworkService.OutputVariables> outputvar;
        Set<String> objectList = new Set<String>{'Opportunity','Applicant__c'};
        Map<String,Set<String>> objectFeildsMap =getCPCValidations(new Set<String>{'Opportunity','Applicant__c'});
        Map<String, List<SObject>> sobjByType3 = new Map<String, List<SObject>>();
        for(String objectName :objectList){
           	String query = 'SELECT Id,';
            List<String> fieldList = new List<String>();
            fieldList.addAll(objectFeildsMap.get(objectName));
            query += String.join(fieldList,',');
            query += ' FROM '+objectName;
            if(objectName == 'Opportunity'){
           		 query +=' WHERE Id='+'\''+applications[0].Id+'\'';     
            }else{
                 query +=' WHERE Loan__c='+'\''+applications[0].Id+'\'';
            }
           
            System.debug(LoggingLevel.INFO,'query'+ query);
            List<SObject> sobjList = Database.query(query);
            for(SObject sobj :sobjList){
                for(String fieldName : fieldList){
                    if(!fieldName.contains('Remarks')){
                        sobj.put(fieldName,'No Send Back');
                    }
                }
            }
            sobjByType3.put(objectName, sobjList);
        }
        if(sobjByType3.containsKey('Opportunity')) update sobjByType3.get('Opportunity');
        if(sobjByType3.containsKey('Applicant__c')) update sobjByType3.get('Applicant__c');
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            outputvar=  CPCValidationFrameworkHandler.intitiateAction(new List<ValidationFrameworkService.InputVariables>{inputvar});  
            Test.stopTest();
           System.assert(outputvar.size() > 0 ,'Result should not be blank');
           System.assert(outputvar[0].isSucsess == true ,'should be false');
           System.assert(outputvar[0].validationErrorMessage == 'First EMI Invalid Date');
        }
    }
}