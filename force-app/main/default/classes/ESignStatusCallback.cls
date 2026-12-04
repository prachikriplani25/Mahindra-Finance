/**
** @author      Snehil Jaiswal  
** @date         29/07/2024
** @description  :  This class is used as callback service for Esign status integration
** Test class : ESignStatusCallbackTest
***/
public inherited sharing class ESignStatusCallback implements IIntegrationCallback {
    /**
     * @description : execute method
     * @param request 
     * @param response 
     * @param callbackChecklist 
     * @return
    **/
    // Exception is not thrown as this is callback and the end system will not listen this.
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response,
                                         Integration_Checklist__c callbackChecklist){
    
        String requestBody = request.requestBody.toString();
        Integration_Checklist__c integChecklistRec;
        ESignJsonParser esignResponse = ESignJsonParser.parse(requestBody);
           system.debug(esignResponse);                                     
        // if Signer_info is present                                       
        if(esignResponse.document_id != null && esignResponse.signer_info != null && esignResponse.status == GlobalConstants.SUCCESS ){
            
            response.headers.put('Content-Type', 'application/json');
            response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data('Succesfully processed eSign Status Request with document')).toString());
            response.statusCode = 200;
             // Query integration checklist with matching document and docket id
             List<Integration_Checklist__c> intCheckList = [SELECT id, Loan__c, Applicant__c, Docket_Id__c, Document_Id__c,Document_Checklist__c
                                                            FROM Integration_Checklist__c
                                                            WHERE Document_Id__c =: esignResponse.document_id   
                                                            AND	 Docket_Id__c =: esignResponse.docket_id 
                                                                     WITH SYSTEM_MODE 
                                                            limit 1];
            if(!intCheckList.isEmpty()){
                integChecklistRec = intCheckList[0];
            }
            ESignJsonParser.Signer_info signerInfoRec = esignResponse.signer_info;
            String signerId = esignResponse.document_id +'-'+signerInfoRec.signer_reference_id;
            //Get signer status record to update 
            List<Signer_Status__c> signerstatus = [Select Id,Signer_Id__c,eSign_Status__c, Signed_At__c, Document_Checklist__c From Signer_Status__c Where Signer_Id__c =: signerId WITH SYSTEM_MODE];
            if(!signerstatus.isEmpty()){
                signerstatus[0].Signed_At__c = Datetime.now();
                signerstatus[0].eSign_Status__c = GlobalConstants.COMPLETED;
                if( Schema.sObjectType.Signer_Status__c.isUpdateable()){
                    update as system signerstatus[0];
                }
            }
            /*else{throw new GenericException('ER0011', true);
            }*/
        }
        else{throw new GenericException('ER0009', true);
        }                                        
        return integChecklistRec;     
    }
}