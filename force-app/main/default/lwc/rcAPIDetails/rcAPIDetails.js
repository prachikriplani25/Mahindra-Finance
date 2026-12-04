import { LightningElement,api } from 'lwc';
import DEALER_CODE_FIELD from '@salesforce/schema/Loan_Asset__c.Dealer_Broker_Code__c';
import DEALER_END_DATE_FIELD from '@salesforce/schema/Loan_Asset__c.Dealer_End_Date__c';
import NO_OF_BUSINESS_DONE_FIELD from '@salesforce/schema/Loan_Asset__c.Number_Of_Business_Done__c';
import RC_AMOUNT_PENDING_FIELD from '@salesforce/schema/Loan_Asset__c.RC_Amount_Pending__c';
import RC_COUNT_FIELD from '@salesforce/schema/Loan_Asset__c.RC_Count__c';
import RC_MAX_DAYS_FIELD from '@salesforce/schema/Loan_Asset__c.RC_Max_Allowable_Limit_Days__c';
import RC_PENDING_FIELD from '@salesforce/schema/Loan_Asset__c.RC_Pending__c';
import RC_UPDATED_FIELD from '@salesforce/schema/Loan_Asset__c.RC_Updated__c';
import TOTAL_RC_AMOUNT_FIELD from '@salesforce/schema/Loan_Asset__c.Total_RC_Amount__c';
import AGING_DAYS_FIELD from '@salesforce/schema/Loan_Asset__c.Aging_Days__c';


export default class RcAPIDetails extends LightningElement {

   @api loanAssetRecordId;
   objectApiName = 'Loan_Asset__c';
   dealerCode = DEALER_CODE_FIELD;
   dealerEndDate = DEALER_END_DATE_FIELD;
   noOfBusinessDone = NO_OF_BUSINESS_DONE_FIELD;
   rcPendingAmount = RC_AMOUNT_PENDING_FIELD;
   rcCount = RC_COUNT_FIELD;
   rcMaxDays = RC_MAX_DAYS_FIELD;
   rcPending = RC_PENDING_FIELD;
   rcUpdated = RC_UPDATED_FIELD;
   totalRCAmount = TOTAL_RC_AMOUNT_FIELD;
   agingDays = AGING_DAYS_FIELD;
}