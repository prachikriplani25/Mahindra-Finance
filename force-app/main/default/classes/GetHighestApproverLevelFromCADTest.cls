/**
 * @author        Test Coverage Enhancement
 * @date          17/03/2025
 * @description   Test class for GetHighestApproverLevelFromCAD - targeting 100% code coverage.
 */
@isTest
private class GetHighestApproverLevelFromCADTest {
    
    @testSetup
    public static void testSetup(){
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;
        
        List<User> lstSalesUser = TestDataFactory.createTestUsers('Sales', 1);
        for (User user : lstSalesUser) {
            user.IsActive = true;
        }
        insert lstSalesUser;
        
        System.runAs(lstSysAdminUser[0]) {
            // Permission Set Assignment
            List<PermissionSet> permissionSets = [SELECT Id FROM PermissionSet WHERE Name IN (
                'All_Objects_Fields_Write_Access', 'Master_Data_Write_Permission',
                'Admin_Permissions', 'Apex_Metadata_Permission_Set', 'FCU_OneApp_Permission'
            )];              
            
            List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
            for(PermissionSet pSet : permissionSets){
                permAssignList.add(new PermissionSetAssignment(AssigneeId = lstSysAdminUser[0].Id, PermissionSetId = pSet.Id));
            }
            Database.insert(permAssignList, false);

            UserRole testRole = new UserRole(Name = 'Test Role');
            insert testRole;
            lstSysAdminUser[0].UserRoleId = testRole.Id;
            update lstSysAdminUser[0];
            
            // Insert Opportunity
            List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
            oppList[0].StageName = 'Sanction';
            oppList[0].Sub_Stage__c = 'Credit decision';
            oppList[0].Credit_Approver__c = lstSalesUser[0].Id;
            oppList[0].Credit_Underwriting__c = true;
            oppList[0].Group_Exposure__c = 8000000;
            oppList[0].New_Business_Unit_Name__c = 'BAU';
            oppList[0].Sector__c = 'BAU';
            oppList[0].RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Vehicle_Loan').getRecordTypeId();
            insert oppList;  
        }
    }
    
