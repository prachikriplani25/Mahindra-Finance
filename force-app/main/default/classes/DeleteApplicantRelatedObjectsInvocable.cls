/**
** @author      :    Abdul Hussain
** @date        :    09/08/2024
** @description :   This class is used as controller deleting Applicant and its Related Objects
** Test class   : DeleteApplicantRelatedObjectsInvcbleTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         09/08/2024        MT-1218        Initial Version
**
*/
public without sharing class DeleteApplicantRelatedObjectsInvocable {
   
    /**
    * @description This method will be called from flow to delete applicant and its related records
    * @author Abdul Hussain | 09/08/2024
    * @param inputVariables 
    **/
    @InvocableMethod(label='Delete Inactive Applicant and its child records' 
    description='To delete Applicant and its child records when marked as In Active' category='Applicant')
    public static void deleteApplicantAndRelatedObjects(List<Applicant__c> inputVariables) {
      
        String queryTemplate;
        Map<String, List<SObject>> sobjectMapByType = new Map<String, List<SObject>>();
        Database.DeleteResult[] deletedList;

        try {
            String objects = App_Constants__mdt.getInstance('Applicant_Related_Objects_To_Delete')?.Value_Long__c;
            List<String> objectList = objects.split(',');
            Map<String, Object> queryBinds = new Map<String, Object>();

            Set<Id> applicantIds = new Set<Id>();
            for (Applicant__c applicant : inputVariables) {
                applicantIds.add(applicant.Id);
            }
            queryBinds.put('applicantIds', applicantIds);

            for (String objectName : objectList) {
                queryTemplate = 'SELECT Id FROM {0} WHERE {1}';
                String filterCondition = 'Applicant__c IN :applicantIds';

                List<SObject> queriedRecords = Database.queryWithBinds(
                    String.format(queryTemplate, new List<String>{objectName, filterCondition}),
                    queryBinds,
                    AccessLevel.SYSTEM_MODE
                );

                if (!sobjectMapByType.containsKey(objectName)) {
                    sobjectMapByType.put(objectName, new List<SObject>());
                }
                sobjectMapByType.get(objectName).addAll(queriedRecords);
            }

            if (!sobjectMapByType.containsKey('Applicant__c')) {
                sobjectMapByType.put('Applicant__c', new List<SObject>());
            }
            sobjectMapByType.get('Applicant__c').addAll(inputVariables);
            List<String> errorList = new List<String>();
            // Deleting records in batches
            for (List<SObject> recordsToDelete : sobjectMapByType.values()) {
                if (!recordsToDelete.isEmpty()) {
                    deletedList = Database.delete(recordsToDelete, false);
                    for (Database.DeleteResult result : deletedList) {
                        if (!result.isSuccess()) {
                            for(Database.Error error : result.getErrors()) {
                             Log.error('Deletion Faild - '+ result.getId() + ' - ' + error.getMessage(), Log.SeverityType.High);
                            }
                        }
                    }
                }
            }
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }

}