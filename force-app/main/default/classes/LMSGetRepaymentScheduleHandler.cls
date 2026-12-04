/**
** @author        Sayalee 
** @date          11/12/2023
** @description   This class is used to hit QR UDO API and get Base 64 content to pass for DO Document Generation
** Test class :   LMSGetRepaymentScheduleHandler
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      11/12/2023       UDBTEY-5489    Initial Version
**
*/
public without sharing class LMSGetRepaymentScheduleHandler {

    Id loanApplicationId; 
    Opportunity opp;
    String appNumber; // Stores the LMS Application Number
    public static Boolean allowOpportunityUpdate = TRUE;    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
     /**
     * @description Constructor of class , taking loan application as input
     * @author Rohit Goel | 07-31-2023 
     * @param loanApplication 
     * @param finalUpdate 
     **/
    public LMSGetRepaymentScheduleHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
    }
    
    /**
    * @description Skip DML
    * @author Pragya Awasthi | 07-19-2023 
    **/
    public static void deferDML(){
        skipDML = true;
    }
   
    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    This method is responsible for generating request if the minimal required inputs for that interface are already added into parameter
    This method will return request which is requared for the intigration
    * @author Rohit Goel | 07-19-2023 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList){
        if (recordList.isEmpty()) {
            return null;
        } else {
            // Rohit Goel : Added all the required objects.
            for (Object objParam : recordList) {
                if (objParam instanceof String ) {
                    appNumber = (String) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(appNumber)
        };
    }
    
     /**
     * remains
     * @description This is the main method where all the mapping for LMS is taking place.
     * @author Rohit Goel | 06-08-2023 
     * @return String 
     **/
    private String dataGenerator(String appNumber) {
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
        jsonObj.writeStringField('productProcessor', LMS_Mappings__mdt.getInstance('Product_Processor')?.Value__c); 
        jsonObj.writeStringField('applicationNumber', appNumber);
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
       
    /**
    * @description This method get document content from dms and create new integration checklist record everytime
    * @author Rohit Goel | 07-19-2023 
    * @param documentCheckList documentchecklist instance needs to 
    * 			provide with documentname, loanapplcationId/ApplicantId,document master details
    * @return IntegrationUtility.ResponseWrapper 
**/
    public IntegrationUtility.ResponseWrapper getRepaymentSchedule(){
        IntegrationUtility.ResponseWrapper response;
        
        // Unique Reference Id to be passed in the request
        Uuid uuId = new Uuid();    
        Opportunity loan = [Select Id, Application_Id__c, Application_Number__c 
                            From Opportunity 
                            Where Id = :loanApplicationId 
                            WITH SYSTEM_MODE LIMIT 1]; 
        
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.LMS_GET_REPAYMENT_SCHEDULE);
        utilityInstance = new IntegrationUtility(masterList[0]);
        String errorMessage = '';
        List < Sobject > updateRecords = new List < Sobject > ();
        try {
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                Loan__c = loan.Id,
                Integration_Master__c = masterList[0].Id,
                Is_Latest__c = true,
                Reference_ID__c = uuId.getValue());
            
            IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
            reqWrapper.captureRequestInAttachment = true;
            reqWrapper.captureResponseInAttachment = true;
            reqWrapper.method = masterList[0].Http_Method__c;
            reqWrapper.contentType = masterList[0].Content_Type__c;
            reqWrapper.request = (String)generateRequest(new List<Object>{loan.Application_Number__c}).get(0);
            LMSUpdateWrapper.parse(reqWrapper.request);
            reqWrapper.checklistRecord = newCheckListRecord;
            reqWrapper.masterRecord = masterList[0];
            IntegrationUtility utilityInstance = new IntegrationUtility();
            if (skipDML) { //MT-18857
                utilityInstance.deferDML();
            }
            response = utilityInstance.initiateCallout(reqWrapper);
            
            system.debug(LoggingLevel.INFO,'response---'+response.response);
            if(response != null && response.response != null){
                responseWrapper repaymentResponse = parse(response.response);
                if(response.statusCode == 200 && repaymentResponse.errorCode == null){
                    List<Repayment_Detail__c> details = [Select Id, Installment_Type__c, Bank_Rate__c, Rate__c, APR_With_INS__c, APR_Without_INS__c From Repayment_Detail__c
                                                         Where Loan_Application__c = :loan.Id WITH SYSTEM_MODE];
                    List<Repayment_Schedule__c> schedules = [Select Id,Repayment_Detail__c From Repayment_Schedule__c 
                                                             Where Repayment_Detail__c = :details[0].Id AND Is_Active__c = true
                                                             WITH SYSTEM_MODE];
                    For(Repayment_Schedule__c schedule : schedules){
                        schedule.Is_Active__c = false;
                    }
                    
                    for(repaymentScheduleAPIDetail schedule : repaymentResponse.repaymentScheduleAPIResponse.repaymentScheduleAPIDetails){
                        Repayment_Schedule__c repaymentSchedule = new Repayment_Schedule__c(
                            Repayment_Detail__c = details[0].Id,
                            Installment_Number__c = schedule.installmentNo,
                            Amount__c = Decimal.valueOf(schedule.installmentAmount.substringAfter (' ').replace(',','')),
                            //Date__c = Date.parse(schedule.installmentDate),
                            //LMSGetRepaymentScheduleHandler
                            Outstanding_Principal__c  = Decimal.valueOf(schedule.closingBalance.substringAfter (' ').replace(',','')),
                            Principal_Amount__c = Decimal.valueOf(schedule.principalAmount.substringAfter (' ').replace(',','')),
                            Interest_Amount__c = Decimal.valueOf(schedule.interestAmount.substringAfter (' ').replace(',','')),
                            Is_Active__c = true
                        );
                        // added to handle the instalment date to transform from MM/DD/YYYY to DD/MM/YYYY
                         String instalDate = schedule.installmentDate;
                         List<String> dateSplitList = instalDate.split('/');
                         Date instalmentDate;
                         if(dateSplitList !=null && dateSplitList.size() > 2){
                         	instalmentDate = Date.newInstance(Integer.valueOf(dateSplitList[2]), //YEAR
                                                              Integer.valueOf(dateSplitList[0]), // MONTH
                                                              Integer.valueOf(dateSplitList[1]) // DAY
                                                              );   
                         }
                         repaymentSchedule.Date__c = instalmentDate;
                         schedules.add(repaymentSchedule);
                    }
                    if(skipDML == false){
                        upsert as system schedules;
                    }
                    //Commented the below condition to update the Bank_Rate__c and Company_AIR__c for all the scenarios.
                    //if(details[0].Installment_Type__c == GlobalConstants.NONEQUATED_INSTALLMENT){
                        details[0].Bank_Rate__c = decimal.valueof(repaymentResponse.repaymentScheduleAPIResponse.irrDetails.INSTAL_MNTH_IRR.replaceAll('[ %]','')).setScale(2, RoundingMode.HALF_UP);
                        //details[0].Company_AIR__c = decimal.valueof(repaymentResponse.repaymentScheduleAPIResponse.customerIRR.subString(0,5));
                        details[0].Customer_AIR__c  =decimal.valueof(repaymentResponse.repaymentScheduleAPIResponse.accountingIRR.replaceAll('[ %]','')).setScale(2, RoundingMode.HALF_UP);
                    	details[0].APR_With_INS__c  = decimal.valueof(repaymentResponse.repaymentScheduleAPIResponse.irrDetails.APR_WITH_INS.replaceAll('[ %]','')).setScale(2, RoundingMode.HALF_UP);
                    	details[0].APR_Without_INS__c   = decimal.valueof(repaymentResponse.repaymentScheduleAPIResponse.irrDetails.APR_WITHOUT_INS.replaceAll('[ %]','')).setScale(2, RoundingMode.HALF_UP);
                        if(skipDML == false){
                            update as system details;
                        }
                    //}
                    if(allowOpportunityUpdate){
                         updateRecords.add(new Opportunity(id = loan.Id, LMS_Integration_Status__c = 'Repayment Api Success', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                    }
                   
                    
                }else{
                    // TODO error desc is where you will get actual errors
                    errorMessage = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + repaymentResponse.errorDesc;
                    updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                    if(allowOpportunityUpdate){
                    	updateRecords.add(new Opportunity(id = loan.Id, LMS_Integration_Status__c = 'Repayment API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                    }
                    System.debug(LoggingLevel.Info, 'Error Message -- < ' + errorMessage);
                }
            }        
        } catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
        } finally {
            Log.saveLogs();
            if (updateRecords.size() > 0) {
                //System.debug('updateRecords ' + JSON.serialize(updateRecords));
                if(allowOpportunityUpdate && !skipDML){                 
                    update as system updateRecords;
                   System.debug('@@@ list updated ' + updateRecords); 
                }     
            }
        }

        return response;
    }
    /**
    * @description Perform DML
    * @author Rohit Goel | 07-19-2023 
    **/
    public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
        }
    }
    
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class responseWrapper{
		public String errorCode;
		public String errorDesc;
		public repaymentScheduleAPIResponse repaymentScheduleAPIResponse;
        
	}
    
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class repaymentScheduleAPIResponse{
		public String accountingIRR;
		public String customerIRR;
		public String bankIRR;
		public String chargeSeparatelyAmt;
		public String APRWithINS;
		public String APRWithoutINS;
        public irrDetailsMap irrDetails;
		public List<repaymentScheduleAPIDetail> repaymentScheduleAPIDetails; 
	}
    
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class irrDetailsMap{
		public String APR_WITH_INS;
		public String APR_WITHOUT_INS;
        public String INSTAL_MNTH_IRR;
	}
    
    	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class repaymentScheduleAPIDetail{
		public Decimal installmentNo;
		public String installmentDate;
		public String installmentAmount;
        public String principalAmount;
		public String interestAmount;
		public string closingBalance;
		public string interestDays;
		public string tdsAmount;
        public string netOffTds;
	}
    
        /**
     * @description Returns the parsed JSON
     * @param  json structure to parse
     * @return response wrapper
     */
    public static responseWrapper parse(String json) {
        return (responseWrapper) System.JSON.deserialize(json, responseWrapper.class);
    }
    
        /**
     * @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
     * @author Rohit Goel | 06-08-2023 
     * @return Opportunity 
     **/
    private Opportunity getOpportunityInfo() {
        if (opp == null) {
                opp = [SELECT Id, Retry_Count__c, Name, Branch__r.Branch_Code__c, Requested_Loan_Amount__c, Branch__r.Name, 
                       			Tenure__c, EMI_Start_Date__c, Repayment_Mode__c, MMFSL_Executive_Name__c, Application_Number__c, 
                       			TA_Ref_No__c, DO_Number__c, DO_Issuance_Date__c, Secondary_Lead_Source_Code_Name__c 
                       from Opportunity where Id =: loanApplicationId 
                       WITH USER_MODE];
        }
        return opp;
    }
}