/**
 * @description       : This class is a wrapper class used to generate request to send to LMS.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 26-10-2023
 * @last modified by  : Rohit Goel
**/
public class LMSWrapper {

	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class LoanParameterDetail {
		public Integer advanceEmiDeducted;
		public String disbursalTo;
		public Integer disbursalType;
		public String dueDay;
		public Integer installmentMode;
		public Integer installmentType;
		public String interestChargeMethod;
		public Integer interestChargeType;
		public Double interestRate;
		public Integer interestRateType;
		public String interestStartDate;
		// public Integer numberOfAdvanceInstallments;
		// public Integer numberOfDisbursal;
		public Integer paymentFrequency;
		public Object productTypeCode;
		public String repayScheduleBasedOn;
		public SanctionedAmount sanctionedAmount;
		public Integer tenure;
		// public Integer upfrontInterestInMonths;
		public Integer numberOfAdvanceInstallments;
		
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class PersonInfo {
		public String gender;
		public String salutation;
		public String firstName;
		public String middleName;
		public String residentType;
		public String lastName;
		public Object mothersMaidenName;
		public String dateOfBirth;
		public String maritalStatus;
		public String constitutionCode;
		public String nationality;
		public String customerCategoryCode;
		public Object customerSegment;
		public Object religion;
		public Object relationshipType;
		public Object bankEmpId;
		public Object bankEmpName;
		public DynamicFormDetails[] dynamicFormDetails;
        public String householdType;
		public String householdNumber;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class DynamicFormDetails{
		public String dynamicFormName;
		public String dynamicFormData;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class SourcingDetail {
		public LoanInfo loanInfo;
		public LoanApplication loanApplication;
		public ApplicationDetails applicationDetails;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class CollateralDetails {
		public Integer collateralRole;
		public String collateralType;
		public String collateralSubType;
		public String assetType;
		public AssetDetail assetDetail;
		// public Object propertyDetail;
		// public Object depositCollateral;
	}

	public String productProcessor;
	public Boolean executeChecklist;
	public Object branchCode;
	public String userName;
	public String productTypeCode;
	// public Object ecmCaseId;
	// public Object ecmCaseNumber;
	public List<ApplicantInformation> applicantInformation;
	public LoanDetails loanDetails;
	// public Object cardLoanDetails;
	public Boolean moveToNextStageFlag;
	public String uniqueIdentifier;
	public List<RecieptDetails> recieptDetails;
	public List<InstrumentDetails> instrumentDetails;
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class AssetDetail {
		public String financeMode;
		public String assetModelCategory;
		public String make;
		public String model;
		public Object modelName;
		public Object assetVarient;
		public AssetCost assetCost;
		public AssetCost downPaymentAmount;
		public String boughtFrom;
		public DealerDetails dealerDetails;
		//public VehicleDetails vehicleDetails;
		public Object manufacturerAddress;
		// public List<InvoiceDetails> invoiceDetails;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class ApplicantInformation {
		public String partyRelationship;
		public Integer partyRole;
		public String customerType;
		public Integer isExistingCustomer;
		public String customerReferenceNumber;
		public String customerNumber;
		// public Object tanNumber;
		public String cifNumber;
		public String hostCifNumber;
		public PersonInfo personInfo;
		public List<IdentificationDetails> identificationDetails;
		public List<AddressDetails> addressDetails;
		public CommunicationDetails communicationDetails;
		public List<OccupationInfo> occupationInfo;
		public Object yearsInTotalOccupation;
		public Object monthsInTotalOccupation;
		//public NonIndvCust nonIndvCust; // RG : Added for Sole Propreitor
	}
	/**
	 * @description       : Inner class to construct JSON object for Sole Prop
	**/
	public class NonIndvCust {
		public List<ContactPerson> contactPerson;
		public InstitutionInfo institutionInfo;
	}
	/**
	 * @description       : Inner class to construct JSON object for Sole Prop Entity
	**/
	public class InstitutionInfo {
		public String instName;
		public String incorporationDate;
		public String registrationType;
		public String registrationNumber;
		public String registrationExpiryDate;
		public String constitution;
		public String industryClasfctn;
		public String industry;
	}

	/**
	 * @description       : Inner class to construct JSON object for Sole Prop Entity
	**/

	public class ContactPerson {
		public String salutationType;
		public String name;
		public String position;
		public List<PhoneNumber> phoneNumber;
		public List<AddressDetails> address;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class ApplicationCharges {
		public Integer chargeId;
		public Boolean isAmountBased;
		public Integer chargeRate;
		public EffectiveChargeAmount effectiveChargeAmount;
		public Boolean chargeNotApplicableInCAS; 
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class EffectiveChargeAmount {
		public String currencyCode;
		public Double value;
		public String baseCurrencyCode;
		public Double baseValue;
		public Boolean validCurrency;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class OccupationInfo {
		public String occupationType;
		public Object employerCode;
		public String natureOfBusiness;
		public String industry;
		public Object employmentStatus;
		public Object organizationName;
		public Object natureOfProfession;
		public Object natureOfOccupation;
		public Object departmentName;
		public Object designation;
		public Object employeeNumber;
		public Integer isMajorEmployment;
		public Integer yearsInProfession;
		public Object employmentType;
		public MonthlyIncome monthlyIncome;
		public Object subIndustry;
		public Integer yearsInJob;
		public Integer monthsInJob;
		public String occupationCode;
		public String profession;
		public String contractExpiryDate;

	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class MonthlyIncome {
		public String currencyCode;
		public Double value;
		public String baseCurrencyCode;
		public Double baseValue;
		public Boolean validCurrency;
	}

	// Not used for new assets
	// public class VehicleDetails {
	// 	public Object chassisNumber;
	// 	public String engineNumber;
	// 	public Object fipNumber;
	// 	public Object delieveryDate;
	// 	public Object registrationNumberBlockOne;
	// 	public Object registrationNumberBlockTwo;
	// 	public Object registrationNumberBlockThree;
	// 	public Object registrationNumberBlockFour;
	// 	public Object isSpecialRegistrationNumberNumber;
	// 	public Object registrationNumber;
	// 	public Object registrationDate;
	// 	public Object registrationNameOf;
	// 	public Object registrationExpiryDate;
	// 	public Object rcRecievedDate;
	// 	public Object yearOfManufacturer;
	// 	public Object color;
	// 	public Object colorType;
	// 	public Object state;
	// 	public Object vehicleCapacity;
	// 	public Object assetLife;
	// 	public Object assetAge;
	// 	public Object fuelPumpNo;
	// 	public Object odometerReading;
	// 	public Object hourMeterReading;
	// 	public Object minutesMeterReading;
	// 	public Object assetNumber;
	// 	public Object noOfOwners;
	// 	public Object roadTax;
	// 	public Object exShowRoomPrice;
	// 	public Object registrationTransportOffice;
	// 	public Object discountByDealer;
	// 	public Object discountByDSA;
	// 	public Object discountByManufacturer;
	// 	public Object assetInsured;
	// 	public Object preferredValuationDate;
	// 	public Object preferredValuationTime;
	// }
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class RecieptDetails {
		public String paymentMode;
		public Integer recievedFrom;
		public String businessPartnerName;
		public String recieptNumber;
		public String recieptDate;
		public EffectiveChargeAmount recieptAmount;
		public String channel;
		public String instrumentNumber;
		public String instrumentDate;
		public Boolean isMicrBased;
		public Object micrCode;
		public String bank;
		public String bankBranch;
		public Object subPaymentModeType;
		public Boolean createReceiptFlag;
		public String instrumentId;
		public Object dealingBankId;
		public String remarks;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class DealerDetails {
		public String dealer;
		public String showroomName;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class SanctionedAmount {
		public Integer baseValue;
		public String currencyCode;
		public Boolean validCurrency;
		public Integer value;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class ApplicationDetails {
		public String loanApplicationType;
		public String officer;
		public String sourcingChannel;
		public String sourcingBranch;
		public String applicationFormNumber;
		// public Object employeeName;
		// public Object employeeNumber;
		//public Object showroom;
		// public Object dealer;
	}

	// public class InvoiceDetails {
	// }
/**
 * @description       : Inner class to construct JSON object.
**/
	public class AddressDetails {
		public String landMark;
		public String addressType;
		public String country;
		public String addressLine1;
		public Object addressLine2;
		public Object addressLine3;
		public String zipcode;
		public String state;
		public String accomodationType;
		public Integer yearsInCurrentCity;
		public Integer monthsInCurrentCity;
		public Integer yearsInCurrentAddress;
		public Integer monthsInCurrentAddress;
		public String city;
		public Integer primaryAddress;
		public String residenceType;
		public List<PhoneNumber> phoneNumber;
		public String region;
		public Object poBox;
		public Object district;
		public Object area;
		public Object street;
		public Object taluka;
		public Object village;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class LoanAmountRequested {
		public String currencyCode;
		public Integer value;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class InstrumentDetails {
		public String effectiveDate;
		public String expiryDate;
		//public InstrumentDetailAutoDebit instrumentDetailAutoDebit; //TODO comment.
		public instrumentDetailNACH instrumentDetailNACH;
		public String instrumentType;
		public Integer noOfInstallments;
		public String receivedFromUri;
	}

	
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class AssetCost {
		public String currencyCode;
		public Integer value;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class LoanDetails {
		public SourcingDetail sourcingDetail;
		public List<CollateralDetails> collateralDetails;
		public LoanParameterDetail loanParameterDetail;
		public List<ApplicationCharges> applicationCharges;
	}

	// comment auto debit part
	// public class InstrumentDetailAutoDebit {
	// 	public String accountName;
	// 	public String accountNumber;
	// 	public String accountType;
	// 	public String bankCode;
	// 	public String branchCode;
	// 	public String barCode;
	// 	public SanctionedAmount capAmountInitiated;
	// 	public String custodianType;
	// 	public String ifscCode;
	// 	public String mandateNature;
	// 	public String mandateType;
	// 	public String micrCode;
	// 	public Integer repaymentContribution;
	// 	public Integer repaymentTowards;
	// 	public String verificationStatus;
	// 	public String verifiedBy;
	// 	public Integer autoDebitCollectedType;
	// }
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class InstrumentDetailNACH {
		public String accountName;
		public String accountNumber;
		public String accountType;
		public String bankCode;
		public String branchCode;
		//public String barCode;
		public SanctionedAmount capAmountInitiated;
		public String custodianType;
		public String ifscCode;
		public String mandateNature;
		public String mandateType;
		public String micrCode;
		public Integer repaymentContribution;
		public Integer repaymentTowards;
		public String verificationStatus;
		public String verifiedBy;
		public Integer nachCollectedType;
		public String referenceNumber;
	}

	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class LoanApplication {
		public String loanBranch;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class PhoneNumber {
		public String phoneType;
		public String extension;
		public String isdCode;
		public String phoneNumber;
		public String countryCode;
		// public String stdCode;
	}
	// public class PhoneNumber_Z {
	// 	public String phoneType;
	// 	public Object extension;
	// 	public String isdCode;
	// 	public String phoneNumber;
	// 	public String countryCode;
	// 	public String stdCode;
	// }
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class LoanInfo {
		//public Object endUseOfLoan;
		public LoanAmountRequested loanAmountRequested;
		public String loanPurpose;
		public String productCode;
		public String schemeCode;
		public Double requestedRate;
		public Integer requestedTenure;
        Public String fundedFor;
		//public Object fundedFor;
		// public Object chassisApplicationNum;
		// public Object chassisColateralId;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class IdentificationDetails {
		public String identificationType;
		public String identificationNumber;
		public String issuingCountry;
		public Boolean isRefNumber;
		public String referenceNumber;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class CommunicationDetails {
		public List<PhoneNumber> phoneNumber;
		public String primaryEmailId;
	}

	/**
	* @description : Method to parse the JSON.
	* @author Rohit Goel | 07-19-2023 
	* @param json 
	* @return LMSWrapper 
	**/
	public static LMSWrapper parse(String json) {
		return (LMSWrapper) System.JSON.deserialize(json, LMSWrapper.class);
	}
}