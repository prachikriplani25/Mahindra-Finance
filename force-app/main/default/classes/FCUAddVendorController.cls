/**========================================================================================
* @name FCUAddVendorController
* @description Controller for FCUAddVendor LWC Component
* @date [14/12/2023]
* @author Mukund Mundada 
===========================================================================================*/
public without sharing class FCUAddVendorController {
    /**
* @description to List of vendor data
* @return to return List of vendor data
* @param selectedState
*/
    @AuraEnabled
    public static List<User> getVendorUsers(String selectedState,String recordId) {
        Opportunity opp=[SELECT Id,FCU_Vendor__c FROM Opportunity WHERE Id=:recordId WITH SYSTEM_MODE];
        if(!string.isBlank(opp.FCU_Vendor__c)){
            opp.FCU_Vendor__c=null;
            if(Schema.sObjectType.Opportunity.isUpdateable()){
                update as system opp;
            }
        }
        return [SELECT Id, Name FROM User WHERE Contact.Account.Type='Vendor' AND state = :selectedState AND IsActive = True WITH SYSTEM_MODE];
    }
    /**
* @description to update vendor data on opportunity
* @return to return List of vendor data
* @param selectedVendor
* @param recordId 
*/
    @AuraEnabled
    public static string updateVendorUsers(String selectedVendor,String recordId) {
        try{
            Opportunity opp=new opportunity();
            opp.Id=recordId;
            opp.FCU_Vendor__c=selectedVendor;
            if(Schema.sObjectType.Opportunity.isUpdateable()){
                update as system opp;
            }
            return 'Success';
        }catch(Exception e){
            return 'Exception:'+e;
        }
    }
    
    
    /**
    * @description to List of vendor data
    * @return to return List of FCU user data
    */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getFCUApproverUsers(string sampledStatusBasedUserRole) {
        system.debug('sampledStatusBasedUserRole:::'+sampledStatusBasedUserRole);
        App_Constants__mdt userSettings = App_Constants__mdt.getInstance(sampledStatusBasedUserRole);
        system.debug('userSettings:::'+userSettings);
        List<String> userRoles = userSettings.Value__c.split(',');
        system.debug('userRoles:::'+userRoles);
        List<Map<String, String>> userList = new List<Map<String, String>>();
        for (User userDetail : [SELECT Id, Name, UserRole.Name, SAP_ID__c FROM User WHERE UserRole.DeveloperName IN :userRoles and IsActive = TRUE WITH SYSTEM_MODE ORDER BY Name]) {
            userList.add(
                new Map<String, String>{ 'label' => userDetail.Name + ' [' + userDetail.SAP_ID__c + ' - ' + userDetail.UserRole.Name + ']' , 'value' => userDetail.Id }
            );
        }
        system.debug(userList);
        return userList;
    }
    
    /**
    * @description show list of PDF files attached to the loan application
    * @return to return List of PDF files data
    */
    @AuraEnabled(cacheable=true)
    public static List<ContentDocumentLink> getPdfFiles(Id opportunityId) {
        List<ContentDocumentLink> pdfFiles = [
            SELECT ContentDocument.Title,ContentDocument.CreatedDate, ContentDocument.LatestPublishedVersionId
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :opportunityId
            AND ContentDocument.FileExtension = 'pdf' WITH SYSTEM_MODE ORDER BY ContentDocument.CreatedDate DESC
        ];
		return pdfFiles;
    }
}