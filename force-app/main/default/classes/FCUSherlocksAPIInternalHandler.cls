/*******************************************************************************************
* @Name         FCUSherlocksAPIInternalHandler
* @author       Kavithanbabu
* @description  This class used as handler for the Sherlock Internal API
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date             Story                  Description
*-------------------------------------------------------------------------------------------
*  1.0            Kavithanbabu         23/04/2023      UDBTEY-11127           Initial Creation                                                      
*******************************************************************************************/
public without sharing class FCUSherlocksAPIInternalHandler extends IntegrationHandler{
    
    Id loanApplicationId; // Stores the loan application Id
    String uuidValue;
    Opportunity opp; // Stores the Opportunity instance
    FCUSherlockService serviceObj = new FCUSherlockService();
    
    /**
    * @description constructor function
    * @param loanApplication id
    **/
    public FCUSherlocksAPIInternalHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
    }
    
    /**
    * @description default function to generate the request
    * @param recordList - list of objects
    * @return List - list of strings
    **/
    public List <Object> generateRequest(List <Object> recordList) {
        return new List <String> ();
    }
    
    /**
    * @description function to generate the request params
    * @return string - json string with request params
    **/
    public string dataGenerator(){
        sherlocksInternalAPIWrapper reqHeader =new sherlocksInternalAPIWrapper();
        try {
            Applicant__c loanAppData = [SELECT Loan__r.Id, Loan__r.Application_Id__c, Applicant_Id__c, Loan__r.Branch__r.Branch_Code__c, 
                                    Loan__r.Sector__c, Loan__r.Branch__r.Branch_Region__c, Loan__r.DateTimeCreated__c, Loan__r.Requested_Loan_Amount__c, 
                                    Loan__r.Gross_LTV__c, Loan__r.Tenure__c, Applicant_Type__c, Gender__c, Education_Qualification__c, 
                                    Applicant_Full_Name__c, Name_as_per_NSDL__c, Date_of_Birth__c, Age__c, POI_Type__c, POI_ID__c, Party_Relationship__c, 
                                    Mobile_Number__c, Email_Id__c, Declared_Annual_Gross_Income__c, Id FROM Applicant__c where 
                                    Loan__c = :loanApplicationId and Applicant_Type__c = :GlobalConstants.APPLICANT WITH SYSTEM_MODE LIMIT 1];
        
            LIST<Address__c> applicantAddress = new LIST<Address__c>();
    
            applicantAddress = [SELECT Id, Address_Type__c,Address_Line_1__c, Address_Line_2__c, Address_Line_3__c, City__c, 
                                State__c, Zip_Code_Value__c, Zip_Code__r.Name, Zip_Code__r.City_Village__r.Name, 
                                Zip_Code__r.City_Village__r.District__r.State__c from Address__c where Applicant__c = :loanAppData.Id
                                AND Address_Type__c='Permanent Address' WITH SYSTEM_MODE LIMIT 1];
            
            if(applicantAddress.size() <= 0){
                applicantAddress = [SELECT Id, Address_Type__c,Address_Line_1__c, Address_Line_2__c, Address_Line_3__c, City__c, 
                                State__c, Zip_Code_Value__c, Zip_Code__r.Name, Zip_Code__r.City_Village__r.Name, 
                                Zip_Code__r.City_Village__r.District__r.State__c from Address__c  where Applicant__c = :loanAppData.Id 
                                AND Address_Type__c ='Communication Address' WITH SYSTEM_MODE LIMIT 1];
            }
            
            XMLStreamWriter writer = new XMLStreamWriter();
    
            writer.writeStartElement(null, 'REQUEST-FILE', null);
                writer.writeStartElement(null, 'HEADER-SEGMENT', null);
                    writer.writeStartElement(null, 'REQUEST-ACTION-TYPE', null);
                        App_Constants__mdt sherlockRat  = App_Constants__mdt.getInstance('Sherlock_Request_Action_Type');
                        writer.writeCharacters(sherlockRat.Value__c);
                    writer.writeEndElement(); // REQUEST-ACTION-TYPE
    
                    writer.writeEmptyElement(null, 'RES-FOR-FUTURE2', null);
                    writer.writeEmptyElement(null, 'RES-FOR-FUTURE1', null);
    
                    writer.writeStartElement(null, 'DATE-OF-REQUEST', null);
                    DateTime requestDate = Date.valueof(System.TODAY());
                    String requestDateFormatted = requestDate.format('dd-MM-yyyy') ;
                    writer.writeCharacters(String.valueOf(requestDateFormatted));
                    writer.writeEndElement(); // DATE-OF-REQUEST
    
                    writer.writeStartElement(null, 'RESPONSE-FORMAT', null);
                        App_Constants__mdt sherlockResponseFormat  = App_Constants__mdt.getInstance('Sherlock_Response_Format');
                        writer.writeCharacters(sherlockResponseFormat.Value__c);
                    writer.writeEndElement(); // RESPONSE-FORMAT
            
                    writer.writeStartElement(null, 'REQUEST-TYPE', null);
                        App_Constants__mdt sherlockRequestType = App_Constants__mdt.getInstance('Sherlock_Request_Type');
                        writer.writeCharacters(sherlockRequestType.Value__c);
                    writer.writeEndElement(); // REQUEST-TYPE
            
                writer.writeEndElement(); // HEADER-SEGMENT
            
                writer.writeStartElement(null, 'INQUIRY', null);
            
                    writer.writeStartElement(null, 'PRIORITY', null);
                        App_Constants__mdt sherlockPriority = App_Constants__mdt.getInstance('Sherlock_Priority');
                        writer.writeCharacters(sherlockPriority.Value__c);
                    writer.writeEndElement(); // PRIORITY
            
                    writer.writeStartElement(null, 'APPLICATION-SEGMENT', null);
                        writer.writeStartElement(null, 'APPLN-ID', null);
                        writer.writeCharacters(loanAppData.Loan__r.Application_Id__c);
                        writer.writeEndElement(); // APPLN-ID
            
                        writer.writeStartElement(null, 'BRANCH-REGION', null);
                        if(loanAppData.Loan__r.Branch__r.Branch_Region__c != NULL){
                            writer.writeCharacters(loanAppData.Loan__r.Branch__r.Branch_Region__c);
                        }else {
                            writer.writeCharacters('');
                        }
                        writer.writeEndElement(); // Ends BRANCH-REGION
            
                        writer.writeEmptyElement(null, 'BRANCH-ID', null);
            
                        writer.writeStartElement(null, 'ACCT-OPEN-DATE', null);
                        DateTime loanAppOpenDate = Date.valueof(loanAppData.Loan__r.DateTimeCreated__c);
                        String loanAppOpenDateFormatted = loanAppOpenDate.format('dd-MM-yyyy') ;
                        writer.writeCharacters(String.valueOf(loanAppOpenDateFormatted));
                        writer.writeEndElement(); // Ends ACCT-OPEN-DATE
            
                        writer.writeStartElement(null, 'APPLN-VALUE', null);
                        writer.writeCharacters(String.valueOf(loanAppData.Loan__r.Requested_Loan_Amount__c));
                        writer.writeEndElement(); // Ends APPLN-VALUE
            
                        createEmptyElement(writer, 'LTV');
            
                        writer.writeStartElement(null, 'TERM', null);
                        writer.writeCharacters(String.valueOf(loanAppData.Loan__r.Tenure__c));
                        writer.writeEndElement(); // Ends TERM
            
                        createEmptyElement(writer, 'APPLN-OFFICER');
                        String applicationType = 'Sherlock_Application_Type';
                        if(loanAppData.Loan__r.Sector__c != null){
                            string sectorVal = loanAppData.Loan__r.Sector__c.replaceAll('-', '_').replaceAll(' ', '_');
                            applicationType = 'Sherlock_Application_' + sectorVal;
                        }
            
                        writer.writeStartElement(null, 'APPLN-TYPE', null);
                            App_Constants__mdt sherlockApplicationType = App_Constants__mdt.getInstance(applicationType);
                            writer.writeCharacters(sherlockApplicationType.Value__c);
                        writer.writeEndElement(); // Ends APPLN-TYPE
            
                        createEmptyElement(writer, 'OTHER-DESC');
            
                        writer.writeStartElement(null, 'APPLICANT-SEGMENT', null);
            //Calling getApplicantDetails Method to fetch the Applicants data
            writer =getApplicantDetails(writer);
            writer.writeEndElement(); // Ends APPLICANT-SEGMENT
    
                        writer.writeStartElement(null, 'COLLATERAL-SEGMENT', null);
                            writer.writeStartElement(null, 'COLLATERAL', null);
                                List<String> collateralList = new List<String>{'TYPE-OF-COLLATERAL',
                                                                               'COLLAT-OTHER-DESC',
                                                                               'PROP-OWN-NAME',
                                                                               'TYPE-OF-CHARGE',
                                                                               'COLLATERAL-VALUE',
                                                                               'VALUATION-DATE',
                                                                               'APPRAISER-NAME',
                                                                               'PROP-ADDRESS-TYPE',
                                                                               'PROP-ADDRESS-LINE1',
                                                                               'PROP-ADDRESS-LINE2',
                                                                               'CITY',
                                                                               'STATE',
                                                                               'PIN-CODE',
                                                                               'BUILD-TYPE',
                                                                               'YEAR-OF-MAKE',
                                                                               'DEALER',
                                                                               'REG-NO',
                                                                               'ENG-NO',
                                                                               'CHASSIS-NO'
                                                                               };
                                for (String collateralEle: collateralList) {
                                    addElement(writer, collateralEle, null);
                                }
            
                                writer.writeEndElement(); // Ends COLLATERAL
                        writer.writeEndElement(); // Ends COLLATERAL-SEGMENT
    
                        writer.writeStartElement(null, 'OTHER-ENTITIES', null);
                            // Start OTHER-ENTITY 1
                            writer.writeStartElement(null, 'OTHER-ENTITY', null);
                                List<String> otherEntityList = new List<String>{'REF-TITLE',
                                                                               'REF-NAME1',
                                                                               'REF-NAME2',
                                                                               'REF-NAME3',
                                                                               'REF-AKA',
                                                                               'REF-PHONE1',
                                                                               'REF-PHONE2',
                                                                               'REF-EMAIL1',
                                                                               'REF-EMAIL2',
                                                                               'REF-ADDRESS-LINE1',
                                                                               'REF-ADDRESS-LINE2',
                                                                               'REF-ADDRESS-LINE3',
                                                                               'REF-CITY',
                                                                               'REF-STATE',
                                                                               'REF-PINCODE',
                                                                               'REF-COUNTRY'
                                                                               };
                                for (String otherEntityEle: otherEntityList) {
                                    addElement(writer, otherEntityEle, null);
                                }
                            writer.writeEndElement(); // Ends OTHER-ENTITY 1
                            // Start OTHER-ENTITY 2
                            writer.writeStartElement(null, 'OTHER-ENTITY', null);
                                for (String otherEntityEle: otherEntityList) {
                                    addElement(writer, otherEntityEle, null);
                                }
                            writer.writeEndElement(); // Ends OTHER-ENTITY 2
                        writer.writeEndElement(); //Ends OTHER-ENTITIES
            
                        // BROKER Element
                        writer.writeStartElement(null, 'BROKER', null);
                            // BRKR-ORG-NAME Element
                            addElement(writer, 'BRKR-ORG-NAME', null);
                            // BRKR-NAME Element
                            addElement(writer, 'BRKR-NAME', null);
                            // BRKR-ADD Element
                            writer.writeStartElement(null, 'BRKR-ADD', null);
                                // Nested Elements within BRKR-ADD
                                List<String> brkrList = new List<String>{'BRKR-ADDRESS',
                                                                         'BRKR-PINCODE',
                                                                         'BRKR-STATE',
                                                                         'BRKR-CITY',
                                                                         'BRKR-COUNTRY'
                                                                         };
                                for (String brkrEle: brkrList) {
                                    addElement(writer, brkrEle, null);
                                }
                            writer.writeEndElement(); // Ends BRKR-ADD
    
                            // BRKR-PHONE Element
                            writer.writeStartElement(null, 'BRKR-PHONE', null);
                            writer.writeEndElement(); // Ends BRKR-PHONE
                        writer.writeEndElement(); // Ends BROKER
    
                        // APPLN-DT Element
                        writer.writeStartElement(null, 'APPLN-DT', null);
                        DateTime applnDate = Date.valueof(System.TODAY());
                        String applnDateFormatted = applnDate.format('dd-MM-yyyy') ;
                        writer.writeCharacters(String.valueOf(applnDateFormatted));
                        writer.writeEndElement(); // Ends APPLN-DT
                        // LTV Element
                        writer.writeStartElement(null, 'LTV', null);
                        writer.writeEndElement(); // Ends LTV
    
                    writer.writeEndElement(); // APPLICATION-SEGMENT
            
                writer.writeEndElement();// INQUIRY
            
            writer.writeEndElement();// REQUEST-FILE
            
            reqHeader.reqXml = writer.getXmlString();
        } catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
        }
        return JSON.serialize(reqHeader);
    }  
    
    /**
    * @description creates XML element
    * @param XMLStreamWriter writer
    * @param String elementName
    * @param String elementValue
    **/
    private static void addElement(XMLStreamWriter writer, String elementName, String elementValue){
         writer.writeStartElement(null, elementName, elementValue);
         writer.writeEndElement(); // 
    }
    
    /**
    * @description creates empty XML element
    * @param XMLStreamWriter writer
    * @param String elementName
    * @param String elementValue
    **/
    private static void createEmptyElement(XMLStreamWriter writer, String elementName){
         writer.writeEmptyElement(null, elementName, null);
    }
    
    /**
    * @description function to call the API
    * @return IntegrationUtility.ResponseWrapper
    **/
    public IntegrationUtility.ResponseWrapper sherlocksInternalAPI() {
        IntegrationUtility.ResponseWrapper response;
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // Added a common variable to store error message.
        String message = '';
        String caseId, customerId, rulesDescription;
        List<Sobject> updateRecords = new List<Sobject> ();
        try {
            masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.FCU_SHERLOCKS_INTERNAL_API)[0];
            
            if(masterRecord != null) {
                //Integration_Master__c masterRecord = masterList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size()> 0 ?
                    masterRecord.Integration_Checklists__r[0] :
                null;
                // We will pass same to unique identifier in the request
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c = true,
                    Reference_ID__c = uuidValue);
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = true;
                reqWrapper.captureResponseInAttachment = true;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = dataGenerator();
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                IntegrationUtility utilityInstance = new IntegrationUtility();
                response = utilityInstance.initiateCallout(reqWrapper);
                if (existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()) {
                    update as System new Integration_checklist__c(Id = existingCheckListRecord.Id, Is_Latest__c = false);
                }
                Map<String, Object> result;
                if (response != null && response.response != null) {
                    String responseCode;
                    result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);
                    if (response.statusCode == 200) {
                        Map<String, Object> responseMap = (Map<String, Object>) result.get('RESPONSE');
                        if(responseMap!=null){
                            Map<String, Object> sherlockReportMap = (Map<String, Object>) responseMap.get('SHERLOCK-REPORT');
                            Map<String, Object> headerMap = (Map<String, Object>) sherlockReportMap.get('HEADER');
                            responseCode = (String) headerMap.get('REQUEST-STATUS'); 
                            caseId = String.valueOf(headerMap.get('CASE-ID'));
                            customerId = String.valueOf(headerMap.get('CUSTOMER-ID'));
                            Map<String, Object> sherlockDetailsMap = (Map<String, Object>) sherlockReportMap.get('SHERLOCK-DETAILS');

                            Object applicantObject = (Object)sherlockDetailsMap.get('APPLICANT');
                            List<Object> applicantList = serviceObj.convertObjectToList(applicantObject);
                            
                            List<String> descriptions = new List<String>();
                            for (Object applicantObj : applicantList) {
                                Map<String, Object> applicantObjData = (Map<String, Object>)applicantObj;
                                Map<String, Object> sherlockRulesMap = (Map<String, Object>) applicantObjData.get('RULES');
                                if(sherlockRulesMap.get('RULE-TYPE-FULLBASE') != null && sherlockRulesMap.get('RULE-TYPE-FULLBASE') != ''){
                                    Map<String, Object> sherlockRuleTypeMap = (Map<String, Object>) sherlockRulesMap.get('RULE-TYPE-FULLBASE');
                                    Object ruleObject = (Object)sherlockRuleTypeMap.get('RULE-FULLBASE');

                                    List<Object> rulesList = serviceObj.convertObjectToList(ruleObject);
                                    
                                    for (Object ruleObj : rulesList) {
                                        Map<String, Object> rule = (Map<String, Object>)ruleObj;
                                        String description = (String)rule.get('DESCRIPTION');
                                        descriptions.add(description);
                                    }
                                    rulesDescription = String.join(descriptions, '<br /><br />');
                                }
                        	}
                        }
                        else{
                            responseCode ='ERROR';
                            message = serviceObj.processErrorMessages(result);
                        }
                        
                        
                        if(!String.isBlank(responseCode) && responseCode != 'SUCCESS'){
                            errorMessage = 'SHERLOCKS Internal API is failed';
                            updateRecords.add(
                                new Integration_Checklist__c(
                                    id = reqWrapper.checklistRecord.Id, 
                                    Status__c = 'Failed', 
                                    Error_Description__c = errorMessage+''+message
                                )
                            );
                            updateRecords.add(
                                new Opportunity(
                                    id = loanApplicationId, 
                                    Sherlock_Integration_Status__c  = 'Sherlock Internal API Error',
                                    Retry_Count__c = serviceObj.getOpportunityInfo(loanApplicationId)?.Retry_Count__c !=null ? serviceObj.getOpportunityInfo(loanApplicationId)?.Retry_Count__c + 1 : 1,
                                    Retry_LMS_Integration__c = false
                                )
                            );
                            serviceObj.enqueueJob(loanApplicationId);
                            throw new GenericException(errorMessage);
                        }
                        if(!String.isBlank(responseCode) && responseCode == 'SUCCESS'){
                            updateRecords.add(
                                new Opportunity(
                                    id = loanApplicationId, 
                                    Sherlock_Case_Id__c =caseId, 
                                    Sherlock_Customer_ID__c = customerId,
                                    Sherlock_Rule_Description__c = rulesDescription,
                                    Sherlock_Integration_Status__c='Sherlock Internal API Success',
                                    Retry_Count__c = 0,
                                    Retry_LMS_Integration__c = false
                                )
                            );
                        }
                        
                    } else {
                        updateRecords.add(
                            new Integration_Checklist__c(
                                id = reqWrapper.checklistRecord.Id, 
                                Status__c = 'Failed', 
                                Error_Description__c = errorMessage
                            )
                        );
                        updateRecords.add(
                            new Opportunity(
                                id = loanApplicationId, 
                                Sherlock_Integration_Status__c = 'Sherlock Internal API Error',
                                Retry_Count__c = serviceObj.getOpportunityInfo(loanApplicationId)?.Retry_Count__c !=null ? serviceObj.getOpportunityInfo(loanApplicationId)?.Retry_Count__c + 1 : 1,
                                Retry_LMS_Integration__c = false
                            )
                        );
                        serviceObj.enqueueJob(loanApplicationId);
                        System.debug(LoggingLevel.Info, 'Error Message --<' + errorMessage);
                        throw new GenericException(errorMessage);
                    }
                } 
            }
        }
        catch (Exception e){
            Log.error(e, Log.SeverityType.High);
        }
        finally {
            Log.saveLogs();
            if (updateRecords.size()> 0) {
                update as system updateRecords;
            }
        }
        return response;
    }
    
    /**
    * @description Invocable method
    * @author Krishna | 12-04-2024 
    * @param applicationsList 
    * @return List<String> 
    **/
    @InvocableMethod(label='Sherlocks Internal API Call' description='We are making external callout to Sherlocks Internal API')
    public static List<String> callSherLocksInternalAPI(List<Opportunity> applicationsList){
        String responseMessage='';
        //PL-1849 Changes: Call centralized exclusion check
        if (applicationsList != null && !applicationsList.isEmpty()) {
            Opportunity currentOpp = [SELECT Id, Contract_Type__c, WL_Product_Type__c FROM Opportunity WHERE Id = :applicationsList[0].Id LIMIT 1];
            if (FCUSherlockService.isSherlockIntegrationExcluded(currentOpp)) {
                System.debug(LoggingLevel.INFO, '@@ Skipping Internal API: Excluded Contract or Product Type');
                return new List<String>{'Skipped: Excluded Contract/Product Type'};
            }
        }
        //PL-1849 Changes Ends
        IntegrationUtility.ResponseWrapper response;
        FCUSherlocksAPIInternalHandler fh =new FCUSherlocksAPIInternalHandler(applicationsList[0].Id);
        response =fh.sherlocksInternalAPI();
        responseMessage= String.valueOf(response.statusCode);
        return new List<String>{responseMessage};
    }
    
	/**
     * @description This method returns the Applicant XML structure by using the LoanApplication Id
     * @author Krishna chandra Talluri | 30-07-2024
     * @param writer
     * @return XMLStreamWriter 
     **/
    public XMLStreamWriter getApplicantDetails(XMLStreamWriter writer){
        List<Applicant__c> loanApplicantList = getApplicantsInfo(loanApplicationId);
       //XMLStreamWriter writer = new XMLStreamWriter();
        If(loanApplicantList.size()>0){
            for(Applicant__c applicantRec :loanApplicantList){
                writer.writeStartElement(null, 'APPLICANT', null);
                writer.writeStartElement(null, 'APPLICANT-TYPE', null);
                App_Constants__mdt sherlockApplicantType = App_Constants__mdt.getInstance(applicantRec.Applicant_Type__c.replace('-',''));
                writer.writeCharacters(sherlockApplicantType.Value__c); // Needs conversion
                writer.writeEndElement(); // APPLICANT-TYPE
                
                writer.writeStartElement(null, 'APPLICANT-ID', null);
                writer.writeCharacters(applicantRec.Applicant_Id__c);
                writer.writeEndElement(); // APPLICANT-ID
                
                createEmptyElement(writer, 'FRAUD-VICTIM-CLASS');
                
                createEmptyElement(writer, 'FRAUD-VICTIM-FLAG');
                String gender = 'Sherlock_Gender_Male';
                if(applicantRec.Gender__c == 'MALE'){
                    gender = 'Sherlock_Gender_Male';
                } else if(applicantRec.Gender__c == 'FEMALE') {
                    gender = 'Sherlock_Gender_Female';
                } else if(applicantRec.Gender__c == 'OTHERS') {
                    gender = 'Sherlock_Gender_ThirdGender';
                }
                App_Constants__mdt sherlockApplicantGender = App_Constants__mdt.getInstance(gender);
                
                writer.writeStartElement(null, 'GENDER', null);
                writer.writeCharacters(sherlockApplicantGender.Value__c); // Needs conversion
                writer.writeEndElement(); // GENDER
                
                createEmptyElement(writer, 'AKA');
                
                writer.writeStartElement(null, 'QUALIFICATION', null);
                App_Constants__mdt sherlockQualification = App_Constants__mdt.getInstance('Sherlock_Qualification');
                writer.writeCharacters(sherlockQualification.Value__c);
                writer.writeEndElement(); // QUALIFICATION
                
                // APPLICANT-NAME
                String applicantName = 'Default Name';
                if(applicantRec.Applicant_Full_Name__c != NULL && applicantRec.Applicant_Full_Name__c != 'N/A N/A'){
                    applicantName = applicantRec.Applicant_Full_Name__c;
                } else if(applicantRec.Name_as_per_NSDL__c != NULL) {
                    applicantName = applicantRec.Name_as_per_NSDL__c;
                }
                writer.writeStartElement(null, 'APPLICANT-NAME', null);
                writer.writeStartElement(null, 'NAME1', null);
                writer.writeCharacters(applicantName);
                writer.writeEndElement(); // NAME1
                
                createEmptyElement(writer, 'NAME2');
                createEmptyElement(writer, 'NAME3');
                createEmptyElement(writer, 'NAME4');
                createEmptyElement(writer, 'NAME5');
                writer.writeEndElement(); // APPLICANT-NAME
                
                // DOB
                writer.writeStartElement(null, 'DOB', null);
                writer.writeStartElement(null, 'DOB-DATE', null);
                if(applicantRec.Date_of_Birth__c != null) {
                    DateTime dobDate = Date.valueof(applicantRec.Date_of_Birth__c);
                    String dobDateFormatted = dobDate.format('dd-MM-yyyy') ;
                    writer.writeCharacters(String.valueOf(dobDateFormatted));
                } else {
                    writer.writeCharacters('');
                }        						
                writer.writeEndElement(); // DOB-DATE
                
                createEmptyElement(writer, 'AGE-AS-ON');
                
                writer.writeStartElement(null, 'AGE', null);
                if(applicantRec.Age__c != null) {
                    writer.writeCharacters(String.valueOf(applicantRec.Age__c));
                } else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement(); // AGE
                writer.writeEndElement(); // DOB
                
                // IDS Block
                writer.writeStartElement(null, 'IDS', null);
                // ID Block
                writer.writeStartElement(null, 'ID', null);
                
                String poiType = '';
                if(applicantRec.POI_Type__c == 'PASSPORT_No'){
                    poiType = 'Sherlock_POI_Type_Passport';
                } else if(applicantRec.POI_Type__c == 'Voter ID Card' || applicantRec.POI_Type__c == 'Voter_ID') {
                    poiType = 'Sherlock_POI_Type_VoterIDCard';
                } else if(applicantRec.POI_Type__c == 'AAdhar_No' || applicantRec.POI_Type__c == 'Aadhar Card') {
                    poiType = 'Sherlock_POI_Type_AadharNo';
                } else if(applicantRec.POI_Type__c == 'PAN' || applicantRec.POI_Type__c == 'PAN Card') {
                    poiType = 'Sherlock_POI_Type_PAN';
                } else if(applicantRec.POI_Type__c == 'Driving_Licence' || applicantRec.POI_Type__c == 'Driving Licence') {
                    poiType = 'Sherlock_POI_Type_DL';
                } else if(applicantRec.POI_Type__c == 'GST Certificate') {
                    poiType = 'Sherlock_POI_Type_GST';
                } else {
                    poiType = 'Sherlock_POI_Type_Others';
                }
                App_Constants__mdt sherlockPoiType = App_Constants__mdt.getInstance(poiType);
                
                writer.writeStartElement(null, 'APPLICANT-ID-VALUE', null);
                if(applicantRec.POI_ID__c != null) {
                    writer.writeCharacters(applicantRec.POI_ID__c);
                } else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement(); // Close APPLICANT-ID-VALUE
                
                writer.writeStartElement(null, 'APPLICANT-ID-TYPE', null);
                writer.writeCharacters(sherlockPoiType.Value__c); // Needs conversion
                writer.writeEndElement(); // Close APPLICANT-ID-TYPE
                writer.writeEndElement(); // Close ID
                writer.writeEndElement(); // Close IDS
                
                // RELATIONS Block
                writer.writeStartElement(null, 'RELATIONS', null);
                writer.writeStartElement(null, 'RELATION', null);
                
                writer.writeStartElement(null, 'RELATION-TYPE', null);
                writer.writeCharacters(''); // Assuming to represent empty value
                writer.writeEndElement(); // Close RELATION-TYPE
                
                writer.writeStartElement(null, 'RELATIVE-NAME', null);
                writer.writeCharacters(''); // Assuming to represent empty value
                writer.writeEndElement(); // Close RELATIVE-NAME
                
                writer.writeEndElement(); // Close RELATION
                writer.writeEndElement(); // Close RELATIONS
                
                // ACC-VERIFICATION
                writer.writeStartElement(null, 'ACC-VERIFICATION', null);
                // VERIFICATION
                writer.writeStartElement(null, 'VERIFICATION', null);
                writer.writeStartElement(null, 'ACCT-DOC-TYPE', null);
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'ACCT-DOC-NUMBER', null);
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'DOC-ISSUE-DATE', null);
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'ACCT-DOC-PURPOSE', null);
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'PLACE-OF-ISSUE', null);
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'ACCT-NUMBER', null);
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'BANK_NAME', null);
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'BANK-IFSC', null);
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'BANK-MICR', null);
                writer.writeEndElement();// End Bank-MICR
                writer.writeEndElement();// End VERIFICATION
                writer.writeEndElement();// End ACC-VERIFICATION
                
                writer.writeStartElement(null, 'EMPLOYMENTS', null);// EMPLOYMENTS
                writer.writeStartElement(null, 'EMPLOYMENT', null);// EMPLOYMENT
                
                List<String> employmentList = new List<String>{'OCCUPATION',
                    'JOB-TITLE',
                    'EMPLOYER-NAME',
                    'EMPLOYER-STATUS',
                    'INDUSTRY',
                    'EMPLOYEE-NUMBER',
                    'EMP-START-DATE',
                    'EMP-END-DATE',
                    'INCOME',
                    'INCOME-INDICATOR'
                    };
                        for (String employmentEle: employmentList) {
                            addElement(writer, employmentEle, null);
                        }
                
                writer.writeEndElement(); // EMPLOYMENT
                writer.writeEndElement(); // EMPLOYMENTS
                
                writer.writeStartElement(null, 'ADDRESSES', null);// ADDRESSES
                writer.writeStartElement(null, 'ADDRESS', null);
                
                writer.writeStartElement(null, 'ADDRESS-TYPE', null);
                App_Constants__mdt sherlockAddressType = App_Constants__mdt.getInstance('Sherlock_Address_Type');
                writer.writeCharacters(sherlockAddressType.Value__c); // Needs conversion - Permanent Address value is passed here
                writer.writeEndElement();
                //Fetch Applicant Address
                List<Address__c> applicantAddressList =getApplicantAddress(applicantRec.Id);
                Address__c addressRec;
                If(applicantAddressList.size()>0){
                    for(Address__c addRec :applicantAddressList){
                        if(addRec.Address_Type__c =='Permanent Address'){
                            addressRec =addRec;
                        }
                        else if(addRec.Address_Type__c =='Communication Address'){
                            addressRec =addRec;
                        }
                        else{
                            addressRec =addRec;
                        }
                    }
                }
                writer.writeStartElement(null, 'ADDRESS-LINE1', null);
                if(addressRec != NULL && addressRec.Address_Line_1__c != NULL){
                    writer.writeCharacters(addressRec.Address_Line_1__c);
                }else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement();
                // Empty ADDRESS-LINE2 to ADDRESS-LINE5
                
                writer.writeStartElement(null, 'ADDRESS-LINE2', null);
                if(addressRec != NULL && addressRec.Address_Line_2__c != NULL){
                    writer.writeCharacters(addressRec.Address_Line_2__c);
                }else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement();
                
                addElement(writer, 'ADDRESS-LINE3', null);
                
                addElement(writer, 'ADDRESS-LINE4', null);
                
                addElement(writer, 'ADDRESS-LINE5', null);
                
                writer.writeStartElement(null, 'CITY', null);
                if(addressRec!= NULL && addressRec.Zip_Code__r.City_Village__r.Name != NULL){
                    writer.writeCharacters(addressRec.Zip_Code__r.City_Village__r.Name);
                }else if(addressRec!= NULL && addressRec.City__c != NULL){
                    writer.writeCharacters(addressRec.City__c);
                }else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'STATE', null);
                if(addressRec != NULL && addressRec.Zip_Code__r.City_Village__r.District__r.State__c != NULL){
                    Integration_Mapping__mdt  sherlockStateCode = Integration_Mapping__mdt.getInstance('Sherlock_State_' + addressRec.Zip_Code__r.City_Village__r.District__r.State__c);
                    writer.writeCharacters(sherlockStateCode.Target_Value__c);
                }else if(addressRec != NULL && addressRec.State__c != NULL){
                    Integration_Mapping__mdt  sherlockStateCode = Integration_Mapping__mdt.getInstance('Sherlock_State_' + addressRec.State__c);
                    writer.writeCharacters(sherlockStateCode.Target_Value__c);
                }else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'PIN', null);
                if(addressRec != NULL && addressRec.Zip_Code__r.Name != NULL){
                    writer.writeCharacters(addressRec.Zip_Code__r.Name);
                }else if(addressRec != NULL && addressRec.Zip_Code_Value__c != NULL){
                    writer.writeCharacters(addressRec.Zip_Code_Value__c);
                }else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'COUNTRY', null);
                App_Constants__mdt sherlockCountry = App_Constants__mdt.getInstance('Sherlock_Country');
                writer.writeCharacters(sherlockCountry.Value__c);
                writer.writeEndElement();
                // Closing ADDRESS and ADDRESSES
                
                writer.writeEndElement(); // ADDRESS
                writer.writeEndElement(); // ADDRESSES
                
                // PHONES
                writer.writeStartElement(null, 'PHONES', null);
                writer.writeStartElement(null, 'PHONE', null);
                writer.writeStartElement(null, 'TELE-NO', null);
                if(applicantRec.Mobile_Number__c != NULL){
                    writer.writeCharacters(applicantRec.Mobile_Number__c);
                }else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'TELE-NO-TYPE', null);
                App_Constants__mdt sherlockPhoneType = App_Constants__mdt.getInstance('Sherlock_Phone_Type');
                writer.writeCharacters(sherlockPhoneType.Value__c); // Needs conversion - Hard Coded Since these valuse are not available in SFDC  
                writer.writeEndElement();
                writer.writeEndElement(); // PHONE
                writer.writeEndElement(); // PHONES
                
                // E-MAILS
                writer.writeStartElement(null, 'E-MAILS', null);
                writer.writeStartElement(null, 'E-MAIL', null);
                String emailTypeValue = '';
                App_Constants__mdt sherlockEmailType = App_Constants__mdt.getInstance('Sherlock_Email_Type');
                if(applicantRec.Email_Id__c != NULL){
                    emailTypeValue = sherlockEmailType.Value__c;
                }
                writer.writeStartElement(null, 'EMAIL-TYPE', null);
                writer.writeCharacters(emailTypeValue); // Needs conversion - Hard Coded, Since these valuse are not available in SFDC  
                writer.writeEndElement();
                
                writer.writeStartElement(null, 'EMAIL-ID', null);
                if(applicantRec.Email_Id__c != NULL){
                    writer.writeCharacters(applicantRec.Email_Id__c);
                }else {
                    writer.writeCharacters('');
                }
                writer.writeEndElement();
                
                writer.writeEndElement(); // Ends E-MAIL
                writer.writeEndElement(); // Ends E-MAILS
                
                writer.writeEndElement(); // Ends APPLICANT
                
            }
        }
          return writer;
    }
    /**
     * @description This method returns the Address records of the APplicant
     * @author Krishna chandra Talluri | 30-07-2024
     * @return List<Address__c> 
     **/
    private List<Address__c> getApplicantAddress(Id applicantId){
        List<Address__c> appAddressList =new List<Address__c>();
        appAddressList =[SELECT Id, Address_Type__c,Address_Line_1__c, Address_Line_2__c, Address_Line_3__c, City__c, 
                         State__c, Zip_Code_Value__c, Zip_Code__r.Name, Zip_Code__r.City_Village__r.Name, 
                         Zip_Code__r.City_Village__r.District__r.State__c from Address__c where Applicant__c = :applicantId WITH SYSTEM_MODE];
        return appAddressList;
    }
    /**
     * @description This method returns the Applicants List by using the LoanApplication Id as a parameter
     * @author Krishna chandra Talluri | 1-08-2024
     * @param loanApplicationId
     * @return List<Applicant__c>
     **/
    private List<Applicant__c> getApplicantsInfo(Id loanApplicationId){
        List<Applicant__c> loanApplicantList = [SELECT Loan__r.Id, Loan__r.Application_Id__c, Applicant_Id__c, Loan__r.Branch__r.Branch_Code__c, 
                                                Loan__r.Sector__c, Loan__r.Branch__r.Branch_Region__c, Loan__r.DateTimeCreated__c, Loan__r.Requested_Loan_Amount__c, 
                                                Loan__r.Gross_LTV__c, Loan__r.Tenure__c, Applicant_Type__c, Gender__c, Education_Qualification__c, 
                                                Applicant_Full_Name__c, Name_as_per_NSDL__c, Date_of_Birth__c, Age__c, POI_Type__c, POI_ID__c, Party_Relationship__c, 
                                                Mobile_Number__c, Email_Id__c, Declared_Annual_Gross_Income__c, Id FROM Applicant__c where 
                                                Loan__c = :loanApplicationId WITH SYSTEM_MODE ];
        return loanApplicantList;
    }
    /**
    * @description Wrapper Class for Request
    **/
    public class sherlocksInternalAPIWrapper {
        public String reqXml;
    }
}