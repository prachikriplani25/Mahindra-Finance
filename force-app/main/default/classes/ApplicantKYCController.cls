/**========================================================================================
* @author : ApplicantKYCController
* @description Controller Class of show Applicant KYC Details
* Created Date: [05/09/2024]
* Created By: Gutha Yashwanth 
* 
* Date Modified                 Modified By                  Description of the update
*  05/09/2024                 Gutha Yashwanth                 
===========================================================================================*/
public without sharing class ApplicantKYCController {
	/**
    * @description method to get KYC Details from attachment.
    * @param recordId parent record id
    */
    @AuraEnabled(Cacheable=true)
    public static List<Response> getKYCDetails(Id recordId) {
        if(recordId != null){
            Applicant__c loanApplicant = [SELECT Id,Loan__c,Loan__r.Application_Id__c ,Applicant_Id__c
                                          FROM Applicant__c
                                          WHERE Id =: recordId
                                          WITH SYSTEM_MODE];
            
            string title = 'KYC Data for Opportunity '+loanApplicant.Loan__r.Application_Id__c;
            
            ContentDocumentLink contentLink = [SELECT ContentDocumentId,ContentDocument.Title,ContentDocument.CreatedDate
                                               FROM ContentDocumentLink 
                                               WHERE LinkedEntityId = :loanApplicant.Loan__c
                                               AND ContentDocument.Title =:title WITH SYSTEM_MODE ORDER BY ContentDocument.CreatedDate DESC LIMIT 1];
            
            ContentVersion contentVersion = [SELECT ContentDocumentId,ContentDocument.Title,VersionData,CreatedDate
                                             FROM ContentVersion 
                                             WHERE ContentDocumentId = :contentLink.ContentDocumentId WITH SYSTEM_MODE ORDER BY CreatedDate DESC LIMIT 1];
            String csvAsString= contentVersion.VersionData.toString();
            KYCResponseWrapper kycresponse = parse(csvAsString);
            List<Response> responseList = new List<Response>();
            for(data respdata : kycresponse.data){
                if(respdata.applicantId == loanApplicant.Applicant_Id__c){
                    responseList.add(respdata.ckycResponse.Response);
                }
            }
            return responseList;
        }else{
            return null;
        }
    }
    /**
    * @description method to deserialize JSON to object.
    * @param json
    */
    public static KYCResponseWrapper parse(String json) {
        return (KYCResponseWrapper) System.JSON.deserialize(json, KYCResponseWrapper.class);
    }
    public class KYCResponseWrapper{
        @AuraEnabled public String applicationId;
        @AuraEnabled public list<data> data;
    }
    public class data{
        @AuraEnabled public String applicantId;
        @AuraEnabled public ckycResponse ckycResponse;
    }
    public class ckycResponse{
        @AuraEnabled public Response Response;
    }
    public class Response{
        @AuraEnabled public String entity_type;
        @AuraEnabled public kyc_data kyc_data;
        @AuraEnabled public String customer_id;
        @AuraEnabled public String kyc_status;
        @AuraEnabled public String kyc_remarks;
        @AuraEnabled public String mobile_number;
        @AuraEnabled public String kyc_mode;
        @AuraEnabled public String pan;
        @AuraEnabled public String application_id;
        @AuraEnabled public String req_status;
    }
    public class kyc_data{
        @AuraEnabled public ckyc_details ckyc_details;
        @AuraEnabled public aadhaar_xml aadhaar_xml;
        @AuraEnabled public digilocker digilocker;
    }
    public class aadhaar_xml {
        @AuraEnabled public String dob;
        @AuraEnabled public String house_number;
        @AuraEnabled public String gender;
        @AuraEnabled public String landmark;
        @AuraEnabled public String father_name;
        @AuraEnabled public String location;
        @AuraEnabled public String district;
        @AuraEnabled public String name;
        @AuraEnabled public String country;
        @AuraEnabled public String pincode;
        @AuraEnabled public String combined_address;
        @AuraEnabled public String post_office;
        @AuraEnabled public String aadhar_no;
        @AuraEnabled public String state;
        @AuraEnabled public String street;
        @AuraEnabled public String subdistrict;
        @AuraEnabled public List<aadhaar_docs> aadhaar_docs;
        @AuraEnabled public String vtc_name;
    }
    public class aadhaar_docs {
        @AuraEnabled public String doc_type;
        @AuraEnabled public String dms_doc_id;
    }
    public class digilocker {
        @AuraEnabled public String subdistrict;
        @AuraEnabled public String location;
        @AuraEnabled public String post_office;
        @AuraEnabled public String vtc_name;
        @AuraEnabled public String state;
        @AuraEnabled public String district;
        @AuraEnabled public String country;
        @AuraEnabled public String landmark;
        @AuraEnabled public String pincode;
        @AuraEnabled public String street;
        @AuraEnabled public String aadhar_no;
        @AuraEnabled public String house_number;
        @AuraEnabled public String gender;
        @AuraEnabled public String combined_address;
        @AuraEnabled public String dob;
        @AuraEnabled public List<digiDocs> digiDocs;
        @AuraEnabled public String name;
    }
    public class digiDocs {
        @AuraEnabled public String doc_type;
        @AuraEnabled public String dms_doc_id;
    }
    public class ckyc_details {
        @AuraEnabled public String CKYCFormSixty;
        @AuraEnabled public String CKYCPerAddCountry;
        @AuraEnabled public String CKYCPerAddPin;
        @AuraEnabled public String CKYCPerAddState;
        @AuraEnabled public String CKYCPerAddPOA;
        @AuraEnabled public String CKYCPerAddDistrict;
        @AuraEnabled public String CKYCPerAddSameasCorAdd;
        @AuraEnabled public String CKYCPerAddCity;
        @AuraEnabled public String CKYCCorAdd1;
        @AuraEnabled public String CKYCPerAdd3;
        @AuraEnabled public String CKYCCorAdd2;
        @AuraEnabled public String CKYCPerAdd2;
        @AuraEnabled public String CKYCCorAdd3;
        @AuraEnabled public String CKYCPerAdd1;
        @AuraEnabled public String CKYCCorAddCity;
        @AuraEnabled public String CKYCPAN;
        @AuraEnabled public String CKYCCorAddDistrict;
        @AuraEnabled public String CKYCDOB;
        @AuraEnabled public String CKYCCorAddState;
        @AuraEnabled public String CKYCGender;
        @AuraEnabled public String CKYCCorAddCountry;
        @AuraEnabled public String CKYCMotherFullName;
        @AuraEnabled public String CKYCCorAddPin;
        @AuraEnabled public String CKYCMotherLastName;
        @AuraEnabled public String CKYCCorAddPOA;
        @AuraEnabled public String CKYCMotherMiddletName;
        @AuraEnabled public String CKYCResTelSTD;
        @AuraEnabled public String CKYCMotherFirstName;
        @AuraEnabled public String CKYCResTelNumber;
        @AuraEnabled public String CKYCMotherNamePrefix;
        @AuraEnabled public String CKYCOffTelSTD;
        @AuraEnabled public String CKYCFatherFullName;
        @AuraEnabled public String CKYCOffTelNumber;
        @AuraEnabled public String CKYCFatherLastName;
        @AuraEnabled public String CKYCMobileISD;
        @AuraEnabled public String CKYCFatherMiddleName;
        @AuraEnabled public String CKYCMobileNumber;
        @AuraEnabled public String CKYCFatherFirstName;
        @AuraEnabled public String CKYCEmailAdd;
        @AuraEnabled public String CKYCFatherNamePrefix;
        @AuraEnabled public String CKYCRemarks;
        @AuraEnabled public String CKYCMaidenFullName;
        @AuraEnabled public String CKYCDateofDeclaration;
        @AuraEnabled public String CKYCPlaceofDeclaration;
        @AuraEnabled public String CKYCMaidenLastName;
        @AuraEnabled public String CKYCTypeofDocSubmitted;
        @AuraEnabled public String CKYCMaidenMiddleName;
        @AuraEnabled public String CKYCKYCVerificationDate;
        @AuraEnabled public String CKYCMaidenFirstName;
        @AuraEnabled public String CKYCMaidenNamePrefix;
        @AuraEnabled public String CKYCKYCVerificationName;
        @AuraEnabled public String CKYCFullName;
        @AuraEnabled public String CKYCKYCVerificationDesg;
        @AuraEnabled public String CKYCLastName;
        @AuraEnabled public String CKYCKYCVerificationBranch;
        @AuraEnabled public String CKYCMiddleName;
        @AuraEnabled public String CKYCKYCVerificationEmpcode;
        @AuraEnabled public String CKYCFirstName;
        @AuraEnabled public String CKYCNumberofIds;
        @AuraEnabled public String CKYCNamePrefix;
        @AuraEnabled public String CKYCNumberofRelatedPersons;
        @AuraEnabled public String CKYCAccType;
        @AuraEnabled public String CKYCNumberofImages;
        @AuraEnabled public String CKYCConstiType;
        @AuraEnabled public String CKYCCorCombinedAddress;
        @AuraEnabled public List<CKYCIDDetails> CKYCIDDetails;
        @AuraEnabled public String CKYCPerCombinedAddress;
        @AuraEnabled public List<CKYCImageDetails> CKYCImageDetails;
        @AuraEnabled public String CKYCId;
        @AuraEnabled public String ckyc_source;
    }
    public class CKYCImageDetails {
        @AuraEnabled public String doc_type;
        @AuraEnabled public String dms_doc_id;
    }
    public class CKYCIDDetails {
        @AuraEnabled public String CKYCIDType;
        @AuraEnabled public String CKYCIDNumber;
        @AuraEnabled public String CKYCIDVerificationStatus;
        @AuraEnabled public String CKYCIDSequence;
    }
}