/**
* @description       : Testclass for FCURecallApprovalProcess
* @author            : Mukund Mundada
* @createdDate       : 14-12-2023
**/
@isTest
public class FCURecallApprovalProcessTest {
    /**
* @description : Setup method
*/ 
    @testSetup
    public static void testSetup(){
       
        List<Opportunity> loanApplication = TestDataFactory.createFCULoanApplication(1);
        loanApplication[0].FCU_Vendor__c=UserInfo.getUserId();
        loanApplication[0].FCU_Sampler__c=UserInfo.getUserId();
        //loanApplication[0].FCU_Manager__c=UserInfo.getUserId();
        loanApplication[0].Credit_Approver__c=UserInfo.getUserId();
        loanApplication[0].FCU_Approver__c=UserInfo.getUserId();
        loanApplication[0].FCU_Status__c='FCU Sampled';
        loanApplication[0].FCU_Sampled_Status__c='Refer to Credit';
        insert loanApplication;
        
        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        req.setComments('Submitting for approval');
        req.setObjectId(loanApplication[0].Id);
        req.setProcessDefinitionNameOrId('FCU_Approval');
        req.setSkipEntryCriteria(true);
        
        Approval.ProcessResult result = Approval.process(req);
        List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
        
        List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
            SELECT AssigneeId FROM PermissionSetAssignment 
            WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions','All_Objects_Fields_Read_Access','FCU_OneApp_Permission') 
        ) and ( ID =:UserInfo.getUserId())];
        
        List<PermissionSet> permissionSets = [Select Id from PermissionSet where Name in ('All_Objects_Fields_Write_Access',
                                                                                          'Master_Data_Write_Permission',
                                                                                          'Admin_Permissions',
                                                                                          'Apex_Metadata_Permission_Set','FCU_OneApp_Permission')];
        
        
        
        for (User user : usersWithoutPermissionSets) {
            for(PermissionSet pSet: permissionSets){
                PermissionSetAssignment assignment = new PermissionSetAssignment();
                assignment.AssigneeId = user.Id;
                assignment.PermissionSetId = pSet.Id;
                permAssignList.add(assignment);
            }
        }
        Database.SaveResult[] srList = Database.insert(permAssignList, false);
        
    }
        /**
* @description : execute method
*/ 
    @isTest
    static void testFCURecallApprovalProcess() { 
        Opportunity opp=[SELECT id FROM Opportunity LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        list<string> recordIdList=new List<string>();
        recordIdList.add(opp.Id);
        Test.startTest(); 
        System.runAs(testUser) {
            FCURecallApprovalProcess.recallTheRecord(recordIdList);
        }
        Test.stopTest();
        List<ProcessInstance> workItems = [SELECT Id, Status 
                                           FROM ProcessInstance 
                                           WHERE TargetObjectId = :opp.Id];
        for (ProcessInstance workItem : workItems) {
            System.assertEquals('Removed', workItem.Status, 'Work item was not recalled.');
        }
    }
    
}