/**
 * @description       : This class is called from Flow to invoke the external API to validate the disbursement type on opportunity matches
 * with TA Dealer flag as per external system
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 21-11-2023
 * @last modified by  : Rohit Goel
**/
public with sharing class TAValidateDealer extends IntegrationHandler{
    public static Set<String> metadataMatches = new Set<String> { 'deviation%', 'approval%'};
    public static Map<String,String> caseMap = new Map<String,String>();
    public static Map<String,String> deviationMap = new Map<String,String>();
    public static Map<String,String> approvalMap = new Map<String,String>();
    public static List<Sobject> allObjects = new List<Sobject>();
    public static Map<String,Map<String,String>> allParams = new Map<String,Map<String,String>>();
    public static Opportunity loanApp;
    public static Boolean blnTADealer;
    public final static Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId(); // SVK Added to create case of CPC_Activity record type
    private static Boolean updatePreviousDeviation = false;
    // Created a static block which will be called first time to setup all the maps
    static {
        // We separated maps here itself else we'd have to separate it on the basis of object when calling the main function.
        for(App_Constants__mdt app : [SELECT id, MasterLabel ,developerName, Value__c,Name__c 
                                      FROM App_Constants__mdt 
                                      WHERE label LIKE : metadataMatches 
                                      WITH SYSTEM_MODE]){
             // commented to create case on substage change instead after calling TAValidateDealer API
            /* if(app.MasterLabel.contains('case')){
                 caseMap.put(app.Name__c,app.value__c);
            } */
            if(app.MasterLabel.contains('deviation')){
                deviationMap.put(app.Name__c,app.value__c);
            }
            else if(app.MasterLabel.contains('approval')){
                approvalMap.put(app.Name__c,app.value__c);
            }
        }
     }
/**
* @description This function is called from the Flow to make the external callout
* @author Rohit Goel | 29-09-2023 
* @param inputVariables 
* @return List<String> 
**/
@InvocableMethod(label='Validate Disbursement Type / Dealer' 
description='We are making external callout to TA system to validate the disbursement type' category='Notifications')
public static List<String> getDealerDetails(List<Opportunity> inputVariables) {
    String responseMessage='';
    try{
        loanApp = !inputVariables.isEmpty() ? inputVariables[0] : null;
        String disbursementType = loanApp.Disbursement_Type__c;
        List<Loan_Asset__c> loanAsset = [SELECT Id, Dealer_Broker_Name__r.Dealer_Code__c,Asset_Usage__c FROM Loan_Asset__c WHERE Loan__c =: loanApp.Id WITH SYSTEM_MODE];            
            if(loanAsset.size()==0){
                throw new GenericException('ER0021',true);
            }
        IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.TA_DEALER_VALIDATE);
        // UUID
        Uuid uuIdVar = new Uuid();    
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuIdVar.getValue(),
                                                                                     Is_Latest__c = true,
                                                                                     Loan__c = loanApp.Id) ;
        utilityInstance.requestInstance.checklistRecord = integrationChecklist;
        
        utilityInstance.requestInstance.endpointURL +=  loanAsset[0].Dealer_Broker_Name__r?.Dealer_Code__c;
        utilityInstance.requestInstance.contentType = 'application/json';
        String sapID = [SELECT Id,SAP_ID__c from User where Id = :UserInfo.getUserId() WITH SYSTEM_MODE]?.SAP_ID__c;
            if(String.isBlank(sapID)){
                throw new GenericException('ER0052',true);
            }
        utilityInstance.requestInstance.headersMap.put('userId',sapID);
        IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();
    
        if(response !=null && response.response !=null){
                Map<String,Object> responseMap = (Map<String,Object>)JSON.deserializeUntyped(response.response);
                if(response.statusCode == 200){
                    Map<String,Object> dataMap = (Map<String,Object>)responseMap.get('data');
                    Boolean taDealer = (Boolean)dataMap.get('taDealer');
                        validateStatus(taDealer,disbursementType,loanAsset);
                }
                // Status Code is different than 200 but response is not blank
                else {
                    responseMessage = responseMap.containsKey('message') ? (String)responseMap.get('message') : 'Error in the making the callout';
                   // allObjects.add(new Opportunity(id = loanApp.Id,Disbursement_Type_Validation__c ='Error'));
                    throw new GenericException(responseMessage,true);
                }
        }
        // else{
        //     responseMessage = 'Error in the making the callout';
        //     throw new GenericException(responseMessage,true); 
        // }
    }
    // JSON Exception, DML Exception , Generic Exception , Query Exception can occur
        catch(Exception e){
            String errorMessage='';
            if(e.getTypeName() == 'GenericException'){
                errorMessage = ((GenericException) e).errorCode;
            }
            else{
                errorMessage = e.getMessage();
            }

            System.debug('Erorr Message @@@ ' + errorMessage);
            Log.error(errorMessage, Log.SeverityType.High);
            Log.saveLogs();
            UPDATE as SYSTEM new Opportunity(Id= loanApp.Id,Disbursement_Type_Validation__c ='Error');
        }
    return new List<String>{responseMessage};
}

    /**
    * @description This is generic function to create records of multiple objects based on map keys
    * @author Rohit Goel | 29-09-2023 
    * @param params 
    **/
    public static void createRecord(Map<String,Map<String,String>> params){
        for(String objectName : params.keySet()){
            Sobject temp = (Sobject)Type.forName(objectName).newInstance(); 
            Map<String,String> tempObject  = params.get(objectName);
            for(String key : tempObject.keySet()){
                    temp.put(key,tempObject.get(key));
            }
            allObjects.add(temp);
        }
        // Exception will get caught at Parent function if any.
            if(!allObjects.isEmpty()){
                UPSERT as system allObjects;
            }
    }
    /**
    * @description This method is created to validate the status received from external API and Disbursement type in our system
    * and taking appropriate action based on whether values match or not
    * @author Rohit Goel | 29-09-2023 
    * @param taDealer 
    * @param disbursementType 
    **/
    public static void validateStatus(Boolean taDealer, String disbursementType,List<Loan_Asset__c> loanAsset){
        // We are checking if ta dealer is true in external system and its correctly marked as TA Adjustment in our Loan Application as well or 
        // if its false its correctly marked as Regular in our loan application
        // Boolean createDisbursementCase = ( ( !loanApp.Is_PreDO_Resubmitted__c && loanApp.CPC_Disbursement_Task_Status__c == null )  || ( loanApp.Is_PreDO_Resubmitted__c && loanApp.CPC_Disbursement_Task_Status__c == GlobalConstants.SEND_BACK_ACTION ) );
        if(taDealer == true && disbursementType == GlobalConstants.TA_DEALER_TA_ADJUSTMENT || taDealer == false && disbursementType == GlobalConstants.TA_DEALER_REGULAR){
            // commented to create case on substage change instead after calling TAValidateDealer API
            /*caseMap.put('Loan_Application__c', loanApp.Id);
            caseMap.put('recordTypeId', caseRecordTypeId);
            caseMap.put('Subject', loanApp.Application_Id__c+' -  Disbursement');
           
            if(createDisbursementCase){
            	allParams.put('Case',caseMap );  
                opprt.CPC_Disbursement_Task_Status__c = 'Open';  
            } */
            Opportunity opprt = new Opportunity();
            opprt.id = loanApp.Id;
            opprt.Disbursement_Type_Validation__c ='Matched';
            opprt.TA_Dealer__c = taDealer;
            opprt.Sub_Stage__c = 'CPC Verification';
            allObjects.add(opprt);
            createRecord(allParams);
        }
        // We are checking if there is mismatch between tadealer and disbursement type on our loan application.
        else if( (taDealer == false && disbursementType == GlobalConstants.TA_DEALER_TA_ADJUSTMENT) || (taDealer == true && disbursementType == GlobalConstants.TA_DEALER_REGULAR) || String.isBlank(disbursementType)){
            // If below query returns no data, it will retur null
            /*Id deviationMasterId = [SELECT Id from Deviation_Master__c WHERE Deviation_Code__c =: deviationMap.get('Deviation_Master__c') LIMIT 1]?.Id;
            if(deviationMasterId == null){
                throw new GenericException ('No Deviation Master found',true);
           d }*/
                 /* if(taDealer == true){
                     blnTADealer = true;
                 }else{
                     blnTADealer = false;
                 }
				*/
            /*	Covering following scope as part of UDBTEY-3834 Sayalee
			*	1. If the Usage type is other than Demo Vehicle only then the Deviation should get triggerred.
			*	2. If the Disbursement Type is a Trade Advance and Dealer is a Regular Dealer, in that case a response should be sent back to FOS stating 
			*		- "Dealer is not a TA dealer. Re-select disbursement type" and the loan application should move to Post Sanction Stage. No deviation record should be created.
			*/
            System.debug('SVK taDealer : '+taDealer);
            System.debug('SVK disbursementType : '+disbursementType);
            if((taDealer == false && disbursementType == GlobalConstants.TA_DEALER_TA_ADJUSTMENT)){
                System.debug('#### Inside');
                //Updating Opportunity Stage to Post Sanction
                allObjects.add(new Opportunity(id = loanApp.Id,Disbursement_Type_Validation__c ='Not-Matched',TA_Dealer__c = taDealer,StageName = GlobalConstants.STAGE_POST_SANCTION));
                createRecord(allParams);
                //Sending Back Data to FOS
                CustomAPIResponse.RequestInfo sampleRequestInfo = new CustomAPIResponse.RequestInfo(loanApp.Application_Id__c ,'dealerValidation');
                DealerInformation dealerInfo = new DealerInformation(taDealer,loanAsset[0].Asset_Usage__c,loanApp);          
                FOSAPIIntegrationHandler.sendNotification(loanApp.Id, new CustomAPIResponse('Error', new CustomAPIResponse.Data(sampleRequestInfo,GlobalConstants.TA_VALIDATION_MISMATCH_FOS_MESSAGE,dealerInfo,false)));
                
            }else{
                /*Sayalee - For everything other than this scenario - taDealer == false && disbursementType == GlobalConstants.TA_DEALER_TA_ADJUSTMENT
                  Deviation and approvals will be created if Asset Usage type is anything other than Demo Vehicle*/
                // added to skip creation incase of resubmission scenario
                Boolean createDeviationApproval = true;
                if(loanApp.Is_PreDO_Resubmitted__c){
                 	 List<Approval__c> disbursementApproval = ApprovalService.getApprovalByType(loanApp.Id,GlobalConstants.DISBURSEMENT);   
                    if(disbursementApproval!=null && !disbursementApproval.isEmpty()){
                        if(disbursementApproval[0].Approval_Status__c == GlobalConstants.SEND_BACK){
                            updatePreviousDeviation = true;
                            List<Deviations_Conditions__c> deviationConditions = [SELECT Id,Approval__c 
                                                                                    From Deviations_Conditions__c 
                                                                                    WHERE Deviation_Code__c=:deviationMap.get('Deviation_Code__c') AND Loan__c=:loanApp.Id];
                                // removing approval from deviation to link new approval record from "Loan Application Approval Process" flow
                                if(deviationConditions!=null && !deviationConditions.isEmpty()){
                                    deviationConditions[0].Approval__c = null;
                                    update as system deviationConditions[0];
                                }
                        }else{
                            createDeviationApproval = false;
                        }
                        
                    }
                }
                
                Opportunity opprt= new Opportunity(id = loanApp.Id,Disbursement_Type_Validation__c ='Not-Matched',TA_Dealer__c = taDealer);
                if(String.isNotBlank(loanAsset[0].Asset_Usage__c) &&  loanAsset[0].Asset_Usage__c != GlobalConstants.LOAN_ASSET_DEMO_VEHICLE){
                    //deviationMap.put('Deviation_Master__c', deviationMasterId);  d
                    // added to skip creation incase of resubmission scenario
                    if(createDeviationApproval){
                       deviationMap.put('Loan__c', loanApp.Id);
                       if(!updatePreviousDeviation){
                            allParams.put('Deviations_Conditions__c',deviationMap );
                        }
                       approvalMap.put('Loan__c',loanApp.Id);
                       allParams.put('Approval__c',approvalMap ); 	
                    }else{
                        opprt.Sub_Stage__c = 'CPC Verification';
                    }
                }
                allObjects.add(opprt);
                createRecord(allParams);
            }
           
        }
    }

    /** 
    * 
    * @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
    * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
    */
    public List<Object> generateRequest(List<Object> recordList){
        List<Opportunity> oppList = new List<Opportunity>();
        if(recordList instanceOf List<Opportunity>) {
            oppList.addAll((List<Opportunity>)recordList);
          }
        if(!oppList.isEmpty()){
            getDealerDetails(oppList);
        }
            
        return null;
    }
     /** 
    * 
    * @description : Wrapper Class
    * @author : Sayalee
    */
    public class DealerInformation{
        
        Boolean taDealer;
        String vehicleType;
        Opportunity currentLoanApplication;
        DealerInformation(Boolean taDealer, String vehicleType, Opportunity currentLoanApplication){
            this.taDealer = taDealer;
            this.vehicleType = vehicleType;
            this.currentLoanApplication = currentLoanApplication;
        }
        
    }
}