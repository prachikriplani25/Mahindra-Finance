/**========================================================================================
* @author : RiskCategorisationQueueable
* @description Controller Class of Trigger Risk Categorisation API
* Created Date: [12/12/2024]
* Created By: Deepesh 
* 
* Date Modified                Modified By                  Description of the update
*  12/12/2024                  Deepesh Bansal                 
===========================================================================================*/
public class RiskCategorisationQueueable implements Queueable,Database.AllowsCallouts{
    
    Id applicantId;
    List<Id> applicantIdLst;
    boolean flag = false;
    String applicantType;
    List<RiskCategorisationController.ApplicantDetailsWrapper> applicantDetailsWrapperLst;
    
    /**
     * @description constructor
     * @param applicantId
     */
    public RiskCategorisationQueueable(Id applicantId){
        this.applicantId = applicantId;
    }
    
     /**
     * @description constructor
     * @param applicantId
     */
    public RiskCategorisationQueueable(List<Id> applicantIds){
        this.applicantIdLst = applicantIds;
        this.flag = true;
    }

    /**
     * @description constructor
     * @param riskCategorisationWrapperLst
     */
    public RiskCategorisationQueueable(List<RiskCategorisationController.ApplicantDetailsWrapper> applicantDetailsWrapperLst){
        this.applicantDetailsWrapperLst = applicantDetailsWrapperLst;
        this.flag = true;
    }

    /**
     * @description constructor
     * @param applicantId
     * @param applicantType
     */
    public RiskCategorisationQueueable(Id applicantId, String applicantType){
        this.applicantId = applicantId;
        this.applicantType = applicantType;
    }
    
    
  /********************************************************
    *  Method Name: execute
    *  Author Name: Deepesh
    * @description To Call Risk Categorisation API
    * @param qtx FinalizerContext
    */
    public void execute(QueueableContext qtx) {
        Applicant__c applicantUpdate = new Applicant__c();
        Party_Relationship__c partyRelationshipUpdate = new Party_Relationship__c();
        Id applicantId;
        Id partyRelationshipId;
        string applicantType;
        try{
            if(flag && this.applicantDetailsWrapperLst != null && !this.applicantDetailsWrapperLst.isEmpty()){
                RiskCategorisationController.ApplicantDetailsWrapper applicantDetailsWrapper = this.applicantDetailsWrapperLst.remove(0);
                applicantId = applicantDetailsWrapper.applicantId;
                applicantType = applicantDetailsWrapper.applicantType;
                partyRelationshipId = applicantDetailsWrapper.partyRelationshipId;
            }else if(flag && !this.applicantIdLst.isEmpty()){
               applicantId = this.applicantIdLst.remove(0);
            }else{
               applicantId = this.applicantId;
            }
            RiskCategorisationAPIIntegrationHandler riskAPIHandler = new RiskCategorisationAPIIntegrationHandler(applicantId, applicantType, partyRelationshipId);
            IntegrationUtility.ResponseWrapper responseWrap = riskAPIHandler.getRiskCategorisationCheck();
            if(partyRelationshipId != null){
                if(responseWrap != null && responseWrap.statusCode == 200 && responseWrap.response != null && String.isNotBlank(responseWrap.response)){
                    RiskCategorisationResponseWrapper response = (RiskCategorisationResponseWrapper) JSON.deserialize(responseWrap.response, RiskCategorisationResponseWrapper.class);
                    partyRelationshipUpdate.Id  = partyRelationshipId;
                    if(response.message != null){
                        partyRelationshipUpdate.Risk_Categorisation_Status__c = response.message.left(255);
                    } 
                    if(response.kycReviewDate != null){
                        partyRelationshipUpdate.KYC_Review_Date__c = date.valueOf(response.kycReviewDate);
                    } 
                    if(response.riskRating != null){
                        partyRelationshipUpdate.Risk_Rating__c = response.riskRating.left(100);
                        partyRelationshipUpdate.Risk_Categorisation_Status__c = GlobalConstants.SUCCESS;
                    } 
                    update AS SYSTEM partyRelationshipUpdate;
                } else{
                    partyRelationshipUpdate.Id  = partyRelationshipId;
                    partyRelationshipUpdate.Risk_Categorisation_Status__c = GlobalConstants.FAILURE;
                    update AS SYSTEM partyRelationshipUpdate;
                }
            } else{
                if(responseWrap != null && responseWrap.statusCode == 200 && responseWrap.response != null && String.isNotBlank(responseWrap.response)){
                    RiskCategorisationResponseWrapper response = (RiskCategorisationResponseWrapper) JSON.deserialize(responseWrap.response, RiskCategorisationResponseWrapper.class);
                    applicantUpdate.Id  = applicantId;
                    if(response.message != null){
                        applicantUpdate.Risk_Categorisation_Status__c = response.message.left(255);
                    } 
                    if(response.kycReviewDate != null){
                        applicantUpdate.KYC_Review_Date__c = date.valueOf(response.kycReviewDate);
                    } 
                    if(response.riskRating != null){
                        applicantUpdate.Risk_Rating__c = response.riskRating.left(100);
                        applicantUpdate.Risk_Categorisation_Status__c = GlobalConstants.SUCCESS;
                    } 
                    update AS SYSTEM applicantUpdate;
                } else{
                    applicantUpdate.Id  = applicantId;
                    applicantUpdate.Risk_Categorisation_Status__c = GlobalConstants.FAILURE;
                    update AS SYSTEM applicantUpdate;
                }
            }
            
			if(flag && this.applicantDetailsWrapperLst != null && !this.applicantDetailsWrapperLst.isEmpty()){
                System.enqueueJob(new RiskCategorisationQueueable(this.applicantDetailsWrapperLst), 0); 
            } 
            if(flag && this.applicantIdLst != null && !this.applicantIdLst.isEmpty()){
                  System.enqueueJob(new RiskCategorisationQueueable(this.applicantIdLst), 0); 
             }
        }
        catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }

    /**
     * @description Response Wrapper for Risk Categorisation
     */
    public class RiskCategorisationResponseWrapper {
        public String compassRefNo;
        public String customerId;
        public String kycReviewDate;
        public String riskRating;
        public String message;
    }
}