/**
** @author        Deepesh Bansal 
** @date          13/10/2025
** @description   This class is used for deserializing ECC API response
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       13/10/2025       MT-12666    Initial Version
**
*/
public class ECCAPIResponseWrapper{
	public cls_data[] data;
	public class cls_data {
		public String HPA_NO;	//9076215
		public String NPA_IND;	//N
		public String NAME;	//DASHRATH BHAI NAVGHANBHAI MUND
		public String BILL1;	//14900.0
		public String REFINANCE;	//N
		public String AGE;	//0.0
		public String MAX_AGE_PRVMON;	//0
		public String OD_AMOUNT;	//0.0
		public String BRANCH_NAME;	//VAT
		public String SOH;	//298000.0
		public String SOH_DT;	//2025-10-31 00:00:00
		public String LST_RCPTDT;	//2025-10-05 00:00:00
		public String TENURE;	//49.0
		public String REGNO;	//GJ27EC9233
		public String ENGNO;	//331008SFD01815
		public String CHSNO;	//MBNAK48AAPTD58935
		public String ACC_IRR;	//14.9000
		public String LST_RCPTNO;	//141533
		public String RCPT_TYPE;	//ECS
		public String PRDCTY;	//M
		public String AFC_RECEIVABLE;	//29
		public String AFC_RECEIVED;	//0.00
		public String FUTCNT;	//20
		public String ACCT_YYYYMM;	//202305
		public String MIS_SECTOR;	//FES
		public String BUS_VERTICAL;	//BFE
		public String BUS_VERTICAL_NAME;	//FES
		public String COLL_VERTICAL;	//CCC
		public String ASSET_CD;	//99244
		public String LSTDATE;	//2027-06-05 00:00:00
		public String INST_CD;	//ACH
		public String MKTG_EXEC;	//27043336
		public String Sector;	//TRACTOR
		public String HPA_DATE;	//2023-05-31 00:00:00
		public String STATUS;	//L
		public String DUE_DATE;	//05-10-2025
		public String REPO;	//0
		public String REPO_RELESE;	//0
		public String Number_of_Instalment_Pending;	//20
		public String MOBILE_NO;	//9033020079
		public String Sub_Status_Desc;	//LIVE
		public String ENTITY_TYPE;	//CUSTOMER
		public String CONTRACT_STATUS;	//L
		public String CLUSTER_ID;	//60018056278
		public String PARENT_LOAN_REPAYMENT_ACCOUNT;	//CUSTOMER
		public String Role_in_existing_contract;	//APPLICANT
		public String kyc_applicable;	//Y
		public String APPL_NO;	//7803430198.0
		public String GENDER;	//MALE
		public String DATE_OF_BIRTH;	//21/09/2002
		public String MARITAL_STATUS;	//MARRIED
		public String CONSTITUTION;	//INDIVIDUAL
		public String PREFERED_LANGUAGE;	//GUJARATI
		public String CUSTOMER_SEGMENT;	//OTHER PROFILE
		public String EDUCATIONAL_QUALIFICATION;	//10 PASSED
		public String NO_OF_DEPENDENTS;	//3
		public String NO_OF_EARNING_MEMBERS;	//1
		public String Customer_code;	//22286760
		public String INCOME_SOURCE;	//OTHER PROFILE
		public String Total_Loan_account_linked;	//5
		public String Linked_Loan;	//1
		public String Size_Of_Fleet;	//5
		public String NPA_INDICATOR_DPD;	//N
		public String MAX_AGE_12MON;	//0
		public String MAX_DPD;	//2
		public String MAX_AGE_6MON;	//0
		public String MAX_AGE;	//0.0
		public String CD;	//14900.0
		public String Disposal_Flag;	//Yes
		public String CHILD_CONTRACT;	//10904039
		public String PARENT_CONTRACT;	//9076215
		public String REFINANCE_AMOUNT;	//135000.0
		public String CONTRACT_TYPE;	//Parent
		public String APPLICATION_DATE;	//2023-05-31 00:00:00
		public String APPLICATION_NUMBER;	//7803430198
		public String acct_irr;	//14.9
		public String FIN_AMOUNT;	//535000.0
		public String FIN_CHARGE;	//180200.0
		public String WSERIAL_NO;	//7803430198.0
		public String remaining_soh;	//-41
		public String soh_percentage;	//41.67
		public Integer Minimum_Instalment;	//14900
		public String BAD_DEPT;	//no
		public String CHILD_LOAN_SOH;	//124950.0
		public String CHILD_LOAN_TENURE;	//18.0
		public String CHILD_LOAN_LSTDATE;	//2027-01-04 00:00:00
		public String CHILD_LOAN_LST_RCPTDT;	//2025-10-05 00:00:00
		public String CHILD_LOAN_FIN_AMOUNT;	//135000.0
		public String Number_of_Instalment_Pending_in_the_Child_Loan;	//14
		public String CD_Child_Loan;	//8925.0
		public String Linked_AFC;	//0
		public String CHILD_CONTRACT_FUTCNT;	//14
		public String CHILD_CONTRACT_PRDCTY;	//M
		public String CHILD_CONTRACT_REMAINING_SOH;	//-76.78
		public String CHILD_CONTRACT_STATUS;	//L
		public String CHILD_MINIMUM_INSTALMENT;	//8925.0
		public String CHILD_NPA_IND;	//N
		public String CHILD_OD_AMOUNT;	//0.0
		public String CHILD_SOH_PERCENTAGE;	//77.78
		public String CHILD_STATUS;	//L
		public String AADHAR_CARD_NO;	//5204
		public String PAN_CARD_NO;	//HQGPM4025Q
		public String ID_PROOF_NAME;	//AADHAR_CARD_NO
		public String ID_PROOF_NUMBER;	//5204
		public String ADDR_PROOF_NUMBER;	//5204
		public cls_address_field[] address_field;
		public String Communication_Flag;	//Yes
		public String AGE_CNT_DPD;	//0
		public String OTSTD_AFC_CHR;	//29
		public String CO_APPLICANT_FLAG;	//0
		public String GUARANTOR_FLAG;	//0
		public String AST_CATEGORY;	//VEHICLES
		public String AM_SHORT_DESC;	//SWARAJ TRACTOR 735 FEE
		public String MAKE;	//MAHINDRA & MAHINDRA LTD (FES) 
		public String ENERGY;	//DIESEL
		public String MIS_GROUP_MM;	//SWARAJ TRACTOR
		public String MIS_PRODUCT;	//FES - M&M SWARAJ
		public String MIS_SUB_PRODUCT;	//TRACTOR 
		public String AST_STYPE;	//735 FEE
		public String OEM;	//MAHINDRA & MAHINDRA LTD (FES) 
		public String EXEC_DESIGNATION;	//SENIOR MANAGER -X BUCKET CALL CENTRE MANAGEMENT
		public String EXEC_DEPT_NAME;	//427
		public String EXEC_SAP_CODE;	//27043336
		public String EXEC_DIVISION;	//X BUCKET CALL CENTRE MANAGEMENT
		public String YEAR_OF_MFR;	//2023
		public String REGISTRATION_TYPE_USAGE;	//COMMERCIAL- INDIVIDUAL
		public String RELIGION;	//HINDU
		public String EXISTING_CKYC_NUMBER;	//20001074306842
		public String HOUSE_OWNERSHIP;	//FAMILY OWNED
		public String CUSTOMER_NAME;	//MUDHVA DASHRATHBHAI
		public String DEBIT_ACCOUNT_NO;	//10099075885
		public String BANK_NAME;	//IDFC BANK LTD
		public String BENEFICIARY_NAME;	//MAHINDRA FINANCE
		public String BANKING_BRANCH_NAME;	//VASTRAL
		public String ACCOUNT_TYPE;	//SAVING
		public String IFSC_CODE;	//IDFB0040309
		public String Bank_Account;	//Yes
		public String ASSET_COST;	//650000
		public String FIN_AMOUNT_ACTIVE;	//535000.0
		public String DPD_Instance_SOA;	//1
		public String SRC_SYSTEM_NAME;	//Autofin
		public String api_refresh_date;	//2025-10-06 15:42:43
	}
	class cls_address_field {
		public String ADDRESS_TYPE;	//COMMUNICATION ADDRESS
		public String DISTRICT;	//AHMADABAD DIST
		public String PINCODE;	//382445
		public String STATE;	//GUJARAT                                           
		public String TALUK;	//AHMADABAD CITY TLK
		public String TOWN_OR_CITY_OR_VILLAGE;	//VINZOL
	}
}