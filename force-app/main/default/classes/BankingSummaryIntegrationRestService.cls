/**
** @author        Nikhil Kulkarni
** @date          12/05/2026
** @description   This class is used to store a Periodic Banking Summary JSON under Applicant Financials
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer                 Date            	Story          		Description
** --------------------------------------------------------------------------------------------
** Nikhil Kulkarni           12/05/2026             					Initial Version
**
*/
public without sharing class BankingSummaryIntegrationRestService implements IIntegrationCallback{

@TestVisible
private static BankingSummaryWrapper pbsWrapper;

@TestVisible
private static string applicationId;

@TestVisible
private static string applicantId;

@TestVisible
private static string appFinExtId;

/*******************************************************************************************************
 * @description Returns Integration_Checklist__c
 * @param  request        The REST request
 * @param  response       The REST response
 * @param  callbackChecklist  The Integration_Checklist__c object
 * @return Integration_Checklist__c
 */
public Integration_Checklist__c execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist) {
String requestBody = request.requestBody.toString();
String applicationId = handleBankingSummaryJson(requestBody, callbackChecklist);
CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(applicationId, 'BankingSummary');     
CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo, 'Successfully processed', false);  
response.responseBody = Blob.valueOf(new CustomAPIResponse(GlobalConstants.SUCCESS, data).toString());
return callbackChecklist;
}

/*******************************************************************************************************
 * @description  Processing the Request and storing the response.
 * @param  jsonString       String
 * @param  callbackChecklist  The Integration_Checklist__c object
 * @return String
 */
public string handleBankingSummaryJson(String jsonString, Integration_Checklist__c callbackChecklist) {
Map<string, Periodic_Banking_Summary__c>  pbsMap = new Map<string, Periodic_Banking_Summary__c>();
List<Periodic_Banking_Summary__c> pbsList = new List<Periodic_Banking_Summary__c>();
List<Applicant_Financials__c> appFinList = new List<Applicant_Financials__c>();
List<Applicant__c> appList = new List<Applicant__c>();
List<Applicant_Financials__c> existingAppfinList = new List<Applicant_Financials__c>();
try{
// Parse JSON to KYCWrapper
pbsWrapper = (BankingSummaryWrapper) JSON.deserialize(jsonString, BankingSummaryWrapper.class);
system.debug(pbsWrapper);
if(pbsWrapper.customerId != null){
	appList = [SELECT Id,Loan__c, External_Customer_Id__c
				FROM Applicant__c WHERE External_Customer_Id__c = :pbsWrapper.customerId WITH USER_MODE LIMIT 1];
if(appList.size()>0){

existingAppfinList = [SELECT Id,Applicant_Financial_Id__c,Is_Active__c,External_Customer_Id__c,Applicant__c  FROM Applicant_Financials__c  where Is_Active__c = true and External_Customer_Id__c = :pbsWrapper.customerId  WITH USER_MODE order by CreatedDate DESC];
applicantId = appList[0].Id;
applicationId = appList[0].Loan__c;
if(existingAppfinList.size() > 0){
	appFinExtId = existingAppfinList[0].Applicant_Financial_Id__c;
}
}
callbackChecklist.Loan__c = applicationId;
//get Account and overall details for Applicant Financials
if(pbsWrapper.AAResponse.response.account.size()>0){
	if(!existingAppfinList.isEmpty()){
		//commented these , these 3 fields are populated as part of FOS sync to Applicant Financial.
		//existingAppfinList[0].Account_Number__c = pbsWrapper.AAResponse.response.account[0].maskedAccountNumber;
		//existingAppfinList[0].Account_Type__c = pbsWrapper.AAResponse.response.account[0].accountType;
		existingAppfinList[0].Bank_Name__c = pbsWrapper.AAResponse.response.account[0].fipName;
		//existingAppfinList[0].Applicant_Account_Holder_Name__c = pbsWrapper.AAResponse.response.account[0].data.Profile.Holders.Holder[0].name;
		existingAppfinList[0].No_of_credits__c = pbsWrapper.AAResponse.response.analytics.overallAnalysis.totalCreditTxn;
		existingAppfinList[0].Amount_of_Credit__c = pbsWrapper.AAResponse.response.analytics.overallAnalysis.totalCreditAmount;
		existingAppfinList[0].No_of_debits__c = pbsWrapper.AAResponse.response.analytics.overallAnalysis.totalDebitTxn;
		existingAppfinList[0].Amount_of_Debit__c = pbsWrapper.AAResponse.response.analytics.overallAnalysis.totalDebitAmount;
		existingAppfinList[0].Number_of_Inward_Transactions__c = pbsWrapper.AAResponse.response.analytics.bounceAnalysis.overAllBounceAnalytics.totalIWBounceTxns;
		existingAppfinList[0].Number_of_Outward_Transactions__c = pbsWrapper.AAResponse.response.analytics.bounceAnalysis.overAllBounceAnalytics.totalOWBounceTxns;
		existingAppfinList[0].EMI_Bounce__c = pbsWrapper.AAResponse.response.analytics.bounceAnalysis.overAllBounceAnalytics.totalEmiBounceTxn;
		existingAppfinList[0].Avg_Bank_Balance__c = pbsWrapper.AAResponse.response.analytics.overallAnalysis.avgEodBalance;
		existingAppfinList[0].Salary_Credits__c = pbsWrapper.AAResponse.response.analytics.frequentCredits.salaryAnalysis.overall.totalAmount;
		
		appFinList.add(existingAppfinList[0]);
	}			

	if(appFinList.size()>0){
		update as system appFinList;
	}
	system.debug('appFinList '+appFinList);
}
//get monthly details for Periodic Banking Summary.
if(pbsWrapper.AAResponse.response.analytics != null && !appFinList.isEmpty()){
//get deatils for overall monthly analysis.
if(pbsWrapper.AAResponse.response.analytics.overallAnalysis.monthlyAnalytics.size()>0){
	for(monthlyAnalytics ma : pbsWrapper.AAResponse.response.analytics.overallAnalysis.monthlyAnalytics){
		Periodic_Banking_Summary__c pbsRec = new Periodic_Banking_Summary__c();
		pbsRec.Applicant_Financials__c = appFinList[0].Id;
		pbsRec.Year__c = ma.year;
		pbsRec.Month__c = ma.month;
		pbsRec.No_of_credits__c = ma.totalCreditTxn;
		pbsRec.Amount_of_Credit__c = ma.totalCreditAmount;
		pbsRec.Amount_Of_Debit__c = ma.totalDebitAmount;
		pbsRec.No_of_debits__c = ma.totalDebitTxn;
		pbsRec.Avg_Bank_Balance__c = ma.avgBalance;
		pbsRec.Salary_Credits__c = ma.totalSalaryAmount;
		pbsMap.put(pbsRec.Year__c + '-' + pbsRec.Month__c, pbsRec);											
	}
	
}
//get deatils for bounce overall monthly analysis.
if(pbsWrapper.AAResponse.response.analytics.bounceAnalysis.overAllBounceAnalytics.monthlyBounceAnalysis.size() > 0){
	for(monthlyBounceAnalysis mba : pbsWrapper.AAResponse.response.analytics.bounceAnalysis.overAllBounceAnalytics.monthlyBounceAnalysis){
		Periodic_Banking_Summary__c pbsRec = new Periodic_Banking_Summary__c();
		pbsRec = pbsMap.get(mba.year + '-' + mba.month);
		if(pbsRec != null){
			pbsRec.Number_of_Inward_Transactions__c = mba.totalIWBounceTxns;
			pbsRec.Number_of_Outward_Transactions__c = mba.totalOWBounceTxns;
			pbsRec.EMI_Bounce__c = mba.totalEmiBounceTxn;
		}
		pbsList.add(pbsRec);
	}
}
system.debug('pbsList '+pbsList);
if(pbsList.size()>0){
	insert as system pbsList;
}
} 
}
}Catch(Exception ex){
		List<Object> values = new List<Object>();
		values.add(' Application Id : '+applicationId);
		system.debug(applicationId);
		system.debug(ex.getMessage()+ex.getLineNumber());
		Log.error(ex.getMessage(), values, Log.SeverityType.High);
		throw ex; 
}finally{
		Log.saveLogs();
}
return applicationId;
}


