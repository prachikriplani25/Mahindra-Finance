/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : SherlockAPIHandlerTest
 * Author          : Ashwin
 * Created Date    : Oct 6, 2026
 * Last Modified By: Ashwin
 * Last Modified On: Oct 6, 2026
 * Description     : Test Class for SherlockAPIHandler 
 *  
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Oct 6, 2026  │ Ashwin   │ Initial version
 * TASK MT-18388 
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

@isTest
public class SherlockAPIHandlerTest {

    /**
    * @description To setup data
    */  
    @testSetup
    public static void testSetup(){
    	
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        testUser.timezonesidkey  = UserInfo.getTimeZone().getId();
        testUser.isActive = true;
        Insert as system testUser;
        
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        Insert as system permissionList;

        System.runAs (testUser) {
            
    	List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        insert as system loanApplication;
        
        Id recordTypeId = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('FCU_Applicant').getRecordTypeId();
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        loanapplicant[0].RecordTypeId = recordTypeId;
        Insert as system loanapplicant;
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAddress(1,loanapplicant[0].Id);
        Insert as system lstAddress;
       
        //List<Integration_Master__c> integMasterlist = TestDataFactory.createICLSherlockInternal(1);
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.FCU_SHERLOCK_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:Sherlock_Named_Credential/services/v2.1/internal';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c = 200;
        insert as system objIntMaster;
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Sherlock Printable Response';
        objDocMaster.Document_Category__c = 'Others Documents';
        objDocMaster.Document_Sub_Category__c='Others';
        objDocMaster.Active__c = true;
        Insert as system objDocMaster;
        }
       
    }

    /*
	* @description To test callsherlockAPI method - Failure Scenario
	*/    
    @isTest
    static void testcallsherlockAPI(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
         mockResponse.response = '{' +
                    '"HOUSEHOLD-CCIR-REPORT-FILE": {' +
                        '"CCIR-REPORTS": [' +
                            '{' +
                                '"CCIR-REPORT": {' +
                                    '"ALERTS": [' +
                                        '{' +
                                            '"ALERT-DESC": "NO RISK ALERTS FOUND"' +
                                        '}' +
                                    ']' +
                                '}' +
                            '},' +
                            '{' +
                                '"CCIR-REPORT": {' +
                                    '"ALERTS": [' +
                                        '{' +
                                            '"ALERT-DESC": "YES ",' +
                                            '"RULES": [' +
                                                '{' +
                                                    '"RULE-CATEGORY": "CREDIT_BUREAU_DEFAULTS",' + 
                                                    '"RULE-CODE": "STR_APPL_NE83",' +
                                                    '"RULE-DESCRIPTION": "APPLICANT IDENTIFIED AS A STRAIGHT ROLLER"' +
                                                '},' +
                                                '{' +
                                                    '"RULE-CATEGORY": "CREDIT_BUREAU_DEFAULTS",' +
                                                    '"RULE-CODE": "BORR_APPL_NE57",' +
                                                    '"RULE-DESCRIPTION": "APPLICANT WITH CONTINUOUS 3 MONTHS DEFAULT IN INITIAL 6 MONTHS"' +
                                                '}' +
                                            ']' +
                                        '}' +
                                    ']' +
                                '}' +
                            '}' +
                        '],' +
                        '"PRINTABLE-REPORT": {' +
                            '"TYPE": "JSON/HTML",' +
                            '"FILE-NAME": "MUTH260916CR386457663.html",' +
                            '"CONTENT": "Primary Applicant: ANIL SHEJALE, Household Member: AMIT BOSE, Total Members: 2 Members, Consolidated Balance: 0.00"' +
                        '}' +
                    '}' +
                '}';
                
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        SherlockAPIHandler obj = new SherlockAPIHandler(loanApplication[0].Id);
        List <Object> dataRes = obj.generateRequest(null);
        
        List<String> result = SherlockAPIHandler.callsherlockAPI(loanApplication);
        Test.stopTest();
        
        //System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCK_API].size() > 0);
    }
    
