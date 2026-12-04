/**
** @author        Abdul
** @date          26/06/2023
** @description   To get the SLA using business hours
** Test Class : OpportunitySLACalculationHelperTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul                26/06/2023         UDBTEY-1999      Initial Version
** 
*/
public without sharing class OpportunitySLACalculationHelper {

    @InvocableMethod(label='Get SLA Duration' 
        description='To calculate SLA based on business hours from the Branch State' category='Approval Record')
        /**
        * @description To calculate the SLA for the
        * @param inputVariables
        * @return List<Datetime>
        */
        public static List<Datetime> getSLADateTime(List<InputVariables> inputVariables) {

            InputVariables inputVar = new InputVariables();
            Datetime escaltionTime;
            try{
                if(inputVariables!=null && !inputVariables.isEmpty()){
                    inputVar = inputVariables[0];
                    Map<Id,String> branchStageMapping = new Map<Id,String>();
                    Id businessHoursId;
                    branchStageMapping.put(inputVar.branchId,inputVar.branchSate);
                    Map<Id,Id> branchBusinessHourMapping = Utility.getStateBusinessHoursMapping(branchStageMapping);
                    Id defaultBusinessHourId = Utility.getDefaultBusinessHoursId();
                    if(branchBusinessHourMapping!=null && branchBusinessHourMapping.containsKey(inputVar.branchId)){
                        businessHoursId = branchBusinessHourMapping.get(inputVar.branchId);
                    }else{
                        businessHoursId = defaultBusinessHourId;
                    }
                    DateTime startDate = system.now();
                    // ✅ Null check for slaInMinutes
                    Long slaInMilliseconds = 0;
                    if (inputVar.slaInMinutes != null) {
                        slaInMilliseconds = (Long)inputVar.slaInMinutes * 60000;
                    }
                    escaltionTime = BusinessHours.add(businessHoursId,startDate,slaInMilliseconds);
                }
            }catch(Exception ex) {Log.error(ex,Log.SeverityType.High);} 
            return new List<Datetime>{escaltionTime};
        }

        /**  
        * @description wrapper for input variable from flow
        * 
        */
        public class InputVariables{
            @InvocableVariable
            public Id branchId;
            @InvocableVariable
            public String branchSate;
            @InvocableVariable
            public Double slaInMinutes;
        }
        /**  
        * @description To update the Approval record require action to false
        * @param recordId
        */
        @AuraEnabled
        public static void updateApprovalRecord(Id recordId){
            try{
                List<Approval__c> approvalRecords = [SELECT Id From Approval__c 
                                                      WHERE Loan__c=:recordId AND
                                                      Require_Approver_Action__c = true
                                                      WITH SYSTEM_MODE
                                                      ORDER BY CreatedDate DESC
                                                      LIMIT 1];
                if(approvalRecords!=null && !approvalRecords.isEmpty()){
                    approvalRecords[0].Require_Approver_Action__c = false;
                    update as system approvalRecords;
                }
            }catch(Exception ex){Log.error(ex,Log.SeverityType.High);throw new AuraHandledException(ex.getMessage());}
        }
}