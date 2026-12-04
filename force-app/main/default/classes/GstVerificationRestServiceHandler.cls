/**
** @author        Adarsh
** @date          06/01/2026
** @description   This class is used as a callback service for GST Verification Request
** Modification Log:
** Test class : GstVerificationRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Adarsh            06/01/2026        UDBTEY-XXXX           Initial Version
**
*/

public without sharing class GstVerificationRestServiceHandler implements IIntegrationCallback{
    
    /*******************************************************************************************************
   * @description Returns Integration_Checklist__c
   * @param  request
   * @param  response
   * @param  callbackChecklist 
   * @return Integration_Checklist__c
   */
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
        String requestBody = request.requestBody.toString();
        String applicationID = processGstVerificationResponse(requestBody, callbackChecklist);
        CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(applicationID, 'gstverificationresult');     
        CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo,'Successfully processed', false);  
        response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, data).toString());
        return callbackChecklist;
    }
    
    /**
    * @description Processing the GST Verification Response and Updating Applicant records
    * @param  gstVerificationResponse JSON string response
    * @param  callbackChecklist Integration checklist record
    * @return applicationId
    */
    public static string processGstVerificationResponse(String gstVerificationResponse, Integration_Checklist__c callbackChecklist){
        ResponseWrapper responseData = String.isNotBlank(gstVerificationResponse) ? (ResponseWrapper)JSON.deserialize(gstVerificationResponse, ResponseWrapper.class) : NULL;
        Savepoint sp = Database.setSavepoint();
        try{
            
            if(responseData != NULL && String.isBlank(responseData.applicationId)){
                 throw new GenericException('ER0005', true);
            }
            List<Opportunity> oppList = Utility.getLoanApplication(responseData.applicationId);
            if(responseData != NULL &&  oppList.size()==0){
                throw new GenericException('ER0058', true); 
            }
            if(callbackChecklist != null){
            	callbackChecklist.Loan__c = oppList[0].Id;
            }
            set<String> applicantExtrId = new Set<String>();
            List<Applicant__c> applicantsToBeUpdated = new List<Applicant__c>();
            
            if(responseData != NULL && responseData.data != NULL){
                for(ApplicantData dataRec : responseData.data){
                    if(String.isBlank(dataRec.applicantId)){
                        throw new GenericException('ER0057', true);
                    }
                    applicantExtrId.add(dataRec.applicantId);
                }
                
                Map<String,Applicant__c> applicantRecMap = Utility.getApplicantIdMap(applicantExtrId);
                
                if(applicantRecMap.size() != applicantExtrId.size()){
                    throw new GenericException('ER0057', true);
                }
                
                for(ApplicantData dataRec : responseData.data){
                    if(dataRec.idfyResponse != NULL && dataRec.idfyResponse.result != NULL && dataRec.idfyResponse.result.source_output != NULL){
                        SourceOutput sourceOutput = dataRec.idfyResponse.result.source_output;
                        
                        if(applicantRecMap != NULL && applicantRecMap.get(dataRec.applicantId) != NULL){
                            Applicant__c applicant = applicantRecMap.get(dataRec.applicantId);

                            if(sourceOutput != NULL){
                                applicant.GSTIN_Status__c = sourceOutput.gstin_status;
                                applicant.GSTIN_Legal_Name__c = sourceOutput.legal_name;
                                applicant.GSTIN_Effective_Date_Of_Registration__c = sourceOutput.date_of_registration; 
                                applicant.GSTIN_Constitution_of_Business__c = sourceOutput.constitution_of_business; 
                                applicant.GSTIN_Date_of_Cancellation__c = sourceOutput.date_of_cancellation;
                                applicant.GSTIN_Last_updated_date__c = sourceOutput.last_updated_date; 
                                applicant.GSTIN_Trade_Name__c = sourceOutput.trade_name;
                                if(sourceOutput.principal_place_of_business_fields != NULL){
                                    applicant.GSTIN_Nature_of_principal_Business__c = sourceOutput.principal_place_of_business_fields.nature_of_principal_place_of_business;
                                    if(sourceOutput.principal_place_of_business_fields.principal_place_of_business_address != NULL){
                                        applicant.GSTIN_Principal_Place_Of_Business__c = JSON.serialize(sourceOutput.principal_place_of_business_fields.principal_place_of_business_address);                                        
                                    }
                                }
                                if(sourceOutput.additional_place_of_business_fields != NULL) { 
                                    applicant.GSTIN_Nature_of_addl_place_of_Business__c = sourceOutput.additional_place_of_business_fields.nature_of_additional_place_of_business; 
                                    if(sourceOutput.additional_place_of_business_fields.additional_place_of_business_address != NULL){
                                        applicant.GSTIN_Additional_Place_Of_Business_Add__c = JSON.serialize(sourceOutput.additional_place_of_business_fields.additional_place_of_business_address); 
                                    }
                                }
                                if(sourceOutput.filing_details != NULL) {
                                    applicant.GSTIN_Filing_Details__c = JSON.serialize(sourceOutput.filing_details); 
                                }
                                applicantsToBeUpdated.add(applicant);
                            }
                        }
                    }
                }
                
                if(!applicantsToBeUpdated.isEmpty()){
                    Update AS SYSTEM applicantsToBeUpdated;
                }
            }
 
        }catch(Exception ex){    
            Database.rollback(sp);
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
            throw ex; 
        }
        return responseData != NULL ? responseData.applicationId : NULL;
    }
    
    //@description   This class is used as JSON Parser for GstVerificationRestServiceHandler 
    public class ResponseWrapper {
        public String applicationId;
        public List<ApplicantData> data;
    }
    
    //@description   This class is used to store Applicant details of GST Verification response
    public class ApplicantData {
        public String applicantId;
        public IdfyResponse idfyResponse;
    }
    
    //@description   This class is used to store IdfyResponse details
    public class IdfyResponse {
        public String action;
        public String completed_at;
        public String created_at;
        public String group_id;
        public String request_id;
        public Result result;
    }
    
    //@description   This class is used to store Result details
    public class Result {
        public SourceOutput source_output;
        public String status;
        public String task_id;
        public String type;
    }
    
    //@description   This class is used to store SourceOutput details
    public class SourceOutput {
        public AdditionalPlaceOfBusinessFields additional_place_of_business_fields;
        public String centre_jurisdiction;
        public String centre_jurisdiction_code;
        public String constitution_of_business;
        public String date_of_cancellation;
        public String date_of_registration;
        public String gstin;
        public String gstin_status;
        public String last_updated_date;
        public String legal_name;
        public List<String> nature_of_business_activity;
        public PrincipalPlaceOfBusinessFields principal_place_of_business_fields;
        public String source;
        public String state_jurisdiction_code;
        public String status;
        public String taxpayer_type;
        public String trade_name;
        public String einvoice_status;
        public String status_details;
        public String annual_turnover;
        public String annual_turnover_fy;
        public String aadhaar_validation;
        public List<String> promoters;
        public String percentage_in_cash;
        public String percentage_in_cash_fy;
        public List<List<HsnDetail>> hsn_details;
        public List<FilingDetail> filing_details;
    }
    
    //@description   This class is used to store Principal Place of Business Fields
    public class PrincipalPlaceOfBusinessFields {
        public String nature_of_principal_place_of_business;
        public Address principal_place_of_business_address;
    }
    
    //@description   This class is used to store Additional Place of Business Fields
    public class AdditionalPlaceOfBusinessFields {
        public Address additional_place_of_business_address;
        public String nature_of_additional_place_of_business;
    }
    
    //@description   This class is used to store Address details
    public class Address {
        public String building_name;
        public String city;
        public String door_number;
        public String dst;
        public String floor_number;
        public String latitude;
        public String location;
        public String longitude;
        public String pincode;
        public String state_name;
        public String street;
    }
    
    //@description   This class is used to store HSN Details
    public class HsnDetail {
        public String hsn_code;
        public String hsn_description;
        public String type;
    }
    
    //@description   This class is used to store Filing Details
    public class FilingDetail {
        public List<Gstr3b> gstr3b;
        public List<Gstr1Iff> gstr_1_iff;
    }
    
    //@description   This class is used to store GSTR-3B details
    public class Gstr3b {
        public String fy;
        public String tax_period;
        public String date_of_filing;
        public String status;
    }
    
    //@description   This class is used to store GSTR-1/IFF details
    public class Gstr1Iff {
        public String fy;
        public String tax_period;
        public String date_of_filing;
        public String status;
    }
}