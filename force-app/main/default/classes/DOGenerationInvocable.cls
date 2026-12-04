/**
** @author        Abdul Hussain
** @date          20/10/2023
** @description   This class is used to trigger the DO generation
** Test class : DOGenerationInvocableTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain      20/10/2023       UDBTEY-3289      Initial Version
**
*/
public without sharing class DOGenerationInvocable {
    @InvocableMethod(label='DO Generation' description='To trigger the DO generation'  category='Document Generation')
    /**
* @description To trigger the DO
* @param inputVariables  List of InputVariables
*/
    public static void triggerDOGeneration(List<InputVariables> inputVariables) {
        Document_Checklist__c documentChecklistRecord;
        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Id = inputVariables[0].relatedLoanApplicationId;
        Set<String> documentGenerationFailedStatus = new Set<String>();
        documentGenerationFailedStatus.add(GlobalConstants.DMS_FAILED);
        documentGenerationFailedStatus.add(GlobalConstants.DOCUMENT_GENERATION_FAILED);
        documentGenerationFailedStatus.add(GlobalConstants.DOCUMENT_GENERATION_QR_FAILURE_STATUS);
        try{
            String qrBase64; 
            Id applicationId  = inputVariables[0].applicationId;
            Id relatedLoanApplicationId  = inputVariables[0].relatedLoanApplicationId;
            List<Document_Checklist__c> documentChecklist = DocumentService.getDODocumentCheckList(applicationId,'Delivery Order', relatedLoanApplicationId);
            if(documentChecklist!=null && !documentChecklist.isEmpty()){
                documentChecklistRecord = documentChecklist[0];
                IntegrationUtility.ResponseWrapper doResponse;
                IntegrationUtility.ResponseWrapper udoResponse;
                IntegrationUtility.ResponseWrapper dmsResponse;
                IntegrationUtility.ResponseWrapper dDasResponse;
                DOIntegrationHandler.deferDML();
                
                //This is used for Multi Asset QR Generation as a part of MT-14284 - Getting QR Code Base 64 Content
                if(!inputVariables.isEmpty() && inputVariables[0].relatedLoanApplicationId != NULL){
                    documentChecklistRecord.Related_Loan_Application__c = inputVariables[0].relatedLoanApplicationId;
                    udoResponse = QRUDOIntegrationHandler.generateQRCodeForDODocument(applicationId, inputVariables[0].relatedLoanApplicationId);
                }else{
                    //This is used for Single Asset QR Generation - Getting QR Code Base 64 Content
                    udoResponse = QRUDOIntegrationHandler.generateQRCodeForDODocument(applicationId);
                }
                Map<String,Object> udoResponseMap = (Map<String,Object>)JSON.deserializeUntyped(udoResponse.response);
                if(udoResponseMap.get('QRBase64') != NULL){
                    qrBase64 = String.valueOf(udoResponseMap.get('QRBase64'));
                    if(!inputVariables.isEmpty() && inputVariables[0].relatedLoanApplicationId != NULL){
                        //This is used for Multi Asset Do Generation as a part of MT-14284 - Getting Do Document for Related Loan Application
                        doResponse =  DOIntegrationHandler.generateDODocument(applicationId, qrBase64, inputVariables[0].relatedLoanApplicationId);
                    } else{
                        //This is used for Single Asset Do Generation
                        doResponse =  DOIntegrationHandler.generateDODocument(applicationId, qrBase64);
                    }
                    
                    
                    Map<String,Object> responseMap = (Map<String,Object>)JSON.deserializeUntyped(doResponse.response);
                    system.debug('responseMap'+responseMap);
                    if(doResponse.statusCode == 200 && (String)responseMap.get('status') == GlobalConstants.SUCCESS){
                        if(!boolean.valueof(App_Constants__mdt.getInstance('Skip_InsertQR').value__c) && !inputVariables.isEmpty() && inputVariables[0].relatedLoanApplicationId != NULL){
                            dDasResponse = DDasIntegrationHandler.insertQRAudit(applicationId, inputVariables[0].relatedLoanApplicationId);
                        } else if(!boolean.valueof(App_Constants__mdt.getInstance('Skip_InsertQR').value__c)){
                            dDasResponse = DDasIntegrationHandler.insertQRAudit(applicationId);
                        }
                        String fileContent = (String) responseMap.get('content');
                        dmsResponse = DMSAddIntegrationHandler.addDMSDocument(applicationId, EncodingUtil.base64Decode(fileContent), documentChecklistRecord,'');
                        if(dmsResponse.statuscode == 200 && dmsResponse.isSuccess == true){
                            documentChecklistRecord.Document_Generation_Status__c = GlobalConstants.COMPLETED; 
                            rla.Do_Generation_Status__c = GlobalConstants.DO_COMPLETED;
                            // update the DO Generation details
                            if(!inputVariables.isEmpty() && inputVariables[0].relatedLoanApplicationId != NULL){
                                updateDOIssuanceDetailsRLA(inputVariables[0].relatedLoanApplicationId);
                            } else{
                                system.debug('hi');
                                updateDOIssuanceDetails(applicationId);
                            }
                        }else{
                            documentChecklistRecord.Document_Generation_Status__c = GlobalConstants.DMS_FAILED;
                            rla.Do_Generation_Status__c = GlobalConstants.DO_DOCUMENT_GENERATION_FAILED;
                        }
                    }else{
                        documentChecklistRecord.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATION_FAILED;
                        rla.Do_Generation_Status__c = GlobalConstants.DO_DOCUMENT_GENERATION_FAILED;
                    } 
                }
                else{
                    documentChecklistRecord.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATION_QR_FAILURE_STATUS;
                    rla.Do_Generation_Status__c = GlobalConstants.DO_DOCUMENT_GENERATION_FAILED;
                }
                
                
            }else{
                throw new GenericException('ER0012');
            }
        }catch(Exception ex){
            if(documentChecklistRecord != null){
                documentChecklistRecord.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATION_FAILED;
            }
            if(!inputVariables.isEmpty() && inputVariables[0].relatedLoanApplicationId != null){
                rla.Do_Generation_Status__c = GlobalConstants.DO_DOCUMENT_GENERATION_FAILED;
            }
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
            if(documentChecklistRecord != null){
                if(documentGenerationFailedStatus.contains(documentChecklistRecord.Document_Generation_Status__c)){
                    Integer retryCount = documentChecklistRecord.Retry_Count__c != null ? Integer.valueOf(documentChecklistRecord.Retry_Count__c) : 0;
                    documentChecklistRecord.Retry_Count__c = retryCount + 1;
                }
                Update as System documentChecklistRecord;
                if(!inputVariables.isEmpty() && inputVariables[0].relatedLoanApplicationId != null && rla?.Do_Generation_Status__c != null){
                    RelatedLoanApplicationUtility.updateRelatedLoanApplications(new List<Related_Loan_Application__c>{rla});
                }
                if(!inputVariables.isEmpty() && inputVariables[0].relatedLoanApplicationId == null && inputVariables[0].applicationId != null){
                    System.enqueueJob(new DoGenerationQueueable(null, inputVariables[0].applicationId, null));
                }
            }
            QRUDOIntegrationHandler.performDML();
            DOIntegrationHandler.performDML();
            DDasIntegrationHandler.performDML();
        }
    }
    
    /**
* @description To update DO Issuance details
* @param applicationId 
*/
    private static void updateDOIssuanceDetails(Id applicationId) {
        
        List<Opportunity> applicationList =  Utility.getLoanAndOtherAddOnRecords(new Set<String>{applicationId});
        
        if(applicationList != null && !applicationList.isEmpty()){
            applicationList[0].DO_Issuance_Date__c = System.today();
            applicationList[0].DO_Issuance_DateTime__c = System.now(); //us 1167
            update as system applicationList[0];
        }
        
    }

    /**
* @description To update DO Issuance details
* @param applicationId 
*/
    private static void updateDOIssuanceDetailsRLA(Id relatedLoanApplicationId) {
        Related_Loan_Application__c rlaRecord = new Related_Loan_Application__c();
        rlaRecord.Id = relatedLoanApplicationId;
        rlaRecord.DO_Issuance_Date__c = System.today();
        RelatedLoanApplicationUtility.updateRelatedLoanApplications(new List<Related_Loan_Application__c>{rlaRecord});
    }
    
    /** @description wrapper for input variable from flow */
    public class InputVariables{
        @InvocableVariable public Id applicationId;
        @InvocableVariable public Id relatedLoanApplicationId;
    }
    
}