    /*
	* @description To test callsherlockAPI method - Failure Scenario - 500 error
	*/    
    @isTest
    static void testcallsherlockAPIFailure500(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
         mockResponse.response = '{' +
                    '"HOUSEHOLD-CCIR-REPORT-FILE": {' +
                        '"CCIR-REPORTS": [' +
                            '{' +
                                '"CCIR-REPORT": {' +
                                    '"ALERTS": [' +
                                        '{' +
                                            '"ALERT-DESC": "NO RISK ALERTS FOUND"' +
                                        '}' +
                                    ']' +
                                '}' +
                            '},' +
                            '{' +
                                '"CCIR-REPORT": {' +
                                    '"ALERTS": [' +
                                        '{' +
                                            '"ALERT-DESC": "YES ",' +
                                            '"RULES": [' +
                                                '{' +
                                                    '"RULE-CATEGORY": "CREDIT_BUREAU_DEFAULTS",' +
                                                    '"RULE-CODE": "STR_APPL_NE83",' +
                                                    '"RULE-DESCRIPTION": "APPLICANT IDENTIFIED AS A STRAIGHT ROLLER"' +
                                                '},' +
                                                '{' +
                                                    '"RULE-CATEGORY": "CREDIT_BUREAU_DEFAULTS",' +
                                                    '"RULE-CODE": "BORR_APPL_NE57",' +
                                                    '"RULE-DESCRIPTION": "APPLICANT WITH CONTINUOUS 3 MONTHS DEFAULT IN INITIAL 6 MONTHS"' +
                                                '}' +
                                            ']' +
                                        '}' +
                                    ']' +
                                '}' +
                            '}' +
                        '],' +
                        '"PRINTABLE-REPORT": {' +
                            '"TYPE": "JSON/HTML",' +
                            '"FILE-NAME": "MUTH260916CR386457663.html",' +
                            '"CONTENT": "Primary Applicant: ANIL SHEJALE, Household Member: AMIT BOSE, Total Members: 2 Members, Consolidated Balance: 0.00"' +
                        '}' +
                    '}' +
                '}';
                
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        List<String> result = SherlockAPIHandler.callsherlockAPI(loanApplication);
        Test.stopTest();
        
        //System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCK_API].size() > 0);
    }
    
    @isTest
static void testcallsherlockAPI2(){
    
    List<Opportunity> loanApplication = [Select Id From Opportunity];
    
    IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
    mockResponse.statusCode = 200;
    
    Map<String, Object> rule1 = new Map<String, Object>{
        'RULE-CATEGORY' => 'CREDIT_BUREAU_DEFAULTS',
        'RULE-CODE' => 'STR_APPL_NE83',
        'RULE-DESCRIPTION' => 'APPLICANT IDENTIFIED AS A STRAIGHT ROLLER'
    };
    Map<String, Object> rule2 = new Map<String, Object>{
        'RULE-CATEGORY' => 'CREDIT_BUREAU_DEFAULTS',
        'RULE-CODE' => 'BORR_APPL_NE57',
        'RULE-DESCRIPTION' => 'APPLICANT WITH CONTINUOUS 3 MONTHS DEFAULT IN INITIAL 6 MONTHS'
    };
    
    Map<String, Object> alert1 = new Map<String, Object>{
        'ALERT-DESC' => 'NO RISK ALERTS FOUND'
    };
    Map<String, Object> alert2 = new Map<String, Object>{
        'ALERT-DESC' => 'YES ',
        'RULES' => new List<Object>{rule1, rule2}
    };
    
    Map<String, Object> report1 = new Map<String, Object>{
        'CCIR-REPORT' => new Map<String, Object>{'ALERTS' => new List<Object>{alert1}}
    };
    Map<String, Object> report2 = new Map<String, Object>{
        'CCIR-REPORT' => new Map<String, Object>{'ALERTS' => new List<Object>{alert2}}
    };
    
    Map<String, Object> printableReport = new Map<String, Object>{
        'TYPE' => 'JSON/HTML',
        'FILE-NAME' => 'MUTH260916CR386457663.html',
        'CONTENT' => '<table width="100%" class="AccSummaryTab" cellpadding="4" style="margin-top: 10px; margin-bottom: 10px;"><thead><tr><th colspan="2" class="mainHeader">APPLICANT OVERVIEW</th></tr></thead><tbody><tr><td class="subHeader" width="50%"><strong>Primary Applicant</strong></td><td class="dataValue" width="50%">ANIL SHEJALE</td></tr><tr><td class="subHeader"><strong>Household Member</strong></td><td class="dataValue">AMIT BOSE</td></tr><tr><td class="subHeader"><strong>Total Members</strong></td><td class="dataValue">2 Members</td></tr><tr><td class="subHeader"><strong>Consolidated Balance</strong></td><td class="dataAmtValue" style="text-align: left; padding-left: 7px;">₹ 0.00</td></tr></tbody></table>'
    };
    
    Map<String, Object> householdFile = new Map<String, Object>{
        'CCIR-REPORTS' => new List<Object>{report1, report2},
        'PRINTABLE-REPORT' => printableReport
    };
    
    Map<String, Object> rootJsonMap = new Map<String, Object>{
        'HOUSEHOLD-CCIR-REPORT-FILE' => householdFile
    };
        
        mockResponse.response = JSON.serialize(rootJsonMap);
    
    Test.startTest();
    MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
    IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
    Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
    SherlockAPIHandler obj = new SherlockAPIHandler(loanApplication[0].Id);
    List <Object> dataRes = obj.generateRequest(null);
    
    List<String> result = SherlockAPIHandler.callsherlockAPI(loanApplication);
    Test.stopTest();
    
}
    
