/**========================================================================================
* @author : NIkhil Kulkarni
* @description : Logic to Control CPC field auto population based on AI Outcome.
* Created Date : 30/09/2025
* Created By : Nikhil kulkarni 
* 
* Date Modified                Modified By                  		test class
*  30/09/2025                  Nikhil Kulkarni                No test Class created 
===========================================================================================*/
public class CPCFieldPopulationOnAIOutcome {
    
    /** 
* @description Populate CPC fields based on AI Outcome
* @param inputVariables
*/
    @InvocableMethod(label='Populate CPC Fields' description='Populate CPC Fields based On AI Outcome' category='CPC')
    public static void populateCPCFields(List<InputVariables> inputVariables){
        List<Id> lstOppoIds = new List<Id>();
        List<Sobject> updateList = new List<Sobject>();
        List<opportunity> lstOpportunity = new List<opportunity>();
       
        List<Opportunity> oppToUpdate = new List<Opportunity>();
        List<Applicant__c> applicantsToUpdate = new List<Applicant__c>();
        List<Banking_Detail__c > bankingToUpdate = new List<Banking_Detail__c >();
        List<Viability_Template__c> viabilityToUpdate = new List<Viability_Template__c>();
        List<Applicant_Financials__c> financialsToUpdate = new List<Applicant_Financials__c>();
        List<Loan_Asset__c> loanAssetsToUpdate = new List<Loan_Asset__c>();
        List<Query_Verification__c> queryVerifToUpdate = new List<Query_Verification__c>();
        List<Valuation_Insurance__c > valuationsToUpdate = new List<Valuation_Insurance__c >();
        List<Deviations_Conditions__c > deviationsToUpdate = new List<Deviations_Conditions__c >();
        List<Add_On_Product__c> addOnsToUpdate = new List<Add_On_Product__c>();

        Boolean byPassIndividualOutcome = false;
        
        // Common list of SObjects
		List<SObject> allUpdates = new List<SObject>();

        try{
            for(InputVariables vars : inputVariables){
                lstOppoIds.add(vars.oppId);
            }
            
            lstOpportunity = [SELECT Id, Application_Processed_By_AI__c, Post_Sanction_AI_Outcome__c, Pre_Do_AI_Outcome__c, Pre_Sanction_AI_Outcome__c,
                                            Application_Id__c, Margin_Amount_Details_AI_Verified__c, Cash_Flow_Details_AI_Verified__c, Documents_AI_Verified__c, Disbursement_Details_AI_Verified__c, Post_Sanction_Validation_AI_Verified__c, 
                                            Margin_Amount_Details_SendBack__c,Margin_Amount_Details_CPCRemarks__c,Margin_Amount_Details_AI_SendBack__c,Margin_Amount_Details_AI_Remarks__c,
                              				Cash_Flow_Details_SendBack__c,Cash_Flow_Details_CPCRemarks__c,Cash_Flow_Details_AI_SendBack__c,Cash_Flow_Details_AI_Remarks__c,
                              				Documents_SendBack__c,Documents_CPCRemarks__c,Documents_AI_SendBack__c,Documents_AI_Remarks__c,
                              				Disbursement_Details_Send_Back__c,Disbursement_Details_CPC_Remarks__c,Disbursement_Details_AI_SendBack__c,Disbursement_Details_AI_Remarks__c,
                              				Post_Sanction_Additional_Send_Back__c,Post_Sanction_Validation_CPC_Remarks__c,Post_Sanction_Validation_AI_SendBack__c,Post_Sanction_Validation_AI_Remarks__c,
                                                (SELECT Id,Documents_SendBack__c,Documents_CPCRemarks__c,Documents_AI_SendBack__c,Documents_AI_Remarks__c,
                                                 Basic_Customer_Profile_SendBack__c,Basic_Customer_Profile_CPCRemarks__c,BasicCustomer_Profile_AI_SendBack__c,BasicCustomer_Profile_AI_Remarks__c,
                                                 KYC_Details_SendBack__c,KYC_Details_CPCRemarks__c,KYC_Details_AI_SendBack__c,KYC_Details_AI_Remarks__c,
                                                 Personal_Details_SendBack__c,Personal_Details_CPCRemarks__c,Personal_Details_AI_SendBack__c,Personal_Details_AI_Remarks__c,
                                                 Priority_Sector_Lending_Details_SendBack__c,PrioritySector_Landing_Detail_CPCRemarks__c,Priority_Sector_AI_SendBack__c,Priority_Sector_AI_Remarks__c,
                                                 Address_Details_SendBack__c,Address_Details_CPCRemarks__c ,Address_Details_AI_SendBack__c,Address_Details_AI_Remarks__c,
                                                 Documents_AI_Verified__c, BasicCustomer_Profile_AI_Verified__c, KYC_Details_AI_Verified__c, Personal_Details_AI_Verified__c, Priority_Sector_AI_Verified__c, Address_Details_AI_Verified__c, 
                                                    (SELECT Id,Banking_Details_SendBack__c, Banking_Details_AI_Verified__c,Banking_Details_CPCRemarks__c,Banking_Details_AI_SendBack__c,Banking_Details_AI_Remarks__c 
                                                     from Banking_Details__r where Is_Active__c = true),
                                                    (SELECT Id, Employment_Income_AI_Verified__c, Employment_Income_Details_SendBack__c,Employment_Income_Details_CPCRemarks__c ,Employment_Income_AI_SendBack__c,Employment_Income_AI_Remarks__c 
                                                     from Viability_Templates__r where Is_Active__c = true), 
                                                    (SELECT Id, Banking_Details_AI_Verified_AF__c, Applicant_Financial_AI_Verified__c, Banking_Details_Send_Back_Appl_Fin__c,Banking_Details_CPCRemarks__c,Banking_Details_AI_SendBack_AF__c,Banking_Details_AI_Remarks_AF__c,
                                                    Income_Details_SendBack__c,Income_Details_CPC_Remarks__c,Applicant_Financial_AI_SendBack__c,Applicant_Financial_AI_Remarks__c 
                                                     from Applicant_Financials__r where Is_Active__c = true) 
                                                 from Applicants__r), 
                                                (SELECT Id, LoanAsset_Details_AI_Verified__c, LoanAsset_Details_SendBack__c,LoanAsset_Details_CPCRemarks__c,LoanAsset_Details_AI_SendBack__c,LoanAsset_Details_AI_Remarks__c,
                                                    Documents_AI_Verified__c, Documents_AI_SendBack__c, Documents_AI_Remarks__c, Documents_CPCRemarks__c, Documents_CPCSendBack__c, 
                                                    (SELECT Id, Asset_Inspection_AI_Verified__c, Asset_Inspection_Details_CPC_SendBack__c,Asset_Inspection_Details_CPCRemarks__c ,Asset_Inspection_AI_SendBack__c,Asset_Inspection_AI_Remarks__c 
                                                     from Query_Verifications__r where Is_Active__c = true), 
                                                    (SELECT Id, Valuation_Insurance_AI_Verified__c, Valuation_Insurance_Send_Back__c,Valuation_Insurance_CPCRemarks__c,Valuation_Insurance_AI_SendBack__c,Valuation_Insurance_AI_Remarks__c
                                                     from Valuations_Insurances__r where Is_Active__c = true)
                                                 from Loan_Assets__r), 
                                                (SELECT Id, Sanctioned_Conditions_AI_Verified__c, Sanctioned_Conditions_Details_SendBack__c,Sanctioned_Conditions_Detail_CPCRemarks__c ,Sanctioned_Conditions_AI_SendBack__c,Sanctioned_Conditions_AI_Remarks__c 
                                                 from Deviations_Conditions__r where Is_Active__c = true), 
                                                (SELECT Id, AddOn_Product_AI_Verified__c, AddOn_Product_Details_SendBack__c,AddOn_Product_Details_CPCRemarks__c,AddOn_Product_AI_SendBack__c,AddOn_Product_AI_Remarks__c 
                                                 from Add_On_Products__r where Is_Active__c = true)
                                            from Opportunity where Id IN :lstOppoIds WITH SYSTEM_MODE];
            System.debug('lstOpportunity: '+lstOpportunity);
            for (Opportunity opp : lstOpportunity) {
                if(opp.Post_Sanction_AI_Outcome__c == GlobalConstants.AI_OUTCOME_Red || opp.Pre_Sanction_AI_Outcome__c == GlobalConstants.AI_OUTCOME_Red){
                    byPassIndividualOutcome = true;
                }
                if(opp.Application_Processed_By_AI__c){
                    // ---------- Opportunity ----------
                    if(byPassIndividualOutcome == true || opp.Margin_Amount_Details_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                        opp.Margin_Amount_Details_SendBack__c       = opp.Margin_Amount_Details_AI_SendBack__c;
                        opp.Margin_Amount_Details_CPCRemarks__c     = opp.Margin_Amount_Details_AI_Remarks__c;
                    }
                
                    if(byPassIndividualOutcome == true || opp.Cash_Flow_Details_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                        opp.Cash_Flow_Details_SendBack__c           = opp.Cash_Flow_Details_AI_SendBack__c;
                        opp.Cash_Flow_Details_CPCRemarks__c         = opp.Cash_Flow_Details_AI_Remarks__c;
                    }
                    
                    if(byPassIndividualOutcome == true || opp.Documents_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                        opp.Documents_SendBack__c                   = opp.Documents_AI_SendBack__c;
                        opp.Documents_CPCRemarks__c                 = opp.Documents_AI_Remarks__c;
                    }
                
                    if(byPassIndividualOutcome == true || opp.Disbursement_Details_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                        opp.Disbursement_Details_Send_Back__c       = opp.Disbursement_Details_AI_SendBack__c;
                        opp.Disbursement_Details_CPC_Remarks__c     = opp.Disbursement_Details_AI_Remarks__c;   
                    }
                
                    if(byPassIndividualOutcome == true || opp.Post_Sanction_Validation_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                        opp.Post_Sanction_Additional_Send_Back__c   = opp.Post_Sanction_Validation_AI_SendBack__c;
                        opp.Post_Sanction_Validation_CPC_Remarks__c   = opp.Post_Sanction_Validation_AI_Remarks__c;
                    }
                    
                    oppToUpdate.add(opp);
            
                    // ---------- Applicants ----------
                    for (Applicant__c  app : opp.Applicants__r) {
                        if(byPassIndividualOutcome == true || app.Documents_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            app.Documents_SendBack__c                  = app.Documents_AI_SendBack__c;
                            app.Documents_CPCRemarks__c                = app.Documents_AI_Remarks__c;
                        }
                        
                        if(byPassIndividualOutcome == true || app.BasicCustomer_Profile_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            app.Basic_Customer_Profile_SendBack__c     = app.BasicCustomer_Profile_AI_SendBack__c;
                            app.Basic_Customer_Profile_CPCRemarks__c   = app.BasicCustomer_Profile_AI_Remarks__c;
                        }

                        if(byPassIndividualOutcome == true || app.KYC_Details_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            app.KYC_Details_SendBack__c                = app.KYC_Details_AI_SendBack__c;
                            app.KYC_Details_CPCRemarks__c              = app.KYC_Details_AI_Remarks__c;
                        }
                
                        if(byPassIndividualOutcome == true || app.Personal_Details_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            app.Personal_Details_SendBack__c           = app.Personal_Details_AI_SendBack__c;
                            app.Personal_Details_CPCRemarks__c         = app.Personal_Details_AI_Remarks__c;
                        }
                
                        if(byPassIndividualOutcome == true || app.Priority_Sector_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            app.Priority_Sector_Lending_Details_SendBack__c = app.Priority_Sector_AI_SendBack__c;
                            app.PrioritySector_Landing_Detail_CPCRemarks__c = app.Priority_Sector_AI_Remarks__c;
                        }
                        
                        if(byPassIndividualOutcome == true || app.Address_Details_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            app.Address_Details_SendBack__c            = app.Address_Details_AI_SendBack__c;
                            app.Address_Details_CPCRemarks__c          = app.Address_Details_AI_Remarks__c;
                        }
                
                        applicantsToUpdate.add(app);
            
                        // ---- Banking Details ----
                        for (Banking_Detail__c  bd : app.Banking_Details__r) {
                            if(byPassIndividualOutcome == true || bd.Banking_Details_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                                bd.Banking_Details_SendBack__c   = bd.Banking_Details_AI_SendBack__c;
                                bd.Banking_Details_CPCRemarks__c = bd.Banking_Details_AI_Remarks__c;
                            }
                
                            bankingToUpdate.add(bd);
                        }
                
                        // ---- Viability Templates ----
                        for (Viability_Template__c vt : app.Viability_Templates__r) {
                            if(byPassIndividualOutcome == true || vt.Employment_Income_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                                vt.Employment_Income_Details_SendBack__c   = vt.Employment_Income_AI_SendBack__c;
                                vt.Employment_Income_Details_CPCRemarks__c = vt.Employment_Income_AI_Remarks__c;
                            }
                
                            viabilityToUpdate.add(vt);
                        }
                
                        // ---- Applicant Financials ----
                        for (Applicant_Financials__c af : app.Applicant_Financials__r) {
                            if(byPassIndividualOutcome == true || af.Banking_Details_AI_Verified_AF__c == GlobalConstants.AI_OUTCOME_GREEN){
                                af.Banking_Details_Send_Back_Appl_Fin__c = af.Banking_Details_AI_SendBack_AF__c;
                                af.Banking_Details_CPCRemarks__c         = af.Banking_Details_AI_Remarks_AF__c;
                            }
                            
                            if(byPassIndividualOutcome == true || af.Applicant_Financial_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                                af.Income_Details_SendBack__c            = af.Applicant_Financial_AI_SendBack__c;
                                af.Income_Details_CPC_Remarks__c         = af.Applicant_Financial_AI_Remarks__c;
                            }

                            financialsToUpdate.add(af);
                        }
                    }
            
                    // ---------- Loan Assets ----------
                    for (Loan_Asset__c la : opp.Loan_Assets__r) {
                        if(byPassIndividualOutcome == true || la.LoanAsset_Details_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            la.LoanAsset_Details_SendBack__c   = la.LoanAsset_Details_AI_SendBack__c;
                            la.LoanAsset_Details_CPCRemarks__c = la.LoanAsset_Details_AI_Remarks__c;
                        }
                        
                        if(byPassIndividualOutcome == true || la.Documents_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            la.Documents_CPCSendBack__c   = la.Documents_AI_SendBack__c;
                            la.Documents_CPCRemarks__c = la.Documents_AI_Remarks__c;
                        }
                
                        loanAssetsToUpdate.add(la);
            
                    // ---- Query Verifications ----
                    for (Query_Verification__c qv : la.Query_Verifications__r) {
                        if(byPassIndividualOutcome == true || qv.Asset_Inspection_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            qv.Asset_Inspection_Details_CPC_SendBack__c = qv.Asset_Inspection_AI_SendBack__c;
                            qv.Asset_Inspection_Details_CPCRemarks__c   = qv.Asset_Inspection_AI_Remarks__c;
                        }
            
                        queryVerifToUpdate.add(qv);
                    }
            
                    // ---- Valuations / Insurances ----
                    for (Valuation_Insurance__c  vi : la.Valuations_Insurances__r) {
                        if(byPassIndividualOutcome == true || vi.Valuation_Insurance_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            vi.Valuation_Insurance_Send_Back__c = vi.Valuation_Insurance_AI_SendBack__c;
                            vi.Valuation_Insurance_CPCRemarks__c = vi.Valuation_Insurance_AI_Remarks__c;
                        }
            
                        valuationsToUpdate.add(vi);
                    }
                    }

                    // ---------- Deviations / Conditions ----------
                    for (Deviations_Conditions__c  dc : opp.Deviations_Conditions__r) {
                        if(byPassIndividualOutcome == true || dc.Sanctioned_Conditions_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            dc.Sanctioned_Conditions_Details_SendBack__c  = dc.Sanctioned_Conditions_AI_SendBack__c;
                            dc.Sanctioned_Conditions_Detail_CPCRemarks__c = dc.Sanctioned_Conditions_AI_Remarks__c;
                        }
                
                        deviationsToUpdate.add(dc);
                    }

                    // ---------- Add On Products ----------
                    for (Add_On_Product__c ap : opp.Add_On_Products__r) {
                        if(byPassIndividualOutcome == true || ap.AddOn_Product_AI_Verified__c == GlobalConstants.AI_OUTCOME_GREEN){
                            ap.AddOn_Product_Details_SendBack__c  = ap.AddOn_Product_AI_SendBack__c;
                            ap.AddOn_Product_Details_CPCRemarks__c = ap.AddOn_Product_AI_Remarks__c;
                        }
                
                        addOnsToUpdate.add(ap);
                    }
                }
			}
            
        // Add typed lists into common SObject list
        allUpdates.addAll(oppToUpdate);
        allUpdates.addAll(applicantsToUpdate);
        allUpdates.addAll(bankingToUpdate);
        allUpdates.addAll(viabilityToUpdate);
        allUpdates.addAll(financialsToUpdate);
        allUpdates.addAll(loanAssetsToUpdate);
        allUpdates.addAll(queryVerifToUpdate);
        allUpdates.addAll(valuationsToUpdate);
        allUpdates.addAll(deviationsToUpdate);
        allUpdates.addAll(addOnsToUpdate);
        
        system.debug(allUpdates);
        // ----------------- Single DML -----------------
        if (!allUpdates.isEmpty()) {
            update allUpdates;
        }
            
        }Catch(Exception ex){
             Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
    
    /**
* @description wrapper class for invocable method 
*/
    public class InputVariables{
        @InvocableVariable
        public string oppId;
    } 
}