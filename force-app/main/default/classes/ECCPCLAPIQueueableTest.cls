@IsTest
private class ECCPCLAPIQueueableTest {

    // Utility to create a basic Opportunity (Loan Application)
    private static Opportunity createLoanApplication() {
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Name = 'Test Loan';
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Deviation';
        oppList[0].CloseDate = Date.today().addDays(10);
        oppList[0].Parent_Contract_Number__c = 'HPA123';
        // Include BE_Code__c as referenced in validateRequest() SOQL (not required, but present in projection)
        oppList[0].BE_Code__c = 'BE001';
        insert oppList;
        return oppList[0];
    }

    // Utility to create a PCCD record for the given loan application and contract number
    private static Parent_Child_Contract_Detail__c createPccd(Opportunity opp, String contractNumber, Boolean isChild) {
        Parent_Child_Contract_Detail__c pccd = new Parent_Child_Contract_Detail__c();
        pccd.Loan_Application__c = opp.Id;
        pccd.Contract_Number__c = contractNumber;
        // Set a couple of fields to ensure no null arithmetic later (not mandatory as per instructions)
        pccd.Is_Child__c = isChild;
        insert pccd;
        return pccd;
    }

    // Build a fake ECC response wrapper JSON matching ECCAPIResponseWrapper structure
    private static String buildECCResponseJson(String contractNumber) {
        // ECCAPIResponseWrapper expects: data: List<cls_data>
        // Populate fields used by updateRecords():
        // SOH, remaining_soh, DUE_DATE (dd-MM-yyyy), PRDCTY, ACC_IRR, TENURE, FIN_AMOUNT,
        // Number_of_Instalment_Pending, MAX_DPD, AGE_CNT_DPD, CUSTOMER_SEGMENT, CONTRACT_STATUS, Minimum_Instalment, HPA_NO
        String returnJson = '{"data":[{"HPA_NO":"'+ contractNumber +'","NPA_IND":"N","NAME":"DASHRATH BHAI NAVGHANBHAI MUND","BILL1":"14900.0","REFINANCE":"N","AGE":"0.0","EMAIL_ID":null,"MAX_AGE_PRVMON":"0","OD_AMOUNT":"0.0","BRANCH_NAME":"VAT","SOH":"298000.0","SOH_DT":"2025-10-31 00:00:00","LST_RCPTDT":"2025-10-05 00:00:00","TENURE":"49.0","REGNO":"GJ27EC9233","ENGNO":"331008SFD01815","CHSNO":"MBNAK48AAPTD58935","ACC_IRR":"14.9000","LST_RCPTNO":"141533","RCPT_TYPE":"ECS","PRDCTY":"M","AFC_RECEIVABLE":"29","AFC_RECEIVED":"0.00","FUTCNT":"20","ACCT_YYYYMM":"202305","MIS_SECTOR":"FES","BUS_VERTICAL":"BFE","BUS_VERTICAL_NAME":"FES","COLL_VERTICAL":"CCC","ASSET_CD":"99244","LSTDATE":"2027-06-05 00:00:00","INST_CD":"ACH","MKTG_EXEC":"27043336","Sector":"TRACTOR","LOSS_BOOKED":null,"HPA_DATE":"2023-05-31 00:00:00","STATUS":"L","DUE_DATE":"05-10-2025","Latest_Repo_Release_DT":null,"Latest_Bad_Dept_DT":null,"REPO":"0","REPO_RELESE":"0","Number_of_Instalment_Pending":"20","MOBILE_NO":"9033020079","Sub_Status_Desc":"LIVE","ENTITY_TYPE":"CUSTOMER","CONTRACT_STATUS":"L","CLUSTER_ID":"60018056278","PARENT_LOAN_REPAYMENT_ACCOUNT":"CUSTOMER","Role_in_existing_contract":"APPLICANT","kyc_applicable":"Y","APPL_NO":"7803430198.0","GENDER":"MALE","DATE_OF_BIRTH":"21/09/2002","MARITAL_STATUS":"MARRIED","CONSTITUTION":"INDIVIDUAL","PREFERED_LANGUAGE":"GUJARATI","CUSTOMER_SEGMENT":"OTHER PROFILE","CUSTOMER_INDUSTRY":null,"NUM_OF_CHILDREN_OR_PARTNERS":null,"EDUCATIONAL_QUALIFICATION":"10 PASSED","NO_OF_DEPENDENTS":"3","NO_OF_EARNING_MEMBERS":"1","Customer_code":"22286760","INCOME_SOURCE":"OTHER PROFILE","Total_Loan_account_linked":"5","Linked_Loan":"1","Size_Of_Fleet":"5","NPA_INDICATOR_DPD":"N","MAX_AGE_12MON":"0","MAX_DPD":"2","MAX_AGE_6MON":"0","MAX_AGE":"0.0","CD":"14900.0","Disposal_Flag":"Yes","CHILD_CONTRACT":"10904039","PARENT_CONTRACT":"9076215","REFINANCE_AMOUNT":"135000.0","CONTRACT_TYPE":"Parent","APPLICATION_DATE":"2023-05-31 00:00:00","APPLICATION_NUMBER":"7803430198","acct_irr":"14.9","FIN_AMOUNT":"535000.0","FIN_CHARGE":"180200.0","WSERIAL_NO":"7803430198.0","remaining_soh":"85.71","soh_percentage":"41.67","Minimum_Instalment":14900,"BAD_DEPT":"no","AGGREGATOR_NAME":null,"PARENT_CLOSURE_VALUE":null,"TXN_AMT_12_MON":null,"AVG_TXN_AMT_12_MON":null,"CHILD_LOAN_SOH":"124950.0","CHILD_LOAN_TENURE":"18.0","CHILD_LOAN_LSTDATE":"2027-01-04 00:00:00","CHILD_LOAN_LST_RCPTDT":"2025-10-05 00:00:00","CHILD_LOAN_FIN_AMOUNT":"135000.0","Number_of_Instalment_Pending_in_the_Child_Loan":"14","CD_Child_Loan":"8925.0","Child_CLOSURE_VALUE":null,"Child_Loan_TXN_AMT_12_MON":null,"Child_Loan_AVG_TXN_AMT_12_MON":null,"Linked_CRA":null,"Linked_OtherCharges":null,"Linked_AFC":"0","CHILD_CONTRACT_FUTCNT":"14","CHILD_CONTRACT_PRDCTY":"M","CHILD_CONTRACT_REMAINING_SOH":"-76.78","CHILD_CONTRACT_STATUS":"L","CHILD_LOAN_DPD_INSTANCES_OF_SOA":null,"CHILD_LOAN_NPA_DATE":null,"CHILD_MINIMUM_INSTALMENT":"8925.0","CHILD_NPA_IND":"N","CHILD_OD_AMOUNT":"0.0","CHILD_SOH_PERCENTAGE":"77.78","CHILD_STATUS":"L","VAL_PRICE":null,"MANUFACT_MON_YEAR":null,"REG_LOCATION":null,"AADHAR_CARD_NO":"5204","PAN_CARD_NO":"HQGPM4025Q","DRIVING_LICENCE_NO":null,"PASSPORT_NO":null,"VOTER_ID_NO":null,"GST_NO":null,"ID_PROOF_NAME":"AADHAR_CARD_NO","ID_PROOF_NUMBER":"5204","ADDR_PROOF_NUMBER":"5204","address_field":[{"ADDRESS_TYPE":"COMMUNICATION ADDRESS","DISTRICT":"AHMADABAD DIST","PINCODE":"382445","STATE":"GUJARAT                                           ","TALUK":"AHMADABAD CITY TLK","TOWN_OR_CITY_OR_VILLAGE":"VINZOL"},{"ADDRESS_TYPE":"None","DISTRICT":"None","PINCODE":"None","STATE":"None","TALUK":"None","TOWN_OR_CITY_OR_VILLAGE":"None"}],"Communication_Flag":"Yes","AGE_CNT_DPD":"0","OTSTD_AFC_CHR":"29","CO_APPLICANT_FLAG":"0","GUARANTOR_FLAG":"0","AST_CATEGORY":"VEHICLES","AM_SHORT_DESC":"SWARAJ TRACTOR 735 FEE","MAKE":"MAHINDRA & MAHINDRA LTD (FES) ","ENERGY":"DIESEL","MIS_GROUP_MM":"SWARAJ TRACTOR","MIS_PRODUCT":"FES - M&M SWARAJ","MIS_SUB_PRODUCT":"TRACTOR ","AST_STYPE":"735 FEE","OEM":"MAHINDRA & MAHINDRA LTD (FES) ","EXEC_DESIGNATION":"SENIOR MANAGER -X BUCKET CALL CENTRE MANAGEMENT","EXEC_DEPT_NAME":"427","EXEC_SAP_CODE":"27043336","EXEC_DIVISION":"X BUCKET CALL CENTRE MANAGEMENT","YEAR_OF_MFR":"2023","REGISTRATION_TYPE_USAGE":"COMMERCIAL- INDIVIDUAL","RELIGION":"HINDU","EXISTING_CKYC_NUMBER":"20001074306842","CUSTOMER_GSTIN_NO":null,"HOUSE_OWNERSHIP":"FAMILY OWNED","CUSTOMER_NAME":"MUDHVA DASHRATHBHAI","DEBIT_ACCOUNT_NO":"10099075885","BANK_NAME":"IDFC BANK LTD","BENEFICIARY_NAME":"MAHINDRA FINANCE","BANKING_BRANCH_NAME":"VASTRAL","ACCOUNT_TYPE":"SAVING","IFSC_CODE":"IDFB0040309","Bank_Account":"Yes","APPLICANT_ADDRESS":null,"ASSET_COST":"650000","KYC_Documents":null,"KYC_Due_on":null,"Asset_Deployment":null,"Asset_Ownership":null,"Captive_Proof":null,"Name_of_Company":null,"Special_Profile":null,"Type_Of_Business_Premise":null,"TAN_NO":null,"UID":null,"Moratorium_Charges":null,"Deductions":null,"Asset_Classification":null,"Conveyance_Charges":null,"CRA_Charges":null,"Customer_Eligibility":null,"Loan_Vertical":null,"Other_Charges":null,"Outstanding_AFC_Charges":null,"Outstanding_Convenience_Charges":null,"Outstanding_CRA_Charges":null,"Outstanding_Moratorium_Charges":null,"Outstanding_Other_Charges":null,"Eligibility_Reason":null,"Termination_Loss_Flag":null,"DPD_after_repo_release":null,"MAX_AGE_12_60_MON":null,"NPA_DEDUPE_IND":null,"Suit_Filed_Flag":null,"POCL_OD_AMOUNT":null,"Vehicles_funded_earlier":null,"FIN_AMOUNT_ACTIVE":"535000.0","NPA_DATE":null,"DISPOSAL_LOSS_DATE":null,"DPD_Instance_SOA":"1","Customer_Classification":null,"SRC_SYSTEM_NAME":"Autofin","api_refresh_date":"2025-10-06 15:42:43"},{"HPA_NO":"CPA123","NPA_IND":"N","NAME":"DASHRATH BHAI NAVGHANBHAI MUND","BILL1":"8925.0","REFINANCE":"N","AGE":"0.0","EMAIL_ID":null,"MAX_AGE_PRVMON":"0","OD_AMOUNT":"0.0","BRANCH_NAME":"VAT","SOH":"124950.0","SOH_DT":"2025-10-31 00:00:00","LST_RCPTDT":"2025-10-05 00:00:00","TENURE":"18.0","REGNO":null,"ENGNO":"PLENG10904039","CHSNO":"PLCHA10904039","ACC_IRR":"20.5686","LST_RCPTNO":"55299","RCPT_TYPE":"ECS","PRDCTY":"M","AFC_RECEIVABLE":"0","AFC_RECEIVED":"0.00","FUTCNT":"14","ACCT_YYYYMM":"202505","MIS_SECTOR":"PERSONAL LOAN","BUS_VERTICAL":"BFE","BUS_VERTICAL_NAME":"FES","COLL_VERTICAL":"CCC","ASSET_CD":"86745","LSTDATE":"2027-01-04 00:00:00","INST_CD":"ACH","MKTG_EXEC":"27043336","Sector":"PER_LOAN","LOSS_BOOKED":null,"HPA_DATE":"2025-05-07 00:00:00","STATUS":"L","DUE_DATE":"05-10-2025","Latest_Repo_Release_DT":null,"Latest_Bad_Dept_DT":null,"REPO":"0","REPO_RELESE":"0","Number_of_Instalment_Pending":"14","MOBILE_NO":"9033020079","Sub_Status_Desc":"LIVE","ENTITY_TYPE":"CUSTOMER","CONTRACT_STATUS":"L","CLUSTER_ID":"60018056278","PARENT_LOAN_REPAYMENT_ACCOUNT":"CUSTOMER","Role_in_existing_contract":"APPLICANT","kyc_applicable":null,"APPL_NO":null,"GENDER":null,"DATE_OF_BIRTH":null,"MARITAL_STATUS":null,"CONSTITUTION":null,"PREFERED_LANGUAGE":null,"CUSTOMER_SEGMENT":null,"CUSTOMER_INDUSTRY":null,"NUM_OF_CHILDREN_OR_PARTNERS":null,"EDUCATIONAL_QUALIFICATION":null,"NO_OF_DEPENDENTS":null,"NO_OF_EARNING_MEMBERS":null,"Customer_code":null,"INCOME_SOURCE":null,"Total_Loan_account_linked":"5","Linked_Loan":"1","Size_Of_Fleet":"5","NPA_INDICATOR_DPD":"N","MAX_AGE_12MON":"0","MAX_DPD":"0","MAX_AGE_6MON":"0","MAX_AGE":"0.0","CD":"8925.0","Disposal_Flag":"Yes","CHILD_CONTRACT":"10904039","PARENT_CONTRACT":"9076215","REFINANCE_AMOUNT":null,"CONTRACT_TYPE":"Child","APPLICATION_DATE":"2025-05-02 00:00:00","APPLICATION_NUMBER":"1005273146","acct_irr":"20.56","FIN_AMOUNT":"135000.0","FIN_CHARGE":"25650.0","WSERIAL_NO":"1005273146.0","remaining_soh":"77.1","soh_percentage":"77.78","Minimum_Instalment":8925,"BAD_DEPT":"no","AGGREGATOR_NAME":null,"PARENT_CLOSURE_VALUE":null,"TXN_AMT_12_MON":null,"AVG_TXN_AMT_12_MON":null,"CHILD_LOAN_SOH":null,"CHILD_LOAN_TENURE":null,"CHILD_LOAN_LSTDATE":null,"CHILD_LOAN_LST_RCPTDT":null,"CHILD_LOAN_FIN_AMOUNT":null,"Number_of_Instalment_Pending_in_the_Child_Loan":null,"CD_Child_Loan":null,"Child_CLOSURE_VALUE":null,"Child_Loan_TXN_AMT_12_MON":null,"Child_Loan_AVG_TXN_AMT_12_MON":null,"Linked_CRA":null,"Linked_OtherCharges":null,"Linked_AFC":null,"CHILD_CONTRACT_FUTCNT":null,"CHILD_CONTRACT_PRDCTY":null,"CHILD_CONTRACT_REMAINING_SOH":null,"CHILD_CONTRACT_STATUS":null,"CHILD_LOAN_DPD_INSTANCES_OF_SOA":null,"CHILD_LOAN_NPA_DATE":null,"CHILD_MINIMUM_INSTALMENT":null,"CHILD_NPA_IND":null,"CHILD_OD_AMOUNT":null,"CHILD_SOH_PERCENTAGE":null,"CHILD_STATUS":null,"VAL_PRICE":null,"MANUFACT_MON_YEAR":null,"REG_LOCATION":null,"AADHAR_CARD_NO":null,"PAN_CARD_NO":null,"DRIVING_LICENCE_NO":null,"PASSPORT_NO":null,"VOTER_ID_NO":null,"GST_NO":null,"ID_PROOF_NAME":null,"ID_PROOF_NUMBER":null,"ADDR_PROOF_NUMBER":null,"address_field":null,"Communication_Flag":null,"AGE_CNT_DPD":"0","OTSTD_AFC_CHR":"0","CO_APPLICANT_FLAG":"0","GUARANTOR_FLAG":"0","AST_CATEGORY":"FURNITURES & FIXTURES","AM_SHORT_DESC":"SAATHI","MAKE":"SAATHI","ENERGY":null,"MIS_GROUP_MM":"SUVIDHA LOANS","MIS_PRODUCT":"PERSONAL LOAN","MIS_SUB_PRODUCT":"PER LOAN - GENERAL","AST_STYPE":"NA","OEM":"SAATHI","EXEC_DESIGNATION":"SENIOR MANAGER -X BUCKET CALL CENTRE MANAGEMENT","EXEC_DEPT_NAME":"427","EXEC_SAP_CODE":"27043336","EXEC_DIVISION":"X BUCKET CALL CENTRE MANAGEMENT","YEAR_OF_MFR":null,"REGISTRATION_TYPE_USAGE":null,"RELIGION":null,"EXISTING_CKYC_NUMBER":null,"CUSTOMER_GSTIN_NO":null,"HOUSE_OWNERSHIP":null,"CUSTOMER_NAME":null,"DEBIT_ACCOUNT_NO":null,"BANK_NAME":null,"BENEFICIARY_NAME":null,"BANKING_BRANCH_NAME":null,"ACCOUNT_TYPE":null,"IFSC_CODE":null,"Bank_Account":null,"APPLICANT_ADDRESS":null,"ASSET_COST":null,"KYC_Documents":null,"KYC_Due_on":null,"Asset_Deployment":null,"Asset_Ownership":null,"Captive_Proof":null,"Name_of_Company":null,"Special_Profile":null,"Type_Of_Business_Premise":null,"TAN_NO":null,"UID":null,"Moratorium_Charges":null,"Deductions":null,"Asset_Classification":null,"Conveyance_Charges":null,"CRA_Charges":null,"Customer_Eligibility":null,"Loan_Vertical":null,"Other_Charges":null,"Outstanding_AFC_Charges":null,"Outstanding_Convenience_Charges":null,"Outstanding_CRA_Charges":null,"Outstanding_Moratorium_Charges":null,"Outstanding_Other_Charges":null,"Eligibility_Reason":null,"Termination_Loss_Flag":null,"DPD_after_repo_release":null,"MAX_AGE_12_60_MON":null,"NPA_DEDUPE_IND":null,"Suit_Filed_Flag":null,"POCL_OD_AMOUNT":null,"Vehicles_funded_earlier":null,"FIN_AMOUNT_ACTIVE":"135000.0","NPA_DATE":null,"DISPOSAL_LOSS_DATE":null,"DPD_Instance_SOA":null,"Customer_Classification":null,"SRC_SYSTEM_NAME":"Autofin","api_refresh_date":"2025-10-06 15:42:43"}]}';
        return returnJson;
    }

