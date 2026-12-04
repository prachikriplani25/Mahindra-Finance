/**========================================================================================
* @author : DialerFormController
* @description The handler class for Dialer Form integration
* Test Class DialerFormControllerTest
* Created Date: [15/09/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  15/09/2023                  Bhavesh                      Initial version
===========================================================================================*/
public WITH SHARING class DialerFormController {
    
     /**
    * @description getAppConstants
    * @author Bhavesh | 15/09/2023
    * @param applicationId
    * @return Map<String,String>
    **/
    @auraEnabled
    public static Map<String,String> getAppConstants(String applicationId){
        List<User> userList = [SELECT Id, SAP_Id__c 
                               FROM User
                               WHERE Id =: UserInfo.getUserId()
                               WITH SYSTEM_MODE];
        List<Opportunity> oppList = [SELECT Id, Branch__r.Branch_Code__c 
                                      FROM Opportunity
                                      WHERE Application_Id__c =: applicationId
                                      WITH SYSTEM_MODE];
        List<App_Constants__mdt> appConstants = [ SELECT Label,Name__c,DeveloperName,Value__c 
                                                  FROM App_Constants__mdt 
                                                Where DeveloperName Like '%Dialer_Form%'
                                                WITH SYSTEM_MODE];
        Map<String,String> returnMap = new  Map<String,String>();
        for(App_Constants__mdt appConstant : appConstants){
            returnMap.put(appConstant.Name__c, appConstant.value__c);
        }
        if(!userList.isEmpty() &&  !oppList.isEmpty()){
            returnMap.put('UserId',userList[0].SAP_ID__c);
            returnMap.put('branchCd',oppList[0].Branch__r.Branch_Code__c);
        }
        return returnMap;
    }

}