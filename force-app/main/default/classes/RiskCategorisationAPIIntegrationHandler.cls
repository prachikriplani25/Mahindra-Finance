/**
** @author        Deepesh Bansal
** @date          12/12/2024
** @description   This class is for Risk Categorisation API
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       12/12/2024      Initial Version
**
*/
public without sharing class RiskCategorisationAPIIntegrationHandler extends IntegrationHandler{

    public Id applicantId;
    public String applicantType;
    public String partyRelationshipId;
    
    public RiskCategorisationAPIIntegrationHandler(Id applicantId, String applicantType, Id partyRelationshipId){
        this.applicantId = applicantId;
        this.applicantType = applicantType;
        this.partyRelationshipId = partyRelationshipId;
    }

    public RiskCategorisationAPIIntegrationHandler(Id applicantId){
        this.applicantId = applicantId;
        this.applicantType = null;
        this.partyRelationshipId = null;
    }

    /** 
     * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
     * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
     * @param recordList
     * @return list of object
     */
    public List<Object> generateRequest(List<Object> recordList){
        Integration_Master__c intgMasterRec;
        Applicant__c applicantRec;
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Integration_Master__c) {
                    intgMasterRec = (Integration_Master__c) objParam;
                } else if (objParam instanceof Applicant__c) {
                    applicantRec = (Applicant__c) objParam;
                }
            }
        }
        return new List<String>{
             dataGenerator(applicantRec, intgMasterRec)
        };
        
    }

    /**
    * @description This method generated request body
    * @param applicant
    * @param intMaster
    * @return json request
    */
    private String dataGenerator(Applicant__c applicant, Integration_Master__c intMaster){
        
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();      
        jsonObj.writeStringField('customerId',  '');
        jsonObj.writeStringField('customerName', applicant.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && applicant.Constitution__c != GlobalConstants.SOLE_PROPRIETOR ? applicant.Entity_Name__c : applicant.Name);
        jsonObj.writeStringField('pepCustomer', Risk_Categorisation_Parameter__mdt.getInstance('PepCustomer_'+(spaceReplacer(applicant.Politically_Exposed_Person__c)).left(28)) != null ? 
                                                Risk_Categorisation_Parameter__mdt.getInstance('PepCustomer_'+(spaceReplacer(applicant.Politically_Exposed_Person__c)).left(28)).Value__c : 
                                                Risk_Categorisation_Parameter__mdt.getInstance('PepCustomer').Value__c);
        jsonObj.writeStringField('nonFaceToFaceCustomers',  Risk_Categorisation_Parameter__mdt.getInstance('NonFaceToFaceCustomers_'+(spaceReplacer(applicant.KYC_Mode__c)).left(17)) != null ? 
                                                            Risk_Categorisation_Parameter__mdt.getInstance('NonFaceToFaceCustomers_'+(spaceReplacer(applicant.KYC_Mode__c)).left(17)).Value__c : 
                                                            Risk_Categorisation_Parameter__mdt.getInstance('NonFaceToFaceCustomers').Value__c);
        jsonObj.writeStringField('country', Risk_Categorisation_Parameter__mdt.getInstance('Country').Value__c); //Contract Number 
        jsonObj.writeObjectField('customerType',Risk_Categorisation_Parameter__mdt.getInstance('CT_'+(spaceReplacer(applicant.Constitution__c)).left(37)) != null ? 
                                                Risk_Categorisation_Parameter__mdt.getInstance('CT_'+(spaceReplacer(applicant.Constitution__c)).left(37)).Value__c : 
                                                Risk_Categorisation_Parameter__mdt.getInstance('CT_OTHERS').Value__c);
        jsonObj.writeStringField('product', Risk_Categorisation_Parameter__mdt.getInstance('Product_'+(spaceReplacer(applicant.Loan__r.Sector__c)).left(32)) != null ? 
                                            Risk_Categorisation_Parameter__mdt.getInstance('Product_'+(spaceReplacer(applicant.Loan__r.Sector__c)).left(32)).Value__c : 
                                            Risk_Categorisation_Parameter__mdt.getInstance('Product_Other').Value__c);
        jsonObj.writeStringField('occupation',  Risk_Categorisation_Parameter__mdt.getInstance('OCC_'+(spaceReplacer(applicant.Customer_Segment__c)).left(36)) != null ? 
                                                Risk_Categorisation_Parameter__mdt.getInstance('OCC_'+(spaceReplacer(applicant.Customer_Segment__c)).left(36)).Value__c : 
                                                Risk_Categorisation_Parameter__mdt.getInstance('OCC_Other_Profile').Value__c);
       // Added if condition changes as per MT-16978
        if (applicant.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && applicant.Constitution__c == GlobalConstants.SOLE_PROPRIETOR){
            jsonObj.writeStringField('natureOfBusiness',applicant.Customer_Sub_Segment__c);
        }
        else{
        jsonObj.writeStringField('natureOfBusiness', applicant.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL ? (Risk_Categorisation_Parameter__mdt.getInstance('NOB_'+(spaceReplacer(applicant.Nature_of_Business__c)).left(36)) != null ? 
                                                     Risk_Categorisation_Parameter__mdt.getInstance('NOB_'+(spaceReplacer(applicant.Nature_of_Business__c)).left(36)).Value__c : 
                                                     Risk_Categorisation_Parameter__mdt.getInstance('NOB_Other').Value__c) : '');
        }
        //MT-16978 ends
        jsonObj.writeStringField('applicationNumber', applicant.Loan__r.Application_Id__c);
        jsonObj.writeStringField('sourceSystem', Risk_Categorisation_Parameter__mdt.getInstance('SOURCE_SYSTEM_DEFAULT').Value__c);
        if(applicantType != null){
            jsonObj.writeStringField('entityType', Risk_Categorisation_Parameter__mdt.getInstance('ET_'+(spaceReplacer(applicantType)).left(37)) != null ? 
                                                     Risk_Categorisation_Parameter__mdt.getInstance('ET_'+(spaceReplacer(applicantType)).left(37)).Value__c : 
                                                     Risk_Categorisation_Parameter__mdt.getInstance('ET_DEFAULT').Value__c);
        } else{
            jsonObj.writeStringField('entityType', Risk_Categorisation_Parameter__mdt.getInstance('ET_'+(spaceReplacer(applicant.Applicant_Type__c)).left(37)) != null ? 
                                                     Risk_Categorisation_Parameter__mdt.getInstance('ET_'+(spaceReplacer(applicant.Applicant_Type__c)).left(37)).Value__c : 
                                                     Risk_Categorisation_Parameter__mdt.getInstance('ET_DEFAULT').Value__c);
        }
       
        jsonObj.writeStringField('entityCode', applicant.Posidex_Entity_Code__c == null ? '' : applicant.Posidex_Entity_Code__c);
        
        jsonObj.writeStringField('age', applicant.Age__c != null ? String.valueOf(applicant.Age__c) : '');
        jsonObj.writeStringField('annualIncome',  String.valueof(Integer.valueof(getIncomeDetails(applicant))));
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
    
    /**
     * @description : This method is used to get Risk Categorisation Check
     * @param applicantId : Applicant record id
     * @return : returns RequestWrapper
     */  
    public IntegrationUtility.ResponseWrapper getRiskCategorisationCheck(){
        
        IntegrationUtility.ResponseWrapper response;
        Set<Id> applicantIds = new Set<Id>{applicantId};
        List<Applicant__c> applicantList = ApplicantService.getApplicantsWithIncomeDetails(applicantIds);
        if(applicantList.size() > 0){
            Applicant__c applicant = new Applicant__c();
            applicant = applicantList[0];
        	List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.RISK_CATEGORISATION_API);
            if(masterList.size() > 0){
            Integration_Master__c masterRecord = masterList[0];
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                Uuid uuId = new Uuid();    
                Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(),  
                                                                                        Is_Latest__c = true,
                                                                                        Applicant__c = applicantId, 
                                                                                        Loan__c = applicant.Loan__c);
                utilityInstance.requestInstance.checklistRecord = integrationChecklist; 
                utilityInstance.requestInstance.request = (String)generateRequest(new List<Object>{ masterRecord, applicant}).get(0);
                response = utilityInstance.initiateCallout();
                utilityInstance = null;
                
            }
        }
        return response;
    }

    /**
    * @description This method generated Income Range
    * @param income
    * @return String
    */
    @TestVisible
    private String incomeRangeCalculator(Decimal income){
        if(income >= 0 && income < 500000){
            return Risk_Categorisation_Parameter__mdt.getInstance('AnnualIncome_1').Value__c;
        } else if(income >= 500000 && income < 1000000){
            return Risk_Categorisation_Parameter__mdt.getInstance('AnnualIncome_2').Value__c;
        } else if(income >= 1000000 && income <= 2500000){
            return Risk_Categorisation_Parameter__mdt.getInstance('AnnualIncome_3').Value__c;
        } else if(income >= 2500001 && income <= 5000000){
            return Risk_Categorisation_Parameter__mdt.getInstance('AnnualIncome_4').Value__c;
        } else if(income >= 5000001 && income <= 10000000){
            return Risk_Categorisation_Parameter__mdt.getInstance('AnnualIncome_5').Value__c;
        } else if(income >= 10000001){
            return Risk_Categorisation_Parameter__mdt.getInstance('AnnualIncome_6').Value__c;
        }
        return '';
    }

    /**
    * @description This method get the income details
    * @param applicant
    * @return Decimal
    */
    @TestVisible
    private Decimal getIncomeDetails(Applicant__c applicant){
        // // MT-16886 - Added condition for Sole Proprietor to get Declared Annual Gross Income instead of Business Turnover - Amit Sagar
        // if (applicant.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && applicant.Constitution__c == GlobalConstants.SOLE_PROPRIETOR) {
        //     return applicant.Declared_Annual_Gross_Income__c;
        // }
        // // MT-16886-Ends
        if(applicant.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL){
            return applicant.Business_Turnover__c;
        } else{
            if(applicant.Loan__r.PL_Product_Type__c == GlobalConstants.PL_PRODUCT_TYPE_SAL_PL){
                return (applicant.Total_Monthly_Income__c != null ? applicant.Total_Monthly_Income__c : 0)*12;
            }
            else if(applicant.Loan__r.PL_Product_Type__c == GlobalConstants.PL_PRODUCT_TYPE_XPL || applicant.Loan__r.PL_Product_Type__c == GlobalConstants.PL_PRODUCT_TYPE_SUVIDHAPQ ){
                return (applicant.Applicant_Financials__r.size()>0 ? applicant.Applicant_Financials__r[0].ABB__c  : 0 ) * 12;
            } 
            else{
            	return applicant.Declared_Annual_Gross_Income__c;
            } 
        }
    }

    

    /**
    * @description This method Replace space with underscore
    * @param income
    * @return String
    */
    private String spaceReplacer(String text){
        if(String.isNotBlank(text)){
            return text.replaceAll(' ', '_').replaceAll('//', '_').replaceAll('-', '_');
        }
        return '';
    }
}