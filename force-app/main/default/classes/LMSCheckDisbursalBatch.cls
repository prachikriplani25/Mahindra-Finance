/**
 * @description       : Batch class will pick the record Which are eligible for Retriggering based on Disbursal Check API
 * @author            : Deepesh Bansal
 * @group             : 
 * @last modified on  : 26-02-2026 
 * @last modified by  : Deepesh Bansal
**/
public with sharing class LMSCheckDisbursalBatch implements Database.Batchable<ApplicantionWrapper>, Schedulable, Database.AllowsCallouts, Database.Stateful {
    
    public List<ApplicantionWrapper> applicationWrapperList = new List<ApplicantionWrapper>();
    public Map<String, ApplicantionWrapper> applicationWrapperMap = new Map<String, ApplicantionWrapper>();
    public class ApplicantionWrapper{
        public Id applicationId;
        public Id relatedLoanApplicationId;
        public boolean isActive;
    }

    /**
     * @description Constructor To get the loan applications
     * @author Deepesh Bansal | 26-02-2026 
     **/
    public LMSCheckDisbursalBatch(){
        applicationToBeProcessed();
    }


    /**
     * @description Start method
     * @author Deepesh Bansal | 26-02-2026 
     * @param bc 
     * @return Iterable<ApplicantionWrapper>
     **/
    public Iterable<ApplicantionWrapper> start(Database.BatchableContext bc){
        return applicationWrapperList;
    }

    /**
     * @description Execute method
     * @author Deepesh Bansal | 26-02-2026 
     * @param bc 
     * @param scope 
     **/
    public void execute(Database.BatchableContext bc, List<ApplicantionWrapper> scope){ 
        try{
            if(scope.size() > 1){
               throw new GenericException('This Batch only Tasks one record at a time.');
            } else{
                // Generate Key for the map to fetch the wrapper.
                String mapKey = scope[0].relatedLoanApplicationId != null ? scope[0].applicationId + '' + scope[0].relatedLoanApplicationId : scope[0].applicationId;
                LMSCheckDisbursalStatusHandler checkDisbursalHandler = new LMSCheckDisbursalStatusHandler(scope[0].applicationId, scope[0].relatedLoanApplicationId);
                // Calling the integration service to check the disbursal status.
                IntegrationUtility.ResponseWrapper response = checkDisbursalHandler.checkDisbursalStatus();
                if(response.statusCode == 200 && response.response != null){
                    //Deserialize the response.
                    LMSCheckDisbursalStatusHandler.ResponseWrapper responseWrapper = (LMSCheckDisbursalStatusHandler.ResponseWrapper)JSON.deserialize(response.response, LMSCheckDisbursalStatusHandler.ResponseWrapper.class);
                    System.debug('responseWrapper '+responseWrapper);
                    if(responseWrapper != null && responseWrapper.success != null && responseWrapper.success.Status == 'Active'){
                        applicationWrapperMap.get(mapKey).isActive = true;
                        System.debug('disbursalStatus '+scope[0].applicationId+' '+responseWrapper.success.disbursalStatus);

                        if(scope[0].relatedLoanApplicationId != null){
                            //Updating the related loan application status with Disbursal API Success.
                            update As System new Related_Loan_Application__c(Id = scope[0].relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL, LMS_Disbursal_Status__c = responseWrapper.success.disbursalStatus);
                        } else if(scope[0].relatedLoanApplicationId == null && scope[0].applicationId != null){
                            // Updating the opportunity status with Disbursal API Success.
                            update As System new Opportunity(Id = scope[0].applicationId, LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL, LMS_Disbursal_Status__c = responseWrapper.success.disbursalStatus);
                        }
                    } else{
                        applicationWrapperMap.get(mapKey).isActive = false;
                    }
                } else{
                    applicationWrapperMap.get(mapKey).isActive = false;
                }
            }
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        } finally{
            Log.saveLogs();
        }
    }

    /**
     * @description Finish method with exit condition
     * @author Deepesh Bansal | 26-02-2026 
     * @param bc 
     **/
    public void finish(Database.BatchableContext bc){
        Set<Id> applicationIdSet = new Set<Id>();
        system.debug(applicationWrapperMap);
        // Creating Unique application ids (Opportunity) to process.
        if(applicationWrapperMap != null && !applicationWrapperMap.isEmpty()){
            for(String mapKey : applicationWrapperMap.keySet()){
                if(applicationWrapperMap.get(mapKey).isActive){
                    applicationIdSet.add(applicationWrapperMap.get(mapKey).applicationId);
                }
            }
        }
        // Calling a batch to process the application one by one. 
        if(!Test.isRunningTest()){
            Database.executeBatch(new LMSCallInvokeableBatch(applicationIdSet), 1);
        }
    }

    /**
     * @description Data Collection Method for providing data to start method
     * @author Deepesh Bansal | 26-02-2026 
     **/
    public void applicationToBeProcessed(){
        //start MT-18015
        /*List<Opportunity> applicationList = [SELECT Id FROM Opportunity WHERE StageName =: GlobalConstants.DO_ISSUANCE AND LMS_Integration_Status__c =: GlobalConstants.LMS_DISBURSAL_API_INITIATED ORDER BY DO_Issuance_Date__c];
        List<Related_Loan_Application__c> rlaList =[SELECT Id, Parent_Loan_Application__c FROM Related_Loan_Application__c WHERE Parent_Loan_Application__r.StageName =: GlobalConstants.DO_ISSUANCE AND LMS_Integration_Status__c =: GlobalConstants.LMS_DISBURSAL_API_INITIATED ORDER BY Parent_Loan_Application__r.DO_Issuance_Date__c];
        */
        LMS_Mappings__mdt oppConfig =LMS_Mappings__mdt.getInstance('CheckDisbursalFilter');
        LMS_Mappings__mdt oppRelatedConfig =LMS_Mappings__mdt.getInstance('CheckDisbursalRelatedLoanFilter');
        String oppQuery= 'SELECT Id FROM Opportunity WHERE ' +oppConfig.Contract_Type__c+' ORDER BY DO_Issuance_Date__c';
        List<Opportunity> applicationList =Database.query(oppQuery);
        String oppRelatedQuery='SELECT Id, Parent_Loan_Application__c FROM Related_Loan_Application__c WHERE '+ oppRelatedConfig.Contract_Type__c+ ' ORDER BY Parent_Loan_Application__r.DO_Issuance_Date__c';
        List<Related_Loan_Application__c> rlaList =Database.query(oppRelatedQuery);
        //end MT-18015      
        for(Opportunity app : applicationList){
            String mapKey = app.Id;
            ApplicantionWrapper appWrapper = new ApplicantionWrapper();
            appWrapper.applicationId = app.Id;
            appWrapper.relatedLoanApplicationId = null;
            appWrapper.isActive = false;
            applicationWrapperList.add(appWrapper);
            applicationWrapperMap.put(mapKey, appWrapper);
        } 

        for(Related_Loan_Application__c rla : rlaList){
            String mapKey = rla.Parent_Loan_Application__c+''+rla.Id;
            ApplicantionWrapper appWrapper = new ApplicantionWrapper();
            appWrapper.applicationId = rla.Parent_Loan_Application__c;
            appWrapper.relatedLoanApplicationId = rla.Id;
            appWrapper.isActive = false;
            applicationWrapperList.add(appWrapper);
            applicationWrapperMap.put(mapKey, appWrapper);
        }
    }

    /**
    * @description execute method
    * @author Deepesh Bansal
    * @param ctx
    **/
    public void execute(SchedulableContext ctx) {
        Database.executeBatch(new LMSCheckDisbursalBatch(), 1);
    }
}