// Wrapper Class to parse JSON
public class BankingSummaryWrapper{
public String customerId;	    //XXX
public AAResponse AAResponse;
}

class AAResponse{
public response response;
}

class response{
	public List<account> account;
	public analytics analytics;
}

class account {
public String maskedAccountNumber;	    //XXXXXXXXXX3168
public String linkRefNumber;	    //17631297-8304-4295-b0c2-9a63d6c6dcc5
public String fipName;	    //HDFC Bank
public String fipId;	    //HDFC-FIP
public String fiType;	    //DEPOSIT
public String accountType;	    //SAVINGS
public String referenceId;	    //f32b7355-a015-4d25-9000-f6e1fd5d1127
public data data;
}

class data {
public Profile Profile;
}

class Profile {
public Holders Holders;
}

class Holders {
public List<Holder> Holder;
public String type;	    //SINGLE
}

class Holder {
public String name;	    //NILESH VISHNU WADEKAR
public String dob;	    //1988-11-10
public String mobile;	    //9130359929
public String nominee;	    //REGISTERED
public String landline;	    // 
public String address;	    //SHREE KRIPA NAGAR,TALEGAON ROAD,JGATPURI,NASHIK,MAHARASHTRA,INDIA,422403
public String email;	    //nileshw52@gmail.com
public String pan;	    //AJDPV5242M
public String ckycRegistered;	    //NO
}


class analytics {
public overallAnalysis overallAnalysis;
public frequentCredits frequentCredits;
public bounceAnalysis bounceAnalysis;
}

class overallAnalysis {
public Double avgEodBalance;	    //6393.99
public Integer totalCreditTxn;	    //149
public Double totalCreditAmount;	    //809918
public Double avgCreditAmount;	    //5435.69
public Integer totalDebitTxn;	    //930
public Double totalDebitAmount;	    //809776.87
public List<monthlyAnalytics> monthlyAnalytics;
}

class monthlyAnalytics {
public string year;	    //2025
public Integer month;	    //7
public Double avgBalance;	    //6144.67
public Integer totalCreditTxn;	    //13
public Double totalCreditAmount;	    //110969
public Integer totalDebitTxn;	    //62
public Double totalDebitAmount;	    //94573.7
public Double totalSalaryAmount;	    //0
}

class frequentCredits {
public salaryAnalysis salaryAnalysis;
}

class salaryAnalysis {
public overall overall;
}

class overall {
public Double totalAmount;	    //66300
}

class bounceAnalysis {
public overAllBounceAnalytics overAllBounceAnalytics;
}

class overAllBounceAnalytics {
public Integer totalEmiBounceTxn;	    //25
public List<monthlyBounceAnalysis> monthlyBounceAnalysis;
public Integer totalIWBounceTxns;	    //25
public Integer totalOWBounceTxns;	    //0
}

class monthlyBounceAnalysis {
public string year;	    //2025
public Integer month;	    //7
public Integer totalEmiBounceTxn;	    //3
public Integer totalIWBounceTxns;	    //3
public Integer totalOWBounceTxns;	    //0
}

}