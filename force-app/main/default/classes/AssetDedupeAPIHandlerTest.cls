/**
* @author Rajat Bhatt
* @date 15/Oct/2024
* @description Test class for PCLAPIHandler
*/
@IsTest
public class AssetDedupeAPIHandlerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

	/*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        //TestDataFactory.createIntegrationMaster(count)
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterAssetDedupeAPI(1);
        insert lstIntMaster;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Contract_Type__c = 'New';
        insert oppList;
        
        Asset_Category__c category = new Asset_Category__c();
        category.Name = 'G80 K2';
        category.Category_Code__c = '12345';
        insert category;
        
        List<Account> manufacturerList = TestDataFactory.createManufacturer(1);
        insert manufacturerList;
            
        Model__c model = new Model__c();
        model.Make_Manufacturer__c = manufacturerList[0].Id;
        model.Category__c = category.Id;
        model.Model_Code__c  = '123123';
        insert model;
 
        Variant__c var = new Variant__c();
        var.Name = 'G80 K2 (Petrol)';
        var.Variant_Name__c = 'G80 K2 (Petrol)';
        var.State__c = '08';
        var.Model__c = model.Id;
        var.Asset_Registrable__c = 'Yes';
        var.Asset_Master_Code__c = '33333'; // RG : Added as part of UDBTEY-3819
        insert var;
        
        Loan_Asset__c currentLoanAsset = new Loan_Asset__c();
        currentLoanAsset.Name = 'Test Asset';
        currentLoanAsset.Asset_Cost__c = 1809767;
        currentLoanAsset.Engine_No__c = 'YSR4D762182';
        currentLoanAsset.Chassis_No__c = 'MA1TA2YS2R2D133073';
        currentLoanAsset.Registration_No__c = 'BR28AE63784';
        currentLoanAsset.Loan__c = oppList[0].Id;
        currentLoanAsset.Variant__c = var.Id;
        currentLoanAsset.Serial_No__c = 'BR28AE65';
        insert currentLoanAsset;
        
        
    }
    
    /*******************************************************************************************************
    * @description To test the callPCLAPI method in the main class
    */
    @IsTest
    public static void testAutofinPCLAPI() {
        
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE Name = 'AssetDedupeAPI'];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        List<Loan_Asset__c> currentLoanAsset = [SELECT Id,Engine_No__c,Chassis_No__c,Registration_No__c,Loan__c,Asset_Registrable__c FROM Loan_Asset__c Where Loan__r.Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        Opportunity oppList = [SELECT Id,Contract_Type__c FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success", "data": "SUCCESS"}';
        
              
        // Set up mock
        Test.startTest();
        System.runAs(testUser) {
            // Create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
           	
            IntegrationUtility.ResponseWrapper response = AssetDedupeAPIHandler.callAssetDedupeAPI(oppList,currentLoanAsset[0]);
           	AssetDedupeAPIHandler a = new AssetDedupeAPIHandler();
            List<Object> test = a.generateRequest(NULL);
            AssetDedupeAPIHandler.Response pclResponse = (AssetDedupeAPIHandler.Response) JSON.deserialize((String)response.response, AssetDedupeAPIHandler.Response.class);
            
            oppList.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_EXTERNAL_REFINANCE;
            update oppList;            
            AssetDedupeAPIHandler.getContractTypeNumber(oppList);
 			
            oppList.Contract_Type__c = '';
            update oppList;
            AssetDedupeAPIHandler.getContractTypeNumber(oppList);
            
            oppList.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_SALE_PURCHASE;
            update oppList;
            AssetDedupeAPIHandler.getContractTypeNumber(oppList);
            
            oppList.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            update oppList;
            AssetDedupeAPIHandler.getContractTypeNumber(oppList);
                       
            System.assertNotEquals(pclResponse,NULL);

        }
        Test.stopTest();
    }

    /*******************************************************************************************************
    * @description Covers the Asset_Registrable__c == 'No' branch in callAssetDedupeAPI (line 45).
    *              When the asset is non-registrable the chassis number must be taken from Serial_No__c.
    */
    @IsTest
    public static void testCallAssetDedupeAPI_AssetRegistrableNo_UsesSerialNo() {
        Opportunity opp = [SELECT Id, Contract_Type__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
       
        Variant__c varNR = new Variant__c(
            Name = 'Test NR Variant',
            Variant_Name__c = 'Test NR',
            State__c = '08',
            Asset_Registrable__c = 'No',
            Asset_Master_Code__c = '55555'
        );
        insert varNR;

        Loan_Asset__c assetNR = new Loan_Asset__c(
            Name = 'Test NR Asset',
            Asset_Cost__c = 1000000,
            Serial_No__c = 'SERIAL_NR_001',
            Loan__c = opp.Id,
            Variant__c = varNR.Id
        );
        insert assetNR;

        Loan_Asset__c queriedAsset = [SELECT Id, Engine_No__c, Chassis_No__c, Registration_No__c,
                                             Loan__c, Asset_Registrable__c, Serial_No__c
                                      FROM Loan_Asset__c WHERE Id = :assetNR.Id];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = '{"status": "success", "data": "SUCCESS"}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        IntegrationUtility.ResponseWrapper response = AssetDedupeAPIHandler.callAssetDedupeAPI(opp, queriedAsset);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null for non-registrable asset');
    }

    // ========================================
    // APPLICATION-TO-APPLICATION DEDUPE TESTS
    // ========================================

    /*******************************************************************************************************
    * @description Covers the early return on line 113 — when the loan application has no loan assets
    *              the method should return an empty validation list immediately.
    */
    @IsTest
    public static void testAppToAppDedupe_NoAssets_ReturnsEmpty() {
        List<Opportunity> newOppList = TestDataFactory.createLoanApplication(1);
        insert newOppList;

        Test.startTest();
        List<AdditionalValidationService.Validation> result =
            AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(newOppList[0]);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return an empty list, not null');
        System.assertEquals(0, result.size(), 'Should be empty when the loan application has no assets');
    }

    /*******************************************************************************************************
    * @description Covers the early return on line 121 — when all asset identifier fields are blank
    *              (Engine No, Chassis No, Registration No, Serial No) the method should return empty.
    */
    @IsTest
    public static void testAppToAppDedupe_AllBlankIdentifiers_ReturnsEmpty() {
        List<Opportunity> newOppList = TestDataFactory.createLoanApplication(1);
        insert newOppList;

        Variant__c var = [SELECT Id FROM Variant__c WHERE Name = 'G80 K2 (Petrol)'];
        Loan_Asset__c blankAsset = new Loan_Asset__c(
            Name = 'Blank IDs Asset',
            Asset_Cost__c = 500000,
            Loan__c = newOppList[0].Id,
            Variant__c = var.Id
            // Engine_No__c, Chassis_No__c, Registration_No__c, Serial_No__c all intentionally blank
        );
        insert blankAsset;

        Test.startTest();
        List<AdditionalValidationService.Validation> result =
            AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(newOppList[0]);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return an empty list, not null');
        System.assertEquals(0, result.size(), 'Should be empty when all identifier fields are blank');
    }

    /*******************************************************************************************************
    * @description Covers the early return on line 133 — identifiers exist on the current app's asset
    *              but no other application shares those identifiers, so the match query returns nothing.
    */
    @IsTest
    public static void testAppToAppDedupe_NoConflictingApps_ReturnsEmpty() {
        Opportunity opp = [SELECT Id, StageName, Name, BE_Code__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
        // Modify StageName in memory only — no DML update needed; the method reads it to pick a branch
        opp.StageName = GlobalConstants.STAGE_POST_SANCTION;

        Test.startTest();
        List<AdditionalValidationService.Validation> result =
            AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(opp);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return an empty list, not null');
        System.assertEquals(0, result.size(), 'Should be empty when no other app shares the same asset identifiers');
    }

    /*******************************************************************************************************
    * @description CPC1 (Post Sanction touchpoint) — another application is in a pipeline stage (DDE).
    *              Covers lines 140–147 (Post Sanction branch) and the isDoIssued = false ternary path.
    */
    @IsTest
    public static void testAppToAppDedupe_PostSanction_PipelineConflict_ReturnsValidation() {
        Opportunity currentOpp = [SELECT Id, StageName, Name, BE_Code__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
        Loan_Asset__c currentAsset = [SELECT Engine_No__c FROM Loan_Asset__c WHERE Loan__c = :currentOpp.Id LIMIT 1];
        Variant__c var = [SELECT Id FROM Variant__c WHERE Name = 'G80 K2 (Petrol)'];

        // Conflicting application in a pipeline stage
        List<Opportunity> conflictOppList = TestDataFactory.createLoanApplication(1);
        conflictOppList[0].StageName = GlobalConstants.STAGE_POST_SANCTION;
        conflictOppList[0].Sub_Stage__c = GlobalConstants.STAGE_DDE;
        insert conflictOppList;

        // Conflicting loan asset with the same Engine No
        Loan_Asset__c conflictAsset = new Loan_Asset__c(
            Name = 'Conflict Asset Pipeline',
            Asset_Cost__c = 500000,
            Engine_No__c = currentAsset.Engine_No__c,
            Loan__c = conflictOppList[0].Id,
            Variant__c = var.Id
        );
        insert conflictAsset;

        currentOpp.StageName = GlobalConstants.STAGE_POST_SANCTION;

        Test.startTest();
        List<AdditionalValidationService.Validation> result =
            AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(currentOpp);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Validation list should not be null');
        System.assertEquals(1, result.size(), 'Should report exactly one validation error for a pipeline conflict');
        System.assertEquals(GlobalConstants.APP_TO_APP_DEDUPE_PIPELINE_ERROR_CODE, result[0].error_code,
            'Error code should indicate a pipeline conflict (isDoIssued = false)');
        System.assertNotEquals(null, result[0].description, 'Validation description should be populated');
    }

    /*******************************************************************************************************
    * @description CPC1 (Post Sanction touchpoint) — another application has DO Issued today.
    *              Covers the isDoIssued = true ternary path on line 160.
    */
    @IsTest
    public static void testAppToAppDedupe_PostSanction_DoIssuedConflict_ReturnsValidation() {
        Opportunity currentOpp = [SELECT Id, StageName, Name, BE_Code__c FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        Loan_Asset__c currentAsset = [SELECT Engine_No__c FROM Loan_Asset__c WHERE Loan__c = :currentOpp.Id LIMIT 1];
        Variant__c var = [SELECT Id FROM Variant__c where Name = 'G80 K2 (Petrol)' LIMIT 1];

        // Conflicting application with DO Issued today (found via OR condition in the query)
        List<Opportunity> conflictOppList = TestDataFactory.createLoanApplication(1);
        conflictOppList[0].StageName = GlobalConstants.DO_ISSUANCE;
        conflictOppList[0].Sub_Stage__c = GlobalConstants.DO_ISSUED_SUB_STAGE;
        conflictOppList[0].DO_Issuance_Date__c = System.today();
        insert conflictOppList;

        Loan_Asset__c conflictAsset = new Loan_Asset__c(
            Name = 'Conflict Asset DO Issued',
            Asset_Cost__c = 500000,
            Engine_No__c = currentAsset.Engine_No__c,
            Loan__c = conflictOppList[0].Id,
            Variant__c = var.Id
        );
        insert conflictAsset;

        currentOpp.StageName = GlobalConstants.STAGE_POST_SANCTION;

        Test.startTest();
        List<AdditionalValidationService.Validation> result =
            AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(currentOpp);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Validation list should not be null');
        System.assertEquals(1, result.size(), 'Should report exactly one validation error for a DO Issued conflict');
        System.assertEquals(GlobalConstants.APP_TO_APP_DEDUPE_DO_ISSUED_ERROR_CODE, result[0].error_code,
            'Error code should indicate a DO Issued conflict (isDoIssued = true)');
    }

    /*******************************************************************************************************
    * @description CPC2 (Pre-DO touchpoint, else branch on line 148) — another application has
    *              DO Issued today.  Covers lines 150–153 (else branch SOQL) and the DO Issued error path.
    */
    @IsTest
    public static void testAppToAppDedupe_PreDo_DoIssuedConflict_ReturnsValidation() {
        Opportunity currentOpp = [SELECT Id, StageName, Name, BE_Code__c FROM Opportunity  Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        Loan_Asset__c currentAsset = [SELECT Engine_No__c FROM Loan_Asset__c WHERE Loan__c = :currentOpp.Id LIMIT 1];
        Variant__c var = [SELECT Id FROM Variant__c WHERE Name = 'G80 K2 (Petrol)'];

        List<Opportunity> conflictOppList = TestDataFactory.createLoanApplication(1);
        conflictOppList[0].StageName = GlobalConstants.DO_ISSUANCE;
        conflictOppList[0].Sub_Stage__c = GlobalConstants.DO_ISSUED_SUB_STAGE;
        conflictOppList[0].DO_Issuance_Date__c = System.today();
        insert conflictOppList;

        Loan_Asset__c conflictAsset = new Loan_Asset__c(
            Name = 'Conflict Asset PreDO',
            Asset_Cost__c = 500000,
            Engine_No__c = currentAsset.Engine_No__c,
            Loan__c = conflictOppList[0].Id,
            Variant__c = var.Id
        );
        insert conflictAsset;

        // Pre-DO stage routes to the else branch (CPC2)
        currentOpp.StageName = GlobalConstants.STAGE_PRE_DO;

        Test.startTest();
        List<AdditionalValidationService.Validation> result =
            AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(currentOpp);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Validation list should not be null');
        System.assertEquals(1, result.size(), 'Should report exactly one validation error for Pre-DO DO Issued conflict');
        System.assertEquals(GlobalConstants.APP_TO_APP_DEDUPE_DO_ISSUED_ERROR_CODE, result[0].error_code,
            'Error code should indicate a DO Issued conflict for Pre-DO (CPC2) touchpoint');
    }

    // ========================================
    // NOTE ON UNCOVERABLE CATCH BLOCKS
    // ========================================
    /*
     * Three catch-block lines in AssetDedupeAPIHandler cannot be reached through test data:
     *
     * 1. callAssetDedupeAPI line 61 — catch (Exception e) { throw new GenericException('ER0086', true); }
     *    The try block contains only: constant-based object construction, field assignments, and a
     *    mock-interceptable HTTP callout.  None of these paths can raise an unchecked Exception
     *    through test data alone.
     *
     * 2. applicationToApplicationDedupeValidation line 167 — catch (GenericException e) { throw e; }
     *    GenericException is only thrown by internal service code; no public DML/SOQL in this method
     *    generates one under normal test conditions.
     *
     * 3. applicationToApplicationDedupeValidation line 169 — catch (Exception e) { throw new GenericException('ER0090', true); }
     *    All SOQL and field operations in the try block are deterministic with well-formed data and
     *    SYSTEM_MODE, leaving no unchecked failure path reachable through test data.
     *
     * To cover these lines in a future revision, add @TestVisible static Boolean flags to the
     * controller (a standard Salesforce unit-testing pattern) and set them in dedicated test methods.
     */
}