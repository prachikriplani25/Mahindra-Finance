public without sharing class BulkApprovalController {

// Inner wrapper class for UI consumption
    public class ApplicationApprovalDetails {
        @AuraEnabled public Id loanApplicationId { get; set; }
        @AuraEnabled public Opportunity loanApplication { get; set; }
        @AuraEnabled public Approval__c approvalRec { get; set; }
        @AuraEnabled public Id approvalId { get; set; }
        @AuraEnabled public String applicationId { get; set; }
        @AuraEnabled public String applicationLink { get; set; }
        @AuraEnabled public String lastApproverComment { get; set; }
        @AuraEnabled public String lastApproverCommentBy { get; set; }
        @AuraEnabled public String lastApproverCommentDate { get; set; }
        @AuraEnabled public String breTrigger { get; set; }
        @AuraEnabled public String repaymentMode { get; set; }

        // Vehicle information
        @AuraEnabled public String vehicleModel { get; set; }           // Loan_Asset__c.Variant__r.Model__c
        @AuraEnabled public Decimal ltv { get; set; }                   // BRE Output LTV__c
        @AuraEnabled public Integer tenure { get; set; }                // BRE Output Tenure__c
        @AuraEnabled public Decimal offerRate { get; set; }             // BRE Output Offer_Rate__c
        @AuraEnabled public Decimal customerRateAIR { get; set; }       // From Approval or fallback scheme rate
        @AuraEnabled public Decimal bankRate { get; set; }              // From Repayment_Detail__c.Bank_Rate__c
        @AuraEnabled public Decimal processingChargesOffered { get; set; } // BRE Output Processing_Fee__c or Offered
        @AuraEnabled public Decimal processingChargesActual { get; set; }  // Actual charges if stored elsewhere
        @AuraEnabled public String mls { get; set; }                    // Mahindra Loan Suraksha - Yes/No
        @AuraEnabled public String mas { get; set; }                    // Mahindra Arogya Suraksha - Yes/No

        // Wrapper additions for Applicant/Bureau mapping
        @AuraEnabled public String m1Customer { get; set; }             // Applicant__c.M1_Customer__c
        @AuraEnabled public String applicantCibil { get; set; }         // CIBIL for Applicant
        @AuraEnabled public String coApplicantCibil { get; set; }       // CIBIL for Co-Applicant
        @AuraEnabled public Boolean isReApproval { get; set; }
        @AuraEnabled public Boolean isReferred { get; set; }
                  // Application for Re-approval
        @AuraEnabled public String deviationFilter { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static List<ApplicationApprovalDetails> getApplicationApprovalDetails() {
        List<ApplicationApprovalDetails> result = new List<ApplicationApprovalDetails>();
        
    // Query applications in bulk with needed children (limit each child set to latest/first as earlier)
        // Get the current user's sales level first
        User_Branch__c currentUserBranch = ApprovalUtility.getEmployeeMaster(UserInfo.getUserId());
        String currentUserLevel = '';
        if (currentUserBranch != null && currentUserBranch.Sales_User_Level__c != null) {
            currentUserLevel = currentUserBranch.Sales_User_Level__c;
        }
        
        List<Opportunity> apps = [
            SELECT Id, Repayment_Mode__c, BRE_Trigger__c,Credit_Approver__c,Credit_Approver__r.Name,Application_Id__c
                , (SELECT Id, Name, Applicant_Type__c  FROM Applicants__r)
                , (SELECT Id, LTV__c, Tenure__c, M1_Customer__c, Final_BRE_Output__c  FROM BRE_Outputs__r WHERE Final_BRE_Output__c = true ORDER BY CreatedDate DESC LIMIT 1)
                , (SELECT Id, Customer_AIR__c, Bank_Rate__c, Rate__c  FROM Repayment_Details__r ORDER BY CreatedDate DESC LIMIT 1)
                , (SELECT Id,Highest_Sales_Approving_Authority_Level__c,Referred_To__c,Approval_Status__c,Approver__c,Type__c, Offered_Processing_Charges__c, Requested_Processing_Charges__c  FROM Approvals__r ORDER BY CreatedDate DESC LIMIT 2)
                , (SELECT Id, Variant__c, Variant__r.Asset_Type__C  FROM Loan_Assets__r LIMIT 1)
            FROM Opportunity WHERE Credit_Approver__c = :UserInfo.getUserId() AND
             Credit_Approval_Status__c NOT IN ('Approved', 'Rejected', 'Send Back', 'Recalled','Refer')
            AND Is_Final_Approval__c = true 
            AND Credit_Approver__c != null
            AND RecordType.DeveloperName != 'OneApp'
            WITH SYSTEM_MODE ORDER BY LastModifiedDate ASC];

        // Collect Applicant Ids for Bureau lookup across all apps
        Set<Id> applicantIds = new Set<Id>();
        // Map for later MAS/MLS lookups
        Set<Id> loanAssetIds = new Set<Id>();
        // Temp storage of app by id
        Map<Id, Opportunity> appById = new Map<Id, Opportunity>();
        for (Opportunity app : apps) {
            appById.put(app.Id, app);
            for (Applicant__c ap : app.Applicants__r) {
                applicantIds.add(ap.Id);
            }
            if (!app.Loan_Assets__r.isEmpty()) {
                loanAssetIds.add(app.Loan_Assets__r[0].Id);
            }
        }

        // Latest Bureau per Applicant (first by CreatedDate DESC)
        Map<Id, Bureau_Response__c> applicantToBureau = new Map<Id, Bureau_Response__c>();
        if (!applicantIds.isEmpty()) {
            for (Bureau_Response__c br : [
                SELECT Id, Applicant__c, CIBIL_Score__c, Credit_Score__c
                FROM Bureau_Response__c
                WHERE Applicant__c IN :applicantIds
                ORDER BY CreatedDate DESC
            ]) {
                if (!applicantToBureau.containsKey(br.Applicant__c)) {
                    applicantToBureau.put(br.Applicant__c, br);
                }
            }
        }

        // Add-On products for captured first loan assets
        Map<Id, List<Add_On_Product__c>> assetIdToAddOns = new Map<Id, List<Add_On_Product__c>>();
        if (!loanAssetIds.isEmpty()) {
            for (Add_On_Product__c aop : [
                SELECT Id, Name, Loan_Asset__c, Add_On_Product_Type__c, Premium__c
                FROM Add_On_Product__c
                WHERE Loan_Asset__c IN :loanAssetIds
            ]) {
                List<Add_On_Product__c> lst = assetIdToAddOns.get(aop.Loan_Asset__c);
                if (lst == null) {
                    lst = new List<Add_On_Product__c>();
                    assetIdToAddOns.put(aop.Loan_Asset__c, lst);
                }
                lst.add(aop);
            }
        }

        // Latest approver comment per Approval Id (collect approvals)
        Set<Id> approvalIds = new Set<Id>();
        for (Opportunity app : apps) {
            if (!app.Approvals__r.isEmpty()) {
                approvalIds.add(app.Approvals__r[0].Id);
            }
        }
        Map<Id, Loan_Approval_Comments__c> approvalIdToLatestComment = new Map<Id, Loan_Approval_Comments__c>();
        if (!approvalIds.isEmpty()) {
            // Get latest comment per approval using aggregate query to find latest CreatedDate, then fetch rows
            // Simpler approach: query ordered and take first occurrence for each Approval__c
            for (Loan_Approval_Comments__c cmt : [
                SELECT Id, Approval__c, Comments__c, CreatedDate,From_User__r.Name
                FROM Loan_Approval_Comments__c
                WHERE Approval__c IN :approvalIds
                ORDER BY Approval__c, CreatedDate ASC
            ]) {
                if (!approvalIdToLatestComment.containsKey(cmt.Approval__c)) {
                    approvalIdToLatestComment.put(cmt.Approval__c, cmt);
                }
            }
        }

        // Build wrapper per application
        for (Opportunity app : apps) {
            ApplicationApprovalDetails row = new ApplicationApprovalDetails();
            row.loanApplicationId = app.Id;
            row.loanApplication = app;
            row.applicationId = app.Application_Id__c;
            row.applicationLink = '/lightning/r/Opportunity/' + app.Id + '/view'; // ✅ clickable URL
            row.approvalRec = app.Approvals__r.isEmpty() ? null : app.Approvals__r[0];
            row.breTrigger = app.BRE_Trigger__c != null ? app.BRE_Trigger__c : 'NA';
            row.repaymentMode = app.Repayment_Mode__c != null ? app.Repayment_Mode__c : 'NA';

            // Set deviationFilter based on current user's level
            row.deviationFilter = 'Approving_Authority_Level__c = \'' + currentUserLevel + '\'';


            if(!app.Approvals__r.isEmpty()){
                if(app.Approvals__r[0].Referred_To__c != null){
                    row.isReferred = true;
                }else{row.isReferred = false;}
                system.debug(app.Approvals__r.size());
                if(app.Approvals__r.size() > 1){
                    system.debug(app.Approvals__r[1]?.Type__c+' : '+app.Approvals__r[0]?.Type__c +' : '+app.Approvals__r[1].Approval_Status__c);
                    if(app.Approvals__r[1]?.Type__c == app.Approvals__r[0]?.Type__c && (app.Approvals__r[1].Approval_Status__c == GlobalConstants.SEND_BACK || app.Approvals__r[1].Approval_Status__c == GlobalConstants.REJECTED)){
                        row.isReApproval = true;
                    }else{
                        row.isReApproval = false;
                    }
                }else{
                    row.isReApproval = false;
                }
            }

            // Vehicle info + MAS/MLS
            if (!app.Loan_Assets__r.isEmpty()) {
                Loan_Asset__c asset = app.Loan_Assets__r[0];
                row.vehicleModel = asset.Variant__r != null ? asset.Variant__r.Asset_Type__C : null;

                List<Add_On_Product__c> addOns = assetIdToAddOns.get(asset.Id);
                if (addOns != null) {
                    row.mas = 'No';
                    row.mls = 'No';
                    for (Add_On_Product__c aop : addOns) {
                        String nm = aop.Name != null ? aop.Name.trim().toUpperCase() : null;
                        if (nm == 'MAS') row.mas = 'Yes';
                        else if (nm == 'MLS') row.mls = 'Yes';
                    }
                }else{
                    row.mas = 'No';
                    row.mls = 'No';
                }
            }

            // BRE outputs
            if (!app.BRE_Outputs__r.isEmpty()) {
                BRE_Output__c bo = app.BRE_Outputs__r[0];
                row.ltv = bo.LTV__c != null ? bo.LTV__c : 0;
                row.tenure = (Integer)bo.Tenure__c != null ? (Integer)bo.Tenure__c : 0;
                row.m1Customer = bo.M1_Customer__c != null ? bo.M1_Customer__c : 'NA';
            }

            // Repayment details
            if (!app.Repayment_Details__r.isEmpty()) {
                Repayment_Detail__c rd = app.Repayment_Details__r[0];
                row.customerRateAIR = rd.Customer_AIR__c != null ? rd.Customer_AIR__c : 0;
                row.bankRate = rd.Bank_Rate__c != null ? rd.Bank_Rate__c : 0;
                row.offerRate = rd.Rate__c != null ? rd.Rate__c : 0;
            }else{
                row.customerRateAIR = 0;
                row.bankRate =  0;
                row.offerRate = 0;
            }

            // Processing charges from Approval (latest)
            if (!app.Approvals__r.isEmpty()) {
                Approval__c appr = app.Approvals__r[0];
                row.approvalId = appr.Id;
                row.processingChargesOffered = appr.Offered_Processing_Charges__c != null ? appr.Offered_Processing_Charges__c : 0;
                row.processingChargesActual = appr.Requested_Processing_Charges__c != null ? appr.Requested_Processing_Charges__c : 0; //requested

                // Latest approver comment
                Loan_Approval_Comments__c latestCmt = approvalIdToLatestComment.get(appr.Id);
                row.lastApproverComment = latestCmt != null ? latestCmt.Comments__c : 'NA';
                row.lastApproverCommentBy = latestCmt != null ? latestCmt.From_User__r.Name : null;
                row.lastApproverCommentDate = latestCmt != null ? String.valueOf(latestCmt.createdDate) : null;
            }

            // Applicant and Bureau mapping
            for (Applicant__c ap : app.Applicants__r) {
                Bureau_Response__c br = applicantToBureau.get(ap.Id);
                if (br != null) {
                    String typeVal = ap.Applicant_Type__c != null ? ap.Applicant_Type__c.toLowerCase() : null;
                    if (typeVal == 'applicant') {
                        row.applicantCibil = String.valueOf(br.Credit_Score__c) != null ? String.valueOf(br.Credit_Score__c) : 'NA'; //Credit_Score__c
                    }else{
                        row.applicantCibil = 'NA';
                    }
                    if (typeVal == 'co-applicant' || typeVal == 'coapplicant' || typeVal == 'co applicant') {
                        row.coApplicantCibil = String.valueOf(br.Credit_Score__c) != null ? String.valueOf(br.Credit_Score__c) : 'NA'; //Credit_Score__c
                    }else{
                        row.coApplicantCibil = 'NA';
                    }
                }
            }

            result.Add(row);
        }

        // Ensure all requested ids have an entry (null wrapper omitted by design)
        System.debug(result);
        return result;
    }

    
@AuraEnabled
public static Map<String, Object> approveLoanApplication(string opportunityId, String comment) {
    Savepoint sp = Database.setSavepoint();
    Map<String, Object> response = new Map<String, Object>();
    try{
    //Return if Id is blank  
    if (opportunityId == ''){ 
        response.put('success', false);
        response.put('message', 'No Application id Found');
        return response;
    }
    
    List<ProcessInstanceWorkitem> workItems = [SELECT Id, ProcessInstanceId FROM ProcessInstanceWorkitem 
                                                WHERE ProcessInstance.TargetObjectId =: opportunityId 
                                                WITH USER_MODE ];
    Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
     String strProcessInstanceId = '';
    if(!workItems.isEmpty()){
        strProcessInstanceId = workItems[0].ProcessInstanceId;
        req.setWorkitemId(workItems[0].Id);
        req.setAction(GlobalConstants.APPROVE);
        

    string currentUserId = UserInfo.getUserId();
    
    List<sObject> recordsToUpdate = new List<sObject>();
    List<Opportunity> oppsToUpdate = new List<Opportunity>();
    List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(opportunityId);
    
        if (String.isBlank(comment) || comment.length() < 20 || comment.length() > 2000) {
            throw new AuraHandledException('Comment must be between 20 and 2000 characters.');
        }
    
        opportunity opp = new opportunity();
        opp.Id = opportunityId;
        opp.Credit_Approval_Status__c = 'Approved';
        oppsToUpdate.add(opp);
    System.debug('oppsToUpdate'+oppsToUpdate);
        lstApproval[0].Approver__c = null;
        lstApproval[0].Approved_Date__c = System.now();
        lstApproval[0].Approval_Status__c = 'Approved';
        lstApproval[0].Action_Timestamp__c = System.now();
        lstApproval[0].Approval_Exit_Timestamp__c  = System.now();
        
        recordsToUpdate.addAll(oppsToUpdate);
        recordsToUpdate.addAll(lstApproval);
    System.debug('recordsToUpdate'+recordsToUpdate);
    update recordsToUpdate;
    
    String currentApproverLevel;
    try {
        // Step 1: Check User_Branch_Mapping__c first
        List<User_Branch_Mapping__c> creditUsers = ApprovalUtility.getCreditUserLevel(UserInfo.getUserId(),'');
        if (!creditUsers.isEmpty() && creditUsers[0].Role__c != null && creditUsers[0].Role__c != '') {
            currentApproverLevel = creditUsers[0].Role__c;
        } else {
            // Step 2: If not found, check Employee Master (User_Branch__c)
            User_Branch__c currentApprover = ApprovalUtility.getEmployeeMaster(UserInfo.getUserId());
            if (currentApprover != null) {
                currentApproverLevel = ApprovalUtility.getLevelFromRole(currentApprover.Role_By_Job_Contract__c);
            }
        }
    } catch (Exception ex) {
        System.debug(LoggingLevel.INFO, 'User not present in User Branch Mapping or Employee Master: ' + ex.getMessage());
        throw new AuraHandledException(ex.getMessage());
    } 
    //Add Loan Approval Comments
    Datetime submissionTimestamp = lstApproval[0].Submission_Timestamp__c;
    Datetime inProgressTimestamp = lstApproval[0].In_Progress_Timestamp__c;
    Double delegationLoanAmount;
    System.debug('opportunityId '+opportunityId+':'+currentUserId+':'+strProcessInstanceId);
    // ApprovalUtility.createCommentsForApprovalOfLoan( opportunityId,  'Approve', comment,
    //                                                 currentUserId,  '',  currentApproverLevel,
    //                                                 '', '', strProcessInstanceId, '', delegationLoanAmount, '', '',submissionTimestamp,inProgressTimestamp,null,null);
    Loan_Approval_Comments__c objComments = new Loan_Approval_Comments__c();
    objComments.Loan__c = opportunityId;
    objComments.From_User__c = currentUserId;
    objComments.From_User_Level__c = currentApproverLevel;
    objComments.Action__c = 'Approved';
    objComments.Comments__c = comment;
    objComments.Approval__c = lstApproval[0].Id;

    Decimal businessHoursDifferenceMinutes = 0;
    BusinessHours UnderwriterBh;
    if(submissionTimestamp != null ){

        objComments.Submission_Timestamp__c =  submissionTimestamp;
        objComments.In_Progress_Timestamp__c  = inProgressTimestamp;
        objComments.Action_Timestamp__c = System.now();

        if(currentApproverLevel != null && currentApproverLevel.contains('C')){
                UnderwriterBh = [SELECT Id FROM BusinessHours WHERE Name = 'CreditBusinessHours' WITH SYSTEM_MODE LIMIT 1];
        }else{
                UnderwriterBh = [SELECT Id FROM BusinessHours WHERE Name = 'SalesBusinessHours' WITH SYSTEM_MODE LIMIT 1];
        }

        Long businessHoursDifferenceMilliseconds = BusinessHours.diff(UnderwriterBh.Id, submissionTimestamp, objComments.Action_Timestamp__c);
        businessHoursDifferenceMinutes = businessHoursDifferenceMilliseconds / 60000;

        if(businessHoursDifferenceMinutes != null){
            objComments.Total_Time_Spent_In_Mins_BH__c = businessHoursDifferenceMinutes;
        }
    }

        //insert Approvl commments.
    insert as system objComments;

                                                    
    Approval.ProcessResult processResults = Approval.process(req);
    System.debug('processResults'+processResults);
    response.put('success', true);
    response.put('message', 'Application approved successfully.');
    }
    }Catch(Exception ex){
        System.debug('82 : '+ex.getMessage()+ex.getLineNumber());
        response.put('success', false);
        response.put('message', 'Failed to approve application: ' + ex.getMessage());
        Log.error(ex, Log.SeverityType.High);
        Database.rollback(sp);
        Database.releaseSavepoint(sp);
        throw new AuraHandledException(ex.getMessage());
    }finally{
        Log.saveLogs();
    }
    return response;
}
}