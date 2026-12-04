/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : ApplicantConsentController
 * Author          : Ashwin
 * Created Date    : Nov 17, 2026
 * Last Modified By: Ashwin
 * Last Modified On: Nov 17, 2026
 * Description     : This class implemented to show the cpc user - the consent section details.
 *  
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Nov 17, 2026  │ Ashwin   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Story: PL-2191/PL-2184
 */


public with sharing class ApplicantConsentController {

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getConsentMessages() {

        Map<String, String> messages = new Map<String, String>();

        for (App_Constants__mdt record : [ SELECT Name__c, Value_Long__c, Sort_Order__c FROM App_Constants__mdt WHERE Name__c != null WITH SYSTEM_MODE ]) {
            messages.put( record.Name__c, record.Value_Long__c );
        }

        return messages;
    }

    @AuraEnabled(cacheable=true)
    public static List<Applicant__c> getConsentDetails(Id oppId) {
        return [Select Id, Onboarding_consent__c, Marketing_Message_C3__c, Marketing_Message_C2__c, Marketing_Message_C1__c, Personal_Data_Consent__c, Applicant_Type__c from Applicant__c where Loan__c =: oppId WITH SYSTEM_MODE Order By CreatedDate desc ];
    }
}