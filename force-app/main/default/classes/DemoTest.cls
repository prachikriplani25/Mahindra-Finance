public class DemoTest {
    
    public static Map<String, String> getSalesUsersBkup3(String beCode) {
        Map<String, String> returnSalesUsers = new Map<String, String>();
        List<User_Branch__c> userBranchList = ApprovalUtility.getManagerHierarchyList(beCode);            
        
        for (User_Branch__c branchRec : userBranchList) {
            
            // 1. Safely collect all 5 manager levels into a single list
            List<User_Branch__c> hierarchyLevels = new List<User_Branch__c>{
                branchRec.Manager__r,
                    branchRec.Manager__r?.Manager__r,
                    branchRec.Manager__r?.Manager__r?.Manager__r,
                    branchRec.Manager__r?.Manager__r?.Manager__r?.Manager__r,
                    branchRec.Manager__r?.Manager__r?.Manager__r?.Manager__r?.Manager__r
                    };
                        
                        // 2. Loop through the levels and build the map dynamically
                        for (User_Branch__c mgr : hierarchyLevels) {
                            if (mgr?.User__c != null) {
                                String mapKey = mgr.User__r.Name + ' - (' + mgr.Role_By_Job_Contract__c + ') - (' + mgr.SAP_ID__c + ')';
                                returnSalesUsers.put(mapKey, mgr.User__c);
                            }
                        }
        }
        
        System.debug('=== SALES USERS DEBUG START ===');
        System.debug('Total Users Found in Map: ' + returnSalesUsers.size());        
        for (String mapKey : returnSalesUsers.keySet()) {
            System.debug('User Info: ' + mapKey + ' ===> User ID: ' + returnSalesUsers.get(mapKey));
        }
        System.debug('=== SALES USERS DEBUG END ===');
        return returnSalesUsers;
    }
    
    public static Map<String, String> getSalesUsers2(String beCode) {
        Map<String, String> returnSalesUsers = new Map<String, String>();
        List<User_Branch__c> userBranchList = ApprovalUtility.getManagerHierarchyList(beCode);
        
        for (User_Branch__c branchRec : userBranchList) {
            // Level 1
            if (branchRec.Manager__r?.User__c != null) {
                returnSalesUsers.put(branchRec.Manager__r.User__r.Name + ' - (' + branchRec.Manager__r.Role_By_Job_Contract__c + ') - (' + branchRec.Manager__r.SAP_ID__c + ')', branchRec.Manager__r.User__c);
            }
            // Level 2
            if (branchRec.Manager__r?.Manager__r?.User__c != null) {
                returnSalesUsers.put(branchRec.Manager__r.Manager__r.User__r.Name + ' - (' + branchRec.Manager__r.Manager__r.Role_By_Job_Contract__c + ') - (' + branchRec.Manager__r.Manager__r.SAP_ID__c + ')', branchRec.Manager__r.Manager__r.User__c);
            }
            // Level 3
            if (branchRec.Manager__r?.Manager__r?.Manager__r?.User__c != null) {
                returnSalesUsers.put(branchRec.Manager__r.Manager__r.Manager__r.User__r.Name + ' - (' + branchRec.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c + ') - (' + branchRec.Manager__r.Manager__r.Manager__r.SAP_ID__c + ')', branchRec.Manager__r.Manager__r.Manager__r.User__c);
            }
            // Level 4
            if (branchRec.Manager__r?.Manager__r?.Manager__r?.Manager__r?.User__c != null) {
                returnSalesUsers.put(branchRec.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name + ' - (' + branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c + ') - (' + branchRec.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c + ')', branchRec.Manager__r.Manager__r.Manager__r.Manager__r.User__c);
            }
            // Level 5
            if (branchRec.Manager__r?.Manager__r?.Manager__r?.Manager__r?.Manager__r?.User__c != null) {
                returnSalesUsers.put(branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name + ' - (' + branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c + ') - (' + branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c + ')', branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__c);
            }
        }
        System.debug('=== SALES USERS DEBUG START ===');
        System.debug('Total Users Found in Map: ' + returnSalesUsers.size());
        for (String mapKey : returnSalesUsers.keySet()) {
            System.debug('User Info: ' + mapKey + ' ===> User ID: ' + returnSalesUsers.get(mapKey));
        }
        System.debug('=== SALES USERS DEBUG END ===');
        return returnSalesUsers;
    }
    
    public static Map<String, String> getSalesUsers(String beCode){
        Map<String, String> returnSalesUsers = new Map<String, String>();
        List<User_Branch__c> userBranchList = ApprovalUtility.getManagerHierarchyList(beCode);
        for (User_Branch__c branchRec : userBranchList) {
            // Level 1
            User_Branch__c l1 = branchRec.Manager__r;
            if (l1?.User__c != null) {
                returnSalesUsers.put(
                    Role_Hierarchy__mdt.getInstance(l1.Role_By_Job_Contract__c).Level__c + ' ==> ' +  //just for testing
                    l1.User__r.Name + ' - (' + l1.Role_By_Job_Contract__c + ') - (' + l1.SAP_ID__c + ')',
                    l1.User__c
                );
            }
            
            // Level 2
            User_Branch__c l2 = l1?.Manager__r;
            if (l2?.User__c != null) {
                returnSalesUsers.put(
                    Role_Hierarchy__mdt.getInstance(l2.Role_By_Job_Contract__c).Level__c + ' ==> ' +  //just for testing
                    l2.User__r.Name + ' - (' + l2.Role_By_Job_Contract__c + ') - (' + l2.SAP_ID__c + ')',
                    l2.User__c
                );
            }
            
            // Level 3
            User_Branch__c l3 = l2?.Manager__r;
            if (l3?.User__c != null) {
                returnSalesUsers.put(
                    Role_Hierarchy__mdt.getInstance(l3.Role_By_Job_Contract__c).Level__c + ' ==> ' +  //just for testing
                    l3.User__r.Name + ' - (' + l3.Role_By_Job_Contract__c + ') - (' + l3.SAP_ID__c + ')',
                    l3.User__c
                );
            }
            
            // Level 4
            User_Branch__c l4 = l3?.Manager__r;
            if (l4?.User__c != null) {
                returnSalesUsers.put(
                    Role_Hierarchy__mdt.getInstance(l4.Role_By_Job_Contract__c).Level__c + ' ==> ' +  //just for testing
                    l4.User__r.Name + ' - (' + l4.Role_By_Job_Contract__c + ') - (' + l4.SAP_ID__c + ')',
                    l4.User__c
                );
            }
            
            // Level 5
            User_Branch__c l5 = l4?.Manager__r;
            if (l5?.User__c != null) {
                returnSalesUsers.put(
                    Role_Hierarchy__mdt.getInstance(l5.Role_By_Job_Contract__c).Level__c + ' ==> ' +  //just for testing
                    l5.User__r.Name + ' - (' + l5.Role_By_Job_Contract__c + ') - (' + l5.SAP_ID__c + ')',
                    l5.User__c
                );
            }
        }
        System.debug('=== SALES USERS DEBUG START ===');
        System.debug('Total Users Found in Map: ' + returnSalesUsers.size());
        for (String mapKey : returnSalesUsers.keySet()) {
            System.debug('User Info: ' + mapKey + ' ===> User ID: ' + returnSalesUsers.get(mapKey));
        }
        System.debug('=== SALES USERS DEBUG END ===');
        return returnSalesUsers;
    }
    
    public static void emailTestScript(){
        // 1. SET YOUR MOCK VARIABLES HERE TO TEST
        String action = 'generatedocuments';
        String applicationId = '0067200000Kdvz0AAB';
        
        // 2. MAIN LOGIC
        String status;
        String queryAction = action == GlobalConstants.ACTION_INITIATE_REVOKEESTAMP ? 'initiateestamp' : action == GlobalConstants.ACTION_INITIATE_REVOKEESIGN ? 'initiateesign' : action;
        String fieldSetName = DocumentService.getFieldSetByAction(queryAction);        
        String actionField = DocumentService.getIsRequiredFieldByAction(queryAction);
        
        List<Document_Checklist__c> documentChecklistRecords = DocumentService.getDocumentChecklistByAction(applicationId, actionField);
        String message = DocumentService.getDocCheckListStatusByActionFOS(documentChecklistRecords, queryAction);
        
        Set<Id> updatedDocCheckListIds = new Set<Id>();
        for(Document_Checklist__c docCheck: documentChecklistRecords){
            updatedDocCheckListIds.add(docCheck.Id);
        }
        
        if(message == GlobalConstants.ALL_COMPLETED || message == GlobalConstants.PARTIALLY_COMPLETED){
            status = GlobalConstants.SUCCESS;
        } else {
            status = GlobalConstants.FAILURE;
        }
        
        documentchecklistRecords = DocumentService.getDocCheckListRecordByFieldSetName(fieldSetName, updatedDocCheckListIds);
        List<Opportunity> loanApplicationList = Utility.getLoanApplicationExternalId(applicationId);
        
        // Variable to hold Base64 data
        String base64Data = '';
        
        if(!loanApplicationList.isEmpty()){
            
            // Step A: Fetch Base64 FIRST
            if(status == GlobalConstants.SUCCESS && loanApplicationList[0].Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW){                
                String whichDoc = App_Constants__mdt.getInstance('Email_API_dealerLoanApprovalLetter').Value__c;
                List<Document_Checklist__c> docList = [SELECT Id FROM Document_Checklist__c 
                                                       WHERE Loan__c = :loanApplicationList[0].Id                                                    
                                                       AND Document_Name__c = :whichDoc 
                                                       AND Active__c = true
                                                       ORDER BY CreatedDate DESC LIMIT 1];
                
                Id docId = docList.isEmpty() ? null : docList[0].Id;
                if(docId != null) {
                    base64Data = EmailAPIIntegrationHandler.getBase64forAttachment(docId);
                }
            }
            
            // Step B: Send FOS Notification (Synchronous DML/Callout)
            CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(loanApplicationList[0].Application_Id__c, action);
            FOSAPIIntegrationHandler.sendNotification(
                loanApplicationList[0].Id, 
                new CustomAPIResponse(status, new CustomAPIResponse.Data(requestInfo, message, documentchecklistRecords, false))
            );
            
            // Step C: Execute Email Logic (Inlined from callEmail method)
            if(status == GlobalConstants.SUCCESS && loanApplicationList[0].Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW) { // <--- FIXED MISSING BRACKET HERE
                EmailAPIIntegrationHandler emailHandlerFinal = new EmailAPIIntegrationHandler(loanApplicationList[0].Id, base64Data);
                emailHandlerFinal.processEmailNotification();
            }
        }
    }
}