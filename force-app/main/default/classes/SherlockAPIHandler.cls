/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : SherlockAPIHandler
 * Author          : Ashwin
 * Created Date    : Sep 30, 2026
 * Last Modified By: Ashwin
 * Last Modified On: Sep 30, 2026
 * Description     : This class implements for calling the standalone Sherlock
 *
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Sep 30, 2026  │ Ashwin   │ Initial version
 * TASK MT-18388 
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

public without sharing class SherlockAPIHandler extends IntegrationHandler {
  public static Id loanApplicationId; // Stores the loan application Id
  Opportunity opp; // Stores the Opportunity instance
  String uuidValue;
  FCUSherlockService serviceObj = new FCUSherlockService();
  public static List<Applicant__c> applicantsData;
  String apiStatus;
  /**
   * @description constructor function
   * @param loanApplication id
   **/
  public SherlockAPIHandler(Id loanApplication) {
    loanApplicationId = loanApplication;
  }

  /**
   * @description default function to generate the request
   * @param recordList - list of objects
   * @return List - list of strings
   **/
  public List<Object> generateRequest(List<Object> recordList) {
    return new List<String>();
  }

  public static String dataGenerator() {
      try{
        if (loanApplicationId == null) {
            throw new IllegalArgumentException(
                'Loan Application Id cannot be null.'
            );
        }
        
        // Fetch loan application.
        Opportunity loanAppData = [
            SELECT Id, Name, Application_Id__c,
            Branch__r.Branch_Code__c,
            Sector__c, Branch__r.Branch_Region__c,
            DateTimeCreated__c, Requested_Loan_Amount__c,
            Gross_LTV__c, Tenure__c
            FROM Opportunity
            WHERE Id = :loanApplicationId
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        
        // Fetch all applicants.
        List<Applicant__c> applicants = [
            SELECT Id, Name, Applicant_Id__c, Applicant_Type__c,
            Gender__c, Education_Qualification__c,
            Applicant_Full_Name__c, Name_as_per_NSDL__c,
            Date_of_Birth__c, Age__c, POI_Type__c,
            POI_ID__c, Party_Relationship__c,
            Mobile_Number__c, Email_Id__c,
            Declared_Annual_Gross_Income__c
            FROM Applicant__c
            WHERE Loan__c = :loanApplicationId
            WITH SYSTEM_MODE
            ORDER BY CreatedDate
        ];

        applicantsData = applicants;

        Map<Id, Address__c> applicantAddressMap =
            getApplicantAddressMap(applicants);
        
        // Build the request wrapper.
        SherlockRequestWrapper request = new SherlockRequestWrapper();
        
        // HEADER-SEGMENT
        request.HEADER_SEGMENT.INQ_DT_TM = System.now().format('dd-MM-yyyy HH:mm:ss');
        
        request.HEADER_SEGMENT.REQ_VOL_TYP = getMetadataValue('Req_Volume_Type');
        
        request.HEADER_SEGMENT.REQ_ACTN_TYP = getMetadataValue('Request_Action_Type');
        
        request.HEADER_SEGMENT.TEST_FLG = getMetadataValue('Test_Flag');
        
        request.HEADER_SEGMENT.AUTH_FLG = getMetadataValue('Auth_Flag');
        
        request.HEADER_SEGMENT.AUTH_TITLE = getMetadataValue('Auth_Title');
        
        request.HEADER_SEGMENT.RES_FRMT = getMetadataValue('Response_Format');
        
        request.HEADER_SEGMENT.MEMBER_PRE_OVERRIDE = getMetadataValue('Member_Pre_Override');
        
        request.HEADER_SEGMENT.RES_FRMT_EMBD = getMetadataValue('Response_From_Embd');
        
        request.HEADER_SEGMENT.LOS_NAME = getMetadataValue('LOS_Name');
        
        request.HEADER_SEGMENT.LOS_VENDER = getMetadataValue('LOS_Vendor');
        
        String losVersion = getMetadataValue('LOS_Version');
        
        if (String.isNotBlank(losVersion)) {
            request.HEADER_SEGMENT.LOS_VERSION =
                Integer.valueOf(losVersion);
        }
        
        request.HEADER_SEGMENT.REQ_SERVICE_TYPE = getMetadataValue('Request_Service');
        
        // MFI
        request.HEADER_SEGMENT.MFI.INDV = Boolean.valueOf(getMetadataValue('MFI_Indv'));
        
        request.HEADER_SEGMENT.MFI.SCORE = Boolean.valueOf(getMetadataValue('MFI_Score'));
        
        request.HEADER_SEGMENT.MFI.GROUP_DATA = Boolean.valueOf(getMetadataValue('MFI_Group'));
        
        // CONSUMER
        request.HEADER_SEGMENT.CONSUMER.INDV =  Boolean.valueOf(getMetadataValue('Consumer_Indv'));
        
        request.HEADER_SEGMENT.CONSUMER.SCORE = Boolean.valueOf(getMetadataValue('Consumer_Score'));
        
        // IOI
        request.HEADER_SEGMENT.IOI = Boolean.valueOf(getMetadataValue('IOI'));
        
        // COMMERCIAL
        request.HEADER_SEGMENT.COMMERCIAL.SCORE = Boolean.valueOf(getMetadataValue('Commercial_Score'));
        
        // INQUIRY
        SherlockRequestWrapper.Inquiry INQUIRY = new SherlockRequestWrapper.Inquiry();
        
        for (Applicant__c applicant : applicants) {
            SherlockRequestWrapper.Applicant applicantWrapper = buildApplicant( applicant, applicantAddressMap.get(applicant.Id) );
            
            inquiry.APPLICANT_SEGMENT.APPLICANT.add( applicantWrapper );
        }
        
        INQUIRY.APPLICATION_SEGMENT = buildApplicationSegment(loanAppData);
        
        request.inquiry.add(inquiry);
        
        // Serialize and convert JSON keys recursively.
        Object serializedRequest = JSON.deserializeUntyped(JSON.serialize(request));
        
        Object normalizedRequest = convertJsonKeys(serializedRequest);
        
        // Wrap the complete request inside REQUEST-REQUEST-FILE.
        Map<String, Object> requestFile = new Map<String, Object>();
        requestFile.put('REQUEST-REQUEST-FILE', normalizedRequest);
        
        // Generate final JSON.
        System.debug('Request '+ JSON.serialize(requestFile));
        return JSON.serialize(requestFile);
      } catch(Exception ex){
          System.debug('ex '+ex.getMessage());
      }
          return '';
        
    }
    
    public static Object convertJsonKeys(Object input) {
        if (input instanceof Map<String, Object>) {
            Map<String, Object> source = (Map<String, Object>) input;
            
            Map<String, Object> result = new Map<String, Object>();
            
            for (String key : source.keySet()) {
                String convertedKey = key.replace('_', '-');
                if (key == 'GROUP_DATA') {
                    convertedKey = 'GROUP';
                }
                
                
                if (result.containsKey(convertedKey)) {
                    System.debug(  'Duplicate JSON key after conversion: ' + convertedKey );
                }
                
                result.put( convertedKey, convertJsonKeys(source.get(key)) );
            }
            
            return result;
        }
        
        if (input instanceof List<Object>) {
            List<Object> result = new List<Object>();
            
            for (Object item : (List<Object>) input) {
                result.add(convertJsonKeys(item));
            }
            
            return result;
        }
        
        return input;
    }

  
  /**
   * @description function to call the API
   * @return IntegrationUtility.ResponseWrapper
   **/
     
    public IntegrationUtility.ResponseWrapper sherlockAPI() {
        
        IntegrationUtility.ResponseWrapper response;
        IntegrationUtility.ResponseWrapper dmsResponse;
        IntegrationUtility.RequestWrapper reqWrapper;
        IntegrationUtility utilityInstance;
        
        String errorMessage = '';
        String message = '';
        String rulesDescription;
        String pdfContent = '';
        String apiStatus = 'Sherlock Internal API Error';
        
        Decimal retryCount = 0;
        Decimal existingRetryCount = 0;
        
        Boolean utilitySaveRequired = false;
        Boolean dmsAttempted = false;
        Boolean processSucceeded = false;
        
        List<SObject> updateRecords = new List<SObject>();
        
        try {
            
            // 1. Get the consolidated Sherlock integration master.
            List<Integration_Master__c> masterRecords =
                IntegrationService.getIntegrationMasterWithChecklist(
                    null,
                    loanApplicationId,
                    GlobalConstants.FCU_SHERLOCK_API
                );
            System.debug('masterRecords '+masterRecords);
            if (masterRecords == null || masterRecords.isEmpty()) {
                
                errorMessage = 'Sherlock integration master configuration not found.';
                
            } else {
                
                Integration_Master__c masterRecord = masterRecords[0];
                
                // 2. Get the current retry count.
                Opportunity opportunityRecord = serviceObj.getOpportunityInfo(loanApplicationId);
                System.debug('opportunityRecord '+opportunityRecord);
                existingRetryCount =
                    opportunityRecord != null &&
                    opportunityRecord.Retry_Count__c != null
                    ? opportunityRecord.Retry_Count__c
                    : 0;
                System.debug('existingRetryCount '+existingRetryCount);
                if (masterRecord == null) {
                    
                    errorMessage = 'Sherlock integration master is null.';
                    
                } else {
                    
                    // 3. Create the integration checklist.
                    Uuid uuId = new Uuid();
                    uuidValue = uuId.getValue(); 
                    
                    Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                                                                        Loan__c = loanApplicationId,
                                                                        Integration_Master__c = masterRecord.Id,
                                                                        Is_Latest__c = true,
                                                                        Reference_ID__c = uuidValue,
                        												End_Point__c = masterRecord.End_Point_URL__c
                                                                    );
                    
                    // 4. Prepare the Sherlock API request.
                    reqWrapper = new IntegrationUtility.RequestWrapper();
                    
                    reqWrapper.captureRequestInAttachment = true;
                    reqWrapper.captureResponseInAttachment = true;
                    reqWrapper.method = masterRecord.Http_Method__c;
                    reqWrapper.contentType = masterRecord.Content_Type__c;
                    reqWrapper.request = (String) dataGenerator();
                    System.debug('reqWrapper.request '+reqWrapper.request);
                    reqWrapper.checklistRecord = newCheckListRecord;
                    reqWrapper.masterRecord = masterRecord;
                    
                    utilityInstance = new IntegrationUtility();
                    utilityInstance.deferDML();
                    
                    try{
                        // 5. Call Sherlock.
                        response = utilityInstance.initiateCallout(reqWrapper);
                        utilitySaveRequired = true;
                        System.debug(' RES : ' + response);
                    } catch(Exception ex){
                        System.debug(' ex : ' + ex);

                    }
                    
                    if (response == null) {
                        
                        errorMessage = 'Sherlock API returned a null response.';
                        
                    } else if (response.statusCode != 200) {
                        
                        message = String.isNotBlank(response.response)  ? response.response : 'HTTP status ' + response.statusCode;
                        
                        errorMessage = 'Sherlock API failed. ' + message;
                        
                    } else if (String.isBlank(response.response)) {
                        
                        errorMessage = 'Sherlock API returned an empty response body.';
                        
                    }
                    
                    // 6. Parse the response only if the callout succeeded.
                    Map<String, Object> result;
                    
                    if (String.isBlank(errorMessage)) {
                        
                        try {
                            // Sanitize json to deserialize
                            String sanitizedJson = sanitizeJson(response.response);
                            System.debug(' sanitizedJson : ' + sanitizedJson);
                            result = (Map<String, Object>) JSON.deserializeUntyped(sanitizedJson);
                            
                        } catch (Exception parseException) {
                            
                            errorMessage = 'Unable to parse Sherlock response: ' + parseException.getMessage();
                            
                            Log.error( parseException,  Log.SeverityType.High );
                        }
                    }
                    
                    // 7. Extract the report and rule descriptions.
                    if (String.isBlank(errorMessage)) {
                        
                        Object householdObject = result.get('HOUSEHOLD-CCIR-REPORT-FILE');
                        System.debug('HOUSEHOLD-CCIR-REPORT-FILE '+householdObject);
                        Map<String, Object> householdMap;
                        
                        if (householdObject instanceof Map<String, Object>) {
                            
                            householdMap = (Map<String, Object>) householdObject;
                            
                        } else {
                            
                            errorMessage = 'HOUSEHOLD-CCIR-REPORT-FILE is missing or invalid.';
                        }
                        
                        if (String.isBlank(errorMessage)) {
                            
                            List<String> descriptions = new List<String>();
                            
                            Object reportsObject = householdMap.get('CCIR-REPORTS');
                            System.debug('CCIR-REPORTS '+reportsObject);
                            if (reportsObject instanceof List<Object>) {
                                
                                List<Object> reportsList = (List<Object>) reportsObject;
                                
                                for (Object reportObject : reportsList) {
                                    
                                    if (!(reportObject instanceof Map<String, Object>)) {
                                        continue;
                                    }
                                    
                                    Map<String, Object> reportMap = (Map<String, Object>) reportObject;
                                    
                                    Object ccirObject = reportMap.get('CCIR-REPORT');
                                    
                                    if (!(ccirObject instanceof Map<String, Object>)) {
                                        continue;
                                    }
                                    
                                    Map<String, Object> ccirMap = (Map<String, Object>) ccirObject;
                                    
                                    Object alertsObject = ccirMap.get('ALERTS');
                                    
                                    if (!(alertsObject instanceof List<Object>)) {
                                        continue;
                                    }
                                    
                                    List<Object> alertsList = (List<Object>) alertsObject;
                                    System.debug('alertsList  '+alertsList);
                                    for (Object alertObject : alertsList) {
                                        
                                        if (!(alertObject instanceof Map<String, Object>)) {
                                            continue;
                                        }
                                        
                                        Map<String, Object> alertMap = (Map<String, Object>) alertObject;
                                        Object alertDescObject = alertMap.get('ALERT-DESC');
                                        if (alertDescObject != null) {
                                            String alertDescription = String.valueOf(alertDescObject).trim();
                                            
                                            if (String.isNotBlank(alertDescription) &&
                                                !descriptions.contains(alertDescription)) {
                                                    
                                                    descriptions.add(alertDescription);
                                                }
                                        }
                                         
										/**
                                        Object rulesObject = alertMap.get('RULES');
                                        
                                        if (!(rulesObject instanceof List<Object>)) {
                                            continue;
                                        }
                                        
                                        List<Object> rulesList =  (List<Object>) rulesObject;
                                        
                                        for (Object ruleObject : rulesList) {
                                            
                                            if (!(ruleObject instanceof Map<String, Object>)) {
                                                continue;
                                            }
                                            
                                            Map<String, Object> ruleMap = (Map<String, Object>) ruleObject;
                                            
                                            Object descriptionObject = ruleMap.get('RULE-DESCRIPTION');
                                            
                                            if (descriptionObject != null) {
                                                
                                                String description = String.valueOf( descriptionObject );
                                                
                                                if (String.isNotBlank(description)) {
                                                    descriptions.add(description);
                                                }
                                            }
                                        } **/
                                    }
                                }
                                
                            } else if (reportsObject != null) {
                                
                                errorMessage = 'CCIR-REPORTS has an invalid format.';
                            }
                            
                            if (!descriptions.isEmpty()) {
                                
                                rulesDescription = String.join( descriptions, '<br /><br />' );
                            }
                            
                            // 8. Extract printable report content.
                            Object printableObject = householdMap.get('PRINTABLE-REPORT');
                            
                            if (printableObject instanceof Map<String, Object>) {
                                
                                Map<String, Object> printableMap = (Map<String, Object>) printableObject;
                                
                                Object contentObject = printableMap.get('CONTENT');
                                
                                if (contentObject != null) {
                                    pdfContent = String.valueOf(contentObject);
                                }
                                
                            } else {
                                
                                errorMessage = 'PRINTABLE-REPORT is missing or invalid.';
                            }
                            
                            if (String.isBlank(errorMessage) &&
                                String.isBlank(pdfContent)) {
                                    
                                    errorMessage = 'Sherlock printable report content is empty.';
                                }
                        }
                    }
                    
                    // 9. Upload the report to DMS.
                    if (String.isBlank(errorMessage)) {
                        
                        List<Document_Checklist__c> documentChecklists = DocumentService.getDODocumentCheckList( loanApplicationId, 'Sherlock Printable Response' );
                        
                        if (documentChecklists == null ||
                            documentChecklists.isEmpty()) {
                                
                                errorMessage = 'Sherlock Report document checklist not found.';
                                
                            } else {
                                
                                Document_Checklist__c documentChecklistRecord = documentChecklists[0];
                                
                                try {
                                    
                                    // Retain existing encoding until the DMS
                                    // payload contract is verified.
                                    Blob documentBlob = Blob.valueOf( EncodingUtil.base64Encode( Blob.valueOf(pdfContent) ));
                                    
                                    dmsAttempted = true;
                                    
                                    dmsResponse =
                                        DMSAddIntegrationHandler.addDMSDocument(
                                            loanApplicationId,
                                            documentBlob,
                                            documentChecklistRecord,
                                            ''
                                        );
                                    
                                    DMSAddIntegrationHandler.performDML();
                                    
                                    if (dmsResponse == null ||
                                        dmsResponse.isSuccess != true) {
                                            
                                            errorMessage = 'Sherlock response was received, ' + 'but DMS document upload failed.';
                                        }
                                    
                                } catch (Exception dmsException) {
                                    
                                    errorMessage = 'DMS document upload failed: ' + dmsException.getMessage();
                                    
                                    Log.error( dmsException, Log.SeverityType.High );
                                }
                            }
                    }
                }
            }
            
        } catch (Exception e) {
            
            if (String.isBlank(errorMessage)) {
                
                errorMessage = 'Sherlock integration failed: ' + e.getMessage();
                
            } else {
                
                errorMessage += '; Additional error: ' + e.getMessage();
            }
            
            Log.error(e, Log.SeverityType.High);
            
        } finally {
            
            // 10. Save integration tracking records after callouts.
            if (utilitySaveRequired && utilityInstance != null) {
                
                try {
                    
                    utilityInstance.save();
                    
                } catch (Exception saveException) {
                    
                    if (String.isBlank(errorMessage)) {
                        
                        errorMessage = 'Failed to save Sherlock integration records: ' + saveException.getMessage();
                        
                    } else {
                        
                        errorMessage += '; Failed to save integration records: ' + saveException.getMessage();
                    }
                    
                    Log.error( saveException, Log.SeverityType.High );
                }
            }
            
            // 11. Set the final integration status.
            processSucceeded = String.isBlank(errorMessage);
            
            if (processSucceeded) {
                
                apiStatus = 'Sherlock Issue API Success';
                retryCount = 0;
                
            } else {
                
                apiStatus = 'Sherlock Internal API Error';
                
                retryCount = existingRetryCount + 1;
                
                // Mark the checklist as failed when its ID is available.
                if (reqWrapper != null && reqWrapper.checklistRecord != null && reqWrapper.checklistRecord.Id != null) {
                        
                        updateRecords.add(
                            new Integration_Checklist__c(
                                Id = reqWrapper.checklistRecord.Id,
                                Status__c = 'Failed',
                                Error_Description__c = errorMessage
                            )
                        );
                    }
            }
            
            // 12. Update the Opportunity once.
            updateRecords.add(
                new Opportunity(
                    Id = loanApplicationId,
                    Sherlock_Rule_Description__c = rulesDescription,
                    Sherlock_Integration_Status__c = apiStatus,
                    Retry_Count__c = retryCount,
                    Retry_LMS_Integration__c = false
                )
            );
            
            try {
                
                if (!updateRecords.isEmpty()) {
                    update as system updateRecords;
                }
                
            } catch (Exception updateException) {
                
                Log.error(  updateException, Log.SeverityType.High );
            }
            
            Log.saveLogs();
        }
        
        return response;
    }


  /**
   * @description Invocable method
   * @author Ashwin | 1-10-2026
   * @param applicationsList
   * @return List<String>
   **/
  @InvocableMethod( label='Sherlock Issue API' description='We are making external callout to Sherlock Issue API' )
  public static List<String> callsherlockAPI( List<Opportunity> applicationsList ) {
    String responseMessage = '';
      if (applicationsList != null && !applicationsList.isEmpty()) {
      Opportunity currentOpp = [ SELECT Id, Contract_Type__c, RecordTypeId, RecordType.Name, WL_Product_Type__c,
                                PL_Product_Type__c, // SN-12726: Read the Applicant directly, independent of the primary lookup.
                                (SELECT Employment_Type__c FROM Applicants__r WHERE Applicant_Type__c = :GlobalConstants.APPLICANT
                                 ORDER BY CreatedDate ASC, Id ASC LIMIT 1)
                                FROM Opportunity
                                WHERE Id = :applicationsList[0].Id WITH SYSTEM_MODE LIMIT 1 ];
        if (isSherlockIntegrationExcluded(currentOpp)) {
            // SN-12726: Clean up only unused SALPL Web placeholders on this no-callout branch.
            if (isSalplWeb(currentOpp)) {
                deleteUnusedSalplWebSherlockChecklist(currentOpp);
            }
            System.debug(LoggingLevel.INFO, '@@ Skipping Issue API: Excluded Record Type or Product Type');
            return new List<String>{'Skipped: Excluded Record Type/Product Type'};
        }
    } 
    IntegrationUtility.ResponseWrapper response;
    SherlockAPIHandler fh = new SherlockAPIHandler( applicationsList[0].Id );
    response = fh.sherlockAPI();
      System.debug(' response : '+response);
    responseMessage = String.valueOf(response.statusCode);
    //responseMessage = '';
    return new List<String>{ responseMessage };
  }

  
  public static SherlockRequestWrapper.Applicant buildApplicant( Applicant__c applicant, Address__c applicantAddress ) {
    SherlockRequestWrapper.Applicant result = new SherlockRequestWrapper.Applicant();

    // build Applicant Type
    if (applicant.Applicant_Type__c != null) {
      
      if(applicant.Applicant_Type__c == GlobalConstants.APPLICANT){
        result.APPLICANT_TYPE = 'P';
      } else {
        result.APPLICANT_TYPE = 'H';
      }
      
    }

    if (applicant.Applicant_Full_Name__c != null) {
      result.APPLICANT_NAME.NAME1 = applicant.Applicant_Full_Name__c;
      result.APPLICANT_NAME.NAME2 = '';
      result.APPLICANT_NAME.NAME3 = ''; 
    }
    // DOB
    if (applicant.Date_of_Birth__c != null) {
      result.DOB.DOB_DATE = formatDate(applicant.Date_of_Birth__c);
    }
    // age
    if (applicant.Date_of_Birth__c != null && applicant.Age__c != null) {
      //result.DOB.AGE = String.valueOf(applicant.Age__c);
    }

    // IDS
    SherlockRequestWrapper.IdWrapper idData = new SherlockRequestWrapper.IdWrapper();
    Map<String, String> coreIdMap = getMetadataValueList('ID_Data');

    if (applicant.POI_ID__c != null) {
      idData.value = applicant.POI_ID__c;
      if (applicant.POI_Type__c != null && coreIdMap.containsKey(applicant.POI_Type__c)) {
        idData.TYPE = coreIdMap.get(applicant.POI_Type__c);
      } else {
        idData.TYPE = 'ID04';
      }
    }
    result.ids.id.add(idData);

    SherlockRequestWrapper.Relation relation = new SherlockRequestWrapper.Relation();

    Map<String, String> relationshipCoreMap = getMetadataValueList('RL_Data');

    if (applicant.Name != null ) {
      relation.Name = applicant.Name;
    }
    // Relation Type
    if (applicant.Party_Relationship__c != null && relationshipCoreMap.containsKey(applicant.Party_Relationship__c)) {
      // MDT reference needed
      relation.type = relationshipCoreMap.get(applicant.Party_Relationship__c);
    }

    result.relations.relation.add(relation);

        // PHONES
    if (applicant.Mobile_Number__c != null) {
      SherlockRequestWrapper.Phone phone = new SherlockRequestWrapper.Phone();

      phone.TELE_NO = Long.valueOf(applicant.Mobile_Number__c);
	  phone.TELE_NO_TYPE = '';
      result.phones.phone.add(phone);
    }

    // Gender
    if (applicant.Gender__c != null) {
      result.gender = applicant.Gender__c;
    }

    // Emails
    if (applicant.Email_Id__c != null) {
      result.emails.email.add(applicant.Email_Id__c);
    }

    // Address
    if (applicantAddress != null) {
      SherlockRequestWrapper.Address address = new SherlockRequestWrapper.Address();

      //MDT reference
      // address.type = getSherlockAddressType(applicantAddress.Address_Type__c);

      address.ADDRESS_1 = buildAddressLine(applicantAddress);

      address.CITY = applicantAddress.City__c != null ? applicantAddress.City__c  : '';

      address.STATE = applicantAddress.State__c != null ? applicantAddress.State__c : '';
	  
      if(Integer.valueOf(applicantAddress.Zip_Code_Value__c) != null)
      address.PIN = Integer.valueOf(applicantAddress.Zip_Code_Value__c);

      result.ADDRESS_SEGMENT.ADDRESS.add(address);
    }

    return result;
  }

  public static SherlockRequestWrapper.ApplicationSegment buildApplicationSegment( Opportunity loanAppData ) {
    SherlockRequestWrapper.ApplicationSegment result = new SherlockRequestWrapper.ApplicationSegment();

    // unique ref
    if (loanAppData.Application_Id__c != null) {
      result.INQUIRY_UNIQUE_REF_NO = loanAppData.Name;
    }

    
    // CREDT-RPT-ID
    

    /*
     * No direct Salesforce field was provided.
     *
     * Default remains null.
     */

    
    // CREDT-REQ-TYP - constant indv | Optional
    result.CREDT_REQ_TYP = getMetadataValue( 'Credit_Req_Type' );

    
    // CREDT-RPT-TRN-ID - mapping needed
    //result.credtRptTrnId = loanAppData.Id;
    
    //CREDT-INQ-PURPS-TYP - Constant ACCT-ORIG
    result.CREDT_INQ_PURPS_TYP = getMetadataValue( 'Credit_Inquiry_Purpose_Type' );

    //CREDT-INQ-PURPS-TYP-DESC
    result.CREDT_INQ_PURPS_TYP_DESC = getMetadataValue( 'Credit_Inquiry_Purpose_Type_Desc' );

    //CREDIT-INQUIRY-STAGE
    Sherlock_API_Constant__mdt inquiryStage = Sherlock_API_Constant__mdt.getInstance('Credit_Inquiry_Stage');
    if(inquiryStage != null)  result.CREDIT_INQUIRY_STAGE = inquiryStage.Value__c;

    // CREDT-RPT-TRN-DT-TM - Current Datettime
    result.CREDT_RPT_TRN_DT_TM = System.now().format('dd-MM-yyyy');

    
    result.BRANCH_ID = Integer.ValueOf(getMetadataValue('Branch_Id'));
    

    //LOS-APP-ID
    if (loanAppData.Name != null) {
      result.LOS_APP_ID = loanAppData.Name;
    }

    if (loanAppData.Requested_Loan_Amount__c != null) {
      result.LOAN_AMOUNT = loanAppData.Requested_Loan_Amount__c;
    }
    return result;
  }
  public static Map<Id, Address__c> getApplicantAddressMap( List<Applicant__c> applicants ) {
    Map<Id, Address__c> result = new Map<Id, Address__c>();

    if (applicants == null || applicants.isEmpty()) {
      return result;
    }

    Set<Id> applicantIds = new Set<Id>();

    for (Applicant__c applicant : applicants) {
      applicantIds.add(applicant.Id);
    }

    // GET ALL RELEVANT ADDRESSES

    List<Address__c> addresses = [
      SELECT
        Id,
        Applicant__c,
        Address_Type__c,
        Address_Line_1__c,
        Address_Line_2__c,
        Address_Line_3__c,
        City__c,
        State__c,
        Zip_Code_Value__c
      FROM Address__c
      WHERE
        Applicant__c IN :applicantIds
        // AND Address_Type__c IN ('Permanent Address', 'Communication Address')
      WITH SYSTEM_MODE
      ORDER BY CreatedDate
    ];

    // PERMANENT ADDRESS FIRST

    Map<Id, Address__c> communicationAddressMap = new Map<Id, Address__c>();

    for (Address__c address : addresses) {
      if (address.Address_Type__c == 'Permanent Address' || address.Address_Type__c == 'Current') {
        if (!result.containsKey(address.Applicant__c)) {
          result.put(address.Applicant__c, address);
        }
      } else if (address.Address_Type__c == 'Communication Address') {
        if (!communicationAddressMap.containsKey(address.Applicant__c)) {
          communicationAddressMap.put(address.Applicant__c, address);
        }
      }
    }

    return result;
  }

  public static String buildAddressLine(Address__c address) {
    List<String> addressParts = new List<String>();

    if (address.Address_Line_1__c != null) {
      addressParts.add(address.Address_Line_1__c);
    }

    if (address.Address_Line_2__c != null) {
      addressParts.add(address.Address_Line_2__c);
    }

    if (address.Address_Line_3__c != null) {
      addressParts.add(address.Address_Line_3__c);
    }
    return String.join(addressParts, ' ');
  }

  public static String getSherlockAddressType(String salesforceAddressType) {
    if (salesforceAddressType == 'Permanent Address') {
      return 'D01';
    }

    if (salesforceAddressType == 'Communication Address') {
      return 'D02';
    }

    return '';
  }

  public static String formatDate(Date value) {
    if (value == null) {
      return '';
    }

    return DateTime.newInstance(value, Time.newInstance(0, 0, 0, 0)).format('dd-MM-yyyy');
  }

  public static String getMetadataValue(String metadataName) {
    Sherlock_API_Constant__mdt config = Sherlock_API_Constant__mdt.getInstance(metadataName);
    if (config == null) {
      return '';
    }

    return config.Value__c != null ? config.Value__c : '';
  }

  public static Map<String, String> getMetadataValueList(String tagName) {

    Map<String, String> resCoreMap = new Map<String, String>();
    for (Sherlock_API_Constant__mdt mdt : [ SELECT DeveloperName, Name__c, Value__c, Tag_Name__c  FROM Sherlock_API_Constant__mdt WHERE Tag_Name__c =: tagName ]) {

          String mapKey = String.isNotBlank(mdt.Name__c) ? mdt.Name__c : mdt.DeveloperName;
          
          if (mdt.Tag_Name__c == tagName && String.isNotBlank(mdt.Value__c)) {
              resCoreMap.put(mapKey, mdt.Value__c);
          }
      }
      return resCoreMap;
  }
    
    /** @description SN-12726. Product scope used by synchronous preparation and async eligibility. */
    public static Boolean isSalplWeb(Opportunity application) {
        Schema.RecordTypeInfo personalLoanType = Schema.SObjectType.Opportunity
            .getRecordTypeInfosByDeveloperName().get(GlobalConstants.LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME);
        Map<String, Object> fields = application.getPopulatedFieldsAsMap();
        return personalLoanType != null && fields.get('RecordTypeId') == personalLoanType.getRecordTypeId()
            && fields.get('PL_Product_Type__c') == 'SALPL_Web';
    }

    /** @description SN-12726. Preserve reports/files; remove only unused placeholders for confirmed non-Contractual applicants. */
    private static void deleteUnusedSalplWebSherlockChecklist(Opportunity application) {
        if (application.Applicants__r.isEmpty() || String.isBlank(application.Applicants__r[0].Employment_Type__c)) {
            return;
        }
        List<Document_Checklist__c> unusedChecklists = [SELECT Id,
            (SELECT Id FROM ContentDocumentLinks LIMIT 1) FROM Document_Checklist__c
            WHERE Loan__c = :application.Id AND Document_Name__c = 'Sherlock Printable Response'
            AND Active__c = true AND Category__c = 'Other Documents' AND Content_Type__c = 'text/html'
            AND Document_Generation_Status__c = 'In Progress' AND Document_Generation_Completed__c = false
            AND DMS_Identifier__c = null AND DMS_URL__c = null WITH SYSTEM_MODE];
        List<Document_Checklist__c> checklistsToDelete = new List<Document_Checklist__c>();
        for (Document_Checklist__c checklist : unusedChecklists) {
            if (checklist.ContentDocumentLinks.isEmpty()) {
                checklistsToDelete.add(checklist);
            }
        }
        if (!checklistsToDelete.isEmpty()) {
            delete as system checklistsToDelete;
        }
    }

   public static boolean isSherlockIntegrationExcluded(Opportunity opp){
        // SN-12726: Other Personal Loans retain their current exclusions.
        if (isSalplWeb(opp)) {
            List<Applicant__c> applicants = (List<Applicant__c>) opp.getPopulatedFieldsAsMap().get('Applicants__r');
            return applicants == null || applicants.isEmpty()
                || applicants[0].Employment_Type__c != 'Contractual';
        }
       	
      	Map<String, Sherlock_API_Constant__mdt> configs =
            Sherlock_API_Constant__mdt.getAll();

        String excludeRT;
        String includeRT;
        String excludePT;

        if (configs.containsKey('Exclude_Record_Type')) {
            excludeRT = configs.get('Exclude_Record_Type').Value__c;
        }

        if (configs.containsKey('Include_Record_Type')) {
            includeRT = configs.get('Include_Record_Type').Value__c;
        }

        if (configs.containsKey('Exclude_Product_Type')) {
            excludePT = configs.get('Exclude_Product_Type').Value__c;
        }

        Set<String> excludeProductTypes = new Set<String>();

        if (String.isNotBlank(excludePT)) {
            for (String productType : excludePT.split(',')) {
                excludeProductTypes.add(productType.trim());
            }
        }

        // Fetch RecordTypeId -> Name mapping via Schema (no SOQL needed)//using this method in flow
        Map<Id, Schema.RecordTypeInfo> rtMap = 
            Schema.SObjectType.Opportunity.getRecordTypeInfosById(); 

       Boolean isExclude = false;
            String recordTypeName;

            if (opp.RecordTypeId != null && rtMap.containsKey(opp.RecordTypeId)) {
                recordTypeName = rtMap.get(opp.RecordTypeId).getName();
            }

            if (recordTypeName == excludeRT ||
                (recordTypeName == includeRT &&
                 excludeProductTypes.contains(opp.WL_Product_Type__c))) {

                isExclude = true;
            }

            return isExclude;
    }

    public static Blob convertHTMLString(String htmlString){
          Integer searchPos = 0;
          while (htmlString.indexOf('<style', searchPos) != -1) {
              Integer startStyle = htmlString.indexOf('<style', searchPos);
              Integer endStyleOpen = htmlString.indexOf('>', startStyle) + 1;
              Integer endStyleClose = htmlString.indexOf('</style>', endStyleOpen);
              
              if (endStyleClose == -1) break;
              
              // Extract only the raw text block containing the CSS styling data
              String cssContent = htmlString.substring(endStyleOpen, endStyleClose).trim();
              
              // Match CSS class rule patterns safely: .className { rules... }
              // This regex ensures we only extract clean selectors and pristine style declarations
              Pattern cssPattern = Pattern.compile('\\.([a-zA-Z0-9_-]+)\\s*\\{([^\\}]+)\\}');
              Matcher cssMatcher = cssPattern.matcher(cssContent);
              
              while (cssMatcher.find()) {
                  String className = cssMatcher.group(1).trim();
                  // Clean up lines, spaces, and linebreaks inside the style rules
                  String styleRules = cssMatcher.group(2).replaceAll('\\s+', ' ').trim();
                  
                  if (String.isNotBlank(className) && String.isNotBlank(styleRules)) {
                      // Dynamically transform class markers into inline style sheets natively
                      htmlString = htmlString.replace('class="' + className + '"', 'style="' + styleRules + '"');
                      htmlString = htmlString.replace('class=\'' + className + '\'', 'style="' + styleRules + '"');
                  }
              }
              
              searchPos = endStyleClose + 8;
          }
          
          // PURGE EVERY ORIGINAL COPY OF THE STYLE TAG BLOCKS
          // Now that all styles are safely inlined, we completely clear the code blocks
          while (htmlString.contains('<style') && htmlString.contains('</style>')) {
              Integer startIdx = htmlString.indexOf('<style');
              Integer endIdx = htmlString.indexOf('</style>') + 8;
              htmlString = htmlString.substring(0, startIdx) + htmlString.substring(endIdx);
          }

          return Blob.toPdf(htmlString);
                            
    }
    public static String sanitizejson(String jsonString){
                    
          jsonString = jsonString.trim();
          if (jsonString.endsWith('\'}}')) {
              jsonString = jsonString.substring(0, jsonString.length() - 3) + '}}';
          }
          
          // Loop through the string to escape quotes inside HTML tags safely
          List<String> chars = jsonString.split('');
          Boolean insideTag = false;
          String sanitizedJson = '';
          
          for (String ch : chars) {
              if (ch == '<') {
                  insideTag = true;
              } else if (ch == '>') {
                  insideTag = false;
              }
              
              // If we find a double quote inside an HTML tag, escape it
              if (ch == '"' && insideTag) {
                  sanitizedJson += '\\"';
              } else {
                  sanitizedJson += ch;
              }
          }
          return sanitizedJson;
    }

}