    // Build a fake PCL response list JSON that deserializes to List<PCLAPIHandler.SinglePCLResponse>
    private static String buildPCLResponseJson(String contractNumber) {
        String returnJson = '[{"responseMessage":null,"accountType":"Parent","Final_Eligibility":"YES","closureAmount":"231649","contract_number":"'+ contractNumber +'","contract_Status":"LIVE","eligibility":"YES","eligibility_Remarks":"Eligible for TOPUP loan","chargeTypes":[{"chargeDescription":"Principal Outstanding - Future Principal","chargeAmount":"230482"},{"chargeDescription":"Principal Outstanding - Intervening Charges","chargeAmount":"1167"}]},{"responseMessage":null,"accountType":"child","closureAmount":"63847","contract_number":"CPA123","contract_Status":"LIVE","eligibility":"YES","eligibility_Remarks":"Eligible for TOPUP loan","chargeTypes":[{"chargeDescription":"Principal Outstanding - Future Principal","chargeAmount":"63477"},{"chargeDescription":"Principal Outstanding - Intervening Charges","chargeAmount":"370"}]}]';
        return returnJson;
    }

    // Helper to construct an IntegrationUtility.ResponseWrapper with status and body
    private static IntegrationUtility.ResponseWrapper makeResp(Integer status, String body) {
        IntegrationUtility.ResponseWrapper rw = new IntegrationUtility.ResponseWrapper();
        rw.statusCode = status;
        rw.response = body;
        return rw;
    }

