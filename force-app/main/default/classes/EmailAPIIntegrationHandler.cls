/**
** @description   Controller for the docChecklistResponseViewer LWC. Parses dynamic JSON responses
**                and serves file and applicant data based on custom metadata configuration.
** Modification Log:
** Test class : EmailAPIIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story           Description
** --------------------------------------------------------------------------------------------
**  Abinash Moharana       11-Aug-2026     MT-17566        Updated from Dealer_Location__r.Name to Dealer_Broker_Name__r.Name for email body.
**
*/
public without sharing class EmailAPIIntegrationHandler extends IntegrationHandler {
    public Boolean bypassAttachment = Boolean.valueOf(App_Constants__mdt.getInstance('Email_API_bypassAttachment').Value__c);
    private Loan_Asset__c dealerRec;
    public Id recordId;
    public Id docRecId;
    public String base64String = ''; 
    public String docName = App_Constants__mdt.getInstance('Email_API_dealerLoanApprovalLetter').Value__c + '.pdf';
    private static final String EMAIL_REGEX = '^[a-zA-Z0-9._|\\\\%#~`=?&/$^*!}{+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$';

    /**
     * @description Initializes the handler with the target record and optional document ID.
     */
    public EmailAPIIntegrationHandler() {}
    /**
     * @description Initializes the handler with the target record and optional document ID.
     * @param recordId Id of the base record (e.g., Loan).
     * @param docRecId Id of the document to attach (optional).
     */
    public EmailAPIIntegrationHandler(Id recordId, String base64String) {
        this.recordId = recordId;
        this.base64String = base64String;
    }

    /**
     * @description Processes the input records and returns the generated JSON request payload.
     * @param recordList List containing the Loan_Asset__c and Integration_Master__c records.
     * @return List containing the generated JSON string.
     */
    public List<Object> generateRequest(List<Object> recordList) {        
        if (recordList.isEmpty()) {
            return null;
        }
        for (Object objParam : recordList) {
            if (objParam instanceof Loan_Asset__c ) { 
                dealerRec = (Loan_Asset__c ) objParam;
            }
        }
        
        
        return new List<String>{dataGenerator()};
    }

    /**
     * @description Prepares the integration data, validates DMS attachments, 
     * and enqueues the asynchronous email callout job.
     * @return null (Standard return for this integration framework method).
     */
    public IntegrationUtility.ResponseWrapper sendEmailRequest() {
        if (!bypassAttachment && String.isBlank(this.base64String)) {
            throw new GenericException('Failed to retrieve document content from DMS API. Aborting email send.',true);
        }
        Loan_Asset__c baseRecord = getLoanAsset();
        
        if (baseRecord != null) {
            List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster('EMAIL_API'); 
            if (!masterList.isEmpty()) {
                Integration_Master__c masterRecord = masterList[0];
                Uuid uuId = new Uuid();
                Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(
                    Reference_ID__c = uuId.getValue(),
                    Is_Latest__c = true,
                    Loan__c = this.recordId
                );
                String requestJson = (String)generateRequest(new List<Object>{ masterRecord, baseRecord }).get(0);
                System.enqueueJob(new SendEmailQueueable(masterRecord, integrationChecklist, requestJson));
            }
        }
        
        return null; 
    }

    /**
     * @description Wrapper class to parse the JSON response from the Email API.
     */
    public class EmailAPIResponseWrapper {
        public String requestStatus;
        public String statusCode;
        public String statusDesc;
        public String ackId;
        public String messageId;
        public String custRef;
    }

    /**
     * @description Parses the API response file and updates the Integration Checklist status.
     * @param checklistRecords List of Integration_Checklist__c records tracking the callout.
     * @param responseFiles List of ContentVersion records containing the raw JSON response.
     */
    public override void callbackService(List<Integration_Checklist__c> checklistRecords, List<ContentVersion> responseFiles) {
        if (checklistRecords == null || checklistRecords.isEmpty() || responseFiles == null || responseFiles.isEmpty()) {
            return;
        }
        try {
            String responseJSON = responseFiles[0].VersionData.toString();
            EmailAPIResponseWrapper responseObj = (EmailAPIResponseWrapper) JSON.deserialize(
                responseJSON, EmailAPIResponseWrapper.class
            );
            Integration_Checklist__c checklistToUpdate = checklistRecords[0];
            if (responseObj.statusCode == '200' && responseObj.requestStatus == 'success') {
                checklistToUpdate.Status__c = 'Completed'; 
            } else {
                checklistToUpdate.Status__c = 'Failed'; 
            }
            update checklistToUpdate;
        } catch (Exception e) {
            Log.error('Failed to parse Email API Response: ' + e.getMessage(), Log.SeverityType.MEDIUM);
        }
    }

    /**
     * @description Builds the JSON payload for the Email API request.
     * @param dealerRec
     * @return Formatted JSON string representing the request body.
     */
    private String dataGenerator() {
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();      
        jsonObj.writeStringField('version', App_Constants__mdt.getInstance('Email_API_version').Value__c);
        jsonObj.writeFieldName('message');
        jsonObj.writeStartObject();

        String custRef = String.isNotBlank(dealerRec?.Loan__r?.Application_Id__c) ? dealerRec.Loan__r.Application_Id__c : '';
        jsonObj.writeStringField('custRef', custRef);
        
        List<String> recipientEmails = parseAndValidateEmails(dealerRec?.Dealer_Location__r?.Dealer_Point_Email__c);
        // Extract Dealer Name and pass it to the builder
        String dealerCode = String.isNotBlank(dealerRec?.Dealer_Broker_Name__r?.Dealer_Code__c) ? dealerRec.Dealer_Broker_Name__r.Dealer_Code__c : '';
        String dealerName = String.isNotBlank(dealerRec?.Dealer_Broker_Name__r?.Name) ? dealerRec.Dealer_Broker_Name__r.Name : '';
        String finalDealerName = dealerName + ' ' + dealerCode;
        String finalHtmlBody = buildHtmlBody(custRef, finalDealerName);
        jsonObj.writeStringField('html', finalHtmlBody);
        jsonObj.writeStringField('text', '');
        jsonObj.writeStringField('subject', App_Constants__mdt.getInstance('Email_API_subject').Value__c + ' - ' + custRef);
        jsonObj.writeStringField('fromEmail', App_Constants__mdt.getInstance('Email_API_fromEmail').Value__c);
        jsonObj.writeStringField('fromName', App_Constants__mdt.getInstance('Email_API_fromName').Value__c);
        jsonObj.writeStringField('replyTo', App_Constants__mdt.getInstance('Email_API_replyTo').Value__c);

        jsonObj.writeFieldName('recipients');
        jsonObj.writeStartArray();
        for (String emailAddress : recipientEmails) {
            jsonObj.writeString(emailAddress);
        }
        jsonObj.writeEndArray(); 
        if (String.isNotBlank(this.base64String)) {
            jsonObj.writeFieldName('attachments');
            jsonObj.writeStartArray();
                jsonObj.writeStartObject();
                jsonObj.writeStringField('name', this.docName);
                jsonObj.writeStringField('attachmentData', this.base64String);
                jsonObj.writeEndObject();
            jsonObj.writeEndArray(); 
        }

        jsonObj.writeEndObject(); 
        jsonObj.writeEndObject(); 

        return jsonObj.getAsString();
    }

    /**
     * @description Retrieves the document from the DMS API and extracts its base64 content and extension.
     * @param docRecId The external ID of the document to fetch from DMS.
     * @return Base64 encoded string of the document content, or empty string if failed.
     */
    public static String getBase64forAttachment(Id docRecId) {
        if (docRecId == null) {
            return '';
        }
        IntegrationUtility.ResponseWrapper response = DMSGetDocumentHandler.getDMSDocument(docRecId);
        if (response != null && response.statusCode == 200 && String.isNotBlank(response.response)) {
            DocumentViewerController.cls_NGOGetDocumentBDOResponse dmsResponse = 
                (DocumentViewerController.cls_NGOGetDocumentBDOResponse) JSON.deserialize(
                    response.response, DocumentViewerController.cls_NGOGetDocumentBDOResponse.class
                );
            if (dmsResponse?.NGOGetDocumentBDOResponse?.docContent != null) {
                return dmsResponse.NGOGetDocumentBDOResponse.docContent;
            }
        }
        return '';
    }

    /**
     * @description Orchestrates the creation and sending of a native Salesforce email to the dealer. 
     *              Fetches the required Loan Asset, retrieves DMS attachments, constructs the email, 
     *              and sends it if Salesforce email limits permit.
     */
    public void sendNativeDealerEmail() {
        if (!bypassAttachment && String.isBlank(this.base64String)) {
            throw new GenericException('Failed to retrieve document content from DMS API. Aborting email send.',true);
        }
        Loan_Asset__c asset = getLoanAsset();
        if (asset != null) {
            Messaging.EmailFileAttachment attachment = buildAttachmentFromDocument();
            Messaging.SingleEmailMessage mail = buildDealerMail(asset, attachment);
            if (mail != null && Limits.getEmailInvocations() < Limits.getLimitEmailInvocations()) {
                Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
            }
        }

    }

    /**
     * @description Fetches a document's base64 data from the DMS API, decodes it into a Blob, 
     *              and constructs a Salesforce native email file attachment.
     * @return Messaging.EmailFileAttachment object containing the file data, or null if the fetch fails or ID is null.
     */
    private Messaging.EmailFileAttachment buildAttachmentFromDocument() {
        try {
            Blob documentContent = EncodingUtil.base64Decode(this.base64String);
            Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
            String fileName = String.isNotBlank(this.docName) ? this.docName : 'Attachment.pdf';
            attachment.setFileName(fileName);
            attachment.setBody(documentContent);
            return attachment;
        } catch (Exception e) {
            Log.error('Decode Error: ' + e.getMessage(), Log.SeverityType.MEDIUM);
        }
        return null;
    }
    
    /** Added for MT-16723 //Starts
     * @description Retrieves the Id of the "Mahindra Finance" Organization-Wide Email Address record
     */
    public static final String DEALER_EMAIL_OWA_DISPLAY_NAME = 'Mahindra Finance';
    private static Id getNativeFromOrgWideEmailAddressId() {
    List<OrgWideEmailAddress> owaList = [
        SELECT Id FROM OrgWideEmailAddress WHERE DisplayName = :DEALER_EMAIL_OWA_DISPLAY_NAME LIMIT 1
    ];
    if (owaList.isEmpty()) {
        Log.error('No Organization-Wide Email Address found with Display Name "' + DEALER_EMAIL_OWA_DISPLAY_NAME + '"; native dealer email will use the default sender.', Log.SeverityType.MEDIUM);
        return null;
    }
    return owaList[0].Id;
    }
    // End MT-16723

    /**
     * @description Constructs the native Salesforce SingleEmailMessage object. Sets the recipients, 
     *              subject, HTML/plain text bodies, and appends the optional document attachment.
     * @param asset The Loan_Asset__c record containing recipient email addresses and application details.
     * @param attachment The prepared EmailFileAttachment to include in the email (optional).
     * @return Messaging.SingleEmailMessage ready to be sent, or null if no valid 'To' addresses are found.
     */
    private static Messaging.SingleEmailMessage buildDealerMail(Loan_Asset__c asset, Messaging.EmailFileAttachment attachment) {
        String applicationId = asset.Loan__r?.Application_Id__c;
        String abmEmailId = asset.Loan__r?.ABM_E_mail__c;
        List<String> toAddresses = parseAndValidateEmails(asset.Dealer_Location__r?.Dealer_Point_Email__c);
        if (toAddresses.isEmpty()) {
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(toAddresses);
        if (String.isNotBlank(abmEmailId) && isValidEmail(abmEmailId)) {
            mail.setCcAddresses(new String[] { abmEmailId });
        }
        String subj = App_Constants__mdt.getInstance('Email_API_subject').Value__c + ' - ' + applicationId;
        mail.setSubject(subj);
        //start MT-16723
         Id nativeFromOwaId = getNativeFromOrgWideEmailAddressId();
        if (nativeFromOwaId != null) {
            mail.setOrgWideEmailAddressId(nativeFromOwaId);
        }
        //End MT-16723
        // Extract Dealer Name & Code from the Loan Asset relationship
        String dealerCode = String.isNotBlank(asset.Dealer_Broker_Name__r?.Dealer_Code__c) ? asset.Dealer_Broker_Name__r.Dealer_Code__c : '';
        String dealerName = String.isNotBlank(asset.Dealer_Broker_Name__r?.Name) ? asset.Dealer_Broker_Name__r.Name : '';
        String finalDealerName = dealerName + ' ' + dealerCode;
        String finalHtmlBody = buildHtmlBody(applicationId, finalDealerName);
        mail.setHtmlBody(finalHtmlBody);
        if (String.isNotBlank(finalHtmlBody)) {
            mail.setPlainTextBody(finalHtmlBody.stripHtmlTags());
        }

        if (attachment != null) {
            mail.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
        }
        return mail;
    }

    /**
     * @description Validates an individual email address format using a regular expression.
     * @param email The email address string to validate.
     * @return Boolean true if the email format is valid, false otherwise.
     */
    private static Boolean isValidEmail(String email) {
        if (String.isBlank(email)) {
            return false;
        }
        Pattern p = Pattern.compile(EMAIL_REGEX);
        return p.matcher(email).matches();
    }

    /**
     * @description Master routing method that checks daily Salesforce email limits.
     * If capacity exists, it sends via standard Salesforce native email. 
     * If the daily limit is breached or metadata is missing, it falls back to the external Email API.
     * @return IntegrationUtility.ResponseWrapper 
     */
    public IntegrationUtility.ResponseWrapper processEmailNotification() {
        if (!bypassAttachment && String.isBlank(this.base64String)) {
            Log.error('Aborting Email Notification: Missing Base64 attachment data.', Log.SeverityType.MEDIUM);
            return null;
        }
        System.OrgLimit dailyEmail = OrgLimits.getMap().get('SingleEmail');
        String limitStr = App_Constants__mdt.getInstance('Email_API_StdLimit').Value__c;
        Integer customDailyLimit = String.isNotBlank(limitStr) 
            ? Integer.valueOf(limitStr) 
            : dailyEmail.getLimit();        
        
        if (dailyEmail != null && 
                dailyEmail.getValue() < customDailyLimit && dailyEmail.getValue() < dailyEmail.getLimit() 
                    && Limits.getEmailInvocations() < Limits.getLimitEmailInvocations()) {
                                    
            this.sendNativeDealerEmail();
            return null;
        }
        return this.sendEmailRequest();
    }

    /**
     * @description Parses a delimited string of email addresses, removes whitespace, 
     *              validates their format, and returns a list of valid emails.
     * @param emailString A comma or semicolon-delimited string of email addresses.
     * @return List<String> containing valid, cleaned email addresses. Returns an empty list if none are valid.
     */
    private static List<String> parseAndValidateEmails(String emailString) {
        List<String> validEmails = new List<String>();
        if (String.isNotBlank(emailString)) {
            List<String> splitEmails = emailString.split('[,;]+');
            for (String email : splitEmails) {
                String cleanEmail = email.deleteWhitespace();
                if (String.isNotBlank(cleanEmail) && isValidEmail(cleanEmail)) {
                    validEmails.add(cleanEmail);
                }
            }
        }
        return validEmails;
    }

    /**
     * @description Retrieves the email HTML template from Custom Metadata, strips line breaks, 
     *              and merges the provided Application Id into the {custRef} placeholder.
     * @param applicationId The Application Id to be injected into the HTML template.
     * @return String representing the final processed HTML body.
     */
    private static String buildHtmlBody(String applicationId, String dealerName) {
        List<App_Constants__mdt> metadataList = getLongValueMetadata();
        String htmlTemplate = metadataList.isEmpty() ? '' : metadataList[0].Value_Long__c;
        String finalHtmlBody = '';
        if (String.isNotBlank(htmlTemplate)) {
            htmlTemplate = htmlTemplate.replaceAll('\\r\\n', '').replaceAll('\\n', '').replaceAll('\\r', '');
            finalHtmlBody = htmlTemplate.replace('{custRef}', String.isBlank(applicationId) ? '' : applicationId);
            finalHtmlBody = finalHtmlBody.replace('{dealerName}', String.isNotBlank(dealerName) ? dealerName : 'Dealer');
        }
        return finalHtmlBody;
    }

    /**
     * @description Queries the Loan_Asset__c record associated with the initialized recordId, 
     *              retrieving necessary relationship fields for email routing and payload generation.
     * @return Loan_Asset__c record if found, otherwise null.
     */
    private Loan_Asset__c getLoanAsset() {
        List<Loan_Asset__c> assets = [SELECT Id, Loan__r.Application_Id__c, Loan__r.ABM_E_mail__c,
                        Dealer_Location__r.Name, Dealer_Location_Code__c,Dealer_Location__r.Dealer_Point_Email__c,
                        Dealer_Broker_Name__r.Name,Dealer_Broker_Name__r.Dealer_Code__c, Dealer_Broker_Name__r.Primary_Email_ID__c
                FROM Loan_Asset__c WHERE Loan__c = :this.recordId LIMIT 1];
        return assets.isEmpty() ? null : assets[0];
    }

    /**
     * @description Retrieves the HTML template value from the App_Constants__mdt 
     *              Custom Metadata type for the Email API.
     * @return List<App_Constants__mdt> containing the metadata record, or an empty list if not found.
     */
    private static List<App_Constants__mdt> getLongValueMetadata() {
        List<App_Constants__mdt> appMdt = [SELECT Value_Long__c FROM App_Constants__mdt WHERE DeveloperName = 'Email_API_htmlBody' LIMIT 1];
        return appMdt;
    }
}