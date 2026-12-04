/**
** @author        Krishna Chandra Talluri 
** @date          23/01/2024
** @description   This class is used to test LMSGetRepaymentScheduleHandler
** --------------------------------------------------------------------------------------------
** Developer                       Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri      23/01/2024       			    Initial Version
**
*/
@IsTest
public class LMSGetRepaymentScheduleHandlerTest {
    /**
* @description testsetup
*/
    @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Application_Number__c ='11221';
        opp.Branch__c = branchList[0].Id;
        Insert opp;
        Repayment_Detail__c repaymentRec =new Repayment_Detail__c();
        repaymentRec.Installment_Based_On__c ='REPAYMENT_RATE_BASED';
        repaymentRec.Installment_Type__c  ='Equated installment/Rentals';
        repaymentRec.Installment_Mode__c ='Arrear';
        repaymentRec.Finance_Amount__c = 40000;
        repaymentRec.Repayment_Frequency__c = 'Yearly';
        repaymentRec.Tenure_in_months__c = 60;
        repaymentRec.Rate__c = 10;
        repaymentRec.Broken_Period_Adjustment__c = 'Yes';
        repaymentRec.Moratorium__c = 'No';
        repaymentRec.Due_Day__c = 25;
        repaymentRec.First_Installment_Month__c = System.today()+1;
        repaymentRec.Finance_Charges__c = 4000;
        repaymentRec.Interest_Charge_Type__c = 'Adjust in first installment/rental';
        repaymentRec.RecordTypeId =Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        repaymentRec.Loan_Application__c =opp.Id;
        repaymentRec.Installment_Type__c ='Non-Equated';
        insert repaymentRec;
        List<Repayment_Schedule__c> repaymentScheduleList =TestDataFactory.createRepaymentScheduleRecords(1,repaymentRec.Id);
        Insert repaymentScheduleList;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name ='Get Repayment Schedule';
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/finnone/v1/getRepaymentSchedule';
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
    }
    /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the getRepaymentSchedule method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
    @isTest
    static void getRepaymentSchedule(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE Repayment_Frequency__c = 'Yearly' AND Loan_Application__c IN (SELECT Id FROM Opportunity WHERE Application_Number__c = '11221') LIMIT 1];
            List<Repayment_Schedule__c>repaymentScheduleRec =[SELECT Id, Repayment_Detail__c FROM Repayment_Schedule__c WHERE Repayment_Detail__c != null LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_GET_REPAYMENT_SCHEDULE LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                                    '"errorCode": null,'+
                                    '"errorDesc": null,'+
                                    '"repaymentScheduleAPIResponse": {'+
                						'"irrDetails": {'+
                                            '"CUSTOMER_IRR": "15.8547555 %",'+
                                            '"APR_WITH_INS": "15.8547555 %",'+
                                            '"INSTAL_MNTH_IRR": "15.5942287 %",'+
                                            '"APR_WITHOUT_INS": "15.8547555 %",'+
                                            '"ACCOUNTING_IRR": "15.0000749 %",'+
                                            '"BANK_IRR": "15.0000749 %"'+
                                        '},'+
                                        '"accountingIRR": "15.99 %",'+
                                        '"customerIRR": "15.99 %",'+
                                        '"bankIRR": "15.99 %",'+
                                        '"chargeSeparatelyAmt": null,'+
                                        '"repaymentScheduleAPIDetails": ['+
                                            '{'+
                                                '"installmentNo": 1,'+
                                                '"installmentDate": "03/10/2024",'+
                                                '"installmentAmount": "INR 24,413.00",'+
                                                '"principalAmount": "INR 13,426.00",'+
                                                '"interestAmount": "INR 10,987.00",'+
                                                '"closingBalance": "INR 5,86,574.00",'+
                                                '"interestDays": 51.0,'+
                                                '"tdsAmount": null,'+
                                                '"netOffTds": null'+
                                            '}'+
                                       ']'+
                                    '}'+
                                '}';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
             LMSGetRepaymentScheduleHandler lms =new LMSGetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c);
            IntegrationUtility.ResponseWrapper actualResponse = lms.getRepaymentSchedule();
            //System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
    /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the getRepaymentSchedule method error scenario in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
     @isTest
    static void getRepaymentScheduleError(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE Repayment_Frequency__c = 'Yearly' AND Loan_Application__c IN (SELECT Id FROM Opportunity WHERE Application_Number__c = '11221') LIMIT 1];
            List<Repayment_Schedule__c>repaymentScheduleRec =[SELECT Id, Repayment_Detail__c FROM Repayment_Schedule__c WHERE Repayment_Detail__c != null LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_GET_REPAYMENT_SCHEDULE LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response ='{'+
                                    '"errorCode": null,'+
                                    '"errorDesc": null,'+
                                    '"repaymentScheduleAPIResponse": {'+
                                        '"accountingIRR": "15.99 %",'+
                                        '"customerIRR": "15.99 %",'+
                                        '"bankIRR": "15.99 %",'+
                                        '"chargeSeparatelyAmt": null,'+
                                        '"repaymentScheduleAPIDetails": ['+
                                            '{'+
                                                '"installmentNo": 1,'+
                                                '"installmentDate": "03/10/2024",'+
                                                '"installmentAmount": "INR 24,413.00",'+
                                                '"principalAmount": "INR 13,426.00",'+
                                                '"interestAmount": "INR 10,987.00",'+
                                                '"closingBalance": "INR 5,86,574.00",'+
                                                '"interestDays": 51.0,'+
                                                '"tdsAmount": null,'+
                                                '"netOffTds": null'+
                                            '}'+
                                       ']'+
                                    '}'+
                                '}';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
             LMSGetRepaymentScheduleHandler lms =new LMSGetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c);
            IntegrationUtility.ResponseWrapper actualResponse = lms.getRepaymentSchedule();
            //System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
     /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the deferDML &  performDML methods in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
     @isTest
    static void testdeferDml(){
         User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            LMSGetRepaymentScheduleHandler.deferDML();
            LMSGetRepaymentScheduleHandler.performDML();
        }
    }
}