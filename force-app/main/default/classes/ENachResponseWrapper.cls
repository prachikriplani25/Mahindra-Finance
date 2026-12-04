/**
 * @description       : Response Wrapper for eNach
 * @author            : Apoorva
 * @group             : 
 * @last modified on  : 05-09-2023
 * @last modified by  : Apoorva
**/
public inherited sharing class ENachResponseWrapper {
    public String mandate_ref_no;
    public String trxn_no;
    public Decimal payment_amount;
    public Decimal enach_amount;
    public String status_desc;
    public String status;
    public String acceptance_ref_no;
    public String success_page;
    public String umn;
    public EnachRequest req;
    public String paymentinfo;
    public String consumer_ref_no;  //added by Pragya as part of UDBTEY- 1531
    public String created_date;     //added by Pragya as part of UDBTEY- 1531
    
    public class EnachRequest {
        public String payervpa;
        public String payername;
        public Decimal payment_amount;
        public String trxnno;
        public String product_name;
        public String enach_payment;
        public String DebitType;
        public String stdaln;
        public String redirecturl;
        public String responseurl;
        public String merchantid;
        public String subbillerid;
        public String UntilCancelled;
        public String MandateCategory;
        public String AccountHolderName;
        public String mobileno;
        public String emailid;
        public Decimal enach_amount;
        public String Bank;
        public String accountnumber;
        public String ifsc;
        public String AccountType;
        public String aadharNo;
        public String mandatestartdate;
        public String mandateenddate;
        public String pattern;
        public String pan;
        public String authenticationmode;
        public String consumer_ref_no;     //added by Pragya as part of UDBTEY- 1531
        public String created_date;        //added by Pragya as part of UDBTEY- 1531
    }
    
    /**
    * @description Method to parse the JSON
    * @author Rohit Goel | 07-20-2023 
    * @param json 
    * @return eNachResponseWrapper 
    **/
    public static eNachResponseWrapper parse(String json) { 
        return (eNachResponseWrapper) System.JSON.deserialize(json, eNachResponseWrapper.class);
    }
    
    
}