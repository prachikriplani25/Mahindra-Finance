/**
* @author Apoorva Agrawal
* @date 15/06/2023
* @description Test class for UndertakinCumDeclarationFormController
*/
@isTest
public class UndertakinCumDeclarationControllerTest {
    
    /**
* @description Test setup for test methods
* @author Apoorva Agrawal | 06-15-2023 
**/
    @testSetup
    public static void testSetup(){
        // Create test data
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        
        
        
    }
    
    /**
* @description Test data check for Applicant
* @author Apoorva Agrawal | 06-15-2023 
**/
    @isTest
    static void testGetWrapperDataApplicant() {
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        Applicant__c objApplicant = [Select Id,Age__c,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where Loan__c =:objOpportunity.Id ];
        objApplicant.Name_as_per_POI__c = 'Test';
        objApplicant.Name_as_per_POA__c = 'Test';
        objApplicant.POI_Type__c = 'Aadhar_No';
        update objApplicant;
        
        // Set the parameters
        ApexPages.currentPage().getParameters().put('applicantId', objApplicant.Id); // Changed UDBTEY 2860
        
        // Instantiate the controller
        UndertakinCumDeclarationFormController controller = new UndertakinCumDeclarationFormController();
        
        // Call the method to be tested
        Test.startTest();
        controller.getWrapperData();
        Test.stopTest();
        
        // Verify the results
        UndertakinCumDeclarationFormController.UndertakinCumDeclarationWrapper wrapper = controller.undertakinCumDetails;
        System.assertEquals('Nikhil Kumar Dwivedi', wrapper.applicantName);
        
    }
     @isTest
    static void testGetWrapperDataApplicantPOA() {
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        Applicant__c objApplicant = [Select Id,Age__c,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where Loan__c =:objOpportunity.Id ];
        objApplicant.Name_as_per_POI__c = 'Test';
        objApplicant.Name_as_per_POA__c = 'Test';
        objApplicant.POA_Type__c = 'Aadhar_No';
        update objApplicant;
        
        // Set the parameters
        ApexPages.currentPage().getParameters().put('applicantId', objApplicant.Id); // Changed UDBTEY 2860
        
        // Instantiate the controller
        UndertakinCumDeclarationFormController controller = new UndertakinCumDeclarationFormController();
        
        // Call the method to be tested
        Test.startTest();
        controller.getWrapperData();
        Test.stopTest();
        
        // Verify the results
        UndertakinCumDeclarationFormController.UndertakinCumDeclarationWrapper wrapper = controller.undertakinCumDetails;
        System.assertEquals('Nikhil Kumar Dwivedi', wrapper.applicantName);
        
    }
     @isTest
    static void testGetWrapperDataApplicantPOAPOI() {
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        Applicant__c objApplicant = [Select Id,Age__c,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where Loan__c =:objOpportunity.Id ];
        objApplicant.Name_as_per_POI__c = 'Test';
        objApplicant.Name_as_per_POA__c = 'Test';
        objApplicant.POA_Type__c = 'Voter_Id';
        objApplicant.POI_Type__c = 'Voter_Id';
        update objApplicant;
        
        // Set the parameters
        ApexPages.currentPage().getParameters().put('applicantId', objApplicant.Id); // Changed UDBTEY 2860
        
        // Instantiate the controller
        UndertakinCumDeclarationFormController controller = new UndertakinCumDeclarationFormController();
        
        // Call the method to be tested
        Test.startTest();
        controller.getWrapperData();
        Test.stopTest();
        
        // Verify the results
        UndertakinCumDeclarationFormController.UndertakinCumDeclarationWrapper wrapper = controller.undertakinCumDetails;
        System.assertEquals('Nikhil Kumar Dwivedi', wrapper.applicantName);
        
    }
      @isTest
    static void testGetWrapperDataApplicantFather() {
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        Applicant__c objApplicant = [Select Id,Age__c,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where Loan__c =:objOpportunity.Id ];
        objApplicant.Father_Name__c = 'Father';
       
        update objApplicant;
        
        // Set the parameters
        ApexPages.currentPage().getParameters().put('applicantId', objApplicant.Id); // Changed UDBTEY 2860
        
        // Instantiate the controller
        UndertakinCumDeclarationFormController controller = new UndertakinCumDeclarationFormController();
        
        // Call the method to be tested
        Test.startTest();
        controller.getWrapperData();
        Test.stopTest();
        
        // Verify the results
        UndertakinCumDeclarationFormController.UndertakinCumDeclarationWrapper wrapper = controller.undertakinCumDetails;
        System.assertEquals('Nikhil Kumar Dwivedi', wrapper.applicantName);
        
    }
     @isTest
    static void testGetWrapperDataApplicantSpouse() {
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        Applicant__c objApplicant = [Select Id,Age__c,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where Loan__c =:objOpportunity.Id ];
        objApplicant.Spouse_Name__c = 'Spouse';
       
        update objApplicant;
        
        // Set the parameters
        ApexPages.currentPage().getParameters().put('applicantId', objApplicant.Id); // Changed UDBTEY 2860
        
        // Instantiate the controller
        UndertakinCumDeclarationFormController controller = new UndertakinCumDeclarationFormController();
        
        // Call the method to be tested
        Test.startTest();
        controller.getWrapperData();
        Test.stopTest();
        
        // Verify the results
        UndertakinCumDeclarationFormController.UndertakinCumDeclarationWrapper wrapper = controller.undertakinCumDetails;
        System.assertEquals('Nikhil Kumar Dwivedi', wrapper.applicantName);
        
    }
      @isTest
    static void testGetWrapperDataApplicantFatherSpouse() {
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        Applicant__c objApplicant = [Select Id,Age__c,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where Loan__c =:objOpportunity.Id ];
        objApplicant.Spouse_Name__c = 'Spouse';
        objApplicant.Father_Name__c = 'Father';
        update objApplicant;
        
        // Set the parameters
        ApexPages.currentPage().getParameters().put('applicantId', objApplicant.Id); // Changed UDBTEY 2860
        
        // Instantiate the controller
        UndertakinCumDeclarationFormController controller = new UndertakinCumDeclarationFormController();
        
        // Call the method to be tested
        Test.startTest();
        controller.getWrapperData();
        Test.stopTest();
        
        // Verify the results
        UndertakinCumDeclarationFormController.UndertakinCumDeclarationWrapper wrapper = controller.undertakinCumDetails;
        System.assertEquals('Nikhil Kumar Dwivedi', wrapper.applicantName);
        
    }

