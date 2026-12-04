/**
 * @description       : This is test class for TAValidateDealer Class
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 02-11-2023
 * @last modified by  : Rohit Goel
**/
@isTest
public with sharing class TAValidateDealerTest {
    private static final String TEST_APP_ID = 'TAVAL-TEST-001';
    private static final String TEST_APP_ID_LIKE = 'TAVAL-TEST-001%';
    /**
    * @description Test Setup method
    * @author Rohit Goel | 29-09-2023 
    **/
    @testSetup
    public static void testSetup(){
        // Create test data
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '16422';
        insert accList;
        Test.startTest();
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(10);
        oppList[0].Application_Id__c = TEST_APP_ID;
        oppList[0].StageName = 'Post Sanction';
        oppList[0].Sub_Stage__c = 'Document Generation';
        oppList[0].AccountId = accList[0].Id;
        oppList[0].Disbursement_Type__c = 'TA adjustment';
        insert oppList;
        Test.stopTest();
        List<Loan_Asset__c> loanAssetRec = TestDataFactory.createloanAssetRecords(1);
        loanAssetRec[0].Loan__c = oppList[0].Id;
        loanAssetRec[0].Dealer_Broker_Name__c = accList[0].Id;
        Insert loanAssetRec;
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'TA_Dealer_Validate_API';
        objIntMaster.Http_Method__c = 'GET';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/lms/ta/v1/dealers/';
        objIntMaster.Content_Type__c = 'application/json';
        insert objIntMaster;
        Deviation_Master__c dv = new Deviation_Master__c();
        dv.Name ='Disbursement Mismatch';
        dv.Rule_Definition__c = 'If Disbursement type on Loan Application doesn\'t match with taDealer information on TA system.';
        dv.Deviation_Code__c = 'DEV001';
        insert dv;
        System.runAs (new User(id= UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            testUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000))); 
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            insert permissionList;
            }
    }
    /**
    * @description testDealerMatch
    * @author Rohit Goel | 29-09-2023 
    **/
    @isTest
    public static void testDealerMatch(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Application_Id__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            update testOpporutnity;
        String jsonResponse=		'{'+
		'    "status": "success",'+
		'    "data": {'+
		'        "dealerCode": "16422",'+
		'        "dealerName": "INDIA GARAGE -AS",'+
		'        "status": true,'+
		'        "taDealer": true,'+
		'        "clusterId": "60000044759"'+
		'    }'+
		'}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runAs(u){
            TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
            }
            Test.stopTest();    
            Opportunity updatedOpportunity = [SELECT Id,Disbursement_Type_Validation__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            System.assertEquals('Matched', updatedOpportunity.Disbursement_Type_Validation__c, 'Success');
    }

    /**
    * @description testDealerMatch
    * @author Rohit Goel | 29-09-2023 
    **/
    @isTest
    public static void testGenerateRequest(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Application_Id__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            update testOpporutnity;
        String jsonResponse=		'{'+
		'    "status": "success",'+
		'    "data": {'+
		'        "dealerCode": "16422",'+
		'        "dealerName": "INDIA GARAGE -AS",'+
		'        "status": true,'+
		'        "taDealer": true,'+
		'        "clusterId": "60000044759"'+
		'    }'+
		'}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runAs(u){
            TAValidateDealer validate = new TAValidateDealer();
            validate.generateRequest(new List<Opportunity>{testOpporutnity});
            }
            Test.stopTest();    
            Opportunity updatedOpportunity = [SELECT Id,Disbursement_Type_Validation__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            System.assertEquals('Matched', updatedOpportunity.Disbursement_Type_Validation__c, 'Success');
    }

    /**
    * @description testDealerMismatchNoDeviationMaster
    * @author Rohit Goel | 29-09-2023 
    **/
    @isTest
    public static void testDealerMismatchNoDeviationMaster(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        DELETE [SELECT ID From Deviation_Master__c WHERE CreatedDate = TODAY];
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            testOpporutnity.Disbursement_Type__c = 'Regular';
            update testOpporutnity;
        String jsonResponse=		'{'+
		'    "status": "success",'+
		'    "data": {'+
		'        "dealerCode": "16422",'+
		'        "dealerName": "INDIA GARAGE -AS",'+
		'        "status": true,'+
		'        "taDealer": true,'+
		'        "clusterId": "60000044759"'+
		'    }'+
		'}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runas(u){
                try{
                    TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
                }
                catch(GenericException e){
                    System.assertEquals('No Deviation Master found', e.errorCode,'Matched');
                }
            }
            
            Test.stopTest();    
            Opportunity updatedOpportunity = [SELECT Id,Disbursement_Type_Validation__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            System.assertEquals('Not-Matched', updatedOpportunity.Disbursement_Type_Validation__c, 'Success');
    }

    /**
    * @description testDealerMismatch
    * @author Rohit Goel | 29-09-2023 
    **/
    @isTest
    public static void testDealerMismatch(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            testOpporutnity.Disbursement_Type__c = 'Regular';
            update testOpporutnity;
        String jsonResponse=		'{'+
		'    "status": "success",'+
		'    "data": {'+
		'        "dealerCode": "16422",'+
		'        "dealerName": "INDIA GARAGE -AS",'+
		'        "status": true,'+
		'        "taDealer": true,'+
		'        "clusterId": "60000044759"'+
		'    }'+
		'}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runas(u){
                try{
                    TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
                }
                catch(GenericException e){
                    System.assertEquals('No Deviation Master found', e.errorCode,'Matched');
                }
            }
            
            Test.stopTest();    
            //Opportunity updatedOpportunity = [SELECT Id,Disbursement_Type_Validation__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            //System.assertEquals('Not-Matched', updatedOpportunity.Disbursement_Type_Validation__c, 'Success');
    }
    
    /**
    * @description testDealerMismatchWithAssetUsage
    * @author Sayalee | 29-09-2023 
    **/
    @isTest
    public static void testDealerMismatchWithAssetUsage(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Loan_Asset__c testLoanAsset = [SELECT Id,Asset_Usage__c FROM Loan_Asset__c WHERE Loan__c =: testOpporutnity.Id LIMIT 1];
        testLoanAsset.Asset_Usage__c = 'Personal';
        update testLoanAsset;
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            testOpporutnity.Disbursement_Type__c = 'Regular';
            update testOpporutnity;
        String jsonResponse=		'{'+
		'    "status": "success",'+
		'    "data": {'+
		'        "dealerCode": "16422",'+
		'        "dealerName": "INDIA GARAGE -AS",'+
		'        "status": true,'+
		'        "taDealer": true,'+
		'        "clusterId": "60000044759"'+
		'    }'+
		'}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runas(u){
                try{
                    TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
                }
                catch(GenericException e){
                    System.assertEquals('No Deviation Master found', e.errorCode,'Matched');
                }
            }
            
            Test.stopTest();    
            //Opportunity updatedOpportunity = [SELECT Id,Disbursement_Type_Validation__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            //System.assertEquals('Not-Matched', updatedOpportunity.Disbursement_Type_Validation__c, 'Success');
    }
    
     /**
    * @description testDealerMismatch - Covering this scenario - taDealer == false && disbursementType == GlobalConstants.TA_DEALER_TA_ADJUSTMENT
    * @author Sayalee | 29-09-2023 
    **/
    @isTest
    public static void testDealerMismatch2(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Application_Id__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            testOpporutnity.Disbursement_Type__c = 'TA adjustment';
            update testOpporutnity;
        Loan_Asset__c testLoanAsset = [SELECT Id,Asset_Usage__c FROM Loan_Asset__c WHERE Loan__c =: testOpporutnity.Id LIMIT 1];
        testLoanAsset.Asset_Usage__c = 'Personal';
        update testLoanAsset;
        String jsonResponse=		'{'+
		'    "status": "success",'+
		'    "data": {'+
		'        "dealerCode": "16422",'+
		'        "dealerName": "INDIA GARAGE -AS",'+
		'        "status": true,'+
		'        "taDealer": false,'+
		'        "clusterId": "60000044759"'+
		'    }'+
		'}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runas(u){
                try{
                    TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
                }
                catch(GenericException e){
                    System.assertEquals('No Deviation Master found', e.errorCode,'Matched');
                }
            }
            
            Test.stopTest();    
            Opportunity updatedOpportunity = [SELECT Id,Disbursement_Type_Validation__c,StageName from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            System.assertEquals('Not-Matched', updatedOpportunity.Disbursement_Type_Validation__c, 'Success');
            System.assertEquals(updatedOpportunity.StageName, 'Post Sanction', 'Success');
    }

    /**
    * @description testNoLoanAsset
    * @author Rohit Goel | 29-09-2023 
    **/
    @isTest
    public static void testNoLoanAsset(){
        DELETE [SELECT ID from Loan_asset__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE)];
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            testOpporutnity.Disbursement_Type__c = 'Regular';
            update testOpporutnity;
        String jsonResponse=		'{'+
		'    "status": "success",'+
		'    "data": {'+
		'        "dealerCode": "16422",'+
		'        "dealerName": "INDIA GARAGE -AS",'+
		'        "status": true,'+
		'        "taDealer": true,'+
		'        "clusterId": "60000044759"'+
		'    }'+
		'}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            Test.startTest();
            System.runas(u){
                try{
                    TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
                }
                catch(GenericException e){
                    System.assertEquals('ER0021', e.errorCode,'Matched');
                }

            }
                
            Test.stopTest();    
    }
    /**
    * @description testblankResponse
    * @author Rohit Goel | 29-09-2023 
    **/
    @isTest
    public static void testblankResponse(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            update testOpporutnity;
        String jsonResponse=		'error';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runas(u){
                try{
                    TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
                }
                catch(Exception e){
                    System.assert(e.getMessage().contains('Unexpected character'),'Matched');
                }
            }
             
            Test.stopTest();            
    }

    /**
    * @description test400Response
    * @author Rohit Goel | 29-09-2023 
    **/
    @isTest
    public static void test400Response(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            update testOpporutnity;
            String jsonResponse=		'{'+
            '    "error": "ERR09",'+
            '    "message": "No Matching resource found - Please check and call a valid resouce"'+
            '}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runAs(u){
            TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
            }
            Test.stopTest();    
            Opportunity updatedOpportunity = [SELECT Id,Disbursement_Type_Validation__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            System.assertEquals('Error', updatedOpportunity.Disbursement_Type_Validation__c, 'Success');
    }
       /**
    * @description testDealerMismatchWithAssetUsage2
    * @author Abdul | 30-08-2024 
    **/
    @isTest
    public static void testDealerMismatchWithAssetUsage2(){
        Opportunity testOpporutnity = [SELECT Id,Disbursement_Type__c,Is_PreDO_Resubmitted__c,CPC_Disbursement_Task_Status__c,BE_Code__c,ABM_Code__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE Limit 1];
        Loan_Asset__c testLoanAsset = [SELECT Id,Asset_Usage__c FROM Loan_Asset__c WHERE Loan__c =: testOpporutnity.Id LIMIT 1];
        testLoanAsset.Asset_Usage__c = 'Personal';
        update testLoanAsset;
        testOpporutnity.StageName ='Pre-DO';
            testOpporutnity.sub_stage__c ='CPC Verification';
            testOpporutnity.Disbursement_Type__c = 'Regular';
         	testOpporutnity.Is_PreDO_Resubmitted__c = true;
            testOpporutnity.ABM_Code__c = testOpporutnity.BE_Code__c;
            update testOpporutnity;
        
          User_Branch__c testUserBranch = new User_Branch__c(
                Name = 'TestUserBranch_' + String.valueOf(Math.round((Math.random() * (900000) + 100000))),
                SAP_ID__c = testOpporutnity.BE_Code__c,
                Role__c = 'Area Business Manager',
                Work_Contract__c ='ALMVNM'
          );
         
         Insert testUserBranch;
        
        Approval__c approval = new Approval__c(
                Type__c = GlobalConstants.DISBURSEMENT,
                Stage__c = 'Pre-DO',
                Sub_Stage__c = 'CPC Verification',
                Loan__c = testOpporutnity.Id,
                Approving_Authority_Level__c = 'L1',
                Approval_Status__c = GlobalConstants.SEND_BACK
        );
        Insert approval;
        String jsonResponse=		'{'+
		'    "status": "success",'+
		'    "data": {'+
		'        "dealerCode": "16422",'+
		'        "dealerName": "INDIA GARAGE -AS",'+
		'        "status": true,'+
		'        "taDealer": true,'+
		'        "clusterId": "60000044759"'+
		'    }'+
		'}';
            User u = [SELECT ID from user where firstName = 'test' AND Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runas(u){
                try{
                    TAValidateDealer.getDealerDetails(new List<Opportunity>{testOpporutnity});
                }
                catch(GenericException e){
                    System.assertEquals('No Deviation Master found', e.errorCode,'Matched');
                }
            }
            
            Test.stopTest();    
            //Opportunity updatedOpportunity = [SELECT Id,Disbursement_Type_Validation__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            //System.assertEquals('Not-Matched', updatedOpportunity.Disbursement_Type_Validation__c, 'Success');
    }
    
}