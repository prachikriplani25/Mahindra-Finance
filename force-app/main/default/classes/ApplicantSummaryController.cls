/**
* @author        Deepesh Bansal
* @date          05/11/2025
* @description   Returns a composite list of label/value pairs for displaying fields from multiple objects together
*/
public without Sharing class ApplicantSummaryController {
    
    public class RecordsWrapper {
		@AuraEnabled public String label;
		@AuraEnabled public String value;
	}

	public class ApplicantSummaryWrapper {
		@AuraEnabled public String applicantId;
		@AuraEnabled public String applicantName;
        @AuraEnabled public String fcuWaiver;
        @AuraEnabled public String fcuStatus;
        @AuraEnabled public String fcuSampledStatus;
		@AuraEnabled public List<RecordsWrapper> rows;
	}
	/** 
    * @description prepareRecordInfo
    * @param label
    * @param value
    * @return RecordsWrapper
    */
	private static RecordsWrapper prepareRecordInfo(String label, String value) {
		RecordsWrapper rec1 = new RecordsWrapper();
		rec1.label = label;
		rec1.value = value;
		return rec1;
	}
     /*******************************************************************************************************
    * @description To get Communication Address Records
    * @param applicantsIds  Set of applicant record Id's
    * @return Map<Id,Address__c>
    */
    public static Map<Id,Address__c> getCurrentAddressRecords(Set<String> applicantsIds){
        Map<Id,Address__c> addressMap = new Map<Id,Address__c>();
        for(Address__c tempAddress : [SELECT Id,FI_Waiver__c, Ownership__c,Applicant__c
                FROM Address__c 
                WHERE Applicant__c IN:applicantsIds 
                AND Is_Active__c =true AND (Address_Type__c =: GlobalConstants.CURRENT_ADDRESS_TYPE OR Address_Type__c =: GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE)
                WITH SYSTEM_MODE 
                ORDER BY Createddate DESC]){
                    addressMap.put(tempAddress.Applicant__c,tempAddress);                
        }
        return addressMap;
    }
     /*******************************************************************************************************
    * @description To get Bureau Response Records
    * @param applicantsIds  Set of applicant record Id's
    * @return Map<Id,Bureau_Response__c>
    */
    public static Map<Id,Bureau_Response__c> getBureauResponse(Set<String> applicantsIds){
        Map<Id,Bureau_Response__c> bureauResponseMap = new Map<Id,Bureau_Response__c>();
        for(Bureau_Response__c tempBureau : [SELECT Id,CIBIL_Score__c,Applicant__c, Bureau_Score__c,Credit_Score__c  
                							 FROM Bureau_Response__c  where Applicant__c IN:applicantsIds
                                             WITH SYSTEM_MODE 
                                             ORDER BY Createddate DESC]){
                    bureauResponseMap.put(tempBureau.Applicant__c,tempBureau);                          
        }
        return bureauResponseMap;
    }
    
     /*******************************************************************************************************
    * @description To get Applicant Financials Records
    * @param applicantsIds  Set of applicant record Id's
    * @return Map<Id,Applicant_Financials__c>
    */
    public static Map<Id,Applicant_Financials__c> getApplicantFinancials(Set<String> applicantsIds){
        Map<Id,Applicant_Financials__c> applicantFinMap = new Map<Id,Applicant_Financials__c>();
        for(Applicant_Financials__c tempAppFin : [SELECT Id,Average_Net_Annual_Salary__c, Gross_Total_Income__c,Applicant__c 
                							 FROM Applicant_Financials__c  where Applicant__c IN:applicantsIds
                                             WITH SYSTEM_MODE 
                                             ORDER BY Createddate DESC]){
                    applicantFinMap.put(tempAppFin.Applicant__c,tempAppFin);                          
        }
        return applicantFinMap;
    }
    
     /**
    * @description Used to get Applicant & Related Records information
    * @param loanApplicationRecordId 
    * @return List<ApplicantSummaryWrapper>
    */
	@AuraEnabled(cacheable=true)
	public static List<ApplicantSummaryWrapper> getLoanApplicantsSummary(Id loanApplicationRecordId) {
        
        List<ApplicantSummaryWrapper> applicantSummaryList = new List<ApplicantSummaryWrapper>();
        Set<String> applicantIds = new Set<String>();
        try{
            
            if(String.isNotBlank(loanApplicationRecordId)){
            	List<Opportunity> oppo = ApprovalUtility.getOpportunityList(loanApplicationRecordId);
                List<Applicant__c> applicantList = ApplicantService.getApplicants(loanApplicationRecordId);
                List<BRE_Output__c> breList = [SELECT Id, ABB_EMI__c FROM BRE_Output__c
                                               WHERE Loan__c = :loanApplicationRecordId
                                               AND Final_BRE_Output__c = true
                                               WITH SYSTEM_MODE ORDER BY CreatedDate DESC LIMIT 1];
                BRE_Output__c finalBREOutput = breList.isEmpty() ? null : breList[0];

                if(!applicantList.isEmpty()){
                    for(Applicant__c tempApplicant : applicantList){
                        applicantIds.add(tempApplicant.Id);
                    }
                    Map<Id,Bureau_Response__c> bureauResponse = getBureauResponse(applicantIds);
                    Map<Id,Address__c> addressMap = getCurrentAddressRecords(applicantIds);
                    Map<Id,Applicant_Financials__c> applicantFinancialsMap = getApplicantFinancials(applicantIds);
  
                    Boolean isPLLoan = !oppo.isEmpty() && PLUtility.isPersonalLoanApplication(oppo[0]);

                    for(Applicant__c tempApplicant : applicantList){
                        
                        List<RecordsWrapper> rows = new List<RecordsWrapper>();
                        
                        rows.add(prepareRecordInfo('Age',tempApplicant.Age__c == NULL ? '0' : (String)String.valueOf(tempApplicant.Age__c)));
                        rows.add(prepareRecordInfo('Customer Segment', tempApplicant.Customer_Segment__c));
                        if(!isPLLoan){
                            rows.add(prepareRecordInfo('Relation with Primary Applicant', tempApplicant.Party_Relationship__c));
                        }
                        rows.add(prepareRecordInfo('Applicant Type', tempApplicant.Applicant_Type__c));
                        if(!isPLLoan){
                            rows.add(prepareRecordInfo('Total Net Income (BRE 3)', tempApplicant.IA_TotalNetIncome__c == NULL ? '0' : (String)String.valueOf(tempApplicant.IA_TotalNetIncome__c)));
                        }
                        if(bureauResponse.get(tempApplicant.Id) != NULL){
                            rows.add(prepareRecordInfo('CIBIL Score', (String)String.valueOf(bureauResponse.get(tempApplicant.Id).Credit_Score__c)));
                        }
                        if(addressMap.get(tempApplicant.Id) != NULL){
                            Address__c currentAddr = addressMap.get(tempApplicant.Id);
                            rows.add(prepareRecordInfo('FI Waiver', (currentAddr.FI_Waiver__c != NULL && currentAddr.FI_Waiver__c == TRUE) ? 'Yes' : 'No'));
                            rows.add(prepareRecordInfo('Residence Ownership', currentAddr.Ownership__c));
                        }
                        if(tempApplicant.Declared_Annual_Gross_Income__c != NULL && tempApplicant.Declared_Annual_Gross_Obligations__c != NULL){
                            rows.add(prepareRecordInfo('Net declared income (BRE 1)',(String)String.valueOf(tempApplicant.Declared_Annual_Gross_Income__c - tempApplicant.Declared_Annual_Gross_Obligations__c)));
                        }
                        
                        if(applicantFinancialsMap.get(tempApplicant.Id) != NULL){
                            Applicant_Financials__c currentAppFin = applicantFinancialsMap.get(tempApplicant.Id);
                            rows.add(prepareRecordInfo('Average Net Annual Salary (BRE 2)',currentAppFin.Average_Net_Annual_Salary__c == NULL ? '0' : (String)String.valueOf(currentAppFin.Average_Net_Annual_Salary__c)));
                            if(!isPLLoan){
                                rows.add(prepareRecordInfo('Gross Total Income (BRE 2)', currentAppFin.Gross_Total_Income__c == NULL ? '0' : (String)String.valueOf(currentAppFin.Gross_Total_Income__c)));
                            }
                        }
                        if(tempApplicant.Entity_Type__c == 'Non-Individual'){
                            rows.add(prepareRecordInfo('Entity Type', tempApplicant.Entity_Type__c == null ? '' : (String)String.valueOf(tempApplicant.Entity_Type__c)+' - '+(String)String.valueOf(tempApplicant.Constitution__c)));
                        }
                        rows.add(prepareRecordInfo('FOIR', tempApplicant.FOIR__c == NULL ? '0' : (String)String.valueOf(tempApplicant.FOIR__c)));
                        rows.add(prepareRecordInfo('ABB:EMI', finalBREOutput == NULL || finalBREOutput.ABB_EMI__c == NULL ? '0' : (String)String.valueOf(finalBREOutput.ABB_EMI__c)));
                        rows.add(prepareRecordInfo('Total Current Obligation (Exclude PL request)', tempApplicant.Total_Obligation__c == NULL ? '0' : (String)String.valueOf(tempApplicant.Total_Obligation__c)));

                        if(tempApplicant.Education_Qualification__c != null){
                            rows.add(prepareRecordInfo('Qualification',(String)String.valueOf(tempApplicant.Education_Qualification__c)));
                        }
                        if(tempApplicant.Customer_Sub_Segment__c != null){
                            rows.add(prepareRecordInfo('Sub Segment',(String)String.valueOf(tempApplicant.Customer_Sub_Segment__c)));
                        }
                        
                        ApplicantSummaryWrapper finalWrapper = new ApplicantSummaryWrapper();
                        finalWrapper.rows = rows;
                        finalWrapper.applicantId = tempApplicant.Id;
                        finalWrapper.applicantName = tempApplicant.Name;
                        finalWrapper.fcuWaiver = oppo[0].FCU_Required__c == true ? 'Yes' : 'No';
                        finalWrapper.fcuStatus = getPicklistLabel(Opportunity.FCU_Status__c, oppo[0].FCU_Status__c);//MT-17298
                        finalWrapper.fcuSampledStatus = oppo[0].FCU_Sampled_Status__c != '' ? oppo[0].FCU_Sampled_Status__c : 'NA';
                        applicantSummaryList.add(finalWrapper);
                    }
                }
                
        	}
            
        }Catch(Exception ex){
            System.debug('Exception : '+ex.getMessage()+' line no :'+ex.getLineNumber());
        }
       return applicantSummaryList;
	}
    
    /**
    * @description Used to get picklist value label MT-17298
    * @param fieldToken 
    * @return apiValue
    */    
    private static String getPicklistLabel(Schema.SObjectField fieldToken,String apiValue) {
     if (String.isBlank(apiValue)) {
        return 'NA';
     }
     for (Schema.PicklistEntry entry :fieldToken.getDescribe().getPicklistValues()) {
         if (entry.getValue() == apiValue) {
            return entry.getLabel();
        }
    }
    return apiValue;
   }

}