    @isTest
    static void testSherlocksAPIQueueable(){
        
        User userRec = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' AND username like 'test%' AND isActive = true LIMIT 1];
        
        Opportunity loanApplication = TestDataFactory.createLoanApplication(1)[0];
        
        loanApplication.Application_Id__c = 'APPLOS2022'; 
        loanApplication.Sherlock_Integration_Status__c ='Sherlock Issue API Error';
        loanApplication.FCU_Manager__c =userRec.Id;
        loanApplication.FCU_Sampler__c =userRec.Id;
        loanApplication.FCU_Vendor__c =userRec.Id;
        loanApplication.FCU_Sampled_Status_Captured_By__c =userRec.Id;
        loanApplication.Application_Number__c ='12123122';
        loanApplication.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByName().get('OneApp').getRecordTypeId(); 
        Insert as system loanApplication;
        

        List<Integration_Master__c> integMasterlist = TestDataFactory.createICLSherlockInternal(1);
        insert as system  integMasterlist;
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Sherlock Printable Response';
        objDocMaster.Document_Category__c = 'Others Documents';
        objDocMaster.Document_Sub_Category__c='Others';
        objDocMaster.Active__c = true;
        Insert as system objDocMaster;
         
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        
        Map<String, Object> rule1 = new Map<String, Object>{
            'RULE-CATEGORY' => 'CREDIT_BUREAU_DEFAULTS',
                'RULE-CODE' => 'STR_APPL_NE83',
                'RULE-DESCRIPTION' => 'APPLICANT IDENTIFIED AS A STRAIGHT ROLLER'
                };
                    Map<String, Object> rule2 = new Map<String, Object>{
                        'RULE-CATEGORY' => 'CREDIT_BUREAU_DEFAULTS',
                            'RULE-CODE' => 'BORR_APPL_NE57',
                            'RULE-DESCRIPTION' => 'APPLICANT WITH CONTINUOUS 3 MONTHS DEFAULT IN INITIAL 6 MONTHS'
                            };
                                
                                Map<String, Object> alert1 = new Map<String, Object>{
                                    'ALERT-DESC' => 'NO RISK ALERTS FOUND'
                                        };
                                            Map<String, Object> alert2 = new Map<String, Object>{
                                                'ALERT-DESC' => 'YES ',
                                                    'RULES' => new List<Object>{rule1, rule2}
                                            };
                                                
                                                Map<String, Object> report1 = new Map<String, Object>{
                                                    'CCIR-REPORT' => new Map<String, Object>{'ALERTS' => new List<Object>{alert1}}
                                                };
                                                    Map<String, Object> report2 = new Map<String, Object>{
                                                        'CCIR-REPORT' => new Map<String, Object>{'ALERTS' => new List<Object>{alert2}}
                                                    };
                                                        
                                                        Map<String, Object> printableReport = new Map<String, Object>{
                                                            'TYPE' => 'JSON/HTML',
                                                                'FILE-NAME' => 'MUTH260916CR386457663.html',
                                                                'CONTENT' => '<table width="100%" class="AccSummaryTab" cellpadding="4" style="margin-top: 10px; margin-bottom: 10px;"><thead><tr><th colspan="2" class="mainHeader">APPLICANT OVERVIEW</th></tr></thead><tbody><tr><td class="subHeader" width="50%"><strong>Primary Applicant</strong></td><td class="dataValue" width="50%">ANIL SHEJALE</td></tr><tr><td class="subHeader"><strong>Household Member</strong></td><td class="dataValue">AMIT BOSE</td></tr><tr><td class="subHeader"><strong>Total Members</strong></td><td class="dataValue">2 Members</td></tr><tr><td class="subHeader"><strong>Consolidated Balance</strong></td><td class="dataAmtValue" style="text-align: left; padding-left: 7px;">₹ 0.00</td></tr></tbody></table>'
                                                                };
                                                                    
                                                                    Map<String, Object> householdFile = new Map<String, Object>{
                                                                        'CCIR-REPORTS' => new List<Object>{report1, report2},
                                                                            'PRINTABLE-REPORT' => printableReport
                                                                            };
                                                                                
                                                                                Map<String, Object> rootJsonMap = new Map<String, Object>{
                                                                                    'HOUSEHOLD-CCIR-REPORT-FILE' => householdFile
                                                                                        };
                                                                                            
                                                                                            mockResponse.response = JSON.serialize(rootJsonMap);
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(userRec){
            System.enqueueJob(new SherLockAPIQueueable(loanApplication.Id,0));
        } 
        Test.stopTest();
    }
     
    @isTest
    static void testSherlockExclusionCriteria(){
        Test.startTest();
        List<Opportunity> loanApplication = [Select Id,RecordTypeId,WL_Product_Type__c From Opportunity];
        Id recordTypeIdPL = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal_Loan').getRecordTypeId();
        loanApplication[0].RecordTypeId =recordTypeIdPL;
        loanApplication[0].WL_Product_Type__c= 'PAIBT';
        Update loanApplication[0];
        
        List<Boolean> result1 = SherlockExclusionCriteria.isSherlockIntegrationExcluded(loanApplication);//PL-2183
       Test.stopTest();
        
    }

}