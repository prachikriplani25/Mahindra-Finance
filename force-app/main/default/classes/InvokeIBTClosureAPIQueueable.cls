/**
 * @description Queueable class that handles IBT closure API operations.
 * This class manages the sequential execution of API.
 * It processes opportunities in a chain pattern, ensuring proper integration status tracking and error handling.
 * 
* Modification Log:
  --------------------------------------------------------------------------------------------
  Developer            Date            Description
  --------------------------------------------------------------------------------------------
 Abdul Hussain        09/10/2025      Initial Version
 */

public without sharing class InvokeIBTClosureAPIQueueable implements System.Queueable,Database.AllowsCallouts {

   
    public final String AUTOFIN_CLOSURE_API ='AutoFin Closure API';
    public final String CONTRACT_NOC_API ='Contract NOC API';

    Id opportunityId;
    Integer count ;
    Opportunity opp; // Stores the Opportunity instance
    Boolean endSequenceFlag = false ;

    public InvokeIBTClosureAPIQueueable(Id opportunityId,Integer count){
        this.opportunityId = opportunityId;
        this.count = count;
    }

    /**
    * @description 
    * @author Abdul Hussain | 08-10-2025 
    * @param qtx 
    **/
    public void execute(QueueableContext qtx) {
        String apiName ;
        Integer chainDepth =Integer.ValueOf(LMS_Mappings__mdt.getInstance('Queueable_Chain_Depth').Value__c);
        this.count++;
        try{
            Opportunity oppRec = getOpportunityInfo();
            LMSService service =new LMSService(oppRec.Id); 
             String contractclosureStatus =  getMetadataValue('Contract_Closure_Status');
             List<String> contractClosureStatusList = String.isNotBlank(contractclosureStatus) ? contractclosureStatus.split(',') : new List<String>();
            // #1 call contract closure API for AutoFin contracts
            if(getOpportunityInfo().Sub_Stage__c == GlobalConstants.IBT_PROCESSING_SUB_STAGE && (String.isBlank(getOpportunityInfo().LMS_IBT_Integration_Status__c) || getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.AUTOFIN_CLOSURE_API_ERROR)){
                    apiName = AUTOFIN_CLOSURE_API;
                    // Update Opportunity Status to Closure API Not Applicable if no related contracts found 
                    List<Parent_Child_Contract_Detail__c> parentChildContracts = service.getRelatedParentChildContracts();
                    Boolean isAutoFinnoneContractExists = false;
                    for(Parent_Child_Contract_Detail__c contract : parentChildContracts){
                        if(contract.Is_Finnone_Contract__c == false && !contractClosureStatusList.contains(contract.Contract_Status__c)){
                            isAutoFinnoneContractExists = true;
                            break;
                        }
                    }
                    // Call Closure API only if there are active AutoFin contracts
                    if(isAutoFinnoneContractExists){
                        LMSContractAutoClosureIntegrationHandler closureHandler = new LMSContractAutoClosureIntegrationHandler(oppRec.Id);
                        closureHandler.closeRelatedContracts();
                    }else{
                        // Update Opportunity Status to Closure API Not Applicable if no related AutoFin contracts found
                        Update as system new Opportunity(Id=oppRec.Id , LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_NOT_APPLICABLE);
                    }      
            }
            // #2 call NOC Hold API for all contracts if Closure API is successful or not applicable or NOC API failed
            if(oppRec.Sub_Stage__c == GlobalConstants.IBT_PROCESSING_SUB_STAGE && 
                    (oppRec.LMS_IBT_Integration_Status__c == GlobalConstants.AUTOFIN_CLOSURE_API_SUCCESS || oppRec.LMS_IBT_Integration_Status__c == GlobalConstants.AUTOFIN_CLOSURE_API_NOT_APPLICABLE 
                    || oppRec.LMS_IBT_Integration_Status__c == GlobalConstants.CONTRACT_NOC_API_ERROR )){
                    
                    apiName = CONTRACT_NOC_API;
                    
                    LMSContractNOCHoldIntegrationHandler nocContractHoldHandler = new LMSContractNOCHoldIntegrationHandler(oppRec.Id);
                    nocContractHoldHandler.holdNOCForRelatedContracts();
                    // If NOC Hold API is successful, update the DO Issuance Date fields
                    if(getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.CONTRACT_NOC_API_SUCCESS){
                        // As part of MT-14284 Added Is_Do_Generation_Successful__c flag as true
                        UPDATE as system new Opportunity(Id=opportunityId , DO_Issuance_Date__c = system.today(),DO_Issuance_DateTime__c = System.now(), Is_Do_Generation_Successful__c = true);
                    }
                    this.endSequenceFlag = true;
                    // Update Opportunity Status to NOC Hold API Not Applicable if no related active contracts found
                    /* 
                     List<Parent_Child_Contract_Detail__c> parentChildContracts = service.getRelatedParentChildContracts();
                    Boolean isNOCApplicableContractExists = false;
                    for(Parent_Child_Contract_Detail__c contract : parentChildContracts){
                        if(contract.Is_Active__c == true && contract.Contract_Status__c != GlobalConstants.CONTRACT_CLOSED_STATUS){
                            isNOCApplicableContractExists = true;
                            break;
                        }
                    }

                    // Call NOC Hold API only if there are active contracts
                    if(isNOCApplicableContractExists){
                       LMSContractNOCHoldIntegrationHandler nocContractHoldHandler = new LMSContractNOCHoldIntegrationHandler(oppRec.Id);
                       nocContractHoldHandler.holdNOCForRelatedContracts();
                       // If NOC Hold API is successful, update the DO Issuance Date fields
                       if(getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.CONTRACT_NOC_API_SUCCESS){
                            UPDATE as system new Opportunity(Id=opportunityId , DO_Issuance_Date__c = system.today(),DO_Issuance_DateTime__c = System.now());
                       }

                    }else{
                        // Update Opportunity Status to NOC Hold API Not Applicable if no related active contracts found
                        Update as system new Opportunity(Id=oppRec.Id , LMS_IBT_Integration_Status__c = GlobalConstants.CONTRACT_NOC_API_NOT_APPLICABLE,
                                DO_Issuance_Date__c = system.today(),DO_Issuance_DateTime__c = System.now());
                    } */  
            }

            if(this.count < chainDepth && this.endSequenceFlag == false && !Test.isRunningTest() && String.isNotBlank(getOpportunityInfo()?.LMS_IBT_Integration_Status__c) && !getOpportunityInfo()?.LMS_IBT_Integration_Status__c.contains('Error')){
                System.debug(LoggingLevel.INFO,'@@ Enqueuing agian '  + this.count);
                System.enqueueJob(new InvokeIBTClosureAPIQueueable(opportunityId,this.count));
            }
        }
        catch(Exception ex){
            if(apiName == AUTOFIN_CLOSURE_API){
                UPDATE as system new Opportunity(id=opportunityId , LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_ERROR);
            }
            if(apiName == CONTRACT_NOC_API) {
                UPDATE as system new Opportunity(id=opportunityId , LMS_IBT_Integration_Status__c = GlobalConstants.CONTRACT_NOC_API_ERROR);
            }
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }

    /**
    * @description Querying Opportunity
    * @author  Abdul Hussain | 08-10-2025 
    * @return Opportunity 
    **/
    private Opportunity getOpportunityInfo(){
        // We will query everytime.
        opp = [SELECT Id,LMS_IBT_Integration_Status__c,Sub_Stage__c  
                FROM Opportunity where Id =: opportunityId WITH SYSTEM_MODE];
        return opp;
    }

    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Abdul Hussain | 11-03-2026
     * @param instanceName 
     * @return String
     **/
    private String getMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        instance = instance.trim();
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }
}