    /**
    * @description Method to test if no applicant is present with passed id an exception is thrown
    * @author Rohit Goel | 20-09-2023 
    **/
    @isTest
    static void testNoApplicant() {
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        Applicant__c objApplicant = [Select Id,Age__c,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where Loan__c =:objOpportunity.Id ];
        DELETE [SELECT Id from Address__c];
        
        // Set the parameters
        ApexPages.currentPage().getParameters().put('applicantId', objApplicant.Id); // Changed UDBTEY 2860
        DELETE objApplicant;
        
        // Instantiate the controller
        UndertakinCumDeclarationFormController controller = new UndertakinCumDeclarationFormController();
        
        // Call the method to be tested
        Test.startTest();
        try{
            controller.getWrapperData();
        }
        catch(GenericException ex){
            System.assertEquals(ex.errorCode,'ER0022','Matched');
        }
        
        Test.stopTest();
    }

    /**
    * @description Method to test if no address is present an exception is thrown
    * @author Rohit Goel | 20-09-2023 
    **/
    @isTest
    static void testNoAddress() {
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
        Applicant__c objApplicant = [Select Id,Age__c,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where Loan__c =:objOpportunity.Id ];
        DELETE [SELECT Id from Address__c];
        
        // Set the parameters
        ApexPages.currentPage().getParameters().put('applicantId', objApplicant.Id); // Changed UDBTEY 2860
        
        
        // Instantiate the controller
        UndertakinCumDeclarationFormController controller = new UndertakinCumDeclarationFormController();
        
        // Call the method to be tested
        Test.startTest();
        try{
            controller.getWrapperData();
        }
        catch(GenericException ex){
            System.assertEquals(ex.errorCode,'Address record not found','Matched');
        }
        
        Test.stopTest();
    }
}