/**
 * @description       : This is wrapper class for Disbursal API
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 06-02-2024
 * @last modified by  : Rohit Goel
**/
public class LMSDisbursalWrapper {
	/**
	 * @description       : This is container for payee detail
	**/
		public class PayeeDetails {
			public String bpType;
			public String bpName;
			public String paymentAmount;
			public PaymentDetails paymentDetails;
			public Integer creditDays;
			public String paymentMode;
            public String otherCustomerType;
            public String otherPayeeName;
			public String customerId;
		}
		public String productProcessor;
		public String requestReferenceNumber;
		public String applicationId;
		public String operationType;
		public Boolean allowDeletionOfExistingEntry;
		public DisbursalOperation disbursalOperation;
		public List<DisbursalEntry> disbursalEntry;
		public List<ChargeReceiptMapping>chargeReceiptMapping;
		public List<ReceiptDetails> receiptDetails;
	/**
	 * @description       : This is container for payment detail
	**/
		public class PaymentDetails {
			public String subPaymentMode;
			// public Object inFavorOf;
			public String instrumentNumber;
			public String instrumentDate;
			// public Object printingBranch;
			// public Object tieUpBranch;
			public String beneficiaryName;
			public String beneficiaryAccountType;
			public String accountNumber;
			public String bankCode;
			public String branchCode;
			public String dealingBankId;
			public Boolean ignoreForPayment;
			public String ifscCode;
			public String dealingBankAccountNumber;
			public String dealingBankAccountName;
		}
	/**
	 * @description       : This is container for disbursal operation
	**/
		public class DisbursalOperation {
			public String disbursalRemarks;
			public Integer principalRecoveryFlag;
			public String startprincipalRecoveryOn;
			public String principalRecoveryAccountType;
		}
	/**
	 * @description       : This is container for Disbursal Entry
	**/
		public class DisbursalEntry {
			// public String disbursalId;
			public String disbursalAmount;
			public String bTloanAccountNumber;
			public String disbursalDate;
			public List<PayeeDetails> payeeDetails;
		}
	/**
	 * @description       : This is container for Deductible charges
	**/
		public class ChargeReceiptMapping{
			public String chargeId;	//5200479
			public String receiptId;
			public boolean isAdjustable;
			public String bpType;	//Dealer_Supplier
			public String receiptReferenceNumber;
			public Double receivingAmount; // receipt Amount
            public String fpId;
            public Integer entryNoForAdjustment;
		}
	/**
	 * @description       : This is container for Receipt Details
	**/
		public class ReceiptDetails{
			public String receiptReferenceNumber;
			public String paymentMode;
			public Integer recievedFrom;
			public String businessPartnerOrApplicantName;
			public String receiptNumber;
			public String receiptDate;
			public Double receiptAmount;
			public String instrumentNumber;
			public String instrumentDate;
			public Boolean isMicrBased;
			public String bank;
			public String bankBranch;
			public String remarks;
			public Boolean createReceiptFlag;
			public Integer dealingBankId;
			public String sourceAccountNumber;
			public String fundTransferRefNumber;
			public String subPaymentModeType;
			public String micrCode;
			public String channel;
			public String instrumentId;
			public String receiptId;
		}
		/**
		* @description This is the parse method to validate the json
		* @author Rohit Goel | 18-12-2023 
		* @param json 
		* @return LMSDisbursalWrapper 
		**/
		public static LMSDisbursalWrapper parse(String json) {
			return (LMSDisbursalWrapper) System.JSON.deserialize(json, LMSDisbursalWrapper.class);
		}
	}