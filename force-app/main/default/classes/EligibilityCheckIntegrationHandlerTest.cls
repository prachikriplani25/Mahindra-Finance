/**
** @author        Deepesh Bansal 
** @date          17/10/2024
** @description   Test class for EligibilityCheckIntegrationHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       17/10/2024        MR-2773      Initial Version
*/
@isTest
public class EligibilityCheckIntegrationHandlerTest {
    /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
        System.runas(new User(Id = Userinfo.getUserId())){
            List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
            lstSysAdminUser[0].IsActive = true;
            insert lstSysAdminUser;
            
            // Permission Set Assignment data
            List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
            List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
            // Check and assign missing permission sets to users
            List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
                SELECT AssigneeId FROM PermissionSetAssignment 
                WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions') 
            ) and (ID =:lstSysAdminUser)];
            
            
            for (User user : usersWithoutPermissionSets) {
                permAssignList.add(TestDataFactory.assignPermissionSet('Underwriter', user.Id));
                permAssignList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', user.Id));               
                permAssignList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', user.Id)); 
                permAssignList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', user.Id)); 
            }
            insert permAssignList; 
        }   
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '9001';
        insert accList;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = 'Pre-DO';
        oppList[0].Sub_Stage__c = 'CPC Verification';
        oppList[0].Parent_Contract_Number__c = '5000704';
        oppList[0].BE_Code__c = '23222037';
        oppList[0].AccountId = accList[0].Id;
        insert oppList;
        List<Applicant__c> lstApplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id );
        insert lstApplicant;
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'Fetch_Customer_Details';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/e-service/v1/fetchcustomerdetails';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Encryption_Required__c =false ;
        insert objIntMaster;
    }

    @isTest
    public static void eligibilityCheckTest(){
        IntegrationUtility.ResponseWrapper response;
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
        
        List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response =  '{"ResponseStatus":"Success","CustomerDetails":[{"Customer_ID":"11698524","Cluster_ID":"60005707414","Agreement_No":"5000704","Mobile_No":null,"Reg_No":"UP81BS9928","Chassis_No":"MBNWHBDUBHNE00365","Eng_No":"NHE2WBE0760","Title":"MR.","Full_Name":"BIJENDRA SINGH","First_Name":"BIJENDRA","Middle_Name":null,"Last_Name":"SINGH","Date_Of_Birth_Or_Incorporation":null,"PAN_Status":null,"PAN_No":null,"Constitution":null,"Gender":null,"Premises_Name_No":null,"Road_Name":null,"Locality":null,"Landmark":null,"Pincode":null,"State":null,"District":null,"Taluk":null,"Postoffice":null,"Town_City_Village":null,"Alternate_No":null,"Landline_No":null,"Email_ID":null,"Manufacturer_Name":"MAHINDRA &amp; MAHINDRA LTD","Asset_Details":"MAHINDRA TRACTOR 605 ARJUN NOVO-57HP-4WD-RCPTO-TR605MBSRIFR4WD","Entity_Type":"CUSTOMER","Entity_Type_ID":"1","NPA_IND":"N","Status":"L","Loss_Booked":null,"Baddebt_Woff_Amt":null,"Max_Age_Prvmon":"0","Age":"0","Constitution_Code":"1","Gender_Code":null,"State_Code":null,"District_Code":null,"Taluka_Code":null,"Village_Code":null,"Manufacture_Code":null,"Dealer_Code":"17760","Asset_Cd":"67490","Status_Description":"Live As on Date","OD":"0","Contract_Type_Code":"5","Contract_Type_Desc":"TOP UP","Bus_Vertical":"BFE","Bus_Vertical_Name":null,"Customer_Type":"1","Customer_Type_Desc":null,"Branch_Code":"AGH","Sector":"BFE","ID_Proof":null,"ID_Proof_No":null,"Address_Proof":null,"Address_Proof_No":null,"Mfg_Year":"2017","ID_Proof_Code":null,"Address_Proof_Code":null,"Top_Up_Flag":"Y","Top_Up_Eligible":"YES","Top_Up_Remarks":"TRUE","Closure_Value":"8547","Run_Date":"07/10/2024"}]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            response =  EligibilityCheckIntegrationHandler.getEligibilityCheck(currentOpportunity[0].Id);
            Test.stopTest();
        } 
        System.assertNotEquals(null,response); 
        //System.assertEquals('TRUE',response.CustomerDetails[0].Top_Up_Remarks, 'Top Up flag should be True'); 
    }

    @isTest
    public static void eligibilityCheckNegitiveTest(){
        IntegrationUtility.ResponseWrapper response;
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
        
        List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response =  '{"moreInformation":"INVALID CONTRACT NUMBER","ResponseMessage":"Not Eligible For TopUp","ResponseStatus":"Failure"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            response =  EligibilityCheckIntegrationHandler.getEligibilityCheck(currentOpportunity[0].Id);
            Test.stopTest();
        }
        System.assertNotEquals(null,response);
        //System.assertEquals('INVALID CONTRACT NUMBER',response.moreInformation, 'Top Up Remark should be Invalid'); 
    } 
    
}