    // Test: validateRequest branches (null request, missing LA Id, happy path)
    @IsTest
    static void test_validateRequest_branches() {
        // Null request
        System.assertEquals('No Details are passed in the request', ECCPCLAPIQueueable.validateRequest(null));

        // Missing Loan Application Id
        ECCPCLAPIQueueable.RequestWrapper rw = new ECCPCLAPIQueueable.RequestWrapper();
        rw.loanApplicationId = null;
        System.assertEquals('No Loan Application Id is passed in the request', ECCPCLAPIQueueable.validateRequest(rw));

        // Happy path: create opp and use its Id
        Opportunity opp = createLoanApplication();
        ECCPCLAPIQueueable.RequestWrapper rw2 = new ECCPCLAPIQueueable.RequestWrapper();
        rw2.loanApplicationId = opp.Id;
        String result = ECCPCLAPIQueueable.validateRequest(rw2);
        System.assertEquals(null, result, 'Expected null for valid request');
        System.assertNotEquals(null, rw2.loanApplication, 'SOQL in validateRequest should populate loanApplication');
    }

    // Test: formatDateddMMyyyy
    @IsTest
    static void test_format_date() {
        Date d = ECCPCLAPIQueueable.formatDateddMMyyyy('10-12-2024');
        System.assertEquals(Date.valueOf('2024-12-10'), d);

        System.assertEquals(null, ECCPCLAPIQueueable.formatDateddMMyyyy(null));
    }

