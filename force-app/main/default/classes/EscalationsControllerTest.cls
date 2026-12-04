/**
** @author        Dattatray Tanpure
** @date          11/12/2023
** @description   Test class for Escalations Controller
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Dattatray Tanpure     11/12/2023     			      Initial Version
*/

@isTest
public class EscalationsControllerTest {

    @TestSetup
    public static void testSetup(){
       	System.runas(new User(Id = Userinfo.getUserId())){
            User u = new User(ID = Userinfo.getuserId(), SAP_Id__c = 'TestAdmin');
        	update u;
        }

        User_Branch__c abmUserBranch = new User_Branch__c();
        abmUserBranch.name = 'ABM User';
        abmUserBranch.SAP_ID__c = 'TestAdmin';
        abmUserBranch.User__c = Userinfo.getUserId();
        insert abmUserBranch;
        
        List<User_Branch__c> userBranchList = new List<User_Branch__c>();
        for(Integer i = 0; i < 4; i++){
            User_Branch__c businessExecutive = new User_Branch__c();
            businessExecutive.name = 'Business Executive'+i;
            businessExecutive.Role__c = 'Business Executive';
            businessExecutive.Work_Contract__c = 'ELMV'; 
            businessExecutive.SAP_ID__c = '000000'+i;
            businessExecutive.Manager__c = abmUserBranch.Id;
            userBranchList.add(businessExecutive);
        }
        insert userBranchList;
       
    }
     
    @IsTest
    static void testAgeingBucketDetails(){
        User_Branch__c businessExecutive = [select SAP_Id__c, Name from User_Branch__c where SAP_ID__c ='0000000'];
        String beSAP = businessExecutive.SAP_ID__c;
		String beName = businessExecutive.name;
        List<Document_Master__c> documenetMasterList = TestDataFactory.createDocumentMasters(1);
        insert documenetMasterList;
        Id docMasterId = documenetMasterList[0].Id; 
        
        List<Document_Checklist__c> listDocChecklist = TestDataFactory.createDocumentChecklist(4, null, docMasterId); //here we need to send onother opportunity having status =Completed with Deferred
        List<Integer> bucketInt = New List<Integer>{3, 5, 15, 30};
            
        List<Opportunity> loans = TestDataFactory.createLoanApplication(8);
        Integer loanIndex = 0;
        for(Integer i = 0; i < 4;i++){
            loans[loanIndex].BE_Code__c = beSAP; 
            loans[loanIndex].Physical_Document_Recieved_Age__c = bucketInt[i];
            loans[loanIndex].Branch_Ops_Verification_Status__c = null;
            loans[loanIndex].MMFSL_Executive_Name__c = beName;
            loanIndex++;  
        }
        
        for(Integer i = 0; i < 4;i++){
            loans[loanIndex].BE_Code__c = beSAP; 
            loans[loanIndex].Physical_Document_Recieved_Age__c = bucketInt[i];
            loans[loanIndex].Branch_Ops_Verification_Status__c = 'Completed with Deferred';
            loans[loanIndex].MMFSL_Executive_Name__c = beName;
            loanIndex++;
        }
        insert loans;
        Integer docIndex = 0;
        for(Integer i = 0; i < 4;i++){
            listDocChecklist[docIndex].Deferred_Document_Age__c = bucketInt[i];
            listDocChecklist[docIndex].Loan__c = loans[--loanIndex].Id;
            listDocChecklist[docIndex].DMS_Identifier__c = '4630863'+docIndex;
            docIndex++;
        }
        insert ListDocChecklist;
        Test.startTest();
        List<EscalationsController.DataWrapper> dataWrapperList = EscalationsController.ageingBucketDetails();
        EscalationsController.reportDetails();
        System.Assert(dataWrapperList.size() > 0, 'result should be greater than 0');
        Test.stopTest();
        
    }
    