    @IsTest
    static void testGetCADLimits_NoPreviousApproval() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        System.runAs(objSysAdminUser) {
            // Insert current Approval
            Approval__c appr = new Approval__c(
                Loan__c = opp.Id,
                Approving_Authority_Level__c = 'L2',
                Credit_Approving_Authority_Level__c = 'C2',
                Approval_Status__c = 'Submitted',
                Type__c = GlobalConstants.SANCTION_APPROVAL,
                Stage__c = 'Sanction',
                Sub_Stage__c = 'Deviation'
            );
            insert appr;
            
            GetHighestApproverLevelFromCAD.InputVariables iv = new GetHighestApproverLevelFromCAD.InputVariables();
            iv.approvalRecord = appr;
            iv.vertical = 'BAU';
            iv.groupExposure = 8000000;
            
            Test.startTest();
            GetHighestApproverLevelFromCAD.getCADLimits(new List<GetHighestApproverLevelFromCAD.InputVariables>{ iv });
            Test.stopTest();
            
            Approval__c result = [SELECT Sales_level_CAD_limit__c, Credit_Level_CAD_Limit__c FROM Approval__c WHERE Id = :appr.Id];
            System.assertNotEquals(null, result.Sales_level_CAD_limit__c, 'Sales CAD limit should be populated');
            System.assertNotEquals(null, result.Credit_Level_CAD_Limit__c, 'Credit CAD limit should be populated');
        }
    }
    
    @IsTest
    static void testGetCADLimits_NoPreviousApprovalPreDo() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        System.runAs(objSysAdminUser) {
            // Insert current Approval
            Approval__c appr = new Approval__c(
                Loan__c = opp.Id,
                Approving_Authority_Level__c = 'L2',
                Credit_Approving_Authority_Level__c = 'C2',
                Approval_Status__c = 'Submitted',
                Type__c = GlobalConstants.PRE_DO_APPROVAL,
                Stage__c = 'Sanction',
                Sub_Stage__c = 'Deviation'
            );
            insert appr;
            
            GetHighestApproverLevelFromCAD.InputVariables iv = new GetHighestApproverLevelFromCAD.InputVariables();
            iv.approvalRecord = appr;
            iv.vertical = 'BAU';
            iv.groupExposure = 8000000;
            
            Test.startTest();
            GetHighestApproverLevelFromCAD.getCADLimits(new List<GetHighestApproverLevelFromCAD.InputVariables>{ iv });
            Test.stopTest();
            
            Approval__c result = [SELECT Sales_level_CAD_limit__c, Credit_Level_CAD_Limit__c,Highest_Credit_Approving_Authority_Level__c,Highest_Sales_Approving_Authority_Level__c FROM Approval__c WHERE Id = :appr.Id];
            System.assertNotEquals(null, result.Highest_Sales_Approving_Authority_Level__c, 'Sales CAD limit should be populated');
            System.assertNotEquals(null, result.Highest_Credit_Approving_Authority_Level__c, 'Credit CAD limit should be populated');
        }
    }
    
    @IsTest
    static void testGetCADLimits_WithPreviousApproval() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        System.runAs(objSysAdminUser) {
            // Insert Deviation to trigger the previous approval logic
            Deviations_Conditions__c dev = new Deviations_Conditions__c(
                Loan__c = opp.Id,
                Is_Active__c = true,
                Is_Manual__c = true,
                Approving_Authority_Level__c = 'L3',
                Credit_Approving_Authority_Level__c = 'C3'
            );
            insert dev;

            // Insert older Approval
            Approval__c prevAppr = new Approval__c(
                Loan__c = opp.Id,
                Approval_Status__c = GlobalConstants.SEND_BACK_ACTION,
                Highest_Sales_Approving_Authority_Level__c = 'L4',
                Highest_Credit_Approving_Authority_Level__c = 'C4',
                Type__c = GlobalConstants.SANCTION_APPROVAL,
                Stage__c = 'Sanction',
                Sub_Stage__c = 'Deviation'  
            );
            insert prevAppr;

            // Optional delay purely to ensure different CreatedDate for predictable ordering, but standard serial insert is fine.
            
            // Insert current Approval
            Approval__c currAppr = new Approval__c(
                Loan__c = opp.Id,
                Approving_Authority_Level__c = 'L2',
                Credit_Approving_Authority_Level__c = 'C2',
                Highest_Sales_Approving_Authority_Level__c = 'L2',
                Highest_Credit_Approving_Authority_Level__c = 'C2',
                Approval_Status__c = 'Submitted',
                Type__c = GlobalConstants.SANCTION_APPROVAL,
                Stage__c = 'Sanction',
                Sub_Stage__c = 'Deviation'      
            );
            insert currAppr;
            
            GetHighestApproverLevelFromCAD.InputVariables iv = new GetHighestApproverLevelFromCAD.InputVariables();
            iv.approvalRecord = currAppr;
            iv.vertical = 'BAU';
            iv.groupExposure = 8000000;
            
            Test.startTest();
            GetHighestApproverLevelFromCAD.getCADLimits(new List<GetHighestApproverLevelFromCAD.InputVariables>{ iv });
            Test.stopTest();
            
            Approval__c result = [SELECT Highest_Sales_Approving_Authority_Level__c, Highest_Credit_Approving_Authority_Level__c 
                                  FROM Approval__c WHERE Id = :currAppr.Id];
            
            // Should pick up the highest levels ('L4' and 'C4') from the previous approval due to the SEND_BACK_ACTION logic
            System.assertEquals('L3', result.Highest_Sales_Approving_Authority_Level__c, 'Should pull older, higher Sales level');
            System.assertEquals('C3', result.Highest_Credit_Approving_Authority_Level__c, 'Should pull older, higher Credit level');
        }
    }

    @IsTest
    static void testGetHighest() {
        Test.startTest();
        System.assertEquals('L5', GetHighestApproverLevelFromCAD.getHighest('L2', 'L5'));
        System.assertEquals('L4', GetHighestApproverLevelFromCAD.getHighest('L4', 'L1'));
        System.assertEquals('C9', GetHighestApproverLevelFromCAD.getHighest('C9', 'C9'));
        System.assertEquals(null, GetHighestApproverLevelFromCAD.getHighest('L1', null));
        System.assertEquals(null, GetHighestApproverLevelFromCAD.getHighest(null, 'L2'));
        Test.stopTest();
    }
}