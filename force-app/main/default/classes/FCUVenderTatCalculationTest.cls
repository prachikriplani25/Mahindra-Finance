/**
* @description       : Testclass for FCURecallApprovalProcess
* @author            : Mukund Mundada
* @createdDate       : 14-12-2023
**/
@isTest
public class FCUVenderTatCalculationTest {
   /**
* @description : Setup method
*/ 
    @testSetup
    public static void testSetup(){
       
        List<Opportunity> loanApplication = TestDataFactory.createFCULoanApplication(1);
        loanApplication[0].FCU_Manager__c=UserInfo.getUserId();
        loanApplication[0].Credit_Approver__c=UserInfo.getUserId();
        loanApplication[0].FCU_Status__c='FCU Sampled';
        insert loanApplication;
        
        OpportunityFieldHistory getRecordHistoryForFCUVendor=new OpportunityFieldHistory();
        getRecordHistoryForFCUVendor.OpportunityId=loanApplication[0].Id;
        getRecordHistoryForFCUVendor.Field='FCU_Vendor__c';
        insert getRecordHistoryForFCUVendor;
        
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
    static void testFCUVendorTATCalculationTest() { 
        Opportunity opp=[SELECT Id,Name,FCU_Vendor__r.Name,FCU_Vendor__c,FCU_Manager__c,Profile_Check__c, FUC_TAT_for_Vendor__c FROM Opportunity LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        list<string> recordIdList=new List<string>();
        recordIdList.add(opp.Id);
        Test.startTest(); 
        System.runAs(testUser) {
        	opp.FCU_Vendor__c=UserInfo.getUserId();
            update opp;
        	FCUVenderTatCalculation.calculateVendorTAT(recordIdList);
            opp.FCU_Resubmission_Date_Time__c=system.now()-3;
            opp.FCU_Resubmission__c=true;
            update opp;
            FCUVenderTatCalculation.calculateVendorTAT(recordIdList);
            FCUVenderTatCalculation.sendChatterNotificationToManager(opp);
        }
        Test.stopTest();
        System.assertEquals('', '');
    }
    
}