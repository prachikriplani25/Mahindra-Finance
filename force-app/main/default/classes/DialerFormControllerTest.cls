/**========================================================================================
* @author : DialerFormControllerTest
* @description Test class for DialerFormController
* Created Date: [15/09/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  15/09/2023                  Bhavesh                      Created Test Class
===========================================================================================*/
@IsTest
public class DialerFormControllerTest {
    @IsTest
    public static void testGetAppConstants(){
        User testUser = [Select Id From User Where Id =: Userinfo.getUserId()];
        TestDataFactory.createLoanApplicantAdd(1,null);
        Opportunity opp = [Select Id,Application_Id__c from Opportunity WHERE CreatedDate = TODAY ];
        System.runas(testUser){
            TestDataFactory.assignPermission();
         
            Test.startTest();
            Map<String, String> result = DialerFormController.getAppConstants(opp.Application_Id__c);
            System.assert(result.values().size() > 0);
            Test.stopTest();
        }
    }
    
}