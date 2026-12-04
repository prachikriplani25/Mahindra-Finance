/**
 * @description       : This class is created to call the updateapplication API for the PL Loan Application Journey
 * @author            : Abdul Hussain
 * @group             : 
 * @last modified on  : 14-05-2024
 * @last modified by  : Abdul Hussain
 * @Test Class        : PLLMSUpdateHandlerTest
 **/
public class PLLMSUpdateHandler {
    
    Id loanApplicationId; // Stores the loan application Id
    public LMSService service;//Service instance at class level
    Applicant__c primaryApplicant;
    Boolean finalUpdate; // stores the value if this is the final update and application can be closed for update
    Boolean moveToNextStage;
    List < Sobject > updateRecords = new List < Sobject > ();
    
    
    /**
     * @description Constructor of class , taking loan application and other required parameters as input
     * @author Abdul Hussain | 14-05-2024
     * @param loanApplicationId 
     * @param finalUpdate 
     * @param moveToNextStage 
     **/
    public PLLMSUpdateHandler(Id loanApplicationId, Boolean finalUpdate,Boolean moveToNextStage) {
        
        this.loanApplicationId = loanApplicationId;
        this.finalUpdate = finalUpdate;
        this.moveToNextStage = moveToNextStage;
        
        List<Applicant__c> applicantList = [SELECT Id, Name,Applicant_Full_Name__c,Entity_Type__c
                                    FROM Applicant__c where Loan__c =: loanApplicationId and Applicant_Type__c =:GlobalConstants.APPLICANT
                                    LIMIT 1];
        this.primaryApplicant = applicantList!=null && !applicantList.isEmpty() ? applicantList[0] : null;
    }
    
    
     /**
     * @description Main function to be called to initiate the request to update application
     * @author Abdul Hussain | 14-05-2024
     * @return IntegrationUtility.ResponseWrapper 

    public IntegrationUtility.ResponseWrapper updateApplication() {
        
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // RG : Added a common variable to store error message.
        String message = '';
        updateRecords = new List < Sobject > ();
        try {
            try {
                // This method fetch the Integration based on Application and Related loan application id. 
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_UPDATE_MASTER, relatedLoanApplicationId)[0];
            } catch (Exception e) {
                throw new GenericException(getMetadataValue('Master_Error'), true);
            }
            // This condition is added to fetch the related loan application record details if related loan application id is present. 
            if(relatedLoanApplicationId != null){
                String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
            }
            if (masterRecord != null) {
                //Integration_Master__c masterRecord = masterList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                    masterRecord.Integration_Checklists__r[0] :
                    null;
                // We will pass same to unique identifier in the request
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Related_Loan_Application__c = relatedLoanApplicationId,
                    Is_Latest__c = true,
                    Reference_ID__c = uuidValue);
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = true;
                reqWrapper.captureResponseInAttachment = true;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = (String) dataGenerator();
                System.debug(LoggingLevel.INFO,'#### request ' + reqWrapper.request);
                LMSUpdateWrapper.parse(reqWrapper.request);
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                IntegrationUtility utilityInstance = new IntegrationUtility();
                //List<Sobject> updateRecords = new List<Sobject>();
                    response = utilityInstance.initiateCallout(reqWrapper);
                if (existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()) {
                    update as System new Integration_checklist__c(Id = existingCheckListRecord.Id, Is_Latest__c = false);
                }
                Map < String, String > customerDet = new Map < String, String > ();
                Map < String, Object > result;
                String collateralNumber;
                System.debug(LoggingLevel.INFO,'@@@  response ' + response);
                if (response != null && response.response != null) {
                    System.debug(LoggingLevel.INFO, 'RESPNSE $$$$$ ' + response.response);
                    System.debug(LoggingLevel.INFO,'Status Code ' + response.statusCode);
                    result = (Map < String, Object > ) System.JSON.deserializeUntyped(response.response);
                    List < Object > createdCustomer;
                    String cifNumberString;
                    String customerNumberString;
                    map<String,String>customerCifNumberMap =new map<String, String>();
                    if (response.statusCode == 200) {
                        message = (String) result.get('successMessage');
                        // This contains the error message which might occur in instruments
                        String innerMessage = (String) result.get('failureMessage'); 
                        System.debug(LoggingLevel.INFO,'ERROR MESSAGE ' + innerMessage);
                        if(!String.isBlank(innerMessage)){
                            errorMessage = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + innerMessage;
                            updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                            // This is added to assign the error to the respective field of Loan Application or Related loan application. 
                            if(relatedLoanApplicationId != null){
                                updateRecords.add(new Related_Loan_Application__c(id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_UPDATE_API_ERROR));
                            } else{
                                updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                            }
                            throw new GenericException(errorMessage);
                        }
                        if (result.containsKey('customerCreatedDetails')) {
                            createdCustomer = (List < Object > ) result.get('customerCreatedDetails');
                        }
                        if (result.containsKey('cifNumber')){
                            cifNumberString =(String) result.get('cifNumber');
                        }
                        if(result.containsKey('customerNumber')){
                            customerNumberString = (String) result.get('customerNumber');
                        }
                        //Calling the Service method to get the customer Number vs Cif Number map.
                        //LMSService service =new LMSService(loanApplicationId);
                        customerCifNumberMap=service.getCifNumberMap(customerNumberString, cifNumberString);
                        for (Object c: createdCustomer) {
                            Map < String, Object > temp = (Map < String, Object > ) c;
                            customerDet.put((String) temp.get('customerReferenceNumber'), (String) temp.get('customerNumber'));
                        }
                        System.debug(LoggingLevel.Info, 'Success Message -- < ' + message);
                        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                            //This method is called to setup the details received from the API to Related Loan Application Fields. 
                            updateRecords.add(getRelatedRecordToUpdate(relatedLoanApplicationList[0], allApplicants, customerDet, customerCifNumberMap, result, errorMessage, message));
                        } else{ 
                            for (Applicant__c app: allApplicants) {
                                if (app.LMS_Customer_Number__c == null && customerDet.containsKey(app.Applicant_Id__c)) {
                                    updateRecords.add(new Applicant__c(id = app.Id, LMS_Customer_Number__c = customerDet.get(app.Applicant_Id__c)));
                                }
                                //Updating the LMS CIFNumber for all the applicants using the LMS CustomerNumber.
                                if(app.LMS_Customer_Number__c != null && customerCifNumberMap.containsKey(app.LMS_Customer_Number__c)){
                                    updateRecords.add(new Applicant__c(id = app.Id, LMS_CIF_Number__c  =customerCifNumberMap.get(app.LMS_Customer_Number__c)));
                                }
                            }
                            if(result.containsKey('collateralNumber') && result.get('collateralNumber') !=null){
                                collateralNumber = (String)result.get('collateralNumber');
                                updateRecords.add(new Loan_Asset__c(id = loanAsset.Id , LMS_Collateral_Number__c = collateralNumber)); 
                            }
                            if (String.isBlank(errorMessage) && message != null) {
                                updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Successful', Retry_Count__c = 0, Retry_LMS_Integration__c = false));
                            }
                        }
                        
                        //updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Identifier_Number__c = resParser.applicationNumber));
                    } else {
                        //  error desc is where you will get actual errors in case of apigee it will return error in message field
                        //  message in case status is not equal to 200
                        String innerMessage = (String)result.get('errorDesc') != null ? (String)result.get('errorDesc') : (String) result.get('message');
                        errorMessage = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + innerMessage;
                        updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                        if(relatedLoanApplicationId != null){
                            updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_UPDATE_API_ERROR));
                        } else{
                            updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                        }
                        System.debug(LoggingLevel.Info, 'Error Message -- < ' + errorMessage);
                        throw new GenericException(errorMessage);
                    }
                } 
                // NOTE : Remove this else part as it will be never reached.
                // else {
                //     errorMessage = 'Update API has failed and error is ' + 'Response received is not correct ';
                //     updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                //     updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                //     throw new GenericException(errorMessage);
                // }
            }
        } catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
            if (relatedLoanApplicationId == null) {
                UPDATE AS SYSTEM new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false);
            } else if(relatedLoanApplicationId != null){
                UPDATE AS SYSTEM new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_UPDATE_API_ERROR);
            }
        } finally {
            if(updatedRepaymentDetail != null){
                updateRecords.add(updatedRepaymentDetail);
            }
            Log.saveLogs();
            if (!updateRecords.isEmpty()) {
                //System.debug('updateRecords ' + JSON.serialize(updateRecords));
                update as system updateRecords;
            }
        }
     
        return response;
    }
     **/


}