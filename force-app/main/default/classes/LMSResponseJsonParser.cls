/**
** @author        Ashok
** @date          05/06/2023
** @description   This class is used as JSON Parser for PennyDropRestServiceHandler class
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Ashok Reddy          05/06/2023      UDBTEY-1300     Initial Version
**
*/
public class LMSResponseJsonParser {

	public String applicationNumber;
	public Integer applicationId;
	public List<SplitIds> splitIds;
	public String customerNumber;
	public String cifNumber;
	public String collateralNumber;
	public List<CollateralSplitIdMappings> collateralSplitIdMappings;
	public Double interestRate;
	public SanctionedAmount sanctionedAmount;
	public Integer tenure;
	public SanctionedAmount installmentAmount;
	public List<SplitIds> vapDetailResponse;
	public List<SplitIds> appChargesResponse;
	public String groupId;
	public List<SplitIds> noteIds;
	public List<InstrumentDetailsResponse> instrumentDetailsResponse;
	public List<CustomerCreatedDetails> customerCreatedDetails;
	public String mandatoryDocMessage;
	public String errorCode;
	public String errorDesc;
	public String status;
	public String customerLimitResponse;
	public String warningMessage;
	public String responseAdditionalData;
	public String appReferenceNumber;
	public String borrowerReceiptId;
	public String valuationCertificateId;
	public List<SplitIds> ornamentImageDetails;

	/**
	* @description CollateralSplitIdMappings wrapper
	**/
	public class CollateralSplitIdMappings {
		public String collateralNumber;
		public String splitIds;
	}

	/**
	* @description SanctionedAmount wrapper
	**/
	public class SanctionedAmount {
		public String currencyCode;
		public Double value;
		public String baseCurrencyCode;
		public Double baseValue;
		public Boolean validCurrency;
	}

	/**
	* @description InstrumentDetailsResponse wrapper
	**/
	public class InstrumentDetailsResponse {
		public String customer;
		public String instrumentType;
		public Integer referenceId;
		public SanctionedAmount amount;
		public String ifscCode;
		public String bankBranchCode;
		public String accountNumber;
	}
 	/**
	* @description InstrumentDetailsResponse wrapper
	**/
	public class SplitIds {
	}

	/**
	* @description CustomerCreatedDetails wrapper
	**/
	public class CustomerCreatedDetails {
		public String customerReferenceNumber;
		public String customerNumber;
		public String cifNumber;
		public String customerName;
	} 
    /**
	* @description To parse the JSON
	* @param json
	* @return LMSResponseJsonParser
	**/
	public static LMSResponseJsonParser parse(String json) {
		return (LMSResponseJsonParser) System.JSON.deserialize(json, LMSResponseJsonParser.class);
	}
}