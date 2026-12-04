public with sharing class ApplicantJsonPocController {
    private static final String MAPPING_API_NAME = 'ApplicantPOC';

    @AuraEnabled(cacheable=true)
    public static GenericJsonDeserializerService.TableResponse getApplicantJsonTable(String applicantId) {
        if (String.isBlank(applicantId)) {
            return new GenericJsonDeserializerService.TableResponse();
        }

        Applicant__c applicant = [
            SELECT First_Name__c, Last_Name__c, Mobile_Number__c, PAN_ID_DV__c, Date_of_Birth_DV__c
            FROM Applicant__c
            WHERE Id = :applicantId
            WITH USER_MODE
            LIMIT 1
        ];

        Map<String, Object> profileNode = new Map<String, Object>{
            'first_name' => applicant.First_Name__c,
            'last_name' => applicant.Last_Name__c
        };

        List<Object> contacts = new List<Object>{
            new Map<String, Object>{
                'type' => 'primary',
                'mobile_number' => applicant.Mobile_Number__c
            }
        };

        List<Object> kycRecords = new List<Object>{
            new Map<String, Object>{
                'pan_verified' => applicant.PAN_ID_DV__c,
                'dob_verified' => applicant.Date_of_Birth_DV__c
            }
        };

        Map<String, Object> applicantNode = new Map<String, Object>{
            'profile' => profileNode,
            'contacts' => contacts,
            'kyc' => kycRecords
        };

        Map<String, Object> payload = new Map<String, Object>{
            'applicant' => applicantNode
        };

        return GenericJsonDeserializerService.deserializeForTable(JSON.serialize(payload), MAPPING_API_NAME);
    }
}