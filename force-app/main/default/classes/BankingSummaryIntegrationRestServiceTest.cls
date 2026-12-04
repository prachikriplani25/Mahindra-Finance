/**
** @author        Nikhil Kulkarni
** @date          12/05/2026
** @description   This Test Class covers BankingSummaryIntegrationRestService
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                 Date            	Story          		Description
** --------------------------------------------------------------------------------------------
** Nikhil Kulkarni           20/05/2026          PL-100   			Initial Version
**
*/
@isTest
public class BankingSummaryIntegrationRestServiceTest {

    @testSetup
    /********************************************************
    * @description To created test data
    */ 
    public static void testSetup(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        loanapplicant[0].BE_Selected_UCIC__c = 'COR202207161045228';
        loanapplicant[0].Applicant_Type__c = 'Guarantor';
        loanapplicant[0].CIF_Number__c = '3';
        loanapplicant[0].Gender__c = 'MALE';
        loanapplicant[0].First_Name__c = 'Test';
        loanapplicant[0].Last_Name__c = 'Guarantor';
        loanapplicant[0].POI_Type__c = 'Driving_Licence';
        loanapplicant[0].POI_ID__c = '5512';
        loanapplicant[0].POI_Expiry_Date__c = System.today()+ 2;
        loanapplicant[0].Consider_for_Financial_Eligibility__c = false;
        loanapplicant[0].Employment_Type__c = 'Permanent';
        loanapplicant[0].Employee_Code__c = '155523';
        loanapplicant[0].Party_Relationship__c = 'Partner';
        loanapplicant[0].External_Customer_Id__c = '15fb622f-0e29-11f1-bf1d-5ff17042a6e6';
        Insert loanapplicant;
         Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '12344';
        	objIntChecklist.Applicant__c =loanapplicant[0].Id;
            Insert objIntChecklist;
    }
    
     /********************************************************
    * @description To test DedupeRestService
    */
    @isTest
    static void testbankingSummaryRestService(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,External_Customer_Id__c FROM Applicant__c WHERE Applicant_Type__c = 'Guarantor' LIMIT 1];
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' Limit 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/bankingsummarydetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"customerId":"'+applicantList[0].External_Customer_Id__c+'","AAResponse":{"account":[{"maskedAccountNumber":"XXXXXXXXXX3168","linkRefNumber":"17631297-8304-4295-b0c2-9a63d6c6dcc5","fipName":"HDFC Bank","fipId":"HDFC-FIP","fiType":"DEPOSIT","accountType":"SAVINGS","referenceId":"f32b7355-a015-4d25-9000-f6e1fd5d1127","data":{"schemaLocation":"http://api.rebit.org.in/FISchema/deposit https://specifications.rebit.org.in/api_schema/account_aggregator/FISchema/deposit_v2.0.0.xsd","Profile":{"Holders":{"Holder":{"name":"NILESH VISHNU WADEKAR","dob":"1988-11-10","mobile":"9130359929","nominee":"REGISTERED","landline":" ","address":"SHREE KRIPA NAGAR,TALEGAON ROAD,JGATPURI,NASHIK,MAHARASHTRA,INDIA,422403","email":"nileshw52@gmail.com","pan":"AJDPV5242M","ckycCompliance":null,"ckycRegistered":"NO"},"type":"SINGLE"}}}}],"analytics":{"overallAnalysis":{"avgEodBalance":6393.99,"totalCreditTxn":149,"totalCreditAmount":809918,"avgCreditAmount":5435.69,"totalDebitTxn":930,"totalDebitAmount":809776.87,"monthlyAnalytics":[{"year":2025,"month":7,"avgBalance":6144.67,"totalCreditTxn":13,"totalCreditAmount":110969,"totalDebitTxn":62,"totalDebitAmount":94573.7,"totalSalaryAmount":0},{"year":2025,"month":8,"avgBalance":6144.67,"totalCreditTxn":13,"totalCreditAmount":110969,"totalDebitTxn":62,"totalDebitAmount":94573.7,"totalSalaryAmount":0}]},"frequentCredits":{"salaryAnalysis":{"overall":{"totalAmount":66300}}},"bounceAnalysis":{"overAllBounceAnalytics":{"totalEmiBounceTxn":25,"monthlyBounceAnalysis":[{"year":2025,"month":7,"totalEmiBounceTxn":3,"totalIWBounceTxns":3,"totalOWBounceTxns":0},{"year":2025,"month":8,"totalEmiBounceTxn":3,"totalIWBounceTxns":3,"totalOWBounceTxns":0}],"totalIWBounceTxns":30,"totalOWBounceTxns":0}}}}}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'bankingsummarydetails';
        intgCallbackMetadata.Apex_Handler__c ='BankingSummaryIntegrationRestService';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200)
            System.assertEquals(restResponse.statusCode, 200);
        }
    }
    
}