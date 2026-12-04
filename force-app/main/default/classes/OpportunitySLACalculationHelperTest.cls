/**
** @author        Sayalee
** @date          07/07/2023
** @description   Test class for OpportunitySLACalculationHelper 
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               		Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul          				27/07/2023      UDBTEY-1999      Initial Version
**/
@isTest
public class OpportunitySLACalculationHelperTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

    /**
    * @description Test data setup
    **/
    @TestSetup
    public static void testSetup()
    {
        List<Branch__c> lstBranch = TestDataFactory.createBranch(1);
        lstBranch[0].Branch_State__c ='Maharashtra';
        lstBranch[0].Branch_Code__c ='BAN';
        insert lstBranch;

        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        loans[0].Credit_Approver__c = Userinfo.getUserId();
        loans[0].StageName = 'Sanction';
        loans[0].Sub_Stage__c = 'Credit decision';
        loans[0].Branch__c = lstBranch[0].Id;
        loans[0].Application_Id__c = 'ApplicationId-12223423'; 
        insert loans;
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, loans[0].Id);
        Insert applicants;

        List<Approval__c> approvals = TestDataFactory.createApprovals(1, applicants[0].Id, loans[0].Id);
        approvals[0].Require_Approver_Action__c = true;
        approvals[0].Credit_Underwriting__c = false;
        Insert approvals;
        
        String escalationReccordTypeId = Schema.SObjectType.Approval_Matrix__c.getRecordTypeInfosByName().get('Escalation').getRecordTypeId();

        List<Approval_Matrix__c> approvalMatrixList = new List<Approval_Matrix__c>();

        approvalMatrixList.addAll(TestDataFactory.createApprovalMatrix(1, Userinfo.getUserId(), lstBranch[0].Id ,
                             'Credit Underwriting',  'L2' , 'BAU' , null,null));
        approvalMatrixList.addAll(TestDataFactory.createApprovalMatrix(1, Userinfo.getUserId(), lstBranch[0].Id ,
                             'Sales Underwriting',  'L2' , 'BAU' , null,null));  
                             
        Approval_Matrix__c escalationMatrix = new Approval_Matrix__c(
                        Approving_Authority_Level__c = 'L2',
                        User__c = Userinfo.getUserId(),
                        Branch__c = lstBranch[0].Id,
                        RecordTypeId= escalationReccordTypeId,
                        Escalation_Time_In_Minutes__c = 10,
                        Vertical_Sector__c= 'BAU',
                        Product__c = 'PV',
                        Number_of_Units__c =5
                        );
            approvalMatrixList.add(escalationMatrix);
       
        Insert approvalMatrixList;

    }
    /**
     * @description Method to testOpportunitySLACalculationHelper
     */

    @IsTest
    static void testOpportunitySLACalculationHelper() {
       
        List<Branch__c> lstBranch = [SELECT Id,Branch_State__c
                                     From Branch__c 
                                     WHERE Branch_Code__c = 'BAN0'
                                     LIMIT 1];
       OpportunitySLACalculationHelper.InputVariables inputVariable = new OpportunitySLACalculationHelper.InputVariables();
       inputVariable.branchId = lstBranch[0].Id;
       inputVariable.branchSate = lstBranch[0].Branch_State__c;
       inputVariable.slaInMinutes = 250;
       List<Datetime> escalationTime;
       Test.startTest();
       System.runAs(new User(ID = Userinfo.getUserId())){
        escalationTime =  OpportunitySLACalculationHelper.getSLADateTime(new List<OpportunitySLACalculationHelper.InputVariables>
                                                    {inputVariable});
       }
       Test.stopTest();
      System.assert(escalationTime!=null && !escalationTime.isEmpty(),'Result should not be blank');
    }
    /**
     * @description Method to testOpportunitySLACalculationHelper2
     */

    @IsTest
    static void testOpportunitySLACalculationHelper2() {
       
        List<Branch__c> lstBranch = [SELECT Id,Branch_State__c
                                     From Branch__c 
                                     WHERE Branch_Code__c = 'BAN0'
                                     LIMIT 1];
        lstBranch[0].Branch_State__c = 'AP';
        Update lstBranch;
       OpportunitySLACalculationHelper.InputVariables inputVariable = new OpportunitySLACalculationHelper.InputVariables();
       inputVariable.branchId = lstBranch[0].Id;
       inputVariable.branchSate = lstBranch[0].Branch_State__c;
       inputVariable.slaInMinutes = 250;
       List<Datetime> escalationTime;
       Test.startTest();
       System.runAs(new User(ID = Userinfo.getUserId())){
        escalationTime =  OpportunitySLACalculationHelper.getSLADateTime(new List<OpportunitySLACalculationHelper.InputVariables>
                                                    {inputVariable});
       }
       Test.stopTest();
      System.assert(escalationTime!=null && !escalationTime.isEmpty(),'Result should not be blank');
    }
    /**
     * @description Method to testUpdateApprovalAction
     */
    @IsTest
    static void testUpdateApprovalAction() {
        List<Opportunity> loans = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Test.startTest();
        System.runAs(new User(ID = Userinfo.getUserId())){
            OpportunitySLACalculationHelper.updateApprovalRecord(loans[0].Id);
        }

        Test.stopTest();
       List<Approval__c> approvals = [SELECT Id,Require_Approver_Action__c
                                      From Approval__c 
                                      WHERE Loan__c=:loans[0].Id LIMIT 1];
       System.assertEquals(false, approvals[0].Require_Approver_Action__c, 'should be updated to false');
    }
    
        /**
     * @description Method to testOpportunitySLACalculationHelper negative scenario
     */

    @IsTest
    static void testOpportunitySLACalculationHelperNegative() {
       
        List<Branch__c> lstBranch = [SELECT Id,Branch_State__c
                                     From Branch__c 
                                     WHERE Branch_Code__c = 'BAN0'
                                     LIMIT 1];
       OpportunitySLACalculationHelper.InputVariables inputVariable = new OpportunitySLACalculationHelper.InputVariables();
       //inputVariable.branchId = lstBranch[0].Id;
       //inputVariable.branchSate = lstBranch[0].Branch_State__c;
       //inputVariable.slaInMinutes = 250;
       List<Datetime> escalationTime;
       Test.startTest();
       System.runAs(new User(ID = Userinfo.getUserId())){
           try{
               escalationTime =  OpportunitySLACalculationHelper.getSLADateTime(new List<OpportunitySLACalculationHelper.InputVariables>
                                                    {inputVariable});
           }catch(Exception ex){
               System.debug('Message'+ ex.getMessage());
           }
        
       }
       Test.stopTest();
      //System.assert(escalationTime!=null && !escalationTime.isEmpty() && escalationTime[0] == null,'Result should be blank');
    }
    
}