public without sharing class ApprovalOnLoadhandler{
	
    @AuraEnabled
    public static void updateTimeStamp(string recId){
        try{
            system.debug(recId);
            List<Approval__c> lstApproval = [SELECT Id,In_Progress_Timestamp__c,Referred_To__c,Approver__c,Approval_Status__c   
                                              FROM Approval__c 
                                              WHERE Loan__c =:recId
                                             WITH SYSTEM_MODE order by createdDate DESC LIMIT 1];
            for(Approval__c appr : lstApproval){
                if(appr.Approval_Status__c != 'Approved' && appr.Approval_Status__c != 'Rejected' && appr.Approval_Status__c != 'Send Back'){
                    //check if the referd user id populated & check if current user is refered user
                    if(appr.Referred_To__c != null && appr.Referred_To__c == userinfo.getUserId()){
                        //check if in progress time stamp is present
                        if(appr.In_Progress_Timestamp__c == null){
                            appr.In_Progress_Timestamp__c = System.now();
                        }
                    }
                    else if(appr.Approver__c != null && appr.Approver__c == userinfo.getUserId()){
                        //check if in progress time stamp is present
                        if(appr.In_Progress_Timestamp__c == null){
                            appr.In_Progress_Timestamp__c = System.now();
                        }
                    }
                }
            }
            system.debug(lstApproval);
            UPDATE AS SYSTEM lstApproval;
        }catch(exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
}