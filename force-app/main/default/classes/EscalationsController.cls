/**
 * @description       : This is controller class for Esclation LWC Component. We are doing multiple aggregate queries to get the data for different buckets and show on UI.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 24-11-2023
 * @last modified by  : Rohit Goel
 * 
 * 
 *
**/
public with sharing class EscalationsController {
    public static List<String> allBE = new List<String>();
    // Added BE user logic in static block so its instantiated instantly
    static {
            String currentUserSAP = [SELECT Id,SAP_ID__c from User where Id=:UserInfo.getUserId()]?.SAP_ID__c;
            for(User_Branch__c ub  : [SELECT Id,SAP_ID__c from User_Branch__c where Role_By_Job_Contract__c ='BE' and ( Manager__r.SAP_ID__c =:currentUserSAP OR Manager__r.Manager__r.SAP_ID__c =:currentUserSAP OR Manager__r.Manager__r.Manager__r.SAP_ID__c =:currentUserSAP OR Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c =:currentUserSAP OR Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c =:currentUserSAP ) WITH SYSTEM_MODE ]){
                allBE.add(ub.SAP_ID__c);
            }
    }
    
    /**
    * @description We are doing multiple aggregate queries and combining all the result to show on UI as per age bucket.
    * @author Rohit Goel | 24-11-2023 
    * @return List<DataWrapper> 
    **/
    @AuraEnabled(cacheable=true)
    public static List<DataWrapper> ageingBucketDetails(){
        try {

            //String branch = [SELECT Id,Branch__c,User__r.SAP_ID__c,User__r.Email,User__r.Name from User_Branch__c where User__c=: UserInfo.getUserId()]?.Branch__c;
            String loggedInUser = UserInfo.getUserId();
            String currentUserSAP = [SELECT Id,SAP_ID__c from User where Id=:UserInfo.getUserId() WITH SYSTEM_MODE]?.SAP_ID__c;
            
            List<DataWrapper> dw = new List<DataWrapper>();
            Map<String,DataWrapper> dwMap  = new Map<String,DataWrapper>();
            
            // Query 1 : 3 - 5 Age Bucket
            // Query 1 on Opportunity
            for(Sobject opp : [SELECT count(id),MMFSL_Executive_Name__c,BE_Code__c FROM Opportunity WHERE Physical_Document_Recieved_Age__c >= 3  AND Physical_Document_Recieved_Age__c  < 5 and Branch_Ops_Verification_Status__c = null and BE_Code__c in : allBE WITH SYSTEM_MODE GROUP BY MMFSL_Executive_Name__c,BE_Code__c ]){
                
                DataWrapper dwInstance = new DataWrapper();
                dwInstance.beName = (String)opp.get('MMFSL_Executive_Name__c');
                dwInstance.beSAPCode = (String)opp.get('BE_Code__c');
                dwInstance.countAgeing1 = Integer.valueOf(opp.get('expr0'));
                dwMap.put(dwInstance.beName,dwInstance);
            }
            // Query 1.1 : 3 - 5 Age Bucket
            // Query 1.1 on related Deferred Document Checklist
            // We are showing number of deffered document records not the count of parent Opportunities.
            for(Sobject doc : [SELECT count(Id),Loan__r.MMFSL_Executive_Name__c,Loan__r.BE_Code__c FROM Document_Checklist__c  WHERE Deferred_Document_Age__c >= 3  AND Deferred_Document_Age__c  < 5 AND Loan__r.Branch_Ops_Verification_Status__c = 'Completed with Deferred' AND Loan__r.BE_Code__c in : allBE WITH SYSTEM_MODE GROUP BY Loan__r.BE_Code__c,Loan__r.MMFSL_Executive_Name__c]){
                System.debug('@@@ 3-5 doc --> ' + doc);
                DataWrapper dwInstance = new DataWrapper();
                dwInstance.beName = (String)doc.get('MMFSL_Executive_Name__c');
                if(dwMap.containsKey(dwInstance.beName)){
                    dwMap.get(dwInstance.beName).countAgeing1 += Integer.valueOf(doc.get('expr0'));
                }
                else{
                    dwInstance.beSAPCode = (String)doc.get('BE_Code__c');
                    dwInstance.countAgeing1 = Integer.valueOf(doc.get('expr0'));
                    dwMap.put(dwInstance.beName,dwInstance);
                }
            }
            
            // Query 2 : 5 - 15 Age Bucket
            // Query 2 on Opportunity
            for(Sobject opp : [SELECT count(id),MMFSL_Executive_Name__c,BE_Code__c FROM Opportunity WHERE Physical_Document_Recieved_Age__c >= 5  AND Physical_Document_Recieved_Age__c  < 15 and Branch_Ops_Verification_Status__c = null and BE_Code__c in : allBE WITH SYSTEM_MODE GROUP BY MMFSL_Executive_Name__c,BE_Code__c ]){
                
                DataWrapper dwInstance = new DataWrapper();
                dwInstance.beName = (String)opp.get('MMFSL_Executive_Name__c');
                if(dwMap.containsKey(dwInstance.beName)){
                    dwMap.get(dwInstance.beName).countAgeing2 = Integer.valueOf(opp.get('expr0'));
                }
                else{
                    dwInstance.beSAPCode = (String)opp.get('BE_Code__c');
                    dwInstance.countAgeing2 = Integer.valueOf(opp.get('expr0'));
                    dwMap.put(dwInstance.beName,dwInstance);
                }
            }
            // Query 2.1 : 5 - 15 Age Bucket
            // Query 2.1 on related Deferred Document Checklist
            // We are showing number of deffered document records not the count of parent Opportunities.
            for(Sobject doc : [SELECT count(Id),Loan__r.MMFSL_Executive_Name__c,Loan__r.BE_Code__c FROM Document_Checklist__c  WHERE Deferred_Document_Age__c >= 5  AND Deferred_Document_Age__c  < 15 AND Loan__r.Branch_Ops_Verification_Status__c = 'Completed with Deferred' AND Loan__r.BE_Code__c in : allBE WITH SYSTEM_MODE GROUP BY Loan__r.BE_Code__c,Loan__r.MMFSL_Executive_Name__c]){
                
                DataWrapper dwInstance = new DataWrapper();
                dwInstance.beName = (String)doc.get('MMFSL_Executive_Name__c');
                if(dwMap.containsKey(dwInstance.beName)){
                   

                   
                    dwMap.get(dwInstance.beName).countAgeing2 += Integer.valueOf(doc.get('expr0'));
                }
                else{
                    dwInstance.beSAPCode = (String)doc.get('BE_Code__c');
                    dwInstance.countAgeing2 = Integer.valueOf(doc.get('expr0'));
                    dwMap.put(dwInstance.beName,dwInstance);
                }
            }
            
            // Query 3 : 15 - 30 Age Bucket
            // Query 3 on Opportunity
            for(Sobject opp : [SELECT count(id),MMFSL_Executive_Name__c,BE_Code__c FROM Opportunity WHERE Physical_Document_Recieved_Age__c >= 15  AND Physical_Document_Recieved_Age__c  < 30 and Branch_Ops_Verification_Status__c = null and BE_Code__c in : allBE WITH SYSTEM_MODE GROUP BY MMFSL_Executive_Name__c,BE_Code__c ]){
                
                DataWrapper dwInstance = new DataWrapper();
                dwInstance.beName = (String)opp.get('MMFSL_Executive_Name__c');
                if(dwMap.containsKey(dwInstance.beName)){
                    dwMap.get(dwInstance.beName).countAgeing3 = Integer.valueOf(opp.get('expr0'));
                }
                else{
                    dwInstance.beSAPCode = (String)opp.get('BE_Code__c');
                    dwInstance.countAgeing3 = Integer.valueOf(opp.get('expr0'));
                    dwMap.put(dwInstance.beName,dwInstance);
                }
            }

            // Query 3 : 15 - 30 Age Bucket
            // Query 3 on related Deferred Document Checklist
            // We are showing number of deffered document records not the count of parent Opportunities.
            for(Sobject doc : [SELECT count(Id),Loan__r.MMFSL_Executive_Name__c,Loan__r.BE_Code__c FROM Document_Checklist__c  WHERE Deferred_Document_Age__c >= 15  AND Deferred_Document_Age__c  < 30 AND Loan__r.Branch_Ops_Verification_Status__c = 'Completed with Deferred' AND Loan__r.BE_Code__c in : allBE WITH SYSTEM_MODE GROUP BY Loan__r.BE_Code__c,Loan__r.MMFSL_Executive_Name__c]){
                
                DataWrapper dwInstance = new DataWrapper();
                dwInstance.beName = (String)doc.get('MMFSL_Executive_Name__c');
                if(dwMap.containsKey(dwInstance.beName)){
                    dwMap.get(dwInstance.beName).countAgeing3 += Integer.valueOf(doc.get('expr0'));
                }
                else{
                    dwInstance.beSAPCode = (String)doc.get('BE_Code__c');
                    dwInstance.countAgeing3 = Integer.valueOf(doc.get('expr0'));
                    dwMap.put(dwInstance.beName,dwInstance);
                }
            }

            // Query 4 :>30 Age Bucket
            // Query 4 on Opportunity
            for(Sobject opp : [SELECT count(id),MMFSL_Executive_Name__c,BE_Code__c FROM Opportunity WHERE Physical_Document_Recieved_Age__c >= 30  and Branch_Ops_Verification_Status__c = null and BE_Code__c in : allBE WITH SYSTEM_MODE GROUP BY MMFSL_Executive_Name__c,BE_Code__c ]){
                
                DataWrapper dwInstance = new DataWrapper();
                dwInstance.beName = (String)opp.get('MMFSL_Executive_Name__c');
                if(dwMap.containsKey(dwInstance.beName)){
                    dwMap.get(dwInstance.beName).countAgeing4 = Integer.valueOf(opp.get('expr0'));
                }
                else{
                    dwInstance.beSAPCode = (String)opp.get('BE_Code__c');
                    dwInstance.countAgeing4 = Integer.valueOf(opp.get('expr0'));
                    dwMap.put(dwInstance.beName,dwInstance);
                }
            }
            // Query 4 : > 30 Age Bucket
            // Query 4 on related Deferred Document Checklist
            // We are showing number of deffered document records not the count of parent Opportunities.
            for(Sobject doc : [SELECT count(Id),Loan__r.MMFSL_Executive_Name__c,Loan__r.BE_Code__c FROM Document_Checklist__c  WHERE Deferred_Document_Age__c >= 30  AND Loan__r.Branch_Ops_Verification_Status__c = 'Completed with Deferred' AND Loan__r.BE_Code__c in : allBE WITH SYSTEM_MODE GROUP BY Loan__r.BE_Code__c,Loan__r.MMFSL_Executive_Name__c]){
                
                DataWrapper dwInstance = new DataWrapper();
                dwInstance.beName = (String)doc.get('MMFSL_Executive_Name__c');
                if(dwMap.containsKey(dwInstance.beName)){
                    dwMap.get(dwInstance.beName).countAgeing4 += Integer.valueOf(doc.get('expr0'));
                }
                else{
                    dwInstance.beSAPCode = (String)doc.get('BE_Code__c');
                    dwInstance.countAgeing4 = Integer.valueOf(doc.get('expr0'));
                    dwMap.put(dwInstance.beName,dwInstance);
                }
            }
            
            return dwMap.values();
            // loop through this query and create wrapper of data
        } catch (Exception ex) {
            throw processException(ex);
        }
    }
    /**
     * 
     */
    @TestVisible
    private static AuraHandledException processException(Exception ex){
            Log.error(ex.getMessage(),Log.SeverityType.HIGH);
            Log.saveLogs();
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
        return e;
    }

    /**
    * @description Added method to fetch report details
    * @author Rohit Goel | 24-11-2023 
    * @return ReportWrapper 
    **/
    @AuraEnabled(cacheable=true)
    public static ReportWrapper reportDetails(){
        // List<String> allBE = new List<String>();
        Id reportID = [SELECT ID from Report where developerName =: System.Label.Escalation_Report_Name]?.Id;
        ReportWrapper rw = new ReportWrapper();
        rw.reportID = reportID;
        rw.allBECodes = String.join(allBE,',');

        return rw;

    }   
    /**
    * @description Report Wrapper
    * @author Rohit Goel | 24-11-2023 
    **/
    public class ReportWrapper{
        @AuraEnabled public String allBECodes{get;set;}
        @AuraEnabled public String reportID{get;set;}
    }
    /**
    * @description Data Wrapper
    * @author Rohit Goel | 24-11-2023 
    **/
    public class DataWrapper{
        @AuraEnabled public String beName{get;set;}
        @AuraEnabled public String beSAPCode{get;set;}
        @AuraEnabled public Integer countAgeing1{get;set;}
        @AuraEnabled public Integer countAgeing2{get;set;}
        @AuraEnabled public Integer countAgeing3{get;set;}
        @AuraEnabled public Integer countAgeing4{get;set;}
     /**
    * @description Data Wrapper constructor to default aggregate value to 0
    * @author Rohit Goel | 24-11-2023 
    **/
       public DataWrapper(){
            this.countAgeing1 = 0;
            this.countAgeing2 = 0;
            this.countAgeing3 = 0;
            this.countAgeing4 = 0;
        }
    }
}