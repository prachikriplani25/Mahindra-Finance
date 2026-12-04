@Istest
public class ChequeDetailsScreenControllerTest {
    /*******************************************************************************************************
	* @description Test Data Setup
	*/
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        System.runAs(testUser){
            TestDataFactory.assignPermission();
        }
    }
    
    @Istest
    public static void testGetCheques(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
       
        System.runAs(testUser){
            
            TestDataFactory.assignPermission();
             Opportunity loan = TestDataFactory.createLoanApplication(2)[1];
            insert loan;
            List<Applicant__c> lstApplicant = TestDataFactory.createLoanApplicant(2,loan.Id);
            insert lstApplicant;
            Document_Master__c master = TestDataFactory.createDocumentMasters(1)[0];
            master.Document_Name__c = 'Others';
            insert master;
            Document_Checklist__c document = TestDataFactory.createDocumentChecklist(1, lstApplicant[1].Id, master.Id)[0];
            document.Loan__c = loan.Id;
            document.DMS_Identifier__c = '1233'+System.now();
            insert document;
            Test.startTest();
            Document_Checklist__c cheque = new Document_Checklist__c(
                                                           Loan__c = loan.id,
                										   Document_Master__c = master.id,
                										   Cheque_Number__c = 362632754,
                                                           Cheque_Date__c = Date.today(),
                                                           Related_Document_Checklist__c = document.Id);
            List<Document_Checklist__c> newCheques = new List<Document_Checklist__c>();
            newCheques.add(cheque);
            ChequeDetailsScreenController.updatePDCCheques(newCheques);
            List<Document_Checklist__c> cheques = ChequeDetailsScreenController.getChildChecklists(document.Id);
            Test.stopTest();
            System.assert(cheques.size() > 0);
        }
    }
    
    @Istest
    public static void testGetInstallments(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            insert loan;
            Repayment_Detail__c detail = TestDataFactory.createRepaymentDetailRecords(1, loan.id)[0];
            insert detail;
            Repayment_Schedule__c schedule = TestDataFactory.createRepaymentScheduleRecords(1, detail.Id)[0];
            insert schedule;
            Test.startTest();
            List<Repayment_Schedule__c> result = ChequeDetailsScreenController.getInstallments(loan.id);
            Test.stopTest();
            System.assert(result.size() > 0);
        }
    }
    
    @Istest
    public static void testException1(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
       
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            
            List<Applicant__c> lstApplicant = TestDataFactory.createLoanApplicant(1,null);
            insert lstApplicant;
            Document_Master__c master = TestDataFactory.createDocumentMasters(1)[0];
            insert master;
            Document_Checklist__c document = TestDataFactory.createDocumentChecklist(1, lstApplicant[0].Id, master.Id)[0];
            document.DMS_Identifier__c = '567'+ System.now();
            document.Loan__c = lstApplicant[0].Loan__c;
            insert document;
            Document_Checklist__c cheque = new Document_Checklist__c(Loan__c = lstApplicant[0].Loan__c,
                                                                        Cheque_Number__c = 362632754,
                                                                        Cheque_Date__c = Date.today(),
                                                                        Related_Document_Checklist__c = document.Id);
            List<Document_Checklist__c> newCheques = new List<Document_Checklist__c>();
            Test.startTest();
            try{
            newCheques.add(cheque);
            ChequeDetailsScreenController.updatePDCCheques(newCheques);
            }catch(Exception e){
                System.assertEquals(e.getMessage(),'Script-thrown exception');
            }
            Test.stopTest();
        }
    }

}