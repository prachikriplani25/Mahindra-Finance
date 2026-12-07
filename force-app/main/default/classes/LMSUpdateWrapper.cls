/**
 * @description       : This is wrapper class for LMS UpdateApplication API
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 26-02-2024
 * @last modified by  : Rohit Goel
**/
public class LMSUpdateWrapper {
	public Boolean executeChecklist;
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class UpdateLoanDetails {
		public LoanParameterDetail loanParameterDetail;
		public SourcingDetail sourcingDetail;
		public List<ApplicationCharges> applicationCharges;
		public List<CollateralDetails> updateCollateralDetails;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class CollateralDetails {
		public Integer collateralRole;
		public String collateralType;
		public String collateralSubType;
		public String assetType;
		public AssetDetail updateAssetDetail;
		public String collateralNumber;
		// public Object propertyDetail;
		// public Object depositCollateral;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class AssetDetail {
		public String financeMode;
		public String assetModelCategory;
		public String make;
		public String model;
		public String modelName;
		public String assetVarient;
		public AssetCost assetCost;
		public AssetCost downPaymentAmount;
		public String boughtFrom;
		public DealerDetails dealerDetails;
		public VehicleDetails vehicleDetails;
		public String manufacturerAddress;
		// public List<InvoiceDetails> invoiceDetails;
		public List<UpdateAccessoryDetails> updateAccessoryDetails; // UDBTEY 9271
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class DealerDetails {
		public String dealer;
		public String showroomName;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class AssetCost {
		public String currencyCode;
		public Integer value;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class SourcingDetail {
		public LoanInfo loanInfo;
		public LoanApplication loanApplication;
		public ApplicationDetails applicationDetails;
		public List<DynamicFormDetails> dynamicFormDetails;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class LoanApplication {
		public String loanBranch;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class DynamicFormDetails {
		public String dynamicFormName;
		public String dynamicFormData;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class ApplicationDetails {
		public String sourcingChannel;
		public String sourcingBranch;
		public String showroom;
		public String officer;
		public String loanApplicationType;
		public String employeeNumber;
		public String employeeName;
		public String dealer;
		public String applicationFormNumber;
        public String referralcode;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class LoanInfo {
		public String schemeCode;
		public Integer requestedTenure;
		public Double requestedRate;
		public String productCode;
		public String loanPurpose;
		public AmountField loanAmountRequested;
		public AmountField topUpAmount;
		public String fundedFor;
		public String endUseOfLoan;
		public String chassisColateralId;
		public String chassisApplicationNum;
        public String reason;
        public String loanPurposeDesc;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class AmountField {
		public Integer value;
		public String currencyCode;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class LoanParameterDetail {
		public Integer advanceEmiDeducted;
		public String disbursalTo;
		public Integer disbursalType;
		public String dueDay;
		//public Object emi;
		public Integer installmentMode;
		public Integer installmentType;
		public String interestStartDate;
		public Integer numberOfDisbursal;
		public Integer numberOfAdvanceInstallments;
		public Integer paymentFrequency;
		public String repayScheduleBasedOn;
		public AmountWrapper sanctionedAmount;
		public Integer tenure;
		public Integer tenureType;
		public String interestChargeMethod;
		public Double interestRate;
		public Integer interestRateType;
		public Boolean runRateRefresh;
		public Boolean resetLoanParameter;
		public Boolean fillParameterFromRepaySchedule;
		public Integer brokenHandling;
		public Integer interestCharged;
		public Integer interestChargeType;
		public Integer reCalculateRV;
		public Boolean upfrontInterest;
		public Integer upfrontInterestInMonths;
        Public String gradedBasedOn; //added as part of MT-2724
        public List<GradeSlabParam> gradeSlabParam; //added as part of MT-2724
		//public Object anchorType;
		// Added as part of MT-3481 story
		public Integer moratorium;
        public Integer moratoriumInDays;
        public String moratoriumHandling;
        public Integer moratoriumType;
        public Integer creditDays;
        public String firstInstallmentDate;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class ApplicationCharges {
		public Integer chargeId;
		public Boolean isAmountBased;
		public Integer chargeRate;
		public EffectiveChargeAmount effectiveChargeAmount;
		public Boolean chargeNotApplicableInCAS; 
		public String chargeAdjustmentType;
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
	 * @description : Inner class to construct JSON object.
	**/
	public class AppParameter {
		public String productProcessor;
		public String applicationNumber;
		public String productTypeCode;
		// public Object requestReferenceNumber;
		// public Object limitReferenceNumber;
		public String branchCode;
		public String userName;
		// public Object ecmCaseId;
		// public Object ecmCaseNumber;
		public Boolean moveToNextStageFlag;
		// public String stageName;
	}
     /**
	 * @description : Inner class to construct JSON object.
	**/
    public class PSLCategory {
        public Boolean isPSLcategoryApplicable;
        public String pslCriteria;
        public String pslCode;
        public String pslcategoryPRIType;
        public String pslcategoryBSR1AType;
        public String reasonforPSL;
    }
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class contactPerson{
        public String gender;
		public String salutationType;
        public String firstName;
		public String middleName;
		public String lastName;
		public String position;
		public List<PhoneNumber> phoneNumber;
        public String emailAddress;
		public List<AddressDetails> addressDetails;
		public Boolean primaryContact;
        public DynamicFormDetails[] dynamicFormDetails;
        public String corporateSignatoryFlag;
        public String dateOfBirth;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class PersonInfo {
		public String salutation;
		public String residentType;
		public String religion;
		public String relationshipType;
		public String nationality;
		public String mothersMaidenName;
		public String middleName;
		public String maritalStatus;
		public String lastName;
		public String gender;
		public String firstName;
		public String dateOfBirth;
		public String customerSegment;
		public String customerCategoryCode;
		public String constitutionCode;
		public DynamicFormDetails[] dynamicFormDetails;
        public String householdType;
		public String householdNumber;
        public ImageDetails imageDetails;
		// public String bankEmpName;
		// public String bankEmpId;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class ImageDetails {
		public String reference;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class UpdateIdentificationDetails {
		public IdentificationDetails identificationDetails;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class CustomerParameter {
		public String partyRelationship;
		public Integer partyRole;
		public String customerType;
		public Integer isExistingCustomer;
		public String customerNumber;
		public String cifNumber;
		public String hostCifNumber;
        public String customerReferenceNumber;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	// public class SanctionedAmount {
	// 	public String currencyCode;
	// 	public Integer value;
	// 	public String baseCurrencyCode;
	// 	public Integer baseValue;
	// 	public Boolean validCurrency;
	// }
	public AppParameter appParameter;
    public List<PSLCategory> pslCategory;
	public List<CustomerDet> customerDet;
	public UpdateLoanDetails updateLoanDetails;
	//public List<InstrumentDetails> instrumentDetails; // needs to be removed
	public List<InstrumentPostApprovalDetails> instrumentPostApprovalDetails;
	public List<Documents> documents;
	public List<RecieptDetails> recieptDetails;
    public List<ReferenceDetails> referenceDetails;
    public List<BTDetails> btDetails;
/**
	 * @description : Inner class to construct JSON object.
	**/
	public class RecieptDetails{
		public String paymentMode;
		public Integer recievedFrom;
		public String businessPartnerName;
		public String recieptNumber;
		public String recieptDate;
		public String instrumentNumber;
		public String instrumentDate;
		public Boolean isMicrBased;
		public String bank;
		public String bankBranch;
		public String remarks;
		public Boolean createReceiptFlag;
		public Integer dealingBankId;
		public AmountField recieptAmount;
		public String sourceAccountNumber;
		public String fundTransferRefNumber;
		public String recieptId;
		public String channel;
		public String subPaymentModeType;
		public String micrCode;
		public String instrumentId;
	}
/**
	 * @description : Inner class to construct JSON object.
	**/
	public class RecieptAmount{
		public String currencyCode;
		public Double value;
		public String baseCurrencyCode;
		public Double baseValue;
		public Boolean validCurrency;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class IdentificationDetails {
		public String identificationType;
		public String identificationNumber;
		public String referenceNumber;
		public String issuingCountry;
		public Integer isRefNumber;
        public String expiryDate;
		public String issueDate;
	}
	/**
	 * @description       : Inner class to construct JSON object.
	**/
	public class CommunicationDetails {
		public List<PhoneNumber> phoneNumber;
		public String primaryEmailId;
        public String preferredLanguage; // UDBTEY - 9271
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
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class InstrumentDetails {
		public String receivedFromUri;
		//public String noOfInstallments;
		public String instrumentType;
		public InstrumentDetailNACH instrumentDetailNACH;
		public String expiryDate;
		public String effectiveDate;
	}
/**
	 * @description : Inner class to construct JSON object.
	**/
	public class InstrumentPostApprovalDetails {
		public String receivedFromUri;
		public String bpOrCustomerUri;
		public Integer noOfInstallments;
		public String instrumentType;
		public InstrumentDetailPDC instrumentDetailPDC;
		public InstrumentDetailNACH instrumentDetailNACH;
		public InstrumentDetailCASH instrumentDetailCASH;
		public String expiryDate;
		public String effectiveDate;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class InstrumentDetailNACH {
		public String bankingLocation;
		public String referenceNumber;
		public String nachRegistrationType;
		public Integer nachCollectedType;
		public String verifiedBy;
		public String verificationStatus;
		public String repaymentTowards;
		public Integer repaymentContribution;
		public String micrCode;
		//public Integer micrBased;
		public String mandateType;
		public String mandateNature;
		public String ifscCode;
		public String custodianType;
		public CapAmountInitiated capAmountInitiated;
		public String branchCode;
		//public Object barCode;
		public String bankCode;
		public String accountType;
		public String accountNumber;
		public String accountName;
		public String accountSubType;
	}
/**
	 * @description : Inner class to construct JSON object.
	**/
	public class InstrumentDetailPDC {
		public String bankingLocation;
		public String accountType;
		public String custodianType;
		public String drwAcctName;
		public String drwAcctNumber;
		public String branchCode;
		public String ifscCode;
		public String bankCode;
		public Integer micrBased;
		public String mandateType;
		public String micrCode;
		public Integer followRepaymentSchedule;
		public String pdcType;
		public List<PaymentPlanPDC> paymentPlanPDC;
		public Integer pdcCollectedType;
		public Integer repaymentContribution;
		public String repaymentTowards;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class PaymentPlanPDC {
		public Boolean isForward;
		public Integer numberOfPDC;
		public List<PaymentPlanDetailPDC> paymentPlanDetailPDC;
		public Integer seriesStartNumber;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class PaymentPlanDetailPDC {
		public InstrumentAmount instrumentAmount;
		public String instrumentDate;
		public String installmentDate;
		public Integer instrumentNumber;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class InstrumentAmount {
		public Double value;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class CapAmountInitiated {
		public Double value;
		public Boolean validCurrency;
		public String currencyCode;
		public Double baseValue;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class AmountWrapper {
		public Integer baseValue;
		public String currencyCode;
		public Boolean validCurrency;
		public Integer value;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class CustomerDet {
		public CustomerParameter customerParameter;
        public UpdateFamily  updateFamily;
		public PersonInfo personInfo;
		public List<UpdateIdentificationDetails> updateIdentificationDetails;
		//public NonIndvCust updNonIndvCust;
        public UpdNonIndvCust updNonIndvCust;
		public CommunicationDetails communicationDetails;
		public List<UpdateAddressDetails> updateAddressDetails;
		public List<UpdateOccupationInfo> updateOccupationInfo;
		public List<bankDetails> bankDetails; // UDBTEY - 9271
		public FinancialDetails financialDetails;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class UpdateAddressDetails {
		public AddressDetails addressDetails;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class UpdateOccupationInfo {
		public OccupationInfo occupationInfo;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class OccupationInfo {
		//public String contractExpiryDate;
		public String occupationType;
		// public String natureOfBusiness;
		// public String employerCode;
		// public String industry;
		// public String employmentStatus;
		// public String organizationName;
		// public String natureOfProfession;
		public String natureOfOccupation;
		// public String departmentName;
		// public String designation;
		//public String employeeNumber;
		public Integer isMajorEmployment;
		// public Integer yearsInProfession;
		// public String employmentType;
		// public MonthlyIncome monthlyIncome;
		// public String subIndustry;
		// public Integer yearsInJob;
		// public Integer monthsInJob;
		// public String otrNtrofBsnsName;
		// public String registrationNumber;
		public String occupationCode;
		public String profession;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class MonthlyIncome {
		public String currencyCode;
		public Double value;
		public String baseCurrencyCode;
		public Double baseValue;
		public Boolean validCurrency;
	}
	/**
	 * @description : Inner class for financial amount value (Annual Income, Turnover).
	**/
	public class AmountValue {
		public String currencyCode;
		public Decimal value;
	}
	/**
	 * @description : Inner class for income detail in financialDetails.
	**/
	public class IncomeDetail {
		public String incomeExpense;
		public String frequency;
		public String incomeSource;
		public AmountValue amount;
		public Integer percentage;
		public Integer sharingPercentage;
	}
    
    // MT-19515 -- Start
    /**
	 * @description : Inner class for financial details (Individual Liability details).
	**/
    public class LiabilityDetail {
        public String liabilityType;
        public String loanType;
        public String loanCategory;
        public String institutionName;
        public String accountNumber;
        public String installmentFrequency;
        public AmountValue installmentAmount;
        public String comments;
        public AmountValue currentBalance;
    }
    // MT-19515 -- End
	/**
	 * @description : Inner class for financial details (Individual Annual Income).
	**/
	public class FinancialDetails {
		public List<IncomeDetail> incomeDetails;
    // MT-19515 -- Start
        public List<LiabilityDetail> liabilityDetail;
    // MT-19515 -- End
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class AddressDetails {
		public String landMark;
		public String addressType;
		public String country;
		public String addressLine1;
		public String addressLine2;
		public String addressLine3;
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
		// public Object poBox;
		public String district; // UDBTEY-9271
		// public Object area;
		// public Object street;
		public String taluka; // UDBTEY-9271
		// public Object village;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class NonIndvCust {
		public InstitutionInfo institutionInfo;
		public List<DynamicFormDetails> dynamicFormDetails;
		public List<ContactPerson> contactPerson;
	}
     public class UpdNonIndvCust {
        public InstitutionInfo institutionInfo;
        //public Director directorInfo;
        public List<ContactPerson> contactPerson;
        public List<Partner> partners;
        public List<Director> directors;
        public List<BeneficialOwner> beneficialOwners;
        public DynamicFormDetails[] dynamicFormDetails;
    }
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class InstitutionInfo {
		public String instName;	//test4
		public Date incorporationDate;	//1564425000000
		public String registrationType;	//Non_Listed
        public String registrationNumber;
        public Date registrationExpiryDate;
		public String constitution;	//PROPFERM
		public String industryClasfctn;	//EconSect
		public String industry;	//Agricu22
		public AmountValue turnOver;
		// Added as part of MT-9855 story
		public String businessCategory;
		public String natureOfBusiness;
        public String legalEntityIdentifier;
	}
    public class Partner {
        public String partnerType;
        public String companyType;
        public String gender;
        public String salutationType;
        public String firstName;
        public String middleName;
        public String lastName;
        public Integer experience;
        public String uniqueIDNumber;
        public Integer holdingPercantage;
        public List<IdentificationDetails> identificationDetails;
        public List<AddressDetails> addressDetails;
        public DynamicFormDetails[] dynamicFormDetails;
        public Boolean isContactPerson;
        public String designation;
        public String nationality;
        public String dateOfBirth;
    }
    
    public class Director {
        public String directorType;
        public String gender;
        public String salutationType;
        public String firstName;
        public String middleName;
        public String lastName;
        public String designation;
        public String qualificationType;
        public String uniqueIDNumber;
        public List<IdentificationDetails> identificationDetails;
        public List<AddressDetails> addressDetails;
        public DynamicFormDetails[] dynamicFormDetails;
        public Boolean isContactPerson;
        public String nationality;
        public String businessCategory;
        public String dateOfBirth;
    }
    public class BeneficialOwner {
        public String gender;
        public String salutationType;
        public String firstName;
        public String middleName;
        public String lastName;
        public String dateOfBirth;
        public String nationality;
        public String emailAddress;
        public Decimal holdingPercentage;
        public List<IdentificationDetails> identificationDetails;
        public List<AddressDetails> addressDetails;
        public String referenceNumber;
        public DynamicFormDetails dynamicForm; // MT-17424
    }
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class Documents {
		public String documentReferenceId;
		public String referenceType;
		public String entityType;
		public String documentName;
		public String recievingDate;
		public List<Integer> referenceIdList;
		public String remarks;
		public String reason;
		public String tentativeDate;
		public Integer documentReceiveState;
		public String verificationStatus;
		public String physicalState;
		public Boolean isStoreId;
		public Boolean isGroupDoc;
		public List<DefferedDecisionReason> defferedDecisionReason;
		public Integer additionalDocument;
        public String customerReferenceNumber;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class DefferedDecisionReason {
		public String reasonName;
	}

	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class InstrumentDetailCASH {
		public String repaymentTowards;
		public Integer repaymentContribution;
		public MoneyFieldOne moneyFieldOne;
	}
    
    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class MoneyFieldOne {
		public String currencyCode;
		public Integer value;
	}
 	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class BankDetails {
		public boolean deleteFlag;
		public boolean isSalaryAccount;
		public String bankCode;	//36
		public String branchCode;	//4
		public String accountType;	//SavingAccount
		public String accountSubType;	//NREAccount
		public String sourceSystem;	//T24
		public String accountNumber;	//567890987
		public String bankDetailType;	//M
		public Integer isConsiderForConsolidatedABB;	//0
		public boolean fileUploaded;
		public boolean isSalaryAccountType;
		public boolean isRepaymentAccount;
		public String ifscCode;	//SBIN0001901
		public String accountStatusType;	//Active
		// public cls_sanctionAmountFixed sanctionAmountFixed;
		public BankDetailFile bankDetailFile;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class BankDetailFile {
		public String evalPeriod;	//6
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	// UDBTEY 9271
	public class UpdateAccessoryDetails {
		public AccessoryDetails accessoryDetails;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	// UDBTEY 9271
	public class AccessoryDetails {
		public String accessory;	//1
		public CostToBeFinanced costToBeFinanced;
		public String vehicleDelaer;
		public String manufacturer;	//OTHERS
		public boolean accessoryToBeFunded;
		public String accessoryNumber;	//PROD-00002384
		public Integer taxPercentage;	//0
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	// UDBTEY 9271
	public class CostToBeFinanced {
		public String currencyCode;	//INR
		public Integer value;	//80000
		public String baseCurrencyCode;	//INR
		public Integer baseValue;	//80000
		public boolean validCurrency;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
    public class UpdateFamilyDetails {
		public FamilyDetails familyDetails;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class UpdateFamily {
		public Integer noOfDependents;
		public Integer noOfChildDependents;
		public Integer noOfAdultDependents;
		public Integer noOfDependentChildren;
		public List<UpdateFamilyDetails> updateFamilyDetails;
	}
	/**
	 * @description : Inner class to construct JSON object.
	**/
	public class FamilyDetails {
		public String memberName;
		public String relationship;
		public String dateOfBirth;
	}
    /**
	 * @description : Inner class to construct JSON object.
	**/
	// MT-2724
    public class GradeSlabParam {
        public String fromInstallmentNO;
        public String toInstallmentNO;
        public Decimal rateRecoveryInstallmentAmount;
    }
     /**
	 * @description : Inner class to construct JSON object.
	**/
	// MT-3068
    public class ReferenceDetails {
        public String name;
        public String relationship;
        public List<PhoneNumber> phoneNumber;
    }
     /**
	 * @description : Inner class to construct JSON object.
	**/
	// MT-3600
    public class BTDetails {
        public String bankType;
        public String referenceHostSystem;
        public String institutionName;
        public String accountNumber;
        public String loanType;
        public Integer mob;
		public AmountWrapper sanctionedAmount;
        public AmountWrapper currentBalance;
        public AmountWrapper closureAmount;
        public String loanClosureDate;
		public AmountWrapper installmentAmount;
        public Integer noOfDefaults;
        public String emiStartDate;
        public String topUpOption;
        public Boolean integrated;
        public String additionalData;
        public String installmentFrequency;
        public String waiverType;
    }
    /**
	* @description Method is created to Parse the JSON
	* @author Krishna Chadnra Talluri | 19-03-2024 
	* @param json 
	* @return LMSUpdateWrapper 
	**/
    public class VehicleDetails {
        public String registrationNumber;
        public String engineNumber;
        public String chassisNumber;
        public String yearOfManufacturer;
    }
	/**
	* @description Method is created to Parse the JSON
	* @author Rohit Goel | 07-28-2023 
	* @param json 
	* @return LMSUpdateWrapper 
	**/
	public static LMSUpdateWrapper parse(String json) {
		return (LMSUpdateWrapper) System.JSON.deserialize(json, LMSUpdateWrapper.class);
	}
}