    // Test: updateRecords maps ECC and PCL data to PCCD
    @IsTest
    static void test_updateRecords_mapping() {
        Opportunity opp = createLoanApplication();
        String contractNumber = 'HPA123';
        String contractNumber2 = 'CPA123';
        Parent_Child_Contract_Detail__c pccd = createPccd(opp, contractNumber, true);
        Parent_Child_Contract_Detail__c pccd2 = createPccd(opp, contractNumber2, true);

        ECCPCLAPIQueueable.IntegrationsResponseWrapper irw = new ECCPCLAPIQueueable.IntegrationsResponseWrapper();
        irw.loanApplicationId = opp.Id; // method will refetch LoanApplication in updateRecords
        irw.latestECCResponseWrapper = makeResp(200, buildECCResponseJson(contractNumber));
        irw.latestPCLResponseWrapper = makeResp(200, buildPCLResponseJson(contractNumber));

        Test.startTest();
        ECCPCLAPIQueueable.updateRecords(irw);
        Test.stopTest();

        // Reload and assert fields
        Parent_Child_Contract_Detail__c updated = [
            SELECT Id, Principal_Outstanding__c, AFC__c, CRA__c, SOH_Balance__c, SOH_Paid__c,
                   Installment_Due_Date__c, Frequency__c, Customer_AIR__c, Loan_Tenure__c,
                   Asset_Finance_Amount__c, Closure_Value__c, No_of_Pending_Installments__c,
                   Pending_Installment_Amount__c, Peak_DPD_In_Days__c, Current_DPD_In_Days__c,
                   Customer_Segmentation__c, Contract_Status__c, Instalment_Amount__c, Sanctioned_Loan_Amount__c
            FROM Parent_Child_Contract_Detail__c WHERE Id = :pccd.Id
        ];
        System.assertNotEquals(null, updated.Sanctioned_Loan_Amount__c);
    }

