/**
** @author   Sachin Badgujar | 06-12-2023
** @description   This class is for DO Issued Notification to FOS, ABM and Deale
** Modification Log:
** Test class : DOIssuedNotificationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Sachin           	06-12-2023      Initial Version
**
*/
public without sharing class DOIssuedNotificationHandler {
    public static Map<Id,List<Related_Loan_Application__c>> relatedLoanrecordMap = new Map<Id,List<Related_Loan_Application__c>>();
    private static final String EMAIL_REGEX = '^[a-zA-Z0-9._|\\\\%#~`=?&/$^*!}{+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$';
    
    @InvocableMethod(label='DO Issued' 
                     description='This to notify DO issued' category='Notifications')
    /**
     * @description To send do issued notification
     * @param inputVariables  List of InputVariables
     * @return List<OutputVariables>
    */
    public static List<OutputVariables> notifyDOIssued(List<InputVariables> inputVariables) {
        
        OutputVariables flowResult = new OutputVariables();
        Set<String> setLoanApplication = new Set<String>();
        
        for(InputVariables inpVar : inputVariables){
            setLoanApplication.add(inpVar.currentLoanApplicationId);
        }
      
        List<Opportunity> loanApplicationList = [SELECT Id, BE_Code__c, application_id__c, Loan_Account_Number__c,
                                                        Sector__c, Contract_Type__c, Assets_to_be_Disbursed__c
                                                 FROM Opportunity 
                                                 WHERE Id in: setLoanApplication
                                                 WITH SYSTEM_MODE];
        // Bulk fetch related loans in a single query
        relatedLoanrecordMap = getRelatedLoanApplicationsByParent(setLoanApplication);
        // Ensure key exists for all parents to avoid null-pointer access
        for (Opportunity opp : loanApplicationList) {
            if (!relatedLoanrecordMap.containsKey(opp.Id)) {
                relatedLoanrecordMap.put(opp.Id, new List<Related_Loan_Application__c>());
            }
        }
        handleLMSIntegrationStatusUpdate(loanApplicationList);

        return new List<OutputVariables>{flowResult};
     }
    
    /**
     * @description Main handler to handle
     *              - Notify FOS
     *              - Send Dealer email(s) (ABM in CC)
     *              - Send ABM bell notification(s)
     *              - Update Sub Stage to "DO Issued"
     * @param updatedOpportunities List of parent loan applications (Opportunity) to process.
     */
    public static void handleLMSIntegrationStatusUpdate(List<Opportunity> updatedOpportunities) {

        // Getting the IBT verticals and contract types from LMS Mapping custom metadata
        List<String> ibtVerticals = Utility.getLMSMappingMetadataValue('IBT_Verticals')?.split(',') ?? new List<String>();       
        List<String> ibtContractTypes = Utility.getLMSMappingMetadataValue('IBT_Contract_Types')?.split(',') ?? new List<String>();      
        
        // Check if the list is not null and not empty before iterating
        if (updatedOpportunities != null && !updatedOpportunities.isEmpty()) {
            try{

                // Step 1: Collect all parent loan ids, BE codes, and related-loan ids for bulk SOQL.
                // Pre-collect ids/keys for bulk queries and bulk dispatch.
                Set<Id> oppIds = new Set<Id>();
                Set<String> beCodes = new Set<String>();
                Set<Id> relatedIds = new Set<Id>();
                Map<Id, List<Related_Loan_Application__c>> relatedByOppId = new Map<Id, List<Related_Loan_Application__c>>();

                for (Opportunity opp : updatedOpportunities) {
                   
                    oppIds.add(opp.Id);
                    if (String.isNotBlank(opp.BE_Code__c)) {
                        beCodes.add(opp.BE_Code__c);
                    }
                    List<Related_Loan_Application__c> relatedLoanApp = relatedLoanrecordMap != null && relatedLoanrecordMap.containsKey(opp.Id)
                                                                        ? relatedLoanrecordMap.get(opp.Id)
                                                                        : new List<Related_Loan_Application__c>();
                    relatedByOppId.put(opp.Id, relatedLoanApp);

                    if (relatedLoanApp != null) {
                        for (Related_Loan_Application__c rla : relatedLoanApp) {
                            if (rla != null && rla.Id != null) {
                                relatedIds.add(rla.Id);
                            }
                        }
                    }

                }

                // Step 2: Bulk query dealer/asset details for each parent loan application.
                Map<Id, List<Loan_Asset__c>> loanAssetsByOppId = new Map<Id, List<Loan_Asset__c>>();
                if (!oppIds.isEmpty()) {
                    for (Loan_Asset__c la : [
                        SELECT Id,
                               Loan__c,
                               Loan__r.application_id__c,
                               Dealer_Broker_Name__r.Name,
                               Dealer_Broker_Name__r.Dealer_Email__c,
                               LMS_Collateral_Number__c
                        FROM Loan_Asset__c
                        WHERE Loan__c IN :oppIds
                        WITH SYSTEM_MODE
                    ]) {
                      
                        if (!loanAssetsByOppId.containsKey(la.Loan__c)) {
                            loanAssetsByOppId.put(la.Loan__c, new List<Loan_Asset__c>());
                        }
                        loanAssetsByOppId.get(la.Loan__c).add(la);
                    }
                }

                // Step 3: Bulk query DO document checklists for parent + related loans.
                // DO checklist for main + related loan apps (single query, split into maps)
                Map<Id, Id> oppIdToChecklistId = new Map<Id, Id>();
                Map<Id, Id> relatedIdToChecklistId = new Map<Id, Id>();
                if (!oppIds.isEmpty() || !relatedIds.isEmpty()) {
                    for (Document_Checklist__c dc : [ SELECT Id, Loan__c, Related_Loan_Application__c
                                                        FROM Document_Checklist__c
                                                        WHERE document_master__r.document_name__c = :GlobalConstants.DELIVERY_ORDER
                                                        AND (
                                                            (Loan__c IN :oppIds AND Related_Loan_Application__c = null)
                                                            OR
                                                            (Related_Loan_Application__c IN :relatedIds)
                                                        )
                                                        WITH SYSTEM_MODE]) 
                    {
                        if (dc.Related_Loan_Application__c != null) {
                            if (!relatedIdToChecklistId.containsKey(dc.Related_Loan_Application__c)) {
                                relatedIdToChecklistId.put(dc.Related_Loan_Application__c, dc.Id);
                            }
                        } else if (dc.Loan__c != null) {
                            if (!oppIdToChecklistId.containsKey(dc.Loan__c)) {
                                oppIdToChecklistId.put(dc.Loan__c, dc.Id);
                            }
                        }
                    }
                }

                // Step 4: Bulk map BE -> ABM user id for bell notifications.
                // ABM user mapping (BE SAP id -> ABM User Id)
                Map<String, String> beCodeToAbmUserId = new Map<String, String>();
                if (!beCodes.isEmpty()) {
                    for (User_Branch__c ub : [SELECT Id, SAP_ID__c, Manager__r.User__c
                                                FROM User_Branch__c
                                                WHERE SAP_ID__c IN :beCodes
                                                WITH SYSTEM_MODE]) 
                    {
                        if (String.isBlank(ub.SAP_ID__c)) {
                            continue;
                        }

                        String abmUserId = ub.Manager__r != null && ub.Manager__r.User__c != null ? String.valueOf(ub.Manager__r.User__c) : null;
                        if (!String.isBlank(abmUserId) && !beCodeToAbmUserId.containsKey(ub.SAP_ID__c)) {
                            beCodeToAbmUserId.put(ub.SAP_ID__c, abmUserId);
                        }
                    }
                }

                // Step 5: Build all outbound messages in memory (emails + bell notifications + DML updates).
                // Build emails + ABM bell notifications in bulk (single sendEmail call).
                List<Messaging.SingleEmailMessage> allMails = new List<Messaging.SingleEmailMessage>();
                Map<String, List<String>> abmUserIdToLoanIdentifiers = new Map<String, List<String>>();
                List<Opportunity> oppsToUpdateSubStage = new List<Opportunity>();
                // Prefer using already-generated Files (ContentVersion) linked to each checklist.
                // This avoids DMS callouts which can fail on the 2nd+ document within the same transaction
                // due to "You have uncommitted work pending. Please commit or rollback before calling out".
                Set<Id> allChecklistIds = new Set<Id>();
                allChecklistIds.addAll(oppIdToChecklistId.values());
                allChecklistIds.addAll(relatedIdToChecklistId.values());
                Map<Id, Messaging.EmailFileAttachment> attachmentsByChecklistId =
                    ( allChecklistIds.isEmpty() || allChecklistIds.size() > GlobalConstants.ASSET_SIZE )? new Map<Id, Messaging.EmailFileAttachment>() : buildDOAttachmentsByChecklistId(allChecklistIds);

                for (Opportunity opp : updatedOpportunities) {

                    List<Related_Loan_Application__c> relatedLoanApp = relatedByOppId.get(opp.Id);
                    Boolean hasRelatedLoanApplications = relatedLoanApp != null && !relatedLoanApp.isEmpty();

                    // Step 5a: Update local DML list for sub-stage change (done once at the end).
                    // Keep sub-stage in sync for DO issued once checks pass (bulkified update).
                    oppsToUpdateSubStage.add(new Opportunity(
                        Id = opp.Id,
                        Sub_Stage__c = GlobalConstants.DO_ISSUED_SUB_STAGE
                    ));

                    // Step 5b: Notify FOS immediately (DML is deferred in FOSAPIIntegrationHandler until performDML()).
                    // Send notification to FOS directly inside loop (called post-check).
                    sendNotificationToFOS(opp);

                    // Step 5c: Build bell notification identifiers per ABM user
                    // Build ABM bell notification content (bulkified: one per ABM with all loan identifiers).
                    String abmUserId = String.isNotBlank(opp.BE_Code__c) ? beCodeToAbmUserId.get(opp.BE_Code__c) : null;
                    if (!String.isBlank(abmUserId)) {
                        if (!abmUserIdToLoanIdentifiers.containsKey(abmUserId)) {
                            abmUserIdToLoanIdentifiers.put(abmUserId, new List<String>());
                        }
                        String mainIdentifierForBell = buildLoanIdentifier(opp.Loan_Account_Number__c, opp.application_id__c);
                        if (String.isNotBlank(mainIdentifierForBell)) {
                            abmUserIdToLoanIdentifiers.get(abmUserId).add(mainIdentifierForBell);
                        }
                        if (hasRelatedLoanApplications) {
                            for (Related_Loan_Application__c rla : relatedLoanApp) {
                              
                                String relatedIdentifierForBell = buildLoanIdentifier(rla.Loan_Account_Number__c, opp.application_id__c);
                                if (String.isNotBlank(relatedIdentifierForBell)) {
                                    abmUserIdToLoanIdentifiers.get(abmUserId).add(relatedIdentifierForBell);
                                }
                            }
                        }
                    }

                    // Step 5d: Dealer emails are skipped for IBT vertical + contract-type combinations.
                    // If IBT vertical and contract type then no email to dealer/ABM
                    if (ibtVerticals.contains(opp.Sector__c) && ibtContractTypes.contains(opp.Contract_Type__c)) {
                        continue;
                    }
                    if (System.Label.Enable_Email_Message != 'true') {
                        continue;
                    }
                    if (hasRelatedLoanApplications && Integer.valueOf(opp.Assets_to_be_Disbursed__c) >= GlobalConstants.ASSET_SIZE) {
                        system.debug('check');
                        continue;
                    }

                    // Step 5e: Build main + related dealer emails (ABM in CC). Attach DO PDF from checklist.
                    List<Loan_Asset__c> oppLoanAssets = loanAssetsByOppId.get(opp.Id);
                    Loan_Asset__c fallbackLoanAsset = oppLoanAssets[0];

                    // ABM recipient is added via User Id (setTargetObjectId) to avoid address-based limits.
                    // No email-string CC needed.
                    String abmUserIdForEmail = abmUserId;

                    // Main loan email (1 email)
                    Id mainChecklistId = oppIdToChecklistId.get(opp.Id);
                    Messaging.EmailFileAttachment mainAttachment = mainChecklistId != null ? attachmentsByChecklistId.get(mainChecklistId) : null;

                    String mainIdentifier = buildLoanIdentifier(opp.Loan_Account_Number__c, opp.application_id__c);
                    Messaging.SingleEmailMessage mainMail = buildDealerMail(fallbackLoanAsset, mainIdentifier, mainAttachment, abmUserIdForEmail);
                    if (mainMail != null && Integer.valueOf(opp.Assets_to_be_Disbursed__c) <= GlobalConstants.ASSET_SIZE) {
                        allMails.add(mainMail);
                    }

                    // Related loan emails (N emails)
                    if (hasRelatedLoanApplications && Integer.valueOf(opp.Assets_to_be_Disbursed__c) <= GlobalConstants.ASSET_SIZE) {
                        for (Related_Loan_Application__c rla : relatedLoanApp) {
                          
                            Id relatedChecklistId = relatedIdToChecklistId.get(rla.Id);
                            if (relatedChecklistId == null) {
                                continue;
                            }
                            Messaging.EmailFileAttachment attachment = attachmentsByChecklistId.get(relatedChecklistId);
                            
                            // Loan assets exist only on main loan application; related loans may have a different collateral number.
                            // So use the main loan application's dealer asset (fallback).
                            String relatedIdentifier = buildLoanIdentifier(rla.Loan_Account_Number__c, opp.application_id__c);
                            Messaging.SingleEmailMessage relatedMail = buildDealerMail(fallbackLoanAsset, relatedIdentifier, attachment, abmUserIdForEmail);
                            if (relatedMail != null) {
                                allMails.add(relatedMail);
                            }
                        }
                    }
                }

                // Step 6: Send all emails in a single call
               if(!allMails.isEmpty() && allMails.size() <= (Limits.getLimitEmailInvocations() - Limits.getEmailInvocations()) && System.Label.Enable_Email_Message == 'true'){
                    Messaging.sendEmail(allMails);
                }

                // Send ABM bell notifications in bulk.
                sendBellNotificationsBulk(abmUserIdToLoanIdentifiers);

                if (!oppsToUpdateSubStage.isEmpty()) {
                    update as system oppsToUpdateSubStage;
                }

            }
            catch (Exception e) {
                Log.error('DO Issued Notification Error ' + e.getMessage(),Log.SeverityType.HIGH);
            }finally{
                Log.saveLogs();
                 // Step 7: Perform any deferred DML for FOS integration.
                FOSAPIIntegrationHandler.performDML();
                // Perform deferred DML after all callouts are complete
                DMSGetDocumentHandler.performDML();

            }
        }
    }

    // Used for email subject/body placeholder replacement.
    // Format required: ApplicationId__c - LoanAccountNumber (dash separated)
    /**
     * @description Builds a human-readable identifier string used in email subject/body and bell notifications.
     *              Format: `application_id__c - loanAccountNumber` (dash separated).
     * @param loanAccountNumber Loan account number (main or related)
     * @param applicationId Application Id (parent loan application's `application_id__c`)
     * @return A formatted identifier string or blank if both inputs are blank.
     */
    private static String buildLoanIdentifier(String loanAccountNumber, String applicationId) {
        List<String> parts = new List<String>();
        if (String.isNotBlank(applicationId)) {
            parts.add(applicationId);
        }
        if (String.isNotBlank(loanAccountNumber)) {
            parts.add(loanAccountNumber);
        }
        return parts.isEmpty() ? '' : String.join(parts, ' - ');
    }
    
    /**
* @description Method for Notification to FOS
* @author Sachin Badgujar | 06-12-2023 
* @param opp
**/
    private static void sendNotificationToFOS(Opportunity opp) {
        // Send notification to FOS
        if(opp != null){
            CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(opp.application_id__c, GlobalConstants.REQUEST_INFO_DO_ISSUED);     
            CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo, GlobalConstants.REQUEST_INFO_DO_ISSUED_SUCCESSFULLY);
            CustomAPIResponse notifyRequest = new CustomAPIResponse(GlobalConstants.SUCCESS,data);
            FOSAPIIntegrationHandler.deferDML();
            FOSAPIIntegrationHandler.sendNotification(opp.id, notifyRequest);
        }
    }
    
    /**
* @description Method for Notification to ABMB
* @author Sachin Badgujar | 06-12-2023 
* @param opp 
**/    
    public static void sendNotificationToABM(Opportunity opp) {
        if (opp != null) {
            
            // BE user are not part of SF hence we will use their SAP ID to identify them individually
            Map<String,Map<String,String>> userHierarchyMap = new Map<String,Map<String,String>>(); // Used to hold each user hierarchy till top
            Map<String,String> tempMap = new Map<String,String>();
            Map<String,List<String>> abmMap = new Map<String,List<String>>(); // NOTE stateful  holds the ABM Id for BE and list of Application Number for which reminder needs to go out
            // Notification to be on page
            Map<String, Object> pageRef = new Map<String, Object>{'type' => 'standard__namedPage',
                'attributes' => new Map<String, Object>{'pageName' => 'home'}};
                    for(User_Branch__c ub : [SELECT Id, Manager__r.User__c, Role__c, User__c, SAP_ID__c 
                                             FROM User_Branch__c 
                                             WHERE SAP_ID__c =: opp.BE_Code__c WITH SYSTEM_MODE]){
                                                 tempMap.put('abmID',ub.Manager__r?.User__c);
                                                 userHierarchyMap.put(ub?.SAP_ID__c,tempMap);
                                             }

            // ABM This block helps me to create a map of ABM Id -> List of Application number which require reminder notification.
            String abmId = userHierarchyMap.containsKey(opp?.BE_Code__c) ? userHierarchyMap.get(opp?.BE_Code__c).get('abmID') : '';

            if(!String.isBlank(abmId)){
                if(abmMap.containsKey(abmId)){
                    abmMap.get(abmId).add(opp.Loan_Account_Number__c); 
                }
                else{
                    abmMap.put(abmId,new List<String>{opp.Loan_Account_Number__c});
                }
            }
            //Custom notification 
            CustomNotificationType notificationType = [SELECT Id, DeveloperName 
                                                       FROM CustomNotificationType 
                                                       WHERE DeveloperName='Custom_Notification' WITH SYSTEM_MODE]; 
           
            if (abmMap != null && !abmMap.isEmpty()) {
                for(String abmIdValue : abmMap.keySet() ){
                    Messaging.CustomNotification notification = new Messaging.CustomNotification();
                    notification.setTitle(GlobalConstants.REQUEST_INFO_DO_ISSUED_SUCCESSFULLY);
                    notification.setBody(System.Label.DO_Issue_Notification_ABM +' '+ opp.application_id__c); //TODO Max Characters 750
                    notification.setNotificationTypeId(notificationType.Id);
                    notification.setTargetPageRef(JSON.serialize(pageRef)); // pass page ref to component
                    if(System.Label.Enable_Bell_Notification  == 'true'){
                        notification.send(new Set<String>{abmIdValue});
                    }
                }
            }
        }
    }
    
    /**
* @description For send Email To Dealer
* @author Sachin Badgujar | 06-12-2023 
* @param oppDeal 
**/    
    // Deprecated: emails are built/sent in bulk from handleLMSIntegrationStatusUpdate.
    public static void sendEmailToDealer(Opportunity oppDeal) { }
    
    /**
* @description Method to generate email with body and all
* @author Sachin Badgujar | 06-12-2023 
* @param oppid 
* @param loanAsset
* @return Messaging.SingleEmailMessage 
**/
    // Backward-compatible signature used by DOIssuedNotificationHandlerTest.
    // This helper is not used in the bulk path; it simply builds one dealer mail for the main loan.
    public static Messaging.SingleEmailMessage mailFormat(String oppid, Loan_Asset__c loanAsset){
        if (oppid == null || loanAsset == null) {
            return null;
        }
        Opportunity oppDeal = [
            SELECT Id, application_id__c, Loan_Account_Number__c, BE_Code__c
            FROM Opportunity
            WHERE Id = :oppid
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        // Prefer ABM by User Id (via BE -> User_Branch mapping) to avoid address-based limits.
        String abmUserIdForEmail;
        if (String.isNotBlank(oppDeal.BE_Code__c)) {
            List<User_Branch__c> ubs = [
                SELECT Id, Manager__r.User__c
                FROM User_Branch__c
                WHERE SAP_ID__c = :oppDeal.BE_Code__c
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            if (!ubs.isEmpty() && ubs[0].Manager__r != null && ubs[0].Manager__r.User__c != null) {
                abmUserIdForEmail = String.valueOf(ubs[0].Manager__r.User__c);
            }
        }

        // ABM recipient is added via User Id (setTargetObjectId) to avoid address-based limits.
        // No email-string CC needed.
        Id checklistId;
        List<Document_Checklist__c> docCheckList = [
            SELECT Id
            FROM Document_Checklist__c
            WHERE document_master__r.document_name__c = :GlobalConstants.DELIVERY_ORDER
              AND Loan__c = :oppDeal.Id
              AND Related_Loan_Application__c = null
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (!docCheckList.isEmpty()) {
            checklistId = docCheckList[0].Id;
        }
        Messaging.EmailFileAttachment attachment = checklistId != null ? buildDOAttachment(checklistId) : null;
        String identifier = buildLoanIdentifier(oppDeal.Loan_Account_Number__c, oppDeal.application_id__c);
        return buildDealerMail(loanAsset, identifier, attachment, abmUserIdForEmail);
    }
    /**
    * @description Fetches Related_Loan_Application__c records for the provided parent record.
    * @param parentLoanApplicationId the Id of the parent loan application
    */
    public static Map<Id, List<Related_Loan_Application__c>> getRelatedLoanApplicationsByParent(Set<String> parentLoanIdList) {
        Map<Id, List<Related_Loan_Application__c>> relatedLoanMap = new Map<Id, List<Related_Loan_Application__c>>();
        List<Related_Loan_Application__c> relatedLoanRecords = new List<Related_Loan_Application__c>();
        if (parentLoanIdList == null || parentLoanIdList.isEmpty()) {
            return relatedLoanMap;
        }
        // Use utility query (as requested) for multi-asset
        List<String> escapedIds = new List<String>();
        for (String idStr : parentLoanIdList) {
            if (String.isNotBlank(idStr)) {
                escapedIds.add('\'' + String.escapeSingleQuotes(idStr) + '\'');
            }
        }
        if (escapedIds.isEmpty()) {
            return relatedLoanMap;
        }
        String filterCondition = 'Parent_Loan_Application__c IN (' + String.join(escapedIds, ',') + ')';
        relatedLoanRecords = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null,filterCondition);

        for(Related_Loan_Application__c relatedLoan : relatedLoanRecords){
            if(relatedLoanMap.containsKey(relatedLoan.Parent_Loan_Application__c)){
                 relatedLoanMap.get(relatedLoan.Parent_Loan_Application__c).add(relatedLoan);
             } else {
                 relatedLoanMap.put(relatedLoan.Parent_Loan_Application__c, new List<Related_Loan_Application__c>{relatedLoan});
             }
        }
        return relatedLoanMap;
    }
    
    /**
     * @description Returns true when any related loan is still pending LMS integration.
     * @param relatedLoanList Related loan applications for a parent loan.
     * @return True if at least one related loan has an LMS status other than success.
     */
    public static boolean getRelatedLoanstatus(List<Related_Loan_Application__c> relatedLoanList){
        Boolean isLMSPending =false;
        for(Related_Loan_Application__c relatedLoan : relatedLoanList){
            if(relatedLoan.LMS_Integration_Status__c != GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL){
                isLMSPending = true;
                break;
            }
        }
        return isLMSPending;
    }

    /**
     * @description Builds the Delivery Order PDF attachment by calling the document viewer service
     *              for the provided document checklist record.
     * @param docChecklistId `Document_Checklist__c` Id for the DO document.
     * @return Email attachment (PDF) or null when content is unavailable.
     */
    private static Messaging.EmailFileAttachment buildDOAttachment(Id docChecklistId) {
        if (docChecklistId == null) {
            return null;
        }
        DocumentViewerController.ResultWrapper result = DocumentViewerController.getDocument(docChecklistId);
        if (result == null || result.base64 == null) {
            return null;
        }
        Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
        attachment.setFileName(GlobalConstants.ATTACHMENT_NAME_AND_EXTENTION);
        attachment.setBody(EncodingUtil.base64Decode(result.base64));
        return attachment;
    }

    /**
     * @description Builds DO PDF attachments by fetching documents from DMS.
     *              Uses deferred DML pattern to avoid "uncommitted work pending" errors
     *              when making multiple callouts for related loan documents.
     *
     * @param checklistIds Set of `Document_Checklist__c` Ids.
     * @return Map of checklistId -> EmailFileAttachment (PDF).
     */
    private static Map<Id, Messaging.EmailFileAttachment> buildDOAttachmentsByChecklistId(Set<Id> checklistIds) {
        Map<Id, Messaging.EmailFileAttachment> attachmentsByChecklistId = new Map<Id, Messaging.EmailFileAttachment>();
        if (checklistIds == null || checklistIds.isEmpty()) {
            return attachmentsByChecklistId;
        }

        // Query all checklist records in bulk to get DMS identifiers
        Map<Id, Document_Checklist__c> checklistMap = new Map<Id, Document_Checklist__c>([
            SELECT Id, DMS_Identifier__c, Applicant__c, Loan__c, 
                   Related_Loan_Application__c, Content_Type__c
            FROM Document_Checklist__c
            WHERE Id IN :checklistIds
            WITH SYSTEM_MODE
        ]);

        // Defer DML to allow multiple callouts without "uncommitted work pending" errors
        DMSGetDocumentHandler.deferDML();

        // Fetch documents for each checklist
        for (Id checklistId : checklistIds) {
            Document_Checklist__c dc = checklistMap.get(checklistId);
            if (dc == null) {
                continue;
            }

            try {
                Blob documentContent = fetchDocumentContent(dc);
                if (documentContent != null) {
                    Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                    attachment.setFileName(GlobalConstants.ATTACHMENT_NAME_AND_EXTENTION);
                    attachment.setBody(documentContent);
                    attachmentsByChecklistId.put(checklistId, attachment);
                }
            } catch (Exception e) {
                // Log error but continue processing other documents
                Log.error('Failed to fetch DO document for checklist ' + checklistId + ': ' + e.getMessage(), Log.SeverityType.MEDIUM);
            }
        }
        return attachmentsByChecklistId;
    }

    /**
     * @description Fetches document content from DMS or GCP based on available identifiers.
     *              This method makes external callouts - ensure DML is deferred before calling.
     *
     * @param dc Document_Checklist__c record with DMS/GCP identifiers.
     * @return Blob containing the document content, or null if fetch fails.
     */
    private static Blob fetchDocumentContent(Document_Checklist__c dc) {
        if (dc == null) {
            return null;
        }

        // Try DMS first if identifier exists
        if (String.isNotBlank(dc.DMS_Identifier__c)) {
            IntegrationUtility.ResponseWrapper response = DMSGetDocumentHandler.getDMSDocument(dc.Id);
            if (response != null && response.statusCode == 200 && String.isNotBlank(response.response)) {
                DocumentViewerController.cls_NGOGetDocumentBDOResponse dmsResponse = 
                    (DocumentViewerController.cls_NGOGetDocumentBDOResponse) JSON.deserialize(
                        response.response, 
                        DocumentViewerController.cls_NGOGetDocumentBDOResponse.class
                    );
                if (dmsResponse?.NGOGetDocumentBDOResponse?.docContent != null) {
                    return EncodingUtil.base64Decode(dmsResponse.NGOGetDocumentBDOResponse.docContent);
                }
            }
        }

        return null;
    }

    /**
     * @description Builds an outbound email to the dealer and (optionally) adds ABM as an internal recipient
     *              using `setTargetObjectId` (avoids address-based limits for ABM).
     * @param loanAsset Loan asset record containing dealer account relationship and dealer email.
     * @param applicationId Identifier text used in subject/body (already formatted by caller).
     * @param attachment Delivery Order PDF attachment; may be null.
     * @param abmUserId ABM `User` Id to include as recipient; may be null/blank.
     * @return Prepared email message, or null when dealer email is missing/invalid.
     */
    private static Messaging.SingleEmailMessage buildDealerMail(Loan_Asset__c loanAsset, String applicationId, Messaging.EmailFileAttachment attachment, String abmUserId) {
        if (loanAsset == null || loanAsset.Dealer_Broker_Name__r == null) {
            return null;
        }
        String dealerEmail = (String)loanAsset.Dealer_Broker_Name__r.get('Dealer_Email__c');
        if (!isValidEmail(dealerEmail)) {
            return null;
        }
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new String[] { dealerEmail });
        if (!String.isBlank(abmUserId)) {
            mail.setTargetObjectId(Id.valueOf(abmUserId));
            mail.setTreatTargetObjectAsRecipient(true);
            mail.setSaveAsActivity(false);
        }

        String dealerName = loanAsset.Dealer_Broker_Name__r.Name;
        String body = System.Label.DO_Issue_Notification;
        body = body.replace('[DEALER_NAME]', String.isBlank(dealerName) ? 'Dealer' : dealerName)
                   .replace('[APPLICATION_ID]', String.isBlank(applicationId) ? '' : applicationId);
        mail.setPlainTextBody(body);

        String subj = System.Label.DO_Issue_Notification_Subject;
        subj = subj.replace('[APPLICATION_ID]', String.isBlank(applicationId) ? '' : applicationId);
        mail.setSubject(subj);
        mail.setOrgWideEmailAddressId(Utility.getOrgWideEmailId());
        if (attachment != null) {
            mail.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
        }
        return mail;
    }

    /**
     * @description Validates email format using a regex.
     * @param email Email address value.
     * @return True if the email is non-blank and matches the configured pattern.
     */
    private static Boolean isValidEmail(String email) {
        if (String.isBlank(email)) {
            return false;
        }
        Pattern p = Pattern.compile(EMAIL_REGEX);
        return p.matcher(email).matches();
    }


    /**
     * @description Sends ABM bell notifications in bulk mode.
     *              Input is ABM userId -> identifiers list. The method converts it to
     *              identifier -> recipients and sends one notification per identifier
     *              to a set of ABM recipients.
     *
     * @param abmUserIdToLoanIdentifiers Map of ABM UserId -> list of loan identifiers
     */
    private static void sendBellNotificationsBulk(Map<String, List<String>> abmUserIdToLoanIdentifiers) {

        CustomNotificationType notificationType;
        if (System.Label.Enable_Bell_Notification == 'true') {
            notificationType = [
                SELECT Id, DeveloperName
                FROM CustomNotificationType
                WHERE DeveloperName = 'Custom_Notification'
                WITH SYSTEM_MODE
                LIMIT 1
            ];
        }
        
        if ( notificationType == null
            || abmUserIdToLoanIdentifiers == null
            || abmUserIdToLoanIdentifiers.isEmpty()
            || System.Label.Enable_Bell_Notification != 'true'
        ) {
            return;
        }

        Map<String, Object> pageRef = new Map<String, Object>{
            'type' => 'standard__namedPage',
            'attributes' => new Map<String, Object>{ 'pageName' => 'home' }
        };

        Map<String, Set<String>> identifierToRecipients = new Map<String, Set<String>>();
        for (String abmUserIdKey : abmUserIdToLoanIdentifiers.keySet()) {
            if (String.isBlank(abmUserIdKey)) {
                continue;
            }
            List<String> identifiers = abmUserIdToLoanIdentifiers.get(abmUserIdKey);
            if (identifiers == null || identifiers.isEmpty()) {
                continue;
            }
            for (String identifier : identifiers) {
                
                if (!identifierToRecipients.containsKey(identifier)) {
                    identifierToRecipients.put(identifier, new Set<String>());
                }
                identifierToRecipients.get(identifier).add(abmUserIdKey);
            }
        }

        for (String identifier : identifierToRecipients.keySet()) {
            Set<String> recipients = identifierToRecipients.get(identifier);
            if (recipients == null || recipients.isEmpty()) {
                continue;
            }
            Messaging.CustomNotification notification = new Messaging.CustomNotification();
            notification.setTitle(GlobalConstants.REQUEST_INFO_DO_ISSUED_SUCCESSFULLY);
            notification.setBody(System.Label.DO_Issue_Notification_ABM + ' ' + identifier);
            notification.setNotificationTypeId(notificationType.Id);
            notification.setTargetPageRef(JSON.serialize(pageRef));
            notification.send(recipients);
        }
    }

    /**
    * @description wrapper for input variable from flow
    */
    public class InputVariables{
        @InvocableVariable
        public Id currentLoanApplicationId;
    }
    
    /** @description wrapper for output variable to flow */
    public class OutputVariables{
        @InvocableVariable public String returnMessage;
    }
}