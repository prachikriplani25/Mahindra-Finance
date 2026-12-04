/**========================================================================================
* Name: LMSLanWrapper
* @description This class is a wrapper class used to generate request to fetch LAN No.
* @date [17/07/2023]
* @author Pragya Awasthi 
===========================================================================================*/
public class LMSLanWrapper {
    public Object acknowledgement;
	public String responseCode;
	public Object responseString;
	public List<Payload> payload;

	public class Payload {
		public String loanAccountNumber;
		public String applicationId;
		public String currencyIsoCode;
		public String customerNumber;
		public String applicationFileNumber;
		public Object hostCifNumber;
		public String productCode;
		public String productName;
		public String schemeCode;
		public String schemeName;
		public String contractType;
		public Object contractSubType;
		public Object offeringType;
		public String disbursalDate;
		public Integer financedAmount;
		public Integer tenure;
		public String tenureUnit;
		public Integer finalSanctionedAmount;
		public String maturityDate;
		public String loanStatus;
	}
	/**
	 * @description parse the string
	 * @param json
	 * @return wrapper
	 */
    public static LMSLanWrapper parse(String json) { 
        return (LMSLanWrapper) System.JSON.deserialize(json, LMSLanWrapper.class);
    }
}