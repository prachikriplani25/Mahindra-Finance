/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : SherlockAPIHandlerClone
 * Author          : <YourName>
 * Created Date    : Sep 30, 2026
 * Last Modified By: <YourName>
 * Last Modified On: Sep 30, 2026
 * Description     : This class implements for calling the standalone Sherlock
 *
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Sep 30, 2026  │ <YourName>   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

public without sharing class SherlockAPIHandlerClone extends IntegrationHandler {
  public static Id loanApplicationId; // Stores the loan application Id
  Opportunity opp; // Stores the Opportunity instance
  String uuidValue;
  FCUSherlockService serviceObj = new FCUSherlockService();

  /**
   * @description constructor function
   * @param loanApplication id
   **/
  public SherlockAPIHandlerClone(Id loanApplication) {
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
	if(loanApplicationId == null) loanApplicationId = '0067200000JMlmwAAD';
    SherlockRequestWrapper reqHeader = new SherlockRequestWrapper();

    try {
      // Get Loan Applicantion details
      Opportunity loanAppData = [
        SELECT Id,
          Application_Id__c,
          Branch__r.Branch_Code__c,
          Sector__c,
          Branch__r.Branch_Region__c,
          DateTimeCreated__c,
          Requested_Loan_Amount__c,
          Gross_LTV__c,
          Tenure__c
        FROM Opportunity
        WHERE
          Id = :loanApplicationId
          
        WITH SYSTEM_MODE
        LIMIT 1
      ];

      // Get other applicants
      List<Applicant__c> applicants = [
        SELECT
          Id,
          Applicant_Id__c,
          Applicant_Type__c,
          Gender__c,
          Education_Qualification__c,
          Applicant_Full_Name__c,
          Name_as_per_NSDL__c,
          Date_of_Birth__c,
          Age__c,
          POI_Type__c,
          POI_ID__c,
          Party_Relationship__c,
          Mobile_Number__c,
          Email_Id__c,
          Declared_Annual_Gross_Income__c
        FROM Applicant__c
        WHERE Loan__c = :loanApplicationId
        WITH SYSTEM_MODE
        ORDER BY CreatedDate
      ];
      // Get address
      Map<Id, Address__c> applicantAddressMap = getApplicantAddressMap( applicants );

      //Request Wrapper
      SherlockRequestWrapper request = new SherlockRequestWrapper();

      //header segments
      request.headerSegment.subMbrId = 'TESTMFI';

      request.headerSegment.inqDtTm = System.now().format('dd-MM-yyyy HH:mm:ss');

      request.headerSegment.reqVolTyp = 'C01';

      request.headerSegment.reqActnTyp = getMetadataValue( 'Sherlock_Request_Action_Type' );

      request.headerSegment.testFlg = 'HMTEST';

      request.headerSegment.userId = 'hh_uat_mml';

      request.headerSegment.pwd = 'E49ECC27DDF5894B13DD8D5A048B6CA7C84D932D';

      request.headerSegment.authFlg = 'Y';

      request.headerSegment.authTitle = 'USER';

      request.headerSegment.resFrmt = 'JSON/HTML';

      request.headerSegment.memberPreOverride = 'N';

      request.headerSegment.resFrmtEmbd = 'Y';

      request.headerSegment.losName = 'abc';

      request.headerSegment.losVender = 'cde';

      request.headerSegment.losVersion = 1;

      request.headerSegment.reqServiceType = 'ONLY_RISK ALERT_VARIATION';

      // MFI section
      request.headerSegment.mfi.indv = true;
      request.headerSegment.mfi.score = false;
      request.headerSegment.mfi.groupData = true;

      // Consumer section
      request.headerSegment.consumer.indv = true;
      request.headerSegment.consumer.score = true;

      // IOI
      request.headerSegment.ioi = true;

      //Commercial section
      request.headerSegment.commercial.score = true;

      // Inquiry section
      SherlockRequestWrapper.Inquiry inquiry = new SherlockRequestWrapper.Inquiry();

      //build Applicant data
      for (Applicant__c applicant : applicants) {
        SherlockRequestWrapper.Applicant applicantWrapper = buildApplicant( applicant, applicantAddressMap.get(applicant.Id));

        inquiry.applicantSegment.applicant.add(applicantWrapper);
      }

      // Application Segment
      inquiry.applicationSegment = buildApplicationSegment(loanAppData);

      //Inquiry data
      request.inquiry.add(inquiry);

      /*
       * Implemented Mapping method separately.
       * It will convert: subMbrId -> SUB-MBR-ID
       */
      Map<String, Object> requestMap = buildSherlockJson(request);

      System.debug('JSON req created ' + JSON.serialize(requestMap));
      return JSON.serialize(requestMap);
    } catch (Exception e) {
      Log.error(e, Log.SeverityType.High);
    }

    return JSON.serialize(reqHeader);
  }
/**
   * @description function to call the API
   * @return IntegrationUtility.ResponseWrapper
   **/
  public IntegrationUtility.ResponseWrapper sherlockAPI() {
        System.debug('sherlockAPI called ');
        IntegrationUtility.ResponseWrapper response;
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // Added a common variable to store error message.
        String message = '';
        String rulesDescription;
        String pdfContent = '';
        List<Sobject> updateRecords = new List<Sobject>();
        try {
            masterRecord = IntegrationService.getIntegrationMasterWithChecklist(
                null,
                loanApplicationId,
                GlobalConstants.FCU_SHERLOCK_API //Khushboo
            )[0];
           
            if (masterRecord != null) {
                 System.debug('masterRecord '+masterRecord);
                // We will pass same to unique identifier in the request
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c = true,
                    Reference_ID__c = uuidValue
                );
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = true;
                reqWrapper.captureResponseInAttachment = true;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = (String) dataGenerator();
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                IntegrationUtility utilityInstance = new IntegrationUtility();
                utilityInstance.deferDML();
                response = utilityInstance.initiateCallout(reqWrapper);
                 System.debug('response '+response);
                Map<String, Object> result;
                String responseCode;
                
                if (response != null && response.response != null) {
                    result = (Map<String, Object>) System.JSON.deserializeUntyped(
                        response.response
                    );
                    System.debug('result '+result);
                    if (response.statusCode == 200) {
                        
                        Map<String, Object> responseHouseHoldMap = (Map<String, Object>) result.get('HOUSEHOLD-CCIR-REPORT-FILE');
                        List<String> descriptions = new List<String>();
                        if (responseHouseHoldMap != null && responseHouseHoldMap.containsKey('CCIR-REPORTS')) 
                        { 
                             System.debug('TRUE CCIR-REPORTS');
                            // 1. Cast CCIR-REPORTS to List<Object>
                            List<Object> ccirReportsList = (List<Object>) responseHouseHoldMap.get('CCIR-REPORTS');
                            // Loop through each report
                            for (Object reportObj : ccirReportsList) {
                                Map<String, Object> ccirReportItem = (Map<String, Object>) reportObj;
                                Map<String, Object> sherlockCCIRReportMap = (Map<String, Object>) ccirReportItem.get('CCIR-REPORT');
                                 System.debug('TRUE CCIR-REPORT');
                                if (sherlockCCIRReportMap != null && sherlockCCIRReportMap.containsKey('ALERTS')) {
                                    // 2. Cast ALERTS to List<Object>
                                    List<Object> alertsList = (List<Object>) sherlockCCIRReportMap.get('ALERTS');
                                    
                                    // Loop through each alert
                                    for (Object alertObj : alertsList) {
                                        Map<String, Object> alertMap = (Map<String, Object>) alertObj;
                                         System.debug('TRUE ALERTS');
                                        // String alrestResponseCode = (String) alertMap.get('ALERT-DESC');
                                        
                                        // Extract RULES if present
                                        if (alertMap.containsKey('RULES') && alertMap.get('RULES') != null) {
                                            List<Object> rulesList = (List<Object>) alertMap.get('RULES');
                                             System.debug('TRUE RULES');
                                            for (Object ruleObj : rulesList) {
                                                Map<String, Object> ruleMap = (Map<String, Object>) ruleObj;
                                                String ruleDesc = (String) ruleMap.get('RULE-DESCRIPTION');
                                                 System.debug('ruleDesc '+ruleDesc);
                                                descriptions.add(ruleDesc);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        if(!descriptions.isEmpty()){
                            rulesDescription = String.join(descriptions, '<br /><br />');
                            System.debug('rulesDescription '+rulesDescription);
                        }
                        if (responseHouseHoldMap != null && responseHouseHoldMap.containsKey('PRINTABLE-REPORT'))
                        {
                            Map<String, Object> responseHouseRPT = (Map<String, Object> )responseHouseHoldMap.get('PRINTABLE-REPORT');
                            if(responseHouseRPT != null && responseHouseRPT.containsKey('CONTENT')){
                                System.debug('TRUE pdfContent ');
                                pdfContent = String.valueOf(responseHouseRPT.get('CONTENT'));
                                System.debug('pdfContent '+pdfContent);  
                            }
                            
                        }
                        
                    } else {
                        responseCode = 'ERROR';
                        message = serviceObj.processErrorMessages(result);
                    }
                    
                    if (!String.isBlank(responseCode) && responseCode == 'SUCCESS') {//to be modified
                        Decimal retryCount = 0;
                        if (pdfContent != '') {
                            IntegrationUtility.ResponseWrapper dmsResponse;
                            Document_Checklist__c documentChecklistRecord = DocumentService.getDODocumentCheckList(
                                loanApplicationId,
                                'Sherlock Printable Response'
                            )[0];
                            dmsResponse = DMSAddIntegrationHandler.addDMSDocument(
                                loanApplicationId,Blob.valueof(EncodingUtil.base64Encode(Blob.valueof(pdfContent))),
                                documentChecklistRecord,'');
                            DMSAddIntegrationHandler.performDML();
                            if (dmsResponse != null && dmsResponse.isSuccess != true) {
                                retryCount = serviceObj.getOpportunityInfo(loanApplicationId)
                                    ?.Retry_Count__c != null
                                    ? serviceObj.getOpportunityInfo(loanApplicationId)
                                    ?.Retry_Count__c + 1
                                    : 1;
                            }
                        }
                        //need to add "Sherlock API Success" in Sherlock_Integration_Status__c
                        updateRecords.add(
                            new Opportunity(
                                id = loanApplicationId,
                                Sherlock_Rule_Description__c = rulesDescription,
                                Sherlock_Integration_Status__c='Sherlock Internal API Success',
                                Retry_Count__c = retryCount,
                                Retry_LMS_Integration__c = false
                            )
                        );
                    }
                }
                
                utilityInstance.save();
                if(response.statusCode != 200 || (!String.isBlank(responseCode) && responseCode != 'SUCCESS'))//to be modified
                {
                    errorMessage = 'Sherlock API is failed';
                    updateRecords.add(
                        new Integration_Checklist__c(
                            id = reqWrapper.checklistRecord.Id,
                            Status__c = 'Failed',
                            Error_Description__c = errorMessage + '' + message
                        )
                    );
                    updateRecords.add(
                        new Opportunity(
                            id = loanApplicationId,
                            Sherlock_Integration_Status__c = 'Sherlock Internal API Error',
                            Retry_Count__c = serviceObj.getOpportunityInfo(loanApplicationId)
                            ?.Retry_Count__c != null
                            ? serviceObj.getOpportunityInfo(loanApplicationId)
                            ?.Retry_Count__c + 1
                            : 1,
                            Retry_LMS_Integration__c = false
                        )
                    );
                }
            }
        } catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
        } finally {
            Log.saveLogs();
            if (updateRecords.size() > 0) {
                update as system updateRecords;
            }
        }
        return response;
    }

  /**
   * @description Invocable method
   * @author Kavithanbabu | 16-04-2024
   * @param applicationsList
   * @return List<String>
   **/
  @InvocableMethod(
    label='FCU Sherlock API'
    description='We are making external callout to FCU Sherlock API'
  )
  public static List<String> callFCUsherlockAPI(
    List<Opportunity> applicationsList
  ) {
    String responseMessage = '';
    //PL-1849 Changes starts
    if (applicationsList != null && !applicationsList.isEmpty()) {
      Opportunity currentOpp = [
        SELECT Id, Contract_Type__c
        FROM Opportunity
        WHERE Id = :applicationsList[0].Id
        LIMIT 1
      ];
      String labelValue = System.Label.Sherlock_Excluded_Contracts;
      if (
        String.isNotBlank(labelValue) &&
        String.isNotBlank(currentOpp.Contract_Type__c)
      ) {
        List<String> excludedContracts = labelValue.deleteWhitespace()
          .split(',');
        if (
          excludedContracts.contains(
            currentOpp.Contract_Type__c.deleteWhitespace()
          )
        ) {
          System.debug(
            LoggingLevel.INFO,
            '@@ Skipping Issue API: Excluded Contract Type - ' +
            currentOpp.Contract_Type__c
          );
          return new List<String>{ 'Skipped: Excluded Contract Type' };
        }
      }
    }
    //PL-1849 Changes ends
    IntegrationUtility.ResponseWrapper response;
    FCUSherlockAPIIssueHandler fh = new FCUSherlockAPIIssueHandler(
      applicationsList[0].Id
    );
    response = fh.sherlockIssueAPI();
    responseMessage = String.valueOf(response.statusCode);
    return new List<String>{ responseMessage };
  }

  /**
   * @description Wrapper Class for Request
   **/
  public class sherlockIssueAPIWrapper {
    public String reqXml;
  }

  public static SherlockRequestWrapper.Applicant buildApplicant( Applicant__c applicant, Address__c applicantAddress ) {
    SherlockRequestWrapper.Applicant result = new SherlockRequestWrapper.Applicant();

    // build Applicant Type
    if (applicant.Applicant_Type__c != null) {
      
      if(applicant.Applicant_Type__c == GlobalConstants.APPLICANT){
        result.applicantType = 'P';
      } else {
        result.applicantType = 'H';
      }
      
    }

    if (applicant.Applicant_Full_Name__c != null) {
      // List<String> nameParts = applicant.Name.trim().split('\\s+');

      // if (nameParts.size() > 0) {
      //   result.applicantName.name1 = nameParts[0];
      // }

      // if (nameParts.size() > 1) {
      //   result.applicantName.name2 = nameParts[1];
      // }

      // if (nameParts.size() > 2) {
      //   result.applicantName.name3 = nameParts[2];
      // }
      result.applicantName.name1 = applicant.Applicant_Full_Name__c;
      result.applicantName.name2 = '';
      result.applicantName.name2 = '';
    }
    // DOB
    if (applicant.Date_of_Birth__c != null) {
      result.dob.dobDate = formatDate(applicant.Date_of_Birth__c);
    }
    // age
    if (applicant.Date_of_Birth__c != null && applicant.Age__c != null) {
      result.dob.age = String.valueOf(applicant.Age__c);
    }

    // IDS
    SherlockRequestWrapper.IdWrapper idData = new SherlockRequestWrapper.IdWrapper();

    if (applicant.POI_Type__c != null) {
      idData.type = applicant.POI_Type__c;
    }

    if (applicant.POI_ID__c != null) {
      idData.value = applicant.POI_ID__c;
    }

    result.ids.id.add(idData);

    /*
     * Current Salesforce data gives us:
     *
     * Party_Relationship__c
     *
     * But the target requires:
     *
     * TYPE
     * NAME
     *
     * Since there is no obvious relationship-name field,
     * only TYPE can be mapped.
     */

    SherlockRequestWrapper.Relation relation = new SherlockRequestWrapper.Relation();

    // Relation Type
    if (applicant.Party_Relationship__c != null) {
      // MDT reference needed
      relation.type = applicant.Party_Relationship__c;
    }

    result.relations.relation.add(relation);

    
    // KEY-PERSON
    

    /*
     * No direct source field was identified.
     *
     * Defaults remain: TYPE = ''  NAME = ''
     */

    
    // NOMINEE
    

    /*
     * No direct source field was identified.
     *
     * Defaults remain: TYPE = ''  NAME = ''
     */

    
    // PHONES
    if (applicant.Mobile_Number__c != null) {
      SherlockRequestWrapper.Phone phone = new SherlockRequestWrapper.Phone();

      //mdt reference needed
      phone.teleNoType = 'P01';

      phone.teleNo = String.valueOf(applicant.Mobile_Number__c);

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

      address.type = getSherlockAddressType(applicantAddress.Address_Type__c);

      address.address1 = buildAddressLine(applicantAddress);

      address.city = applicantAddress.City__c != null ? applicantAddress.City__c  : '';

      address.state = applicantAddress.State__c != null ? applicantAddress.State__c : '';

      address.pin = applicantAddress.Zip_Code_Value__c != null ? String.valueOf(applicantAddress.Zip_Code_Value__c) : '';

      result.addressSegment.address.add(address);
    }

    
    // COMPANY-DETAILS
    
    SherlockRequestWrapper.CompanyDetails company = new SherlockRequestWrapper.CompanyDetails();

    result.companyDetails.add(company);

    return result;
  }

  public static SherlockRequestWrapper.ApplicationSegment buildApplicationSegment( Opportunity loanAppData ) {
    SherlockRequestWrapper.ApplicationSegment result = new SherlockRequestWrapper.ApplicationSegment();

    // unique ref
    if (loanAppData.Application_Id__c != null) {
      result.inquiryUniqueRefNo = loanAppData.Application_Id__c;
    }

    
    // CREDT-RPT-ID
    

    /*
     * No direct Salesforce field was provided.
     *
     * Default remains null.
     */

    
    // CREDT-REQ-TYP
    

    /*
     * TODO:
     * Confirm the business mapping.
     *
     * Example target value:
     * INDV
     */

    
    // CREDT-RPT-TRN-ID
    

    /*
     * No direct Salesforce field was provided.
     *
     * Default remains null.
     */

    //CREDT-INQ-PURPS-TYP

    /*
     * constant ACCT-ORIG
     */

    //CREDT-INQ-PURPS-TYP-DESC

    // A01, A02

    //CREDIT-INQUIRY-STAGE
    //PRE-DISB

    // CREDT-RPT-TRN-DT-TM
    //

    result.credtRptTrnDtTm = System.now().format('dd-MM-yyyy HH:mm:ss');

    //MBR-ID
    // CRIF will provide

    //KENDRA-ID optional

    // BRANCH-ID
    if (loanAppData.Branch__r.Branch_Code__c != null) {
      result.branchId = String.valueOf(
        loanAppData.Branch__r.Branch_Code__c
      );
    }

    //LOS-APP-ID

    if (loanAppData.Application_Id__c != null) {
      result.losAppId = loanAppData.Application_Id__c;
    }

    if (loanAppData.Requested_Loan_Amount__c != null) {
      result.loanAmount = loanAppData.Requested_Loan_Amount__c;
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
        Zip_Code_Value__c,
        Zip_Code__r.Name,
        Zip_Code__r.City_Village__r.Name,
        Zip_Code__r.City_Village__r.District__r.State__c
      FROM Address__c
      WHERE
        Applicant__c IN :applicantIds
        AND Address_Type__c IN ('Permanent Address', 'Communication Address')
      WITH SYSTEM_MODE
      ORDER BY CreatedDate
    ];

    // PERMANENT ADDRESS FIRST

    Map<Id, Address__c> communicationAddressMap = new Map<Id, Address__c>();

    for (Address__c address : addresses) {
      if (address.Address_Type__c == 'Permanent Address') {
        if (!result.containsKey(address.Applicant__c)) {
          result.put(address.Applicant__c, address);
        }
      } else if (address.Address_Type__c == 'Communication Address') {
        if (!communicationAddressMap.containsKey(address.Applicant__c)) {
          communicationAddressMap.put(address.Applicant__c, address);
        }
      }
    }

    // COMMUNICATION ADDRESS AS FALLBACK

    for (Id applicantId : applicantIds) {
      if (
        !result.containsKey(applicantId) &&
        communicationAddressMap.containsKey(applicantId)
      ) {
        result.put(applicantId, communicationAddressMap.get(applicantId));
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

    return DateTime.newInstance(value, Time.newInstance(0, 0, 0, 0))
      .format('dd-MM-yyyy');
  }

  public static String getMetadataValue(String metadataName) {
    App_Constants__mdt config = App_Constants__mdt.getInstance(metadataName);

    if (config == null) {
      return '';
    }

    return config.Value__c != null ? config.Value__c : '';
  }

  public static Map<String, Object> buildSherlockJson(
    SherlockRequestWrapper request
  ) {
    Map<String, Object> root = new Map<String, Object>();

    Map<String, Object> requestFile = new Map<String, Object>();

    
    // HEADER-SEGMENT
    

    Map<String, Object> header = new Map<String, Object>();

    header.put('SUB-MBR-ID', request.headerSegment.subMbrId);

    header.put('INQ-DT-TM', request.headerSegment.inqDtTm);

    header.put('REQ-VOL-TYP', request.headerSegment.reqVolTyp);

    header.put('REQ-ACTN-TYP', request.headerSegment.reqActnTyp);

    header.put('TEST-FLG', request.headerSegment.testFlg);

    header.put('USER-ID', request.headerSegment.userId);

    header.put('PWD', request.headerSegment.pwd);

    header.put('AUTH-FLG', request.headerSegment.authFlg);

    header.put('AUTH-TITLE', request.headerSegment.authTitle);

    header.put('RES-FRMT', request.headerSegment.resFrmt);

    header.put('MEMBER-PRE-OVERRIDE', request.headerSegment.memberPreOverride);

    header.put('RES-FRMT-EMBD', request.headerSegment.resFrmtEmbd);

    header.put('LOS-NAME', request.headerSegment.losName);

    header.put('LOS-VENDER', request.headerSegment.losVender);

    header.put('LOS-VERSION', request.headerSegment.losVersion);

    header.put('REQ-SERVICE-TYPE', request.headerSegment.reqServiceType);

    
    // MFI
    

    Map<String, Object> mfi = new Map<String, Object>();

    mfi.put('INDV', request.headerSegment.mfi.indv);

    mfi.put('SCORE', request.headerSegment.mfi.score);

    mfi.put('GROUP', request.headerSegment.mfi.groupData);

    header.put('MFI', mfi);

    
    // CONSUMER
    

    Map<String, Object> consumer = new Map<String, Object>();

    consumer.put('INDV', request.headerSegment.consumer.indv);

    consumer.put('SCORE', request.headerSegment.consumer.score);

    header.put('CONSUMER', consumer);

    
    // IOI
    

    header.put('IOI', request.headerSegment.ioi);

    
    // COMMERCIAL
    

    Map<String, Object> commercial = new Map<String, Object>();

    commercial.put('SCORE', request.headerSegment.commercial.score);

    header.put('COMMERCIAL', commercial);

    requestFile.put('HEADER-SEGMENT', header);

    
    // INQUIRY ARRAY
    

    List<Object> inquiryList = new List<Object>();

    for (SherlockRequestWrapper.Inquiry inquiry : request.inquiry) {
      Map<String, Object> inquiryMap = new Map<String, Object>();

      
      // APPLICANT-SEGMENT
      
      Map<String, Object> applicantSegment = new Map<String, Object>();

      List<Object> applicantList = new List<Object>();

      for ( SherlockRequestWrapper.Applicant applicant : inquiry.applicantSegment.applicant ) {
        Map<String, Object> applicantMap = new Map<String, Object>();
 
        // APPLICANT-TYPE
        applicantMap.put('APPLICANT-TYPE', applicant.applicantType);

        
        // APPLICANT-NAME
        Map<String, Object> applicantName = new Map<String, Object>();

        applicantName.put('NAME1', applicant.applicantName.name1);

        applicantName.put('NAME2', applicant.applicantName.name2);

        applicantName.put('NAME3', applicant.applicantName.name3);

        applicantMap.put('APPLICANT-NAME', applicantName);

        
        // DOB
        Map<String, Object> dob = new Map<String, Object>();

        dob.put('DOB-DATE', applicant.dob.dobDate);

        dob.put('AGE', applicant.dob.age);

        dob.put('AGE-AS-ON', applicant.dob.ageAsOn);

        applicantMap.put('DOB', dob);

        
        // IDS
        

        Map<String, Object> ids = new Map<String, Object>();

        List<Object> idList = new List<Object>();

        for (SherlockRequestWrapper.IdWrapper idValue : applicant.ids.id) {
          Map<String, Object> idMap = new Map<String, Object>();

          idMap.put('TYPE', idValue.type);

          idMap.put('VALUE', idValue.value);

          idList.add(idMap);
        }

        ids.put('ID', idList);

        applicantMap.put('IDS', ids);

        
        // RELATIONS
        

        Map<String, Object> relations = new Map<String, Object>();

        List<Object> relationList = new List<Object>();

        for (
          SherlockRequestWrapper.Relation relation : applicant.relations.relation
        ) {
          Map<String, Object> relationMap = new Map<String, Object>();

          relationMap.put('TYPE', relation.type);

          relationMap.put('NAME', relation.name);

          relationList.add(relationMap);
        }

        relations.put('RELATION', relationList);

        applicantMap.put('RELATIONS', relations);

        
        // KEY-PERSON
        

        Map<String, Object> keyPerson = new Map<String, Object>();

        keyPerson.put('TYPE', applicant.keyPerson.type);

        keyPerson.put('NAME', applicant.keyPerson.name);

        applicantMap.put('KEY-PERSON', keyPerson);

        
        // NOMINEE
        

        Map<String, Object> nominee = new Map<String, Object>();

        nominee.put('TYPE', applicant.nominee.type);

        nominee.put('NAME', applicant.nominee.name);

        applicantMap.put('NOMINEE', nominee);

        
        // PHONES
        

        Map<String, Object> phones = new Map<String, Object>();

        List<Object> phoneList = new List<Object>();

        for (SherlockRequestWrapper.Phone phone : applicant.phones.phone) {
          Map<String, Object> phoneMap = new Map<String, Object>();

          phoneMap.put('TELE-NO-TYPE', phone.teleNoType);

          phoneMap.put('TELE-NO', phone.teleNo);

          phoneList.add(phoneMap);
        }

        phones.put('PHONE', phoneList);

        applicantMap.put('PHONES', phones);

        
        // GENDER
        applicantMap.put('GENDER', applicant.gender);
        
        // EMAILS
        
        Map<String, Object> emails = new Map<String, Object>();

        emails.put('EMAIL', applicant.emails.email);

        applicantMap.put('EMAILS', emails);

        
        // ADDRESS-SEGMENT
        
        Map<String, Object> addressSegment = new Map<String, Object>();

        List<Object> addressList = new List<Object>();

        for ( SherlockRequestWrapper.Address address : applicant.addressSegment.address ) {
          Map<String, Object> addressMap = new Map<String, Object>();

          addressMap.put('TYPE', address.type);

          addressMap.put('ADDRESS-1', address.address1);

          addressMap.put('CITY', address.city);

          addressMap.put('STATE', address.state);

          addressMap.put('PIN', address.pin);

          addressList.add(addressMap);
        }

        addressSegment.put('ADDRESS', addressList);

        applicantMap.put('ADDRESS-SEGMENT', addressSegment);

        
        // COMPANY-DETAILS
        
        List<Object> companyList = new List<Object>();

        for ( SherlockRequestWrapper.CompanyDetails company : applicant.companyDetails ) {
          Map<String, Object> companyWrapper = new Map<String, Object>();

          Map<String, Object> companyDetail = new Map<String, Object>();

          companyDetail.put('COMPANY-NAME', company.companyDetail.companyName);

          companyDetail.put('RELATIONSHIP-TYPE',company.companyDetail.relationshipType);

          companyWrapper.put('COMPANY-DETAIL', companyDetail);

          companyList.add(companyWrapper);
        }

        applicantMap.put('COMPANY-DETAILS', companyList);

        applicantList.add(applicantMap);
      }

      applicantSegment.put('APPLICANT', applicantList);

      inquiryMap.put('APPLICANT-SEGMENT', applicantSegment);

      
      // APPLICATION-SEGMENT
      SherlockRequestWrapper.ApplicationSegment application = inquiry.applicationSegment;

      Map<String, Object> applicationMap = new Map<String, Object>();

      applicationMap.put('INQUIRY-UNIQUE-REF-NO',application.inquiryUniqueRefNo);

      applicationMap.put('CREDT-RPT-ID', application.credtRptId);

      applicationMap.put('CREDT-REQ-TYP', application.credtReqTyp);

      applicationMap.put('CREDT-RPT-TRN-ID', application.credtRptTrnId);

      applicationMap.put('CREDT-INQ-PURPS-TYP', application.credtInqPurpsTyp);

      applicationMap.put( 'CREDT-INQ-PURPS-TYP-DESC', application.credtInqPurpsTypDesc );

      applicationMap.put('CREDIT-INQUIRY-STAGE',application.creditInquiryStage);

      applicationMap.put('CREDT-RPT-TRN-DT-TM', application.credtRptTrnDtTm);

      applicationMap.put('MBR-ID', application.mbrId);

      applicationMap.put('KENDRA-ID', application.kendraId);

      applicationMap.put('BRANCH-ID', application.branchId);

      applicationMap.put('LOS-APP-ID', application.losAppId);

      applicationMap.put('LOAN-AMOUNT', application.loanAmount);

      inquiryMap.put('APPLICATION-SEGMENT', applicationMap);

      inquiryList.add(inquiryMap);
    }

    requestFile.put('INQUIRY', inquiryList);

    
    
    // ROOT

    root.put('REQUEST-REQUEST-FILE', requestFile);

    return root;
  }
}