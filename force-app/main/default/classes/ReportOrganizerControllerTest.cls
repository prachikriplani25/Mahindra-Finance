/**
** @author        Sayalee Kulkarni
** @date          25/04/2024
** @description   This class is used to trigger the Combined PDF Generation API
** Test class     ReportOrganizerControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      25/04/2024     UDBTEY-4625      Initial Version
**
*/
@isTest
public class ReportOrganizerControllerTest {
    
    /*******************************************************************************************************
    * @description Test Data Setup
    * @author Sayalee
    * @param N/A
    * @param N/A
    */
    @testSetup
    public static void testSetup(){
        
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;
        
        System.runAs( lstSysAdminUser[0]){
            List<Applicant__c> applicantsList = new List<Applicant__c>();
            List<Opportunity> opportunityList = TestDataFactory.createLoanApplication(1);
            insert opportunityList;
            
            List<Applicant__c> applicantList = TestDataFactory.createLoanApplicant(1, opportunityList[0].Id);
            applicantsList.addAll(applicantList);  
            
            List<Applicant__c> applicantList2 = TestDataFactory.createLoanApplicant(1, opportunityList[0].Id);
            applicantList2[0].First_Name__c = 'Shivam';
            applicantList2[0].Last_Name__c = 'Sigh';
            applicantsList.addAll(applicantList2);
            
            insert applicantsList;
        }
        
        System.runAs( lstSysAdminUser[0] ){
            // Permission Set Assignment data
            List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
            List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
            // Check and assign missing permission sets to users
            List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
                SELECT AssigneeId FROM PermissionSetAssignment 
                WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions','All_Objects_Fields_Read_Access','FCU_OneApp_Permission') 
            ) and ( ID =:lstSysAdminUser[0].Id OR ID =:UserInfo.getUserId())];

            System.runAs( lstSysAdminUser[0]){
            UserRole testRole = new UserRole(
                Name = 'Test Role'
            );
            insert testRole;
        	lstSysAdminUser[0].UserRoleId = testRole.Id;
            lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
            update lstSysAdminUser[0];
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
        }
    }
    /*******************************************************************************************************
    * @description  To test the getApplicantDetails method in the main class  
    * @author Sayalee
    * @param N/A
    * @param N/A
    */
    @isTest
    public static void testGetWrapperData() {
        
        Opportunity currentOppty = [SELECT Id,Name FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        
        String applicantDetailString = ReportOrganizerController.getApplicantDetails(currentOppty.Id);
        
        Map<String,String> applicantDetailMap = (Map<String,String>)JSON.deserialize(applicantDetailString, Map<String,String>.class);
        System.debug('SVK '+applicantDetailMap.size());
        System.assert(applicantDetailMap.size() == 2, 'Map will have 2 entries for total 2 applicants');
        
    }
    
    /*******************************************************************************************************
    * @description  To test the getReportVisibility method in the main class  
    * @author Sayalee
    * @param N/A
    * @param N/A
    */
    @isTest
    public static void testgetReportVisibility() {
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];
         Opportunity currentOppty = [SELECT Id,Name FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Document_Master__c> docMaster = TestDataFactory.createDocumentMasters(1);
        docMaster[0].Document_Name__c = 'Bureau Report';
        insert docMaster;
        List<Applicant__c> appl = TestDataFactory.createLoanApplicant(1,currentOppty.Id);
        insert appl;
        List<Document_Checklist__c> docChecklist =  TestDataFactory.createDocumentChecklist(1,Appl[0].Id, docMaster[0].Id);
        docChecklist[0].Loan__c = currentOppty.Id;
        insert docChecklist;
        String strRecordId = String.valueOf(currentOppty.Id);
        System.runas(new User(id = UserInfo.getUserId())){
        ReportOrganizerController.getReportVisibility(currentOppty.Id);
        Id docId = ReportOrganizerController.getBureauReport(currentOppty.Id);
        System.assert(docId != null);
         }
    }

}