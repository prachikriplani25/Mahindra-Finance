public class NativeEmailHandler {

    // =========================================================
    // CONSTANTS
    // =========================================================
    private static final String EMAIL_REGEX = '^[a-zA-Z0-9._|\\\\%#~`=?&/$^*!}{+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$';

    // =========================================================
    // MAIN EMAIL METHOD
    // =========================================================
    public static void sendDealerEmail(Id recordId, Id documentId, String abmEmail) {
        
        // 1. Fetch the exact Loan Asset using your simplified SOQL
        List<Loan_Asset__c> assets = [
            SELECT Id, 
                   Loan__r.Application_Id__c, 
                   Dealer_Location__r.Name, 
                   Dealer_Location_Code__c, 
                   Dealer_Location__r.Dealer_Point_Email__c 
            FROM Loan_Asset__c 
            WHERE Loan__c = :recordId 
            LIMIT 1
        ];

        if (assets.isEmpty()) {
            return; // No asset found for this Loan
        }
        Loan_Asset__c asset = assets[0];

        // 2. Build the Document Attachment
        Messaging.EmailFileAttachment attachment = buildAttachmentFromDocument(documentId);

        // 3. Build the Email
        Messaging.SingleEmailMessage mail = buildDealerMail(asset, attachment, abmEmail);

        // 4. Send the Email
        if (mail != null && Limits.getEmailInvocations() < Limits.getLimitEmailInvocations()) {
            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
        }
    }

    // =========================================================
    // HELPER METHODS
    // =========================================================
    
    private static Messaging.EmailFileAttachment buildAttachmentFromDocument(Id documentId) {
        if (documentId == null) {
            return null;
        }

        // Defer DML if your document fetch logic makes callouts
        DMSGetDocumentHandler.deferDML();
        
        try {
            // Assuming DMSGetDocumentHandler uses the documentId to fetch the response
            IntegrationUtility.ResponseWrapper response = DMSGetDocumentHandler.getDMSDocument(documentId);
            
            if (response != null && response.statusCode == 200 && String.isNotBlank(response.response)) {
                DocumentViewerController.cls_NGOGetDocumentBDOResponse dmsResponse = 
                    (DocumentViewerController.cls_NGOGetDocumentBDOResponse) JSON.deserialize(
                        response.response, 
                        DocumentViewerController.cls_NGOGetDocumentBDOResponse.class
                    );
                
                if (dmsResponse?.NGOGetDocumentBDOResponse?.docContent != null) {
                    Blob documentContent = EncodingUtil.base64Decode(dmsResponse.NGOGetDocumentBDOResponse.docContent);
                    
                    Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                    attachment.setFileName('Delivery_Order.pdf'); // Update with your actual naming convention
                    attachment.setBody(documentContent);
                    return attachment;
                }
            }
        } catch (Exception e) {
            Log.error('Failed to fetch DO document: ' + e.getMessage(), Log.SeverityType.MEDIUM);
        }
        
        return null;
    }
    
    private static Messaging.SingleEmailMessage buildDealerMail(Loan_Asset__c asset, Messaging.EmailFileAttachment attachment, String abmEmail) {
        
        // Use the explicit email field from your SOQL
        String dealerEmail = asset.Dealer_Location__r?.Dealer_Point_Email__c;
        String dealerName = asset.Dealer_Location__r?.Name;
        String applicationId = asset.Loan__r?.Application_Id__c;

        if (!isValidEmail(dealerEmail)) {
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new String[] { dealerEmail });
        
        // CC the ABM if a valid email is provided
        if (String.isNotBlank(abmEmail) && isValidEmail(abmEmail)) {
            mail.setCcAddresses(new String[] { abmEmail });
        }

        // Format the Email Body
        String bodyText = System.Label.DO_Issue_Notification;
        bodyText = bodyText.replace('[DEALER_NAME]', String.isBlank(dealerName) ? 'Dealer' : dealerName)
                           .replace('[APPLICATION_ID]', String.isBlank(applicationId) ? '' : applicationId);
        
        mail.setPlainTextBody(bodyText);
        mail.setHtmlBody(bodyText.replace('\n', '<br/>'));

        // Format the Subject
        String subj = System.Label.DO_Issue_Notification_Subject;
        subj = subj.replace('[APPLICATION_ID]', String.isBlank(applicationId) ? '' : applicationId);
        mail.setSubject(subj);
        
        // mail.setOrgWideEmailAddressId(Utility.getOrgWideEmailId()); // Uncomment if you are still using an Org-Wide Address
        
        if (attachment != null) {
            mail.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
        }
        return mail;
    }

    private static Boolean isValidEmail(String email) {
        if (String.isBlank(email)) {
            return false;
        }
        Pattern p = Pattern.compile(EMAIL_REGEX);
        return p.matcher(email).matches();
    }
}