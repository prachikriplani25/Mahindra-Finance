/**
** @author        Snehil Jaiswal
** @date          29/11/2023
** @description   This class is used to trigger the Form60 PDF Generation API
** Test class     CombinedDocumentIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**
*/
public inherited sharing class FormSixtyDocumentIntegrationHandler {
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    private static Integration_Checklist__c integrationChecklist = new Integration_Checklist__c();
    
    /**
    *  @description To defer the DML operation
    */
    public static void deferDML(){
        skipDML = true;
    }

    /**
    * @description This method is used to process the data and genrate JSON data
    * @param recordId
    * @param applicantId
    * @return String
    **/
    public static String genrateForm60JSONString(String recordId, String applicantId){
        Map<String, List<sObject>> sObjRecMap = JSONGeneratorHandler.genrateForm60ObjectAndRecordMap(JSONGeneratorHandler.getObjAndFieldMap('Form60'), recordId, applicantId);
        Map<String, Map<String, List<JsonMapper__mdt>>> nodeParentMap = JSONGeneratorHandler.getJSONAccNOde('Form60');
        Map<String, String> constantMap = new Map<String, String>();
        constantMap.put('ReferenceId',integrationChecklist.Reference_ID__c);
        if(sObjRecMap.containsKey('Applicant__c') && sObjRecMap.get('Applicant__c').size() > 0){
            Applicant__c appRec = (Applicant__c)sObjRecMap.get('Applicant__c')[0];
            String fatherName = appRec.Father_Name__c;
            if(String.isNotBlank(fatherName)) {
                List<String> nameList = fatherName.split(' ');
                constantMap.put('FatherFirstName', nameList[0]);
                Integer index = nameList.size();
                if(index == 2){
                    constantMap.put('FatherMiddleName', '');
                    constantMap.put('FatherLastName', nameList[1]);
                }
                if(index == 3){
                    constantMap.put('FatherMiddleName', nameList[1]);
                    constantMap.put('FatherLastName', nameList[2]);
                }
            }  
        }
        JSONGenerator jsonObj = JSON.createGenerator(true); 
        JSONGeneratorHandler.gen = jsonObj;
        JSONGeneratorHandler.sobjRecMap = sobjRecMap;
        JSONGeneratorHandler.constantMap = constantMap;
        jsonObj=  JSONGeneratorHandler.generateDataByParentNode(nodeParentMap.get('1').get('ParentKey'), nodeParentMap);
        
        return jsonObj.getAsString(); 
    }

    /**
    * @description This method is used to generate form 60 document
    * @param applicationId
    * @param applicantId
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper generateForm60Document(Id applicationId,String applicantId){
        IntegrationUtility.ResponseWrapper response;
        utilityInstance = new IntegrationUtility(GlobalConstants.ESIGN_PDF_GENERATION_API);
        if(applicationId !=null){
            if(skipDML){
                utilityInstance.deferDML();
            }
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            integrationChecklist.Loan__c = applicationId;
            integrationChecklist.Reference_ID__c = uuId.getValue();
            utilityInstance.requestInstance.request = (String)genrateForm60JSONString(applicationId, applicantId);
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            response = utilityInstance.initiateCallout();
        }
        return response;
    }
    /**
    *  @description To perform the DML operation
    */
    public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
        }
    }
}