    @IsTest
    static void testAgeingBucketDetailsNegativeFor3(){
        List<User_Branch__c> businessExecutiveList = [select SAP_Id__c, Name from User_Branch__c where SAP_ID__c in ('0000000','0000001')];
      
        List<Opportunity> loans = TestDataFactory.createLoanApplication(2);
        Integer loanIndex = 0;
        loans[loanIndex].BE_Code__c = businessExecutiveList[loanIndex].SAP_Id__c; 
        loans[loanIndex].Physical_Document_Recieved_Age__c = 3;
        loans[loanIndex].Branch_Ops_Verification_Status__c = null;
        loans[loanIndex].MMFSL_Executive_Name__c = businessExecutiveList[loanIndex].Name;
        
        loanIndex++;
        loans[loanIndex].BE_Code__c = businessExecutiveList[loanIndex].SAP_Id__c; 
        loans[loanIndex].Branch_Ops_Verification_Status__c = 'Completed with Deferred';
        loans[loanIndex].MMFSL_Executive_Name__c = businessExecutiveList[loanIndex].Name;
        
        insert loans;
        
        List<Document_Master__c> documenetMasterList = TestDataFactory.createDocumentMasters(1);
        insert documenetMasterList;
        Id docMasterId = documenetMasterList[0].Id; 
        List<Document_Checklist__c> listDocChecklist = TestDataFactory.createDocumentChecklist(1, null, docMasterId); //here we need to send onother opportunity having status =Completed with Deferred
        Integer docIndex = 0;
        listDocChecklist[docIndex].Deferred_Document_Age__c = 3;
        listDocChecklist[docIndex].Loan__c = loans[loanIndex].Id;
        listDocChecklist[docIndex].DMS_Identifier__c = '4630866';
        insert ListDocChecklist;
        
        Test.startTest();
        List<EscalationsController.DataWrapper> dataWrapperList = EscalationsController.ageingBucketDetails();
        EscalationsController.reportDetails();
        System.Assert(dataWrapperList.size() > 0, 'result should be greater than 0');
        Test.stopTest();
        
    }
   
    @IsTest
    static void testAgeingBucketDetailsNegativeFor5(){
        List<User_Branch__c> businessExecutiveList = [select SAP_Id__c, Name from User_Branch__c where SAP_ID__c in ('0000000','0000001')];
      
        List<Opportunity> loans = TestDataFactory.createLoanApplication(2);
        Integer loanIndex = 0;
        loans[loanIndex].BE_Code__c = businessExecutiveList[loanIndex].SAP_Id__c; 
        loans[loanIndex].Physical_Document_Recieved_Age__c = 5;
        loans[loanIndex].Branch_Ops_Verification_Status__c = null;
        loans[loanIndex].MMFSL_Executive_Name__c = businessExecutiveList[loanIndex].Name;
        
        loanIndex++;
        loans[loanIndex].BE_Code__c = businessExecutiveList[loanIndex].SAP_Id__c; 
        loans[loanIndex].Branch_Ops_Verification_Status__c = 'Completed with Deferred';
        loans[loanIndex].MMFSL_Executive_Name__c = businessExecutiveList[loanIndex].Name;
        
        insert loans;
        
        List<Document_Master__c> documenetMasterList = TestDataFactory.createDocumentMasters(1);
        insert documenetMasterList;
        Id docMasterId = documenetMasterList[0].Id; 
        List<Document_Checklist__c> listDocChecklist = TestDataFactory.createDocumentChecklist(1, null, docMasterId); //here we need to send onother opportunity having status =Completed with Deferred
        Integer docIndex = 0;
        listDocChecklist[docIndex].Deferred_Document_Age__c = 5;
        listDocChecklist[docIndex].Loan__c = loans[loanIndex].Id;
        listDocChecklist[docIndex].DMS_Identifier__c = '4630864';
        insert ListDocChecklist;
        
        Test.startTest();
        List<EscalationsController.DataWrapper> dataWrapperList = EscalationsController.ageingBucketDetails();
        EscalationsController.reportDetails();
        System.Assert(dataWrapperList.size() > 0, 'result should be greater than 0');
        Test.stopTest();
        
    }
    
    @IsTest
    static void testAgeingBucketDetailsNegativeFor15(){
        List<User_Branch__c> businessExecutiveList = [select SAP_Id__c, Name from User_Branch__c where SAP_ID__c in ('0000000','0000001')];
      
        List<Opportunity> loans = TestDataFactory.createLoanApplication(2);
        Integer loanIndex = 0;
        loans[loanIndex].BE_Code__c = businessExecutiveList[loanIndex].SAP_Id__c; 
        loans[loanIndex].Physical_Document_Recieved_Age__c = 15;
        loans[loanIndex].Branch_Ops_Verification_Status__c = null;
        loans[loanIndex].MMFSL_Executive_Name__c = businessExecutiveList[loanIndex].Name;
        
        loanIndex++;
        loans[loanIndex].BE_Code__c = businessExecutiveList[loanIndex].SAP_Id__c; 
        loans[loanIndex].Branch_Ops_Verification_Status__c = 'Completed with Deferred';
        loans[loanIndex].MMFSL_Executive_Name__c = businessExecutiveList[loanIndex].Name;
        
        insert loans;
        
        List<Document_Master__c> documenetMasterList = TestDataFactory.createDocumentMasters(1);
        insert documenetMasterList;
        Id docMasterId = documenetMasterList[0].Id; 
        List<Document_Checklist__c> listDocChecklist = TestDataFactory.createDocumentChecklist(1, null, docMasterId); //here we need to send onother opportunity having status =Completed with Deferred
        Integer docIndex = 0;
        listDocChecklist[docIndex].Deferred_Document_Age__c = 15;
        listDocChecklist[docIndex].Loan__c = loans[loanIndex].Id;
        listDocChecklist[docIndex].DMS_Identifier__c = '4630864';
        insert ListDocChecklist;
        
        Test.startTest();
        List<EscalationsController.DataWrapper> dataWrapperList = EscalationsController.ageingBucketDetails();
        EscalationsController.reportDetails();
        System.Assert(dataWrapperList.size() > 0, 'result should be greater than 0');
        Test.stopTest();
        
    }
    
    @IsTest
    static void testAgeingBucketDetailsNegativeFor30(){
        List<User_Branch__c> businessExecutiveList = [select SAP_Id__c, Name from User_Branch__c where SAP_ID__c in ('0000000','0000001')];
      
        List<Opportunity> loans = TestDataFactory.createLoanApplication(2);
        Integer loanIndex = 0;
        loans[loanIndex].BE_Code__c = businessExecutiveList[loanIndex].SAP_Id__c; 
        loans[loanIndex].Physical_Document_Recieved_Age__c = 30;
        loans[loanIndex].Branch_Ops_Verification_Status__c = null;
        loans[loanIndex].MMFSL_Executive_Name__c = businessExecutiveList[loanIndex].Name;
        
        loanIndex++;
        loans[loanIndex].BE_Code__c = businessExecutiveList[loanIndex].SAP_Id__c; 
        loans[loanIndex].Branch_Ops_Verification_Status__c = 'Completed with Deferred';
        loans[loanIndex].MMFSL_Executive_Name__c = businessExecutiveList[loanIndex].Name;
        
        insert loans;
        
        List<Document_Master__c> documenetMasterList = TestDataFactory.createDocumentMasters(1);
        insert documenetMasterList;
        Id docMasterId = documenetMasterList[0].Id; 
        List<Document_Checklist__c> listDocChecklist = TestDataFactory.createDocumentChecklist(1, null, docMasterId); //here we need to send onother opportunity having status =Completed with Deferred
        Integer docIndex = 0;
        listDocChecklist[docIndex].Deferred_Document_Age__c = 30;
        listDocChecklist[docIndex].Loan__c = loans[loanIndex].Id;
        listDocChecklist[docIndex].DMS_Identifier__c = '4630864';
        insert ListDocChecklist;
        
        Test.startTest();
        List<EscalationsController.DataWrapper> dataWrapperList = EscalationsController.ageingBucketDetails();
        EscalationsController.reportDetails();
        System.Assert(dataWrapperList.size() > 0, 'result should be greater than 0');
        Test.stopTest();
        
    }
    
    @IsTest
    static void testProcessException(){
        CalloutException e = new CalloutException();
        e.setMessage('This is a constructed exception!');
        EscalationsController.processException(e);
    }
}