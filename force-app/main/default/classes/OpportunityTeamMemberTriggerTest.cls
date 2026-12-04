/**
** @author        Abdul
** @date          22/09/2023
** @description   Test class for OpportunityTeamMemberTrigger 
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                    Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul                        22/09/2023      UDBTEY-2836      Initial Version
** Abdul                        22/11/2023      UDBTEY-4376      Updated the code to cover branch ops user logic
**/
@isTest
public class OpportunityTeamMemberTriggerTest {

    /**
    * @description Method for data setup 
    */
    @testSetup
    public static void testSetup(){
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        lstAddress[0].Address_Type__c ='Permanent';
        insert lstAddress;       
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, 
                                        Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c 
                                    FROM Opportunity LIMIT 1]; 
        objOpportunity.StageName = 'Post Sanction';
        objOpportunity.Sub_Stage__c = 'CPC Verification';
        update objOpportunity;        
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1,objOpportunity.Id);
        Insert applicants;
        
        List<Applicant_Financials__c> applicantFinancials = TestDataFactory.createApplicantFinancials(1,applicants[0].Id);
        Insert applicantFinancials;

        List<Case> caseList = new List<Case>();
        Case caseRec =new Case();
        caseRec.Loan_Application__c =objOpportunity.Id;
        caseRec.Subject = objOpportunity.Application_Id__c+' - TVR';
        caseRec.Status ='In Queue';
        caseRec.Type ='TVR';
        caseRec.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        caseList.add(caseRec);
        
        Insert caseList;
        
        // created test data satisfying the metadata conditions
        List<Document_Master__c> documentMasters= TestDataFactory.createDocumentMasters(1);
        documentMasters[0].Physical_Copy_Required__c ='Yes';
        Insert documentMasters;
        
        List<Document_Checklist__c> documentChecklist = TestDataFactory.createDocumentChecklist(1,applicants[0].Id,documentMasters[0].Id);
        documentChecklist[0].Deferred__c  = true;
        documentChecklist[0].Document_Name__c='Security Post Dated Cheque';
        documentChecklist[0].Loan__c = objOpportunity.Id;
        documentChecklist[0].Document_Master__c = documentMasters[0].Id;
        Insert documentChecklist; 
        
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterPennyDrop();
        insert intgMaster;
        
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Loan__c = objOpportunity.Id; 
        insert lstChecklist;
    }
    /**
    * @description To test after insert functionality
    */
    @IsTest
    public static void testTriggerAfterInsert()
    {
        CPC_Sharing_Configuration__mdt metadataRecord = new CPC_Sharing_Configuration__mdt();
        metadataRecord.Access_Level__c ='Edit';
        metadataRecord.Application_Relationship_Field_API_Name__c ='Loan__c';
        metadataRecord.Filter_Condition__c =null;
        metadataRecord.IsActive__c = true;
        metadataRecord.Object_API_Name__c = 'Integration_Checklist__c';
        metadataRecord.Team_Role__c ='CPC Executive';
        
        List<CPC_Sharing_Configuration__mdt> sharingMetadataList = new List<CPC_Sharing_Configuration__mdt>{metadataRecord};
            
        OpportunityTeamMemberTriggerHandler.cpcSharingConfiguration = sharingMetadataList;
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, 
                                        Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c 
                                    FROM Opportunity LIMIT 1]; 

        List<User> cpcUsers = TestDataFactory.createTestUsers('CPC User',1);
        UserRole objRole = [Select Id from UserRole where Name = 'CPC Executive'];
        cpcUsers[0].UserRoleId = objRole.Id;
        insert cpcUsers;
        PermissionSetAssignment testAssignment = TestDataFactory.assignPermissionSet('CPC_Permissions',cpcUsers[0].Id); 
        insert testAssignment;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            List<case> caseRecordList = [SELECT Id,OwnerId From Case Where Loan_Application__c=:objOpportunity.Id];
            for(case caserec : caseRecordList){
                	 caserec.OwnerId = cpcUsers[0].Id;
            }
           
            update caseRecordList;
            List<OpportunityTeamMember> opprtTeamMemberlist = [SELECT Id From OpportunityTeamMember
                                                            WHERE UserId=:cpcUsers[0].Id];

            List<Integration_Checklist__share> intgShareList = [SELECT Id From Integration_Checklist__share
                                                            WHERE UserOrGroupId=:caseRecordList[0].OwnerId];
            Test.stopTest();
            System.assert(opprtTeamMemberlist.size() > 0 ,'Result should not be blank');
            System.assert(intgShareList.size() > 0 ,'Result should not be blank');
        }
    }
    /**
    * @description To test after delete functionality
    */
    
     @IsTest
    public static void testWithMoreOpportunityTeamMember()
    {
        CPC_Sharing_Configuration__mdt metadataRecord = new CPC_Sharing_Configuration__mdt();
        metadataRecord.Access_Level__c ='Edit';
        metadataRecord.Application_Relationship_Field_API_Name__c ='Loan__c';
        metadataRecord.Filter_Condition__c =null;
        metadataRecord.IsActive__c = true;
        metadataRecord.Object_API_Name__c = 'Integration_Checklist__c';
        metadataRecord.Team_Role__c ='CPC Executive';
        
        List<CPC_Sharing_Configuration__mdt> sharingMetadataList = new List<CPC_Sharing_Configuration__mdt>{metadataRecord};
            
        OpportunityTeamMemberTriggerHandler.cpcSharingConfiguration = sharingMetadataList;
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, 
                                        Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c 
                                    FROM Opportunity LIMIT 1]; 

        List<User> cpcUsers = TestDataFactory.createTestUsers('CPC User',1);
        UserRole objRole = [Select Id from UserRole where Name = 'CPC Executive'];
        cpcUsers[0].UserRoleId = objRole.Id;
        insert cpcUsers;
        PermissionSetAssignment testAssignment = TestDataFactory.assignPermissionSet('CPC_Permissions',cpcUsers[0].Id); 
        insert testAssignment;

        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            
            case caseRecord = [SELECT Id,OwnerId From Case Where Loan_Application__c=:objOpportunity.Id LIMIT 1];
            caseRecord.OwnerId = cpcUsers[0].Id;
            update caseRecord;
            List<OpportunityTeamMember> opprtTeamMemberlist = [SELECT Id From OpportunityTeamMember
                                                            WHERE UserId=:caseRecord.OwnerId];
            Delete opprtTeamMemberlist;

           List<Integration_Checklist__share> intgShareList = [SELECT Id From Integration_Checklist__share
                                                            WHERE UserOrGroupId=:caseRecord.OwnerId];
            Test.stopTest();       
           System.assert(intgShareList.size() == 0 ,'Result should be blank');
        }
    }
    
        /**
    * @description To test withoutmetadata
    */
    
    @IsTest
    public static void testwithoutmetadata()
    {
        CPC_Sharing_Configuration__mdt metadataRecord = new CPC_Sharing_Configuration__mdt();
        metadataRecord.Access_Level__c ='Edit';
        metadataRecord.Application_Relationship_Field_API_Name__c ='Loan__c';
        metadataRecord.Filter_Condition__c =null;
        metadataRecord.IsActive__c = true;
        metadataRecord.Object_API_Name__c = 'Integration_Checklist__c';
        metadataRecord.Team_Role__c ='CPC Executive';
        
        List<CPC_Sharing_Configuration__mdt> sharingMetadataList = new List<CPC_Sharing_Configuration__mdt>{metadataRecord};
            
        OpportunityTeamMemberTriggerHandler.cpcSharingConfiguration = sharingMetadataList;
        
        
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, 
                                        Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c 
                                    FROM Opportunity LIMIT 1]; 

         List<User> cpcUsers = TestDataFactory.createTestUsers('CPC User',1);
        insert cpcUsers;
        PermissionSetAssignment testAssignment = TestDataFactory.assignPermissionSet('CPC_Permissions',cpcUsers[0].Id); 
        insert testAssignment;

        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            
            List<OpportunityTeamMember> opprtTeamMemberList = new List<OpportunityTeamMember>();
            OpportunityTeamMember opporTeamMember = new OpportunityTeamMember();
            opporTeamMember.OpportunityId = objOpportunity.Id;
            opporTeamMember.UserId = UserInfo.getUserId();
            opporTeamMember.OpportunityAccessLevel ='Read';
            opporTeamMember.TeamMemberRole='CPC Executive';
            opprtTeamMemberList.add(opporTeamMember);
            
            OpportunityTeamMember opporTeamMember2 = new OpportunityTeamMember();
            opporTeamMember2.OpportunityId = objOpportunity.Id;
            opporTeamMember2.UserId = cpcUsers[0].Id;
            opporTeamMember2.OpportunityAccessLevel ='Read';
            opporTeamMember2.TeamMemberRole='CPC Executive';
            opprtTeamMemberList.add(opporTeamMember2);
            
            Insert opprtTeamMemberList;
       

            List<Integration_Checklist__share> intgShareList = [SELECT Id From Integration_Checklist__share
                                                            WHERE UserOrGroupId=:cpcUsers[0].Id];
            Test.stopTest();       
           System.assert(intgShareList.size() > 0 ,'Result should be blank');
        }
    }
}