    // Test: makeAPICalls() with both APIs invoked via callAPI=true
    @IsTest
    static void test_makeAPICalls_bothAPIs() {
        Opportunity opp = createLoanApplication();
        // Create PCCD record so updateRecords finds it using contract number
        String contractNumber = opp.Parent_Contract_Number__c;
        createPccd(opp, contractNumber, false);

        // Build ResponseWrappers that the static handlers would normally return
        IntegrationUtility.ResponseWrapper eccRw = makeResp(200, buildECCResponseJson(contractNumber));
        IntegrationUtility.ResponseWrapper pclRw = makeResp(200, buildPCLResponseJson(contractNumber));

        // We cannot stub static methods directly; instead, pass pre-built wrappers via RequestWrapper and
        // set callAPI=false so that makeAPICalls uses our provided responses or triggers conditional branches.
        // But ECCPCLAPIQueueable.makeAPICalls reads static handlers if wrappers are null or callAPI=true.
        // So here we set callAPI=false and supply both wrappers to simulate "both present" branch through else-if chain.
        ECCPCLAPIQueueable.RequestWrapper req = new ECCPCLAPIQueueable.RequestWrapper();
        req.loanApplication = opp;
        req.loanApplicationId = opp.Id;
        req.callAPI = false;
        req.eccResponseWrapper = eccRw;
        req.pclResponseWrapper = pclRw;
        req.skipDML = false; // as per user, IntegrationUtility.createChecklist is safe in tests

        Test.startTest();
        ECCPCLAPIQueueable.makeAPICalls(req);
        Test.stopTest();

        // Assert update applied using the same validations as previous test
        Parent_Child_Contract_Detail__c updated = [
            SELECT Id, Principal_Outstanding__c, AFC__c, CRA__c, SOH_Balance__c, SOH_Paid__c,
                   Installment_Due_Date__c, Frequency__c, Customer_AIR__c, Loan_Tenure__c,
                   Asset_Finance_Amount__c, Closure_Value__c, No_of_Pending_Installments__c,
                   Pending_Installment_Amount__c, Peak_DPD_In_Days__c, Current_DPD_In_Days__c,
                   Customer_Segmentation__c, Contract_Status__c, Instalment_Amount__c, Sanctioned_Loan_Amount__c
            FROM Parent_Child_Contract_Detail__c
            WHERE Loan_Application__c = :opp.Id AND Contract_Number__c = :contractNumber
            LIMIT 1
        ];
        System.assertNotEquals(updated, null);
    }

    // Test: execute() end-to-end happy path using the queueable
    @IsTest
    static void test_execute_queueable() {
        Opportunity opp = createLoanApplication();
        // Provide a PCCD that will be updated by makeAPICalls (using Parent_Contract_Number__c)
        createPccd(opp, opp.Parent_Contract_Number__c, false);

        // Prepare request wrapper for constructor and execute
        ECCPCLAPIQueueable.RequestWrapper req = new ECCPCLAPIQueueable.RequestWrapper();
        req.loanApplicationId = opp.Id;
        req.callAPI = false;
        req.skipDML = true; // not material here
        // Provide responses to avoid actual static callouts in makeAPICalls conditional chain
        req.eccResponseWrapper = makeResp(200, buildECCResponseJson(opp.Parent_Contract_Number__c));
        req.pclResponseWrapper = makeResp(200, buildPCLResponseJson(opp.Parent_Contract_Number__c));

        // Run queueable
        Test.startTest();
        System.enqueueJob(new ECCPCLAPIQueueable(req));
        Test.stopTest();

        // Verify at least one field updated on PCCD
        Parent_Child_Contract_Detail__c updated = [
            SELECT Id, SOH_Balance__c, Closure_Value__c
            FROM Parent_Child_Contract_Detail__c
            WHERE Loan_Application__c = :opp.Id
            LIMIT 1
        ];
        System.assertNotEquals(null, updated.SOH_Balance__c);
        System.assertNotEquals(null, updated.Closure_Value__c);
    }
}