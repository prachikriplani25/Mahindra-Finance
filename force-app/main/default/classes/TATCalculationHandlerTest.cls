/**
* @description       : Testclass for TATCalculationHandler
* @author            : Kavithanbabu
* @createdDate       : 03/06/2025
**/
@isTest
public class TATCalculationHandlerTest {
    
    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    
    /**
    * @description : Setup method
    */ 
    @testSetup
    public static void testSetup(){
       	
        Id recordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('OneApp').getRecordTypeId();
        List<Opportunity> loanApplication = TestDataFactory.createFCULoanApplication(1);
        loanApplication[0].FCU_Status__c = 'FCU Sampled';
        loanApplication[0].RecordTypeId = recordTypeId;
        insert loanApplication;
        
        OpportunityFieldHistory getRecordHistoryForFCUVendor=new OpportunityFieldHistory();
        getRecordHistoryForFCUVendor.OpportunityId=loanApplication[0].Id;
        getRecordHistoryForFCUVendor.Field='FCU_Vendor__c';
        insert getRecordHistoryForFCUVendor;
        
        OpportunityFieldHistory getRecordHistoryForFCUSampler=new OpportunityFieldHistory();
        getRecordHistoryForFCUSampler.OpportunityId=loanApplication[0].Id;
        getRecordHistoryForFCUSampler.Field='FCU_Sampler__c';
        insert getRecordHistoryForFCUSampler;
    }

	@IsTest
    static void testTatCalculation() {
        Opportunity opp = [SELECT Id,Name, RecordTypeId, FCU_Status__c, FCU_Resubmission_Flag__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        BusinessHours samplerBH = [SELECT Id FROM BusinessHours WHERE Name = 'SamplerBusinessHours' WITH SYSTEM_MODE LIMIT 1];
        
        TATCalculationHandler.InputVariables inputVar = new TATCalculationHandler.InputVariables();
        inputVar.newOppStage = opp.FCU_Status__c;
        inputVar.oldOppRecord = opp;
        inputVar.startTime = Datetime.now().addMinutes(-30);
        inputVar.endTime = Datetime.now();
        inputVar.timeTakenBy = 'FCU Queue';
        
        Test.startTest();
        TATCalculationHandler.tatCalculation(new List<TATCalculationHandler.InputVariables>{inputVar});
        Test.stopTest();
        
        List<Loan_TAT__c> tatRecords = [SELECT Id, From__c, To__c, Time_Taken_By__c, Loan__c, From_Stage__c, To_Stage__c, Duration_In_Business_Minutes__c FROM Loan_TAT__c WHERE Loan__c = :opp.Id];
        System.assertEquals(1, tatRecords.size());
        System.assertEquals(inputVar.timeTakenBy, tatRecords[0].Time_Taken_By__c);
        System.assertEquals(opp.Id, tatRecords[0].Loan__c);
        System.assertEquals('Queue', tatRecords[0].From_Stage__c);
        System.assertEquals('Sampler Assignment', tatRecords[0].To_Stage__c);
        //System.assert(tatRecords[0].Duration_In_Business_Minutes__c > 0);
    }
    
	@IsTest
    static void testTatCalculationSampler() {
        Opportunity opp = [SELECT Id, Name, RecordTypeId, FCU_Status__c, FCU_Resubmission__c, FCU_Resubmission_Flag__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        BusinessHours samplerBH = [SELECT Id FROM BusinessHours WHERE Name = 'SamplerBusinessHours' WITH SYSTEM_MODE LIMIT 1];
        
        TATCalculationHandler.InputVariables inputVar = new TATCalculationHandler.InputVariables();
        inputVar.newOppStage = opp.FCU_Status__c;
        inputVar.oldOppRecord = opp;
        inputVar.startTime = Datetime.now().addMinutes(-30);
        inputVar.endTime = Datetime.now();
        inputVar.timeTakenBy = 'FCU Sampler';
        
        Test.startTest();
        TATCalculationHandler.tatCalculation(new List<TATCalculationHandler.InputVariables>{inputVar});
        Test.stopTest();
        
        List<Loan_TAT__c> tatRecords = [SELECT Id, From__c, To__c, Time_Taken_By__c, Loan__c, From_Stage__c, To_Stage__c, Duration_In_Business_Minutes__c FROM Loan_TAT__c WHERE Loan__c = :opp.Id];
        System.assertEquals(1, tatRecords.size());
        System.assertEquals(inputVar.timeTakenBy, tatRecords[0].Time_Taken_By__c);
        System.assertEquals(opp.Id, tatRecords[0].Loan__c);
    }
    
    @IsTest
    static void testTatCalculationVendor() {
        Opportunity opp = [SELECT Id, Name, RecordTypeId, FCU_Status__c, FCU_Resubmission__c, FCU_Resubmission_Flag__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        BusinessHours samplerBH = [SELECT Id FROM BusinessHours WHERE Name = 'SamplerBusinessHours' WITH SYSTEM_MODE LIMIT 1];
        
        TATCalculationHandler.InputVariables inputVar = new TATCalculationHandler.InputVariables();
        inputVar.newOppStage = opp.FCU_Status__c;
        inputVar.oldOppRecord = opp;
        inputVar.startTime = Datetime.now().addMinutes(-30);
        inputVar.endTime = Datetime.now();
        inputVar.timeTakenBy = 'FCU Vendor';
        
        Test.startTest();
        TATCalculationHandler.tatCalculation(new List<TATCalculationHandler.InputVariables>{inputVar});
        Test.stopTest();
        
        List<Loan_TAT__c> tatRecords = [SELECT Id, From__c, To__c, Time_Taken_By__c, Loan__c, From_Stage__c, To_Stage__c, Duration_In_Business_Minutes__c FROM Loan_TAT__c WHERE Loan__c = :opp.Id];
        System.assertEquals(1, tatRecords.size());
        System.assertEquals(inputVar.timeTakenBy, tatRecords[0].Time_Taken_By__c);
        System.assertEquals(opp.Id, tatRecords[0].Loan__c);
    }
}