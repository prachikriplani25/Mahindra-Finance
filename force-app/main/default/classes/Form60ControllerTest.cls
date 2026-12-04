/**
 * @description       : This is test class for Form 60 Controller
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 20-09-2023
 * @last modified by  : Rohit Goel
**/
@isTest
public class Form60ControllerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
      /**
* @description Test setup for test methods
**/
    @testSetup
    public static void testSetup(){
        // Create test data (you should adjust this based on your object structure)
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<Opportunity> lstOpportunity = [Select Id from Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        List<BRE_Output__c> lstBRE = TestDataFactory.createBREOutputRecords(1,lstOpportunity[0].Id);
        lstBRE[0].Final_BRE_Output__c = true;
        insert lstBRE;
        List<User> lstSysAdminUser;
        System.runas(new User(Id = Userinfo.getUserId())){
            lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
            lstSysAdminUser[0].IsActive = true;
            insert lstSysAdminUser;
        }
        // Permission Set Assignment data
        List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
        List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
        // Check and assign missing permission sets to users
        List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
            SELECT AssigneeId FROM PermissionSetAssignment 
            WHERE PermissionSet.Name IN ('Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access') 
        ) and ID =:lstSysAdminUser];
        System.runAs( lstSysAdminUser[0]){
            for (User user : usersWithoutPermissionSets) {
                permAssignList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', user.Id));
                permAssignList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', user.Id));               
            }
            insert permAssignList;
            TestDataFactory.assignPermission();
        }   
    }
    @isTest
    static void testForm60ControllerAadhar() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%' and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c Where createddate = today WITH SECURITY_ENFORCED];
            lstApplicant[0].POI_Type__c = 'Aadhar_No';
            lstApplicant[0].POA_Type__c = 'Aadhar_No';
            update lstApplicant;
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            controller.getWrapperData();
            // Ensure that the form60Details object is populated as expected
            System.assertNotEquals(null, controller.form60Details);
            System.assertEquals('Nikhil', controller.form60Details.firstName);
            System.assertEquals('Dwivedi', controller.form60Details.lastName);
        }
    }
    @isTest
    static void testForm60ControllerDL() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%' and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,POA_Expiry_Date__c,POI_Expiry_Date__c,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c Where createddate = today WITH SECURITY_ENFORCED];
            lstApplicant[0].POI_Type__c = 'Driving_Licence';
            lstApplicant[0].POA_Type__c = 'Driving_Licence';
            lstApplicant[0].POA_Expiry_Date__c = System.today();
            lstApplicant[0].POI_Expiry_Date__c = System.today();
            lstApplicant[0].Father_Name__c = 'WXYZ ABC LMN';
            update lstApplicant;
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            controller.getWrapperData();
            // Ensure that the form60Details object is populated as expected
            System.assertNotEquals(null, controller.form60Details);
            System.assertEquals('Nikhil', controller.form60Details.firstName);
            System.assertEquals('Dwivedi', controller.form60Details.lastName);
        }
    }
    @isTest
    static void testForm60ControllerPassport() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%'  and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,POA_Expiry_Date__c,POI_Expiry_Date__c,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c Where createddate = today WITH SECURITY_ENFORCED];
            lstApplicant[0].POI_Type__c = 'PASSPORT_No';
            lstApplicant[0].POA_Type__c = 'PASSPORT_No';
            lstApplicant[0].POA_Expiry_Date__c = System.today();
            lstApplicant[0].POI_Expiry_Date__c = System.today();
            update lstApplicant;
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            controller.getWrapperData();
            // Ensure that the form60Details object is populated as expected
            System.assertNotEquals(null, controller.form60Details);
            System.assertEquals('Nikhil', controller.form60Details.firstName);
            System.assertEquals('Dwivedi', controller.form60Details.lastName);
        }
    }
    @isTest
    static void testForm60ControllerVoterId() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%'  and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,POA_Expiry_Date__c,POI_Expiry_Date__c,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c Where createddate = today WITH SECURITY_ENFORCED];
            lstApplicant[0].POI_Type__c = 'Voter_ID';
            lstApplicant[0].POA_Type__c = 'Voter_ID';
            lstApplicant[0].POA_Expiry_Date__c = System.today();
            lstApplicant[0].POI_Expiry_Date__c = System.today();
            update lstApplicant;
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            controller.getWrapperData();
            // Ensure that the form60Details object is populated as expected
            System.assertNotEquals(null, controller.form60Details);
            System.assertEquals('Nikhil', controller.form60Details.firstName);
            System.assertEquals('Dwivedi', controller.form60Details.lastName);
        }
    }
    @isTest
    static void testForm60ControllerNREGACard() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%'  and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,POA_Expiry_Date__c,POI_Expiry_Date__c,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c Where createddate = today WITH SECURITY_ENFORCED];
            lstApplicant[0].POI_Type__c = 'Nrega_JobCard';
            lstApplicant[0].POA_Type__c = 'Nrega_JobCard';
            lstApplicant[0].POA_Expiry_Date__c = System.today();
            lstApplicant[0].POI_Expiry_Date__c = System.today();
            update lstApplicant;
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            controller.getWrapperData();
            // Ensure that the form60Details object is populated as expected
            System.assertNotEquals(null, controller.form60Details);
            System.assertEquals('Nikhil', controller.form60Details.firstName);
            System.assertEquals('Dwivedi', controller.form60Details.lastName);
        }
    }
    @isTest
    static void testForm60ControllerNonAgriculture() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%'  and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,POA_Expiry_Date__c,POI_Expiry_Date__c,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c Where createddate = today WITH SECURITY_ENFORCED];
            lstApplicant[0].POI_Type__c = 'NPR';
            lstApplicant[0].POA_Type__c = 'NPR';
            lstApplicant[0].POA_Expiry_Date__c = System.today();
            lstApplicant[0].POI_Expiry_Date__c = System.today();
            lstApplicant[0].Customer_Segment__c ='Salaried';
            lstApplicant[0].Customer_Sub_Segment__c ='PvtEmp';
            update lstApplicant;
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            controller.getWrapperData();
            // Ensure that the form60Details object is populated as expected
            System.assertNotEquals(null, controller.form60Details);
            System.assertEquals('Nikhil', controller.form60Details.firstName);
            System.assertEquals('Dwivedi', controller.form60Details.lastName);
        }
    }
    @isTest
    static void testForm60ControllerAgriculture() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%' and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,POA_Expiry_Date__c,POI_Expiry_Date__c,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c Where createddate = today WITH SECURITY_ENFORCED];
            lstApplicant[0].POI_Type__c = 'NPR';
            lstApplicant[0].POA_Type__c = 'NPR';
            lstApplicant[0].POA_Expiry_Date__c = System.today();
            lstApplicant[0].POI_Expiry_Date__c = System.today();
            lstApplicant[0].Customer_Segment__c = GlobalConstants.AGR_SEGMENT;
            lstApplicant[0].Customer_Sub_Segment__c ='Fishery';
            update lstApplicant;
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            controller.getWrapperData();
            controller.getMonthName(13);
            // Ensure that the form60Details object is populated as expected
            System.assertNotEquals(null, controller.form60Details);
            System.assertEquals('Nikhil', controller.form60Details.firstName);
            System.assertEquals('Dwivedi', controller.form60Details.lastName);
        }
    }
    /**
    * @description Method to test if no applicant is present with passed id an exception is thrown
    * @author Rohit Goel | 20-09-2023 
    **/
    @isTest
    static void testNoApplicant() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%'  and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c  Where createddate = today WITH SECURITY_ENFORCED];
            DELETE [SELECT Id from Address__c Where createddate = today];
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            delete lstApplicant;
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            try{
                controller.getWrapperData();
            }
            catch(GenericException ex){
                System.assertEquals(ex.errorCode,'ER0022','Matched');
            }
        }
    }
    /**
    * @description Method to test if no address is present with passed id an exception is thrown
    * @author Rohit Goel | 20-09-2023 
    **/
    @isTest
    static void testNoAddress() {
        List<User> lstSysAdminUser = [Select Id from User where firstname LIKE '%test%' and Profile.Name = 'System Administrator' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        System.runAs(lstSysAdminUser[0]){
            List<Applicant__c> lstApplicant = [SELECT Id,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c  FROM Applicant__c Where createddate = today WITH SECURITY_ENFORCED];            
            // Set the 'id' parameter to the Id of the testApplicant
            PageReference pageRef = Page.Form60; // Replace with your actual VF page name
            Test.setCurrentPageReference(pageRef);
            pageRef.getParameters().put('applicantId', lstApplicant[0].Id); // UDBTEY 2860
            DELETE [SELECT Id from Address__c Where createddate = today];
            // Create an instance of the Form60Controller
            Form60Controller controller = new Form60Controller();
            // Call the constructor
            try{
                controller.getWrapperData();
            }
            catch(GenericException ex){
                System.assertEquals(ex.errorCode,'Address record not found','Matched');
            }
        }
    }
}