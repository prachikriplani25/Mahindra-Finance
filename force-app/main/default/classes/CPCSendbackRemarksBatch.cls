/**
** @author        Sachin Badgujar
** @date          12/12/2023
** @description   This class is used to store CPC Sendback remarks from all objects related to Loan Application
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sachin Badgujar      12/12/2023     UDBTEY-5536      Initial Version
**
*/
public without sharing class CPCSendbackRemarksBatch  implements Schedulable,Database.Batchable<sObject>{
    
    /**
* @description start method
* @param bc batchablecontext
* @return query locator
*/
    public Database.QueryLocator start(Database.BatchableContext bc) {
        //Query for Loan Application for Are_Sendback_Remarks_Staged__c checkbox false
        String query = 'SELECT Id, Are_Sendback_Remarks_Staged__c FROM Opportunity WHERE Are_Sendback_Remarks_Staged__c = false AND StageName = \'' + GlobalConstants.DO_ISSUANCE + '\' WITH SYSTEM_MODE';
        return Database.getQueryLocator(query); 
    }
    
    /**
* @description execute method
* @param bc batchablecontext
* @param scope list of sobject
*/
    public void execute(Database.BatchableContext bc, List<Opportunity> scope) {
        
        try{
            
            //Map to identify applicant recordtype
            Schema.DescribeSObjectResult recordTypes = Applicant__c.SObjectType.getDescribe();
            Map<String,Id> applicantRecordTypes = new Map<String,Id>();
            
            for(Schema.RecordTypeInfo recordType : recordTypes.getRecordTypeInfos()){
                applicantRecordTypes.put(recordType.getName(),recordType.getRecordTypeId());
            }
            
            // Query Deviations_Conditions__c records related to the current batch of Loan Applications
            List<Deviations_Conditions__c> deviationRecords = [SELECT Id,	Deviation_Id__c, Loan__c, Sanctioned_Conditions_Detail_CPCRemarks__c FROM Deviations_Conditions__c WHERE Loan__c IN :scope WITH SYSTEM_MODE];
            Map<Id, String> deviationMap = new Map<Id, String>();
            // Initialize a variable to store aggregated values
            String sanCondDetCPCRemarks = '';
            for (Deviations_Conditions__c deviation : deviationRecords) {
                if(deviation.Sanctioned_Conditions_Detail_CPCRemarks__c != null ){
                    // Concatenate the values
                    sanCondDetCPCRemarks += deviation.Deviation_Id__c + ':' + deviation.Sanctioned_Conditions_Detail_CPCRemarks__c + '|';
                    deviationMap.put(deviation.Loan__c, sanCondDetCPCRemarks);}
            }
            
            // Query Loan_Asset__c records related to the current batch of Loan Applications
            List<Loan_Asset__c> loanAssetRecords = [SELECT Id, Loan__c,Loan_Asset_Id__c	, LoanAsset_Details_CPCRemarks__c  FROM Loan_Asset__c WHERE Loan__c IN :scope WITH SYSTEM_MODE];
            Map<Id, String> loanAssetMap = new Map<Id, String>();
            // Initialize a variable to store aggregated values
            String loanAssetDetailsCPCRemarks = '';
            for (Loan_Asset__c loanAsset : loanAssetRecords) {
                if(loanAsset.LoanAsset_Details_CPCRemarks__c != null ){
                    // Concatenate the values
                    loanAssetDetailsCPCRemarks += loanAsset.Loan_Asset_Id__c + ':' + loanAsset.LoanAsset_Details_CPCRemarks__c + '|';
                    loanAssetMap.put(loanAsset.Loan__c, loanAssetDetailsCPCRemarks);}
            }
            
            // Query Add_On_Product__c records related to the current batch of Loan Applications
            List<Add_On_Product__c> addOnProdRecords = [SELECT Id,	Product_Id__c, Loan__c, AddOn_Product_Details_CPCRemarks__c  FROM Add_On_Product__c WHERE Loan__c IN :scope AND Is_Active__c =true WITH SYSTEM_MODE];
            Map<Id, String> addOnProdMap = new Map<Id, String>();
            // Initialize a variable to store aggregated values
            String addOnProductDetailsCPCRemarks = '';
            for (Add_On_Product__c addOnProd : addOnProdRecords) {
                if(addOnProd.AddOn_Product_Details_CPCRemarks__c != null ){
                    // Concatenate the values
                    addOnProductDetailsCPCRemarks += addOnProd.Product_Id__c + ':' + addOnProd.AddOn_Product_Details_CPCRemarks__c + '|';
                    addOnProdMap.put(addOnProd.Loan__c, addOnProductDetailsCPCRemarks);}
            }
            
            // Query Applicant__c records related to the current batch of Loan Applications
            List<Applicant__c> appRecords = [SELECT Id,Applicant_Id__c, Loan__c, Address_Details_CPCRemarks__c, Basic_Customer_Profile_CPCRemarks__c, 
                                             KYC_Details_CPCRemarks__c, Personal_Details_CPCRemarks__c,
                                             PrioritySector_Landing_Detail_CPCRemarks__c, Documents_CPCRemarks__c FROM Applicant__c 
                                             WHERE RecordTypeId =: applicantRecordTypes.get(GlobalConstants.APPLICANT) AND Loan__c IN :scope
                                             WITH SYSTEM_MODE];
            Map<Id, String> appRecAddDetMap = new Map<Id, String>();
            Map<Id, String> appRecBasCusMap = new Map<Id, String>();
            Map<Id, String> appRecKycDetMap = new Map<Id, String>();
            Map<Id, String> appRecPerDetMap = new Map<Id, String>();
            Map<Id, String> appRecPriSecMap = new Map<Id, String>();
            Map<Id, String> appRecAppDocMap = new Map<Id, String>();
            
            // Initialize a variable to store aggregated values
            String addressDetailsCPCRemarks = '';
            String basicCustomerProfileCPCRemarks = '';
            String kYCDetailsCPCRemarks = '';
            String personalDetailsCPCRemarks = '';
            String prioritySectorLandingDetailCPCRemarks = '';
            String appDocumentsCPCRemarks  = '';
            for (Applicant__c appRec : appRecords) {
                // Concatenate the values
                if(appRec.Address_Details_CPCRemarks__c != null ){
                    addressDetailsCPCRemarks += appRec.Applicant_Id__c + ':' + appRec.Address_Details_CPCRemarks__c + '|';}
                if(appRec.Basic_Customer_Profile_CPCRemarks__c != null ){
                    basicCustomerProfileCPCRemarks += appRec.Applicant_Id__c + ':' + appRec.Basic_Customer_Profile_CPCRemarks__c + '|';}
                if(appRec.KYC_Details_CPCRemarks__c != null ){
                    kYCDetailsCPCRemarks += appRec.Applicant_Id__c + ':' + appRec.KYC_Details_CPCRemarks__c + '|';}
                if(appRec.Personal_Details_CPCRemarks__c != null ){
                    personalDetailsCPCRemarks += appRec.Applicant_Id__c + ':' + appRec.Personal_Details_CPCRemarks__c + '|';}
                if(appRec.PrioritySector_Landing_Detail_CPCRemarks__c != null ){
                    prioritySectorLandingDetailCPCRemarks += appRec.Applicant_Id__c + ':' + appRec.PrioritySector_Landing_Detail_CPCRemarks__c + '|';}
                if(appRec.Documents_CPCRemarks__c != null ){
                    appDocumentsCPCRemarks += appRec.Applicant_Id__c + ':' + appRec.Documents_CPCRemarks__c + '|';}
                
                appRecAddDetMap.put(appRec.Loan__c, addressDetailsCPCRemarks);
                appRecBasCusMap.put(appRec.Loan__c, basicCustomerProfileCPCRemarks);
                appRecKycDetMap.put(appRec.Loan__c, kYCDetailsCPCRemarks);
                appRecPerDetMap.put(appRec.Loan__c, personalDetailsCPCRemarks);
                appRecPriSecMap.put(appRec.Loan__c, prioritySectorLandingDetailCPCRemarks);
                appRecAppDocMap.put(appRec.Loan__c, appDocumentsCPCRemarks);
            }    
            
            // Query Co-Applicant records related to the current batch of Loan Applications
            List<Applicant__c> coAppRecords = [SELECT Id,Applicant_Id__c, Loan__c, Address_Details_CPCRemarks__c, Basic_Customer_Profile_CPCRemarks__c, 
                                               KYC_Details_CPCRemarks__c, Personal_Details_CPCRemarks__c,
                                               PrioritySector_Landing_Detail_CPCRemarks__c, Documents_CPCRemarks__c FROM Applicant__c 
                                               WHERE RecordTypeId =: applicantRecordTypes.get(GlobalConstants.CO_APPLICANT) AND Loan__c IN :scope
                                               WITH SYSTEM_MODE];
            Map<Id, String> coappRecAddDetMap = new Map<Id, String>();
            Map<Id, String> coappRecBasCusMap = new Map<Id, String>();
            Map<Id, String> coappRecKycDetMap = new Map<Id, String>();
            Map<Id, String> coappRecPerDetMap = new Map<Id, String>();
            Map<Id, String> coappRecPriSecMap = new Map<Id, String>();
            Map<Id, String> coappRecAppDocMap = new Map<Id, String>();
            
            // Initialize a variable to store aggregated values
            String coaddressDetailsCPCRemarks = '';
            String cobasicCustomerProfileCPCRemarks = '';
            String cokYCDetailsCPCRemarks = '';
            String copersonalDetailsCPCRemarks = '';
            String coprioritySectorLandingDetailCPCRemarks = '';
            String coappDocumentsCPCRemarks  = '';
            for (Applicant__c coappRec : coAppRecords) {
                // Concatenate the values
                if(coappRec.Address_Details_CPCRemarks__c != null ){
                    coaddressDetailsCPCRemarks += coappRec.Applicant_Id__c + ':' + coappRec.Address_Details_CPCRemarks__c + '|';}
                if(coappRec.Basic_Customer_Profile_CPCRemarks__c != null ){
                    cobasicCustomerProfileCPCRemarks += coappRec.Applicant_Id__c + ':' + coappRec.Basic_Customer_Profile_CPCRemarks__c + '|';}
                if(coappRec.KYC_Details_CPCRemarks__c != null ){
                    cokYCDetailsCPCRemarks += coappRec.Applicant_Id__c + ':' + coappRec.KYC_Details_CPCRemarks__c + '|';}
                if(coappRec.Personal_Details_CPCRemarks__c != null ){
                    copersonalDetailsCPCRemarks += coappRec.Applicant_Id__c + ':' + coappRec.Personal_Details_CPCRemarks__c + '|';}
                if(coappRec.PrioritySector_Landing_Detail_CPCRemarks__c != null ){
                    coprioritySectorLandingDetailCPCRemarks += coappRec.Applicant_Id__c + ':' + coappRec.PrioritySector_Landing_Detail_CPCRemarks__c + '|';}
                if(coappRec.Documents_CPCRemarks__c != null ){
                    coappDocumentsCPCRemarks += coappRec.Applicant_Id__c + ':' + coappRec.Documents_CPCRemarks__c + '|';}
                
                coappRecAddDetMap.put(coappRec.Loan__c, coaddressDetailsCPCRemarks);
                coappRecBasCusMap.put(coappRec.Loan__c, cobasicCustomerProfileCPCRemarks);
                coappRecKycDetMap.put(coappRec.Loan__c, cokYCDetailsCPCRemarks);
                coappRecPerDetMap.put(coappRec.Loan__c, copersonalDetailsCPCRemarks);
                coappRecPriSecMap.put(coappRec.Loan__c, coprioritySectorLandingDetailCPCRemarks);
                coappRecAppDocMap.put(coappRec.Loan__c, coappDocumentsCPCRemarks);
            } 
            
            
            // Query Guarantor records related to the current batch of Loan Applications
            List<Applicant__c> gaAppRecords = [SELECT Id,Applicant_Id__c, Loan__c, Address_Details_CPCRemarks__c, Basic_Customer_Profile_CPCRemarks__c, 
                                               KYC_Details_CPCRemarks__c, Personal_Details_CPCRemarks__c,
                                               PrioritySector_Landing_Detail_CPCRemarks__c, Documents_CPCRemarks__c FROM Applicant__c 
                                               WHERE RecordTypeId =: applicantRecordTypes.get(GlobalConstants.GUARANTOR) AND Loan__c IN :scope
                                               WITH SYSTEM_MODE];
            Map<Id, String> gaappRecAddDetMap = new Map<Id, String>();
            Map<Id, String> gaappRecBasCusMap = new Map<Id, String>();
            Map<Id, String> gaappRecKycDetMap = new Map<Id, String>();
            Map<Id, String> gaappRecPerDetMap = new Map<Id, String>();
            Map<Id, String> gaappRecPriSecMap = new Map<Id, String>();
            Map<Id, String> gaappRecAppDocMap = new Map<Id, String>();
            
            // Initialize a variable to store aggregated values
            String gaaddressDetailsCPCRemarks = '';
            String gabasicCustomerProfileCPCRemarks = '';
            String gakYCDetailsCPCRemarks = '';
            String gapersonalDetailsCPCRemarks = '';
            String gaprioritySectorLandingDetailCPCRemarks = '';
            String gaappDocumentsCPCRemarks  = '';
            for (Applicant__c gaappRec : gaAppRecords) {
                // Concatenate the values
                if(gaappRec.Address_Details_CPCRemarks__c != null ){
                    gaaddressDetailsCPCRemarks += gaappRec.Applicant_Id__c + ':' + gaappRec.Address_Details_CPCRemarks__c + '|';}
                if(gaappRec.Basic_Customer_Profile_CPCRemarks__c != null ){
                    gabasicCustomerProfileCPCRemarks += gaappRec.Applicant_Id__c + ':' + gaappRec.Basic_Customer_Profile_CPCRemarks__c + '|';}
                if(gaappRec.KYC_Details_CPCRemarks__c != null ){
                    gakYCDetailsCPCRemarks += gaappRec.Applicant_Id__c + ':' + gaappRec.KYC_Details_CPCRemarks__c + '|';}
                if(gaappRec.Personal_Details_CPCRemarks__c != null ){
                    gapersonalDetailsCPCRemarks += gaappRec.Applicant_Id__c + ':' + gaappRec.Personal_Details_CPCRemarks__c + '|';}
                if(gaappRec.PrioritySector_Landing_Detail_CPCRemarks__c != null ){
                    gaprioritySectorLandingDetailCPCRemarks += gaappRec.Applicant_Id__c + ':' + gaappRec.PrioritySector_Landing_Detail_CPCRemarks__c + '|';}
                if(gaappRec.Documents_CPCRemarks__c != null ){
                    gaappDocumentsCPCRemarks += gaappRec.Applicant_Id__c + ':' + gaappRec.Documents_CPCRemarks__c + '|';}
                
                gaappRecAddDetMap.put(gaappRec.Loan__c, gaaddressDetailsCPCRemarks);
                gaappRecBasCusMap.put(gaappRec.Loan__c, gabasicCustomerProfileCPCRemarks);
                gaappRecKycDetMap.put(gaappRec.Loan__c, gakYCDetailsCPCRemarks);
                gaappRecPerDetMap.put(gaappRec.Loan__c, gapersonalDetailsCPCRemarks);
                gaappRecPriSecMap.put(gaappRec.Loan__c, gaprioritySectorLandingDetailCPCRemarks);
                gaappRecAppDocMap.put(gaappRec.Loan__c, gaappDocumentsCPCRemarks);
            } 
            // Query Loan Application records related to the current batch of Loan Applications
            List<Opportunity> oppRecords = [SELECT Id, Application_Id__c,Documents_CPCRemarks__c,
                                            Cash_Flow_Details_CPCRemarks__c, Margin_Amount_Details_CPCRemarks__c FROM Opportunity WHERE Id IN :scope
                                            WITH SYSTEM_MODE];
            Map<Id, String> oppRecMarAmoMap = new Map<Id, String>();
            Map<Id, String> oppRecCasFloMap = new Map<Id, String>();
            Map<Id, String> oppRecLoaDocMap = new Map<Id, String>();
            // Initialize a variable to store aggregated values
            String marginAmountDetailsCPCRemarks = '';
            String cashFlowDetailsCPCRemarks = '';
            String loanAppDocumentsCPCRemarks  = '';
            for (Opportunity oppRec : oppRecords) {
                // Concatenate the values
                if(oppRec.Margin_Amount_Details_CPCRemarks__c != null ){
                    marginAmountDetailsCPCRemarks += oppRec.Application_Id__c + ':' + oppRec.Margin_Amount_Details_CPCRemarks__c + '|';}
                if(oppRec.Cash_Flow_Details_CPCRemarks__c != null ){
                    cashFlowDetailsCPCRemarks += oppRec.Application_Id__c + ':' + oppRec.Cash_Flow_Details_CPCRemarks__c + '|';}
                if(oppRec.Documents_CPCRemarks__c != null ){
                    loanAppDocumentsCPCRemarks += oppRec.Application_Id__c + ':' + oppRec.Documents_CPCRemarks__c + '|';}
                
                oppRecMarAmoMap.put(oppRec.Id, marginAmountDetailsCPCRemarks);
                oppRecCasFloMap.put(oppRec.Id, cashFlowDetailsCPCRemarks);
                oppRecLoaDocMap.put(oppRec.Id, loanAppDocumentsCPCRemarks);
            }      
            
            // Query Viability_Template__c records related to the current batch of Loan Applications
            List<Viability_Template__c> viaTempRecords = [SELECT Id,Applicant__r.Applicant_Id__c,Viability_Template_Id__c, Employment_Income_Details_CPCRemarks__c, Applicant__c,Applicant__r.loan__c FROM Viability_Template__c where Applicant__r.loan__c IN :scope WITH SYSTEM_MODE];
            Map<Id, String> empIncMap = new Map<Id, String>();
            // Initialize a variable to store aggregated values
            String employmentIncomeDetailsCPCRemarks = '';
            for (Viability_Template__c viaTemp : viaTempRecords) {
                // Concatenate the values
                if(viaTemp.Employment_Income_Details_CPCRemarks__c != null ){
                    employmentIncomeDetailsCPCRemarks += viaTemp.Applicant__r.Applicant_Id__c + ':' + viaTemp.Employment_Income_Details_CPCRemarks__c + '|';
                    empIncMap.put(viaTemp.Applicant__r.loan__c, employmentIncomeDetailsCPCRemarks);}
            }
            
            // Query Banking_Detail__c records related to the current batch of Loan Applications
            List<Banking_Detail__c> banDetRecords = [SELECT Id,Applicant__r.Applicant_Id__c,IFSC_Code__c,Banking_Detail_Id__c, Banking_Details_CPCRemarks__c,Applicant__r.loan__c, Applicant__c FROM Banking_Detail__c where Applicant__r.loan__c IN :scope WITH SYSTEM_MODE];
            Map<Id, String> banDetMap = new Map<Id, String>();
            // Initialize a variable to store aggregated values
            String bankingDetailsCPCRemarks = '';
            for (Banking_Detail__c banDet : banDetRecords) {
                // Concatenate the values
                if(banDet.Banking_Details_CPCRemarks__c != null ){
                    bankingDetailsCPCRemarks += banDet.Applicant__r.Applicant_Id__c+'-'+banDet.IFSC_Code__c + ':' + banDet.Banking_Details_CPCRemarks__c + '|';
                    banDetMap.put(banDet.Applicant__r.loan__c, bankingDetailsCPCRemarks);}
            }
            
            //List of CPC Sendback Remark Staging to insert
            List<CPC_Sendback_Remarks_Staging__c> stagingRecords = new List<CPC_Sendback_Remarks_Staging__c>();
            // Boolean atLeastOneValuePresent = false;
            for (Opportunity loanApp : scope) {
                // Populate CPC Sendback Remarks Staging fields
                CPC_Sendback_Remarks_Staging__c stagingRecord = new CPC_Sendback_Remarks_Staging__c();
                stagingRecord.Loan_Application__c = loanApp.Id;
                stagingRecord.Sanctioned_Conditions_Detail_CPC_Remarks__c = deviationMap.get(loanApp.Id);
                stagingRecord.Employment_Income_Details_CPC_Remarks__c = empIncMap.get(loanApp.Id);
                stagingRecord.Loan_Asset_Details_CPC_Remarks__c = loanAssetMap.get(loanApp.Id);
                stagingRecord.Banking_Details_CPC_Remarks__c = banDetMap.get(loanApp.Id);
                stagingRecord.Add_On_Product_Details_CPC_Remarks__c = addOnProdMap.get(loanApp.Id);
                
                //Applicant Remarks
                stagingRecord.Address_Details_CPC_Remarks__c = appRecAddDetMap.get(loanApp.Id);
                stagingRecord.Basic_Customer_Profile_CPC_Remarks__c = appRecBasCusMap.get(loanApp.Id);
                stagingRecord.KYC_Details_CPC_Remarks__c = appRecKycDetMap.get(loanApp.Id);
                stagingRecord.Personal_Contact_Details_CPC_Remarks__c = appRecPerDetMap.get(loanApp.Id);
                stagingRecord.Priority_Sector_Landing_CPC_Remarks__c = appRecPriSecMap.get(loanApp.Id);
                stagingRecord.Applicant_Documents_CPC_Remarks__c = appRecAppDocMap.get(loanApp.Id);
                //Co-Applicant Remarks
                stagingRecord.Co_Applicant_Address_Details_CPC_Remarks__c = coappRecAddDetMap.get(loanApp.Id);
                stagingRecord.Co_Ap_Basic_Customer_Profile_CPC_Remarks__c = coappRecBasCusMap.get(loanApp.Id);
                stagingRecord.Co_Applicant_KYC_Details_CPC_Remarks__c = coappRecKycDetMap.get(loanApp.Id);
                stagingRecord.Co_App_Personal_Details_CPC_Remarks__c = coappRecPerDetMap.get(loanApp.Id);
                stagingRecord.Co_Priority_Sector_Landing_CPC_Remarks__c = coappRecPriSecMap.get(loanApp.Id);
                stagingRecord.Co_Applicant_Documents_CPC_Remarks__c = coappRecAppDocMap.get(loanApp.Id);
                //Guarantor Remarks
                stagingRecord.Guarantor_Address_Details_CPC_Remarks__c = gaappRecAddDetMap.get(loanApp.Id);
                stagingRecord.Guar_Basic_Customer_Profile_CPC_Remarks__c = gaappRecBasCusMap.get(loanApp.Id);
                stagingRecord.Guarantor_KYC_Details_CPC_Remarks__c = gaappRecKycDetMap.get(loanApp.Id);
                stagingRecord.Guarantor_Personal_Details_CPC_Remarks__c = gaappRecPerDetMap.get(loanApp.Id);
                stagingRecord.Gua_Priority_Sector_Landing_CPC_Remarks__c = gaappRecPriSecMap.get(loanApp.Id);
                stagingRecord.Guarantor_Documents_CPC_Remarks__c = gaappRecAppDocMap.get(loanApp.Id);
                //Loan Application Remark
                stagingRecord.Loan_Application_Documents_CPC_Remarks__c = oppRecLoaDocMap.get(loanApp.Id);
                stagingRecord.Cash_Flow_Details_CPC_Remarks__c = oppRecCasFloMap.get(loanApp.Id);
                stagingRecord.Margin_Amount_Details_CPC_Remarks__c = oppRecMarAmoMap.get(loanApp.Id);

                // Check if at least one field in the current stagingRecord is not null or not empty
                if (String.isNotBlank(stagingRecord.Sanctioned_Conditions_Detail_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Employment_Income_Details_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Loan_Asset_Details_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Banking_Details_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Add_On_Product_Details_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Address_Details_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Basic_Customer_Profile_CPC_Remarks__c) || String.isNotBlank(stagingRecord.KYC_Details_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Personal_Contact_Details_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Priority_Sector_Landing_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Applicant_Documents_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Co_Applicant_Address_Details_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Co_Ap_Basic_Customer_Profile_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Co_Applicant_KYC_Details_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Co_App_Personal_Details_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Co_Priority_Sector_Landing_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Co_Applicant_Documents_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Guarantor_Address_Details_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Guar_Basic_Customer_Profile_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Guarantor_KYC_Details_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Guarantor_Personal_Details_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Gua_Priority_Sector_Landing_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Guarantor_Documents_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Loan_Application_Documents_CPC_Remarks__c) || 
                    String.isNotBlank(stagingRecord.Cash_Flow_Details_CPC_Remarks__c) || String.isNotBlank(stagingRecord.Margin_Amount_Details_CPC_Remarks__c)) {
                        stagingRecords.add(stagingRecord);
                }
                            
            }
            if (!stagingRecords.isEmpty()) {
                insert as system stagingRecords;
            }
            // Update Are Sendback Remarks Staged on Loan Application to true
            for (Opportunity loanApp : scope) {
                loanApp.Are_Sendback_Remarks_Staged__c = true;
            }
            update as system scope;
        }catch(Exception e){Log.error(e.getMessage(), Log.SeverityType.Low);
                           }finally{
                               // save logs
                               Log.saveLogs();
                           }
    }
    
    /**
* @description finish method
* @param bc batchablecontext
*/
    public void finish(Database.BatchableContext bc) {
        Id batchId = bc.getJobId();
    }
    
    /**
* @description execute method
* @param sc SchedulableContext
*/
     public void execute(SchedulableContext sc) {
        CPCSendbackRemarksBatch batch = new CPCSendbackRemarksBatch(); 
        Database.executebatch(batch,1);
    }
}