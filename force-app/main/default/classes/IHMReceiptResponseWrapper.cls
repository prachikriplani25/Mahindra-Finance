/**
** @author        Deepesh Bansal
** @date          05/01/2026
** @description   This class is used in IHMReceiptIntegrationHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       05/01/2026       DN-305      Initial Version
**
*/
public class IHMReceiptResponseWrapper{
	public String status;	//success
	public String applicatonNumber;	//MT1234567890
	public cls_data[] data;
	public class cls_data {
		public String loanApplicationNumber;	//00100001234
		public cls_receiptsDetails[] receiptsDetails;
	}
	public class cls_receiptsDetails {
		public String receiptNumber;	//1000000181362
		public String receiptDate;	//2025-12-30T19:20:01.927654
		public String voucherNumber;	//HFQ/R25IT/6645
		public String type;	//Credit
		public Decimal totalAmount;	//271535
		public String instrumentType;	//ELECTRONIC_FUND_TRANSFER
		public String instrumentNumber;	//FT3589263742
		public String instrumentDate;	//2025-12-30T19:20:01.927648
		public String ifscCode;	//HDFC0000240
		public String bankName;	//HDFC BANK LTD
		public String bankBranch;	//MUMBAI - SANDOZ HOUSE
		public String referenceType;	//Application Number
		public String tcCode;	//HFQ
		public String valueDate;	//2025-12-24T19:20:01.927727
		public String pisDate;	//2025-12-24T19:20:01.92775
		public String pisNumber;	//FT3589263742
		public Decimal totalIhmAmount;	//271535
		public String amountInWords;	//Rupees Two Lakh Seventy One Thousand Five Hundred Thirty Five Only
		public Decimal balanceAmount;	//0
		public cls_allocationBreakupDetails[] allocationBreakupDetails;
	}
	public class cls_allocationBreakupDetails {
		public String transactionCode;	//5000000
		public String transactionDescription;	//PROCESSING FEE
		public Decimal paidAmount;	//7000
		public String loanApplicationNumber;
	}

}