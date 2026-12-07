/**
** @author
** @date
** @description   This class contains constanst used across the org
** Test class :
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**
**
*/
public class GlobalConstants {

    public static final String LOAN_APPLICATION_RECORD_TYPE_LABEL = 'Vehicle Loan';
    public static final String LOAN_APPLICATION_RECORD_TYPE_API_NAME = 'Vehicle_Loan';//PV
    public static final String LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME = 'Personal_Loan';//PL
    public static final String LOAN_APPLICATION_RECORD_TYPE_ONEAPP_LABEL = 'OneApp';
    public static final String CURRENT_ADDRESS_TYPE = 'Current';
    public static final String PERMANENT_ADDRESS_TYPE = 'Permanent';
    public static final String PLACE_OF_BUSINESS_ADDRESS_TYPE = 'Principal Place of Business';
    public static final String REGISTERED_OFFICE_ADDRESS_TYPE = 'Registered Office Address';
    public static final String RC_LIMIT_API_NOTIFICATION = 'rclimit';
    public static final String CUSTOM_NOTIFICATION_TYPE = 'Custom_Notification';
    public static final String CPC_ACTIVITY_RECORD_TYPE_LABEL = 'CPC Activity';
    public static final String QC_ACTIVITY_RECORD_TYPE_LABEL = 'QC Activity';
    public static final String CPC_ACTIVITY_RECORD_TYPE_NAME_LABEL = 'CPC_Activity';
    public static final String Is_HSM_Signature_Needed_for_Physical_SignAPI = 'Is_HSM_Signature_Needed_for_Physical_Sig';
    public static final String SBM = 'SBM';
    public static final String All = 'All';
    public static final String Edit = 'Edit';
    public static final String Read = 'Read';
    public static final String DEFAULT_TIMEZONE = 'Asia/Kolkata';
    public static final String DEFAULT_DATEFORMAT = 'yyyy-MM-dd HH:mm:ss';
    public static final String FBV ='FBV';
    //Contract type
    public static final String  CONTRACT_TYPE_INTERNAL_BT_REFINANCE = 'Internal_BT_Refinance';

    //loan Appication verticals
    public static final String  VERTICAL_BFE = 'BFE';
    public static final String  VERTICAL_BRE = 'BRE';
    public static final String  VERTICAL_BCV = 'BCV';
    
    /* MT-19515 starts */
    public static final String VERTICAL_PL   = 'Personal Loan';
    public static final String VERTICAL_FES   = 'FES';
    public static final String  VERTICAL_POCL = 'Pre-Owned Car Loans';
     /* MT-19515 ends */

    //Encryption Password
    public static final String DOCUMENT_PASSWORD_ENCRYPTION_NAME = 'DOCUMENT_PASSWORD_ENCRYPTION';

    public static final String NOT_APPLICABLE = 'Not Applicable';

    // Applicant Type
    public static final String APPLICANT = 'Applicant';
    public static final String APPLICANT_CAPS = 'APPLICANT';
    public static final String CO_APPLICANT = 'Co-Applicant';
    public static final String GUARANTOR = 'Guarantor';
    public static final String REFERENCE = 'Reference';
    public static final String OTHER_AT = 'Other';

    // API Names
    public static final String GROUP_EXPOSURE_API = 'GroupExposure';
    public static final String FOS_BUREAU_RESPONSE = 'FOSBureauResponse';
    public static final String ESTAMP_INTEGRATION_MASTER = 'eStamp';
    public static final String ESIGN_INTEGRATION_MASTER = 'Esign';
    public static final String LEEGALITY_VENDOR = 'leegality';
    public static final String ESIGN_LEEGALITY_INTEGRATION_MASTER = 'EsignLeegality';
    public static final String REVOKEESTAMP_INTEGRATION_MASTER = 'RevokeEStamp';
    public static final String REVOKEESIGN_INTEGRATION_MASTER = 'RevokeESign';
    public static final String ESTAMP_REVOKED = 'eStamp Revoked';
    public static final String ESTAMP_REVOKED_FAILED = 'eStamp Revoked - Failed';
    public static final String ESIGN_REVOKED = 'eSign Revoked';
    public static final String ESIGN_REVOKED_FAILED = 'eSign Revoked - Failed';
    //public static final String ESIGN_LEEGALITY_INTEGRATION_MASTER = 'GetEsignLeegality';
    public static final String ESIGN_RESEND_INVITATION_INTEGRATION_MASTER = 'EsignResendInvitaion';
    public static final String ESIGN_STATUS_CHECK_INTEGRATION_MASTER = 'EsignStatusAPI';
    public static final String LEEGALITY_ESIGN_DOCUMENT_API = 'LeegalityEsignGetDocumentAPI';
    public static final String ESIGN_DOCUMENT_API = 'EsignGetDocumentAPI';
    public static final String PENNYDROP_INTEGRATION_MASTER = 'PennyDropAPI';
    public static final String PENNYDROP_STATUS_CHECK_INTEGRATION_MASTER = 'PennyDropAPIStatusCheck';
    public static final String ENACH_INTEGRATION_MASTER = 'eNach';
    public static final String ENACH_STATUS_CHECK_INTEGRATION_MASTER = 'eNachAPIStatusCheck'; //added as part of UDBTEY-1531 by Pragya Awasthi
    public static final String LMS_MASTER = 'LMS'; // Rohit Goel : Added as part of UDBTEY 1297, this is part of Create Application API
    public static final String FOSNOTIFICATIONMASTER = 'FOSNotification';
    public static final String DMS_ADD_INTEGRATION_MASTER = 'AddDMSDocuments';
    public static final String DMS_GET_INTEGRATION_MASTER = 'GetDMSDocument';
    public static final String IHM_RECEIPT_MASTER = 'GetIHMReceipt';
    public static final String LMS_LAN_MASTER = 'LMSLoanAccountNumber'; //Added as part of UDBTEY-1301 by Pragya Awasthi
    public static final String SMS_INTEGRATION_MASTER = 'SMSAPI';
    public static final String LMS_UPDATE_MASTER = 'LMSUpdateAPI'; // Rohit Goel : Added as part of UDBTEY 1996, this is part of Update Application API
    public static final String LMS_SEND_DOC = 'LMS_Send_Doc'; // Rohit Goel : Added as part of UDBTEY 2344
    public static final String LMS_GET_REPAYMENT_SCHEDULE = 'Get Repayment Schedule';
    public static final String MASTER_SYNC_API ='Master_Sync'; // Rohit Goel : Added as part of UDBTEY 2537
    public static final String EMANDATE_SMS_API ='SendEmandateSMS'; // Bhavesh Sharma
    public static final String APIGEE_EXTERNAL_SYSTEM_NAME = 'APIGee';
    public static final String SHA_256 = 'SHA256';
    public static final String TA_BALANCE_SUMMARY_API = 'TA_BALANCE_SUMMARY_API';
    public static final String POSIDEX_API = 'POSIDEX_API';
    public static final String FCU_POSIDEX_API = 'FCUPosidexAPI';
    public static final String POSIDEX_ACCEPTANCE_STATUS_API = 'Posidex_Acceptance_Status_API';
    public static final String GST_API = 'GSTAPI';
    public static final String GST_CHARGEMETADATA_ALL = 'ALL';
    public static final String LOAN_ASSET_DEMO_VEHICLE = 'Demo Vehicle';
    public static final String TA_VALIDATION_MISMATCH_FOS_MESSAGE = 'Dealer is not a TA dealer. Re-select disbursement type';
    public static final String TA_ENQUIRY_API = 'TAEnquiryAPI';
    public static final String TA_DEALER_VALIDATE = 'TA_Dealer_Validate_API'; // Rohit Goel : Added as part of UDBTEY 2801.
    public static final String TA_DEALER_TA_ADJUSTMENT = 'TA adjustment'; // Rohit Goel : Added as part of UDBTEY 2801.
    public static final String TA_DEALER_REGULAR = 'Regular'; // Rohit Goel : Added as part of UDBTEY 2801.
    public static final String COMMUNICATION_ADDRESS_YES = 'Yes';
    public static final String EMANDATE_PAYMENT_DISABLE = 'Y';
    public static final String EMANDATE_PAYMENT_ENABLE = 'N';
    public static final String LMS_DISBURSAL_API = 'LMS_Disbursal_API';
    public static final String ESIGN_PDF_GENERATION_API = 'ESignPDFGenerationAPI';
    public static final String RC_LIMIT_API = 'RCLimitAPI';
    public static final String PCL_API = 'PCLAPI';
    public static final String NOCStatusAPI = 'NOCStatusAPI';
    public static final String ASSET_DEDUPE_API = 'AssetDedupeAPI';
    public static final String RC_LIMIT_Update_API = 'RCLimitUpdateAPI';
    public static final String CUSTOMER_SEARCH_API = 'CustomerSearchAPI';
    public static final String SOA_AUTOFIN_API = 'SOAAutoFinAPI';
    public static final String SOA_FINONE_API = 'SOAFinoneAPI';
    public static final Integer SOA_REPORT_BRANCH = 5;
    public static final boolean ENABLE_EMAIL_MESEGGES = true;
    public static final String PENDING_VERIFICATION_DOCUMENTS = 'Pending_Verification_Documents';
    public static final String COMPLETED_VERIFICATION_DOCUMENTS = 'Completed_Verification_Documents';
    public static final String PHYSICAL_DOCUMENT_REVIEW = 'Physical Document Review';
    public static final Integer DEFERRAL_TILL_DATE = 90;
    public static final List<String> PENDING_CASE_STATUSES = new List<String>{'Assigned', 'In Progress', 'On Hold'};
    public static final String BUREAU_REPORT_DOC_MASTER = 'Bureau Report';
	public static final String ECM_API = 'ECMAPI';
    public static final String LMS_PROCESS_RECEIPTS_API ='LMS_ProcessReceipts_API';
    public static final String LMS_ENACH_MANDATE_UPDATE_API ='LMS_ENachMandateUpdate_API';
    public static final String LMS_ADVANCE_EMI_VALIDATION_ERROR = 'Advanced Loan Charge not present in Receipt or Receipt Amount is lesser than the first instalment. Please check.';
    public static final String LMS_CREATE_INSTRUMENT_API = 'LMS_CreateInstrument_API';
    public static final String FCU_SHERLOCKS_INTERNAL_API = 'FCU_Sherlocks_Internal_API';
    public static final String FCU_SHERLOCK_ISSUE_API = 'FCU_Sherlock_Issue_API';
    public static final String FETCH_CUSTOMER_DETAILS = 'Fetch_Customer_Details';
    public static final String RISK_CATEGORISATION_API = 'Risk_Categorisation_API';
  	public static final String LMS_SAVE_INSURANCE_API = 'LMS_Save_InsuranceAPI';
    public static final String LMS_CONTRACT_NOC_HOLD_API = 'LMS_Contract_NOC_Hold_API';
    public static final String LMS_CONTRACT_AUTOCLOSURE_API = 'LMS_Contract_AutoClosure_API';
    public static final String LMS_CONTRACT_IBT_RJV_API = 'LMS_Contract_RJV_API';
    public static final String ENTITY_TYPE_INDIVIDUAL = 'Individual';
    public static final String CHECK_DISBURSAL_STATUS_API = 'Check_Disbursal_Status';
    public static final String CONTRACT_CLOSURE_VALIDATION_MASTER = 'ContractClosureValidation';
    public static final String EMAIL_API = 'Email_API'; //MT-16723

    public static final String FCU_NOTIFICATION_FOR_PV = 'FCUNotificationForPV';
    //DO Issued Notification
    public static final String LMS_INTEGRATION_STATUS_DISBURSAL_API_ERROR = 'Disbursal API Error';
    public static final String LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL = 'Disbursal API Successful';
    public static final String REQUEST_INFO_DO_ISSUED = 'do-issued';
    public static final String REQUEST_INFO_DO_ISSUED_SUCCESSFULLY = 'DO Issued Successfully';
    public static final String ATTACHMENT_NAME_AND_EXTENTION = 'Delivery Order.pdf';
    public static final String DELIVERY_ORDER = 'Delivery Order';

    //LMS Integration Status
    public static final String 	LMS_CREATE_INSTRUMENT_API_SUCCESSFUL = 'Create Instrument API successful';
    public static final String 	LMS_PARTIAL_UPDATE_API_SUCCESSFUL = 'Partial Update API Success';
    public static final String 	LMS_PARTIAL_UPDATE_API_ERROR = 'Partial Update API Error';
    public static final String 	LMS_REPAYMENT_API_API_SUCCESSFUL = 'Repayment Api Success';
    public static final String 	LMS_UPDATE_API_ERROR = 'Update API Error';
    public static final String 	LMS_UPDATE_API_SUCCESSFUL = 'Update API Successful';
    public static final String 	LMS_DISBURSAL_API_SUCCESSFUL = 'Disbursal API Successful';
    public static final String 	LMS_DISBURSAL_API_ERROR = 'Disbursal API Error';
    public static final String  LMS_CREATE_INSTRUMENT_API_ERROR = 'Create Instrument API error';
    public static final String  LMS_DISBURSAL_API_INITIATED = 'Disbursal API Initiated';
    public static final String  LMS_PCL_API_ERROR = 'PCL API Error';
    public static final String  LMS_PCL_API_SUCCESS = 'PCL API Success';



    // callback types
    public static final String CALLBACK_VALIDATE_BANK_ACCOUNT = 'validate_bank_account';

    //General Contants
    public static final String CALLBACK = 'Callback';
    public static final String ACTION = 'Action';
    public static final String ESTAMP = 'Estamp';
    public static final String DOGENERATION = 'DO Generation';
    public static final String ENACH_MODE_AADHAAR = 'A';
    public static final String CASE_REMINDER_TIME_UPDATE_ACTION= 'Case Reminder Time Update Action';
    public static final String ECM_MANDATORY = 'Mandatory';

    // Status
    public static final String COMPLETED = 'Completed';
    public static final String CLOSED = 'Closed';
    public static final String SENT_BACK= 'Sent Back';
    public static final String CASE_ASSIGNED = 'Assigned';//d
    public static final String CASE_IN_Progress = 'In Progress';//d
    public static final String DOCUMENT_GENERATED = 'Document Generated';
    public static final String DMS_FAILED = 'DMS - Failed';
    public static final String DMS_FAILED_RETRY = 'DMS - Failed - Retry';
    public static final String ESTAMP_ADD_TO_DMS = 'eStamped - Add to DMS';
    public static final String ESTAMP_COMPLETED = 'Completed';
    public static final String DOCUMENT_GENERATED_ADD_TO_DMS = 'Document Generation - Add to DMS';
    public static final String SIGNED_BY_MAHINDRA_FINANCE = 'MMFSL Sign';
    public static final String ESTAMP_ADD_DMS_FAILED_RETRY  = 'eStamp Add DMS Failed - Retry';
    public static final String ESTAMP_GET_DMS_FAILED_RETRY  = 'eStamp Get DMS Failed - Retry';
    public static final String ESIGN_ADD_DMS_FAILED_RETRY  = 'eSign Add DMS Failed - Retry';
    public static final String ESIGN_GET_DMS_FAILED_RETRY  = 'eSign Get DMS Failed - Retry';
    public static final String ESTAMP_FAILED = 'eStamp - Failed';
    public static final String ESIGN_IN_PROGRESS = 'eSign - In Progress';
    public static final String ESIGNED_ADD_TO_DMS = 'eSigned - Add to DMS';
    public static final String ESIGN_FAILED = 'eSign - Failed';
    public static final String INITIATED = 'Initiated';
    public static final String NOT_INITIATED = 'Not Initiated';
    public static final String REQUESTED = 'Requested';
    public static final String PENNYDROP_IN_PROGRESS = 'In Progress';
    public static final String PENNYDROP_ID_FOUND = 'id_found';
    public static final String DOCUMENT_GENERATION_FAILED = 'Document Generation - Failed';
    public static final String SKIPPED = 'Skipped';
    public static final String IN_QUEUE = 'In Queue';
    public static final String HOLD_DUE_TO_FCU = 'Hold due to FCU';

    // Action Names
    public static final String ACTION_GET_LOAN_CURRENT_STATE = 'getloancurrentstate';
    public static final String ACTION_GENERATE_DOCUMENTS = 'generatedocuments';
    public static final String ACTION_INITIATE_ESTAMP = 'initiateestamp';
    public static final String ACTION_INITIATE_ESIGN = 'initiateesign';
    public static final String ACTION_INITIATE_ENACH = 'initiateenach';
    public static final String ACTION_INITIATE_REVOKEESTAMP = 'initiaterevokeestamp';
    public static final String ACTION_INITIATE_REVOKEESIGN  = 'initiaterevokeesign';
    public static final String ESIGN_STATUS_CHECK= 'esignstatuscheck';
    public static final String ESIGN_STATUS_COMPLETED = 'Completed';
    public static final String ESIGN_STATUS_COMPLETED_DIGITALLY = 'Completed Digitally';
    public static final String ESIGN_STATUS_NOT_COMPLETED = 'Not Completed';
    public static final String ESTAMP_STATUS_CHECK= 'estampstatuscheck';
    public static final String GET_ESIGNED_DOCUMENT= 'getesigneddocument';
    public static final String ACTION_APPROVAL_UPDATE = 'underwriter';
    public static final String ACTION_APPROVAL_CREATE = 'createapproval';
    public static final String EMANDATE_GET_LOANDETAILS = 'getLoanDetails';
    public static final String DEFERRAL_APPROVAL_UPDATE = 'deferralapprovalupdate';
    public static final String ACTION_UPDATE_CASE_STATUS = 'UpdateCaseStatus';
    public static final String DOCUMENT_GENERATION_QR_FAILURE_STATUS = 'DO QR Failed';
    public static final String DOCUMENT_GENERATION_QR_CONTENT_TYPE = 'data:image/jpeg;base64,';


    // LMS Constants/Messages
    public static final String ADDRESS_ERROR = 'Please check your access to Address object and its fields.';
    public static final String UPDATE_ERROR = 'Opportunity / Applicants records not updated';
    public static final String RESPONSE_ERROR = 'Response received doesn\'t contain Customer Details';
    public static final String URI_PRIMARY_APPLICANT = 'Primary Applicant';
    public static final String URI_CO_APPLICANT = 'Co Applicant';
    public static final String AADHAR_STRING = 'AAdhar_No';
    public static final String ADDRESS_TYPE_PREFIX = 'addressType_';
    public static final String PAYMENT_FREQUENCY_SUFFIX = '_paymentFrequency';
    public static final String PRIMARY_MOBILE_NUMBER = 'PRIMARY_MOBILE_NUMBER';
    public static final String MOBILE = 'Mobile';
    public static final String SALARIED_SEGMENT = 'Salaried';
    public static final String SEP_SEGMENT = 'SelfEmployedProfessional';
    public static final String SENP_SEGMENT = 'SelfEmployedBusiness';
    public static final String AGR_SEGMENT = 'Agriculture';
    public static final String OTHERS_VALUE = 'Others';
    public static final String OFFICER = 'superadmin1';
    public static final String BRANCH = 'BRANCH';
    public static final String ARREAR_VALUE ='Arrear';
    public static final String NAME_AND_ADDRESS_UNDERTAKING='Name & Address Undertaking'; // RG Adde
    public static final String PAN_NAME_DECLARATION ='PAN Name Declaration';
    public static final String FORM_60 = 'Form 60';// RG Added 18/09 UDBTEY 2860
    public static final String ACH_FORM = 'ACH Form';
    public static final String REPAYMENT_MODE_ACH = 'ACH';
    public static final String SCANNED_NACH = 'Scanned NACH';
    public static final String SOLE_PROPRIETOR='PROPFERM';
    public static final String INDIVIDUAL='Indiv';
    public static final String NON_INDV='NonInd';
    public static final String NOT_AVAILABLE ='Not Available';
    public static final String BRE_1 ='BRE-1';
    public static final String BRE_2 ='BRE-2';
    public static final String BRE_3 ='BRE-3';
    public static final String YES = 'Yes';
    public static final String NO = 'No';
    public static final String INTRST_CHARG_SEPARATELY = 'Charge separately';
    public static final String INTRST_ADJUST_IN_FIRST_INSTALLMENT = 'Adjust in first installment/rental';
    public static final String INTRST_ADJUST_IN_SCHEDULE = 'Adjust in schedule';
    public static final String EXCLUSIVE = 'Exclusive';
    public static final String INCLUSIVE = 'Inclusive';
    public static final Map<String,Integer> FREQUNCY_MONTH_MAP = new Map<String,Integer>{
                                                                    'Monthly' => 1,
                                                                    'Quaterly' => 3,
                                                                    'Quarterly' => 3,
                                                                    'Half-yearly' => 6,
                                                                    'Half Yearly' => 6,
                                                                    'Yearly' => 12};
    public static final String PRODUCT_CODE_FIELD_NAME = 'productCode';
	public static final String FINNONE_HOST_SYSTEM = 'NeoLMS';
    public static final String AUTOFINN_HOST_SYSTEM = 'CoreBanking';
    public static final String LOAN_TYPE ='Automobile Loan';
    public static final String MONTHLY_REAYMENT_FREQUENCY = 'Monthly';
    public static final String QUARTERLY_REAYMENT_FREQUENCY = 'Quarterly';
    public static final String HALF_YEARLY_REAYMENT_FREQUENCY = 'Half Yearly';
    public static final String YEARLY_REAYMENT_FREQUENCY = 'Yearly';
    public static final String AUTOFIN_CLOSURE_VALIDATION_API_SUCCESS = 'Closure Validation API Success';
    public static final String AUTOFIN_CLOSURE_VALIDATION_API_ERROR = 'Closure Validation API Error';
    public static final String AUTOFIN_CLOSURE_API_SUCCESS = 'Closure API Success';
    public static final String AUTOFIN_CLOSURE_API_ERROR = 'Closure API Error';
    public static final String AUTOFIN_CLOSURE_API_NOT_APPLICABLE = 'Closure API Not Applicable';
    public static final String CONTRACT_NOC_API_SUCCESS = 'NOC Hold API Success';
    public static final String CONTRACT_NOC_API_ERROR = 'NOC Hold API Error';
    public static final String CONTRACT_NOC_API_NOT_APPLICABLE = 'NOC Hold API Not Applicable';
    public static final String API_NOT_APPLICABLE = 'Not Applicable';
    public static final String CONTRACT_CLOSED_STATUS = 'C';
    public static final String CONTRACT_LIVE_STATUS = 'L';
    public static final String RJV_API_SUCCESS = 'RJV API Success';
    public static final String RJV_API_ERROR = 'RJV API Error';
    public static final String RJV_API_NOT_APPLICABLE = 'RJV API Not Applicable';
    public static final String ADD_ON_PRODUCT_BODY_FUNDING = '4';
    public static final String PERCENT_HOLD_DISB_TYPE = 'Hold Percentage';
    public static final String PL_LOANPURPOSE_DESCRIPTION = 'PL';
    // API Status
    public static final String SUCCESS = 'Success';
    public static final String SMALL_CAPS_SUCCESS = 'success';
    public static final String SMALL_CAPS_ERROR = 'error';
    public static final String FAILURE = 'Failure';
    public static final String ERROR = 'Error';

    //API Response Message
    public static final String REQUEST_SUCCESS_MSG = 'Processed the request successfully !';
    public static final String ALL_COMPLETED = 'All Completed';
    public static final String ALL_FAILED = 'All Failed';
    public static final String PARTIALLY_COMPLETED = 'Partially Completed';
    public static final String ALL_INITIATED = 'Initiated Sucessfully';
    public static final String PARTIALLY_INITIATED = 'Partially Initiated';
    public static final String ALL_FAILED_TO_INITIATED = 'All failed to Initiate';


    // CPC Constants
    public static final String POSIDEX_TASK_CREATION = 'createposidextask';
    public static final String POSIDEX_TASK_UPDATE = 'updateposidextask';
    public static final String POSIDEX_TASK_STATUS_OPEN = 'Open';
    public static final String POSIDEX_PROBABLE_MATCH_REVIEW = 'Posidex Probable Match Review';
    public static final String PROCEED_ACTION = 'Proceed';
    public static final String SEND_BACK_ACTION = 'Send Back';
    public static final String SENT_BACK_ACTION = 'Sent Back';
    public static final String ON_HOLD_ACTION = 'On Hold';
    public static final String NO_SEND_BACK = 'No Send Back';
    public static final String AGREED_WITH_CPC = 'Agreed With CPC';
    public static final String UCIC_ASSIGNED = 'UCIC Assigned';
    public static final String UCIC_MODIFIED = 'UCIC Modified';
    public static final String NEW_UCIC_CREATED = 'New UCIC Created';
    public static final String PROBABLE_MATCH = 'Probable Match';
    public static final String POSIDEX_TASK_UPDATE_SUCCESSFULLY = 'Posidex Task Updated Successfully !';
    public static final String POST_SANCTION_DETAILS_SENT_TO_FOS_SUCCESS = 'CPC Remarks and Send Back Fields sent to FOS successfully!';
    public static final String POST_SANCTION_DETAILS_SENT_TO_FOS_FAILURE = 'Failed to Send CPC Remarks and Send Back Fields to FOS!';
    public static final String CPC_OPPORTUNITY_TEAM_ROLES = 'CPC_Opportunity_Team_Roles';
    public static final String TA_INTERGRATION_FOR_BALANCE_SUMMARY_SUCCESS = 'TA API Callout for Balance Summary is Successful!';
    public static final String TA_INTERGRATION_FOR_BALANCE_SUMMARY_FAILURE = 'TA API Callout for Balance Summary is Failed!';
    public static final String GST_SUCCESS = 'GST is Successful!';
    public static final String GST_FAILURE = 'GST is Failed!';
    public static final String GST_MANDATORY = 'GST Mandatory Parameters is missing';
    public static final String TA_Enquiry_SUCCESS = 'TA Enquiry is Successful!';
    public static final String TA_Enquiry_FAILURE = 'TA Enquiry is Failed!';
    public static final String TA_Enquiry_MANDATORY = 'TA Enquiry Mandatory Parameters is missing';
    public static final string Case_Not_Found='CaseNotFound';
    public static final string OPPORTUNITY_OBJECT_NAME ='Opportunity';
    public static final string DISBURSEMENT_DETAILS ='Disbursemnet Details';
     public static final string RC_DETAILS ='RC Verification';
    /*** Posidex Constants ***/
    public static final String DEDUPE_FIELD_SET = 'Dedupe_Screen_Details';
    public static final String DEDUPE_KYC_FIELD_SET = 'Dedupe_KYC_Fields';
    public static final String SOURCE_AUTHENTICATION_TOKEN = 'posidex';
    public static final String SOURCE_SYSTEM_NAME = 'admin';
    public static final String UCIC_COMMENT_EXISTING = 'ExistingUCIC';
    public static final String UCIC_TYPE_EXISTING = 'EXISTING';
    public static final String UCIC_COMMENT_NEW = 'NewUCIC';
    public static final String DEFAULT_UCIC = 'U1';
    public static final String UCIC_TYPE_NEW = 'NEW';
    public static final String SECURITY_POST_DATED ='Security Post Dated Cheque';
    public static final String CPC_EXECUTIVE_QUEUE = 'CPC Executives';
    public static final String CPC_EXECUTIVE_ROLE = 'CPC Executive';
    public static final String QC_EXECUTIVE_ROLE = 'QC_Executive';
    public static final String DIFFERENTIATOR = 'Differentiator Between Two Remarks';
    public static final String DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK = 'Differentiator Between Timestamp&Remarks';
    //AuthSession Constants
    public static final String AUTH_SESSION_SESSIONTYPE_UI = 'UI';
    //Manual Underwriting Constans
    public static final String SALES_UNDERWRITING = 'Sales Underwriting';
    public static final String FCU = 'FCU';
    public static final String CREDIT_UNDERWRITING = 'Credit Underwriting';
    public static final String ESCALATION = 'Escalation';
    public static final String L1 = 'L1';
    public static final String L2 = 'L2';
    public static final String L3 = 'L3';
    public static final String L4 = 'L4';
    public static final String L5 = 'L5';
    public static final String L6 = 'L6';

    //Manual Underwriting Constants for Ratio screen

    public static final String FREE_FLEET = 'Free to Fleet Ratio (FFR) %';
    public static final String PRE_FUNDING = 'Pre- funding Fleet addition in 12 months';
    public static final String MAX_VEHICLES = 'Maximum Vehicles Funded';
    public static final String CASH_ACCRUAL = 'Cash Accrual/PAT Norms';
    public static final String DEBT_EQUITY = 'Debt Equity';
    public static final String CURRENT_RATIO = 'Current Ratio';
    public static final String LIQUIDITY_RATIO = 'Liquidity Ratio';
    public static final String INTEREST_COVERAGE = 'Interest Coverage Ratio';
    public static final String DEBT_SERVICE = 'Debt Service Coverage Ratio';
    public static final String NET_PROFIT = 'Net Profit 2 years';
    public static final String NET_WORTH = 'Net Worth to Net Sales';
    public static final String FIXED_ASSET = 'Fixed Asset Turnover Ratio';
    public static final String TOTAL_ASSET = 'Total Asset Turnover Ratio';
    public static final String RETURN_TO_CAPITAL = 'Return to Capital Employed';
    public static final String FREE_ASSETS = 'Free Assets to Total Assets';
    public static final String LEVERAGE = 'Leverage';
    public static final String DEBTOR_TURNOVER = 'Debtor Turnover Days';
    public static final String CREDITOR_TURNOVER = 'Creditor Turnover Days';

    //Constants for Proposal Summary Table

    public static final String TENURE = 'Tenure';
    public static final String LTV = 'LTV';
    public static final String AIR = 'AIR';
    public static final String PROCESSING_CHARGES = 'Processing Charges';
    public static final String DOCUMENTATION_CHARGES = 'Documentation Charges';
    public static final String STAMP_DUTY = 'Stamp Duty Fees';
    public static final String SANCTIONED_LOAN = 'Sanctioned Loan Amount';
    public static final String SERVICE_CHARGES = 'Service Charges';
    public static final String CASE_HANDLING_CHARGE = 'Cash Handling Charge';
    public static final String VALUATION_CHARGES = 'Valuation Charge';
    public static final String TOTAL_CHARGES = 'Total Charges';

    //Constants for Approval Status
    public static final String APPROVAL_TYPE_FOR_OPPORTUNITY_TEAM = 'Sanction,Pre-DO Approval';
    public static final String SEND_BACK_CREDIT = 'Send Back to Credit L1';
    public static final String SEND_BACK = 'Send Back';
    public static final String SYSTEM_VALIDATION_SEND_BACK = 'System Verification 1 sendback';
    public static final String APPROVE = 'Approve';
    public static final String REFER = 'Refer';
    public static final String REJECT = 'Reject';
    public static final String REJECTED = 'Rejected';
    public static final String REJECT_REVIEW = 'Reject Review';
    public static final String UNDERWRITER_REJECTED = 'Rejected by Underwriter';
    public static final String APPROVED = 'Approved';
    public static final String REMOVED = 'Removed';
    public static final String STARTED = 'Started';
    public static final String SUBMITTED = 'Submitted';
    public static final String REFERRED_COMMENTS = 'Referred Comments';
    public static final String APPROVAL_SUBMITTED = 'Approval Request Submitted';
    public static final String RECALL = 'Recall';
    public static final String RECALLED = 'Recalled';
    public static final String PENDING = 'Pending';
    public static final String ASSIGNED = 'Assigned';
    public static final String FORWARD = 'Forward';
    public static final String RETURN_MSG = 'Return';
    public static final String APPROVED_SALES_L2 = 'Approved by L2';
    public static final String APPROVED_SALES_L3 = 'Approved by L3';
    public static final String APPROVED_CREDIT_L1 = 'Approved by Credit L1';
    public static final String APPROVED_SUPERIOR_CREDIT = 'Approved by Superior Credit Head';
    public static final String APPROVED_SUPERIOR_SALES = 'Approved by Superior Sales Head';
    public static final String APPROVED_SALES_L1 = 'Approved by L1';
    public static final String DEFERRAL= 'Deferral';
    public static final String CREDIT_MANAGER= 'Credit Manager';
    public static final Set<String> APPROVAL_OPEN_STATUS = new Set<String>{'Approved','Recalled','Rejected','Send Back'};
    public static final Set<String> APPROVAL_TYPES = new Set<String>{'Sanction','Deferral'};
    public static final String DEFERRAL_DOCUMENT_CHECKLIST_FIELDSET_NAME = 'Deferred_Document_Checklist_View';
    public static final String PRE_DO_APPROVAL = 'Pre-DO Approval';
    public static final String SANCTION_APPROVAL = 'Sanction';

    // NSM Contants
    public static final String ASSET_MASTER = 'Assets Master';
    public static final String CONTRACT_TYPE = 'Contract type';
    public static final String ASSET_MASTER_CONTRACT_TYPE = 'Assets Master;Contract type';
    public static final String VERTICAL = 'Vertical';
    public static final String CIRCLE = 'Circle';
    public static final String MANUFACTURER_CODE = 'Manufacturer Code';
    public static final String PROCESS_TYPE = 'Process Type';

    public static final String BAU_SECTOR = 'BAU';
    public static final String BLM_SECTOR = 'BLM';
    public static final String BSO_SECTOR = 'BSO';
    public static final String FES_SECTOR = 'FES';
    public static final String BCV_SECTOR = 'BCV';
    public static final String BPL_SECTOR = 'BPL';
    // PL Product Type picklist values
    public static final String PL_PRODUCT_TYPE_SAL_PL = 'SAL PL';
    public static final String PL_PRODUCT_TYPE_XPL = 'XPL';
    public static final String PL_PRODUCT_TYPE_PQXPL = 'PQXPL';
    public static final String PL_PRODUCT_TYPE_Suvidha_PQ = 'SuvidhaPQ';  // added for PL-1912
    public static final String PL_PRODUCT_TYPE_SALPL = 'SALPL'; //added for PL-1912
    public static final String PASS_VEHICLE = 'PV';
    public static final String PV_ASSET_SEGMENT = 'Passenger Vehicle (PV)';
    public static final String LOAD_CARRYING_ASSET_SEGMENT = 'Load Carrying Vehicle (Eg: Super Carry / LMM / CV)';
    public static final String SANCTION_STAGE = 'Sanction';
    public static final String LOAN_APPLICATION = 'Loan Application';
    public static final String LOAN = 'Loan';
    public static final String CREDIT = 'Credit';
    public static final String PL_PRODUCT_TYPE_SUVIDHAPQ = 'SUVIDHA_PQ';

     // Profile name constants
     public static final String CPC_USER = 'CPC User';
     public static final String BRANCH_OPS_USER = 'Branch Ops User';
    public static final String QC_USER = 'Quality Control User';

    // Opportunity Stages :

    public static final String CANCELLED = 'Cancelled';
    public static final String WITHDRAWN = 'Withdrawn';
    public static final String WITHDRAWN_APPLICATIONS = 'Withdrawn Applications';
    public static final String DO_ISSUANCE = 'DO Issuance';
    public static final String STAGE_PRE_DO = 'Pre-DO';
    public static final String STAGE_CPC_VERIFICATION = 'CPC Verification';
    public static final String STAGE_POST_SANCTION = 'Post Sanction';
    public static final String DO_GEN_SUB_STAGE = 'DO Generation';
    public static final String DO_ISSUED_SUB_STAGE = 'DO Issued';
    public static final String STAGE_DISBURSEMENT = 'Disbursement';
    public static final String SUB_STAGE_DISBURSEMENT_IN_PROGRESS = 'Disbursement In Progress';
    public static final String SUB_STAGE_DISBURSEMENT_DONE = 'Disbursement Done';
    public static final String STAGE_QC_AUDIT = 'QC Audit';
    public static final String SUB_STAGE_VALIDATION = 'Validation';
    public static final String VALIDATION_FAILED = 'Validation Failed';
    public static final String REJECT_REVIEW_STAGE = 'Reject Review';
    public static final String REJECT_REVIEW_SUBSTAGE = 'Reject Review';
    //public static final String PARENT_CONTRCT_CLSR_SUB_STAGE = 'Parent Contract Closure';
    public static final String IBT_PROCESSING_SUB_STAGE = 'IBT Processing';
    public static final String NOC_ALREADY_RESTRICTED_MESSAGE = 'Contract is already restricted by';
    //Added opportunity for WL Product Type
    public static final String WL_PRODUCT_TYPE_PAIBT = 'PAIBT';
    public static final String WL_PRODUCT_TYPE_PAIBTWA = 'PAIBTWA';

    //document checklist content types
    public static final String APPLICATION_PDF = 'application/pdf';
    public static final String IMAGE_JPEG = 'image/jpeg';
    public static final String IMAGE_PNG = 'image/png';
    public static final String PDF = '.pdf';
    public static final String JPEG = '.jpeg';
    public static final String PNG = '.png';
    public static final String TEXT_HTML = 'text/html';
    public static final String HTML = '.html';
    public static final Map<String, String> CONTENT_TYPE_EXTENSION_MAP = new Map<String, String>{
                                                                            'image/jpeg' => 'jpeg',
                                                                            'image/jpg' => 'jpg',
                                                                            'image/png' => 'png',
                                                                            'application/pdf' => 'pdf',
                                                                            'text/html' => 'html',
                                                                            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' => 'xlsx',
                                                                            'application/vnd.ms-excel' => 'xls',
                                                                            'message/rfc822' => 'eml',
                                                                            'application/vnd.ms-outlook' => 'msg'
                                                                            };

    // QC Sampling Type
    public static final String Sampling_Type_QC =  'QC';
    public static final String Sampling_Type_CPC = 'CPC';

    // Mandate Status
    public static final String FAILED =  'Failed';
    public static final String ACCEPTED = 'Accepted';
    public static final String ACTIVE = 'Active';

    // Form60
    public static final String TODAY_DATE =  'TodayDate';
    public static final String AADHAR_CARD =  'AAdhar_No';
    public static final String DRIVING_LICENSE =  'DL';
    public static final String PASSPORT =  'Passport';
    public static final String VOTER_ID =  'Voter Id';
    public static final String NREGA_CARD =  'NREGA Card';
    public static final String NPR =  'NPR';
    public static final String UIDAI =  'UIDAI';
    public static final String RTO =  'RTO';
    public static final String GOI =  'Government of India';
    public static final String ECI =  'Election Commission of  India';
    public static final String MHA =  'Ministry of Home Affairs';

    //Queue Names
    public static final String CPC_EXECUTIVES = 'CPC_Executives';
    public static final String CPC_AI_QUEUE = 'CPC_AI_Queue';

    //Task Constants
    public static final String TASK_TYPE = 'TVR Review';
    public static final String TVR_TASK_TYPE = 'TVR Review';
    public static final String POST_SANCTION_TASK_TYPE = 'Post Sanction CPC Review';
    public static final String PRE_DO_TASK_TYPE = 'Pre-DO CPC Verification';
    public static final String DEDUPE_TASK_TYPE = 'Probable Match Review';
    public static final String DISBURSEMENT_TASK_TYPE = 'Disbursement Entry Review';
    public static final String SPDC_ENTRY_CHECKER_TASK_TYPE = 'SPDC Checker Activity';
    public static final String QUALITY_CONTROL_CASE_TYPE = 'Quality_Control';

    //TVR Constants
    public static final String APPLICANT_OBJECT = 'Applicant__c';
    public static final String APPLICANT_TYPE = 'Applicant_Type__c';
    public static final String APPLICANT_ID = 'Id';
    public static final String APPLICANT_ID_C = 'Applicant_Id__c';
    public static final String PERMANENT_ADDRESS = 'PERMANENT_ADDRESS';
    public static final String DATE_OF_BIRTH = 'Date_of_Birth__c';
    // public static final String EMI_DUE_DATE = 'EMI_Due_Date__c';
    public static final String EMI_DUE_DATE = 'EMI_Dues_Date__c';// RG UDBTEY-3819 Replacement of EMI_Due_Date
    public static final String INSURANCE = 'Insurance';
    public static final String ASSETLOANDETAILS = 'Asset & Loan Details';

    //Cam Constants
    public static final String MAS = 'MAS';
    public static final String MLS = 'MLS';
    public static final String MAHINDRA_AROGYA_SURAKSHA = 'Mahindra Arogya Suraksha';
    public static final String MAHINDRA_LOAN_SURAKSHA = 'Mahindra Loan Suraksha';
    public static final String ADVANCE_EMI = 'ADVANCE EMI';
    public static final String CURRENT = 'Current';

    //Disbursement
    public static final String DISBURSEMENT = 'Disbursement';
    public static final String SANCTION = 'Sanction';

	//Mode of ACH
    public static final String EMANDATE = 'E-Mandate';
    public static final String ENACH = 'E-NACH';
    public static final String UPI = 'UPI';
    public static final String REPAYMENT_MODE_PDC = 'PDC';
    public static final String REPAYMENT_MODE_CASH = 'CASH';
    public static final String REPAYMENT_MODE_NACH = 'NACH';
    public static final String UPI_AUTHENTICATION_MODE = 'U';

    //Pre do issuance error
    public static final String GROUP_EXPOSURE_API_ERROR = 'Group Exposure API Error';
    // Send Back picklist value for a Group Exposure failure.
    public static final String GROUP_EXPOSURE_VALIDATION_ERROR = 'Group Exposure Validation Error';

    // DO API
    public static final String BUSINESS_DIRECT = 'Business Direct';
    public static final String DIRECT_MARKETING = 'Direct Marketing';
    public static final String DOCUMENT_GENERATION_DOAPI_EXCEPTION = 'There is some issue with Document Master Configuration.';

    //Combined Document Generation
    public static final String PSL_CATEGORY_AGRICULTURE_WITH_LANDHOLDING = 'Agriculture - With Land Holding';
    public static final String PSL_CATEGORY_AGRICULTURE_WITHOUT_LANDHOLDING = 'Agriculture - With No Land Holding';
    public static final String PSL_CATEGORY_DISTRESS = 'Loan for Distress person up to Rs 1 lac';
    public static final String PSL_CATEGORY_NON_PSL = 'Non PSL';
    public static final String INSTALLMENT_MODE_ADVANCE = 'Advance';
    public static final String DEALER = 'Dealer';
    public static final String SELLER = 'Seller';
    public static final String BROKER = 'Broker';
    public static final String OEM = 'OEM';
    public static final String OTHERS = 'Other';
    public static final String FINANCIER = 'Financier';

    //DDAS Integration Constants
    public static final String DDAS_API_KEY = '3iBjsuV4Y8eHFATaexw1mOhfCC8WKBAcAfmJ7OdesfcWi06e';
	public static final String DDAS_CONTENT_TYPE = 'application/json';
    public static final String DDAS_Cookies = 'ac5f5=1696407758006-686604384; TS01f1837b=01d07c9bce6259a5b4ea30834282c8f123e69089f14ff39118906ad50864765ac379b0d00ac02aecd9ce7b7d3ba6ae9aa581502d35';
    public static final String DDAS_INTEGRATION_MASTER = 'DDAS Integration';

    // User Allocation Mapping
    public static final String INACTIVE='In-Active';

    // FCU document upload
    public static final String DOWNLOAD_URL='/sfc/servlet.shepherd/document/download/';
    public static final String USER_TYPE='Standard';
    public static final String ONE_APP_NOTIFICATION = 'OneAppNotification';
    public static final String JWT_TOKEN = 'JwtToken';

    // MF AI
    public static final String MF_AI_NOTIFICATION = 'MFAINotification';
    public static final String MF_AI_PS_NOTIFICATION = 'MFAIPostSanctionNotification';
    public static final String MF_AI_PREDO_NOTIFICATION = 'MFAIPredoNotification';
    public static final String MFPreSanctionAINotification = 'MFPreSanctionAINotification';
    public static final String FOS_FAILED_DMS_NOTIFICATION_API = 'FOSFailedDMSNotification';
    public static final String MF_AI_DO_NOTIFICATION = 'MFAIDoNotification';

    // MF AI Outcome
    public static final String AI_OUTCOME_GREEN = 'Green';
    public static final String AI_OUTCOME_RED = 'Red';
    public static final String AI_OUTCOME_AMBER = 'Amber';
    public static final String AI_OUTCOME_WHITE = 'White';

    // TIMBLE
    public static final String TIMBLE_NOTIFICATION = 'TIMBLENotification';
    public static final String TIMBLE_DOCUMENT = 'Timble Document';

    // TIMBLE
    public static final String GCP_GET_DOCMENT_LINK_IM = 'GCP Get Document Link';
    public static final String GCP_DOCUMENT_IM = 'GCP Document';

    // Custom Metadata
    public static final String  ELIGIBLE_TRACTOR_VERTICAL = 'Eligible_Tractor_Vertical_Sector';

    // Case Type
    public static final String DEDUPE_CASE_TYPE = 'Dedupe';
    public static final String DISBURSEMENT_CASE_TYPE  = 'Disbursement';
    public static final String POST_SANCTION_VERIFICATION_CASE_TYPE = 'Post Sanction Verification';
    public static final String PRE_DO_VERIFICATION_CASE_TYPE = 'Pre-DO Verification';
    public static final String TVR_CASE_TYPE  = 'TVR';

    //QR-UDO API
    public static final String QR_UDO_API = 'QR UDO API';
    public static final String QR_UDO_API_KEY = '3iBjsuV4Y8eHFATaexw1mOhfCC8WKBAcAfmJ7OdesfcWi06e';
    public static final String POST_SANCTION_FOS_INTEGRATION = 'postsanction';

    // Reminder Escalation Batch
    public static final String COMPLETED_DEFERRED  ='Completed with Deferred';
    public static final String RECEIVED='Received';
    public static final String REMINDER_NOTIFICATION ='Reminder_Notification';

    //FES Record Type
    public static final String FES_RECORD_TYPE  ='FES';

    //ESTAMP TYPE
    public static final String ESTAMP_TYPE_SHCIL        = 'SHCIL';
    public static final String ESTAMP_TYPE_TRADITIONAL  = 'traditional';
    public static final String ESTAMP_TYPE_PREPROCURED  = 'preprocured_estamp';

    //Flow error variable
    public static final String FLOW_ERROR_START = 'This error occurred:';
    public static final String FLOW_ERROR_END = 'You can look up ExceptionCode values';

    //RC Limit Constants
	public static final String RC_LIMIT_AVAILABLE = 'Available';
    public static final String RC_LIMIT_NOT_AVAILABLE = 'Not Available';
    public static final String VEHICLE_TYPE_PERSONAL_VEHICLE = 'PV';
    public static final String VEHICLE_TYPE_TRACTOR = 'FES';
    public static final String VEHICLE_TYPE_POCL = 'POCL';
    public static final String RC_LIMIT_ELIGIBLE_VERTICLES = 'Vertical_Eligible_for_RC_Limit';
    public static final String RC_LIMIT_FLOW_DISPLAY_MESSAGE_AVAILABLE = 'RC Balance is available for Dealer!';
    public static final String RC_LIMIT_FLOW_DISPLAY_MESSAGE_NOT_AVAILABLE = 'RC Balance is not available for Dealer!';

    //Valuation report valiables
    public static final String VALUATION_REPORT = 'Valuation Report';
    // Asset Dedupe Report developer name (MT-14675)
    public static final String ASSET_DEDUPE_REPORT_DEVELOPER_NAME = 'Application_to_Application_Asset_Dedupe';
    //InstallmentType Constant
    public static final String NONEQUATED_INSTALLMENT = 'Non-Equated';
    //Graded Contants
    public static final String INSTALLMENT_AMOUNT_BASED = '6';
    public static final String INSTALLMENT_PERCENTAGE_BASED = '5';
    // Represents the principal percentage
    public static final String PRINCIPAL_PERCENTAGE_BASED = '4';


    //Customer Details API Constant
    public static final String TOPUP = 'Topup';

    //Loan Contract Type
    public static final String LOAN_CONTRACT_TYPE_NEW = 'New';
    public static final String LOAN_CONTRACT_TYPE_USED = '2';
    public static final String LOAN_CONTRACT_TYPE_SALE_PURCHASE = 'Sale_Purchase';
    public static final String LOAN_CONTRACT_TYPE_EXTERNAL_REFINANCE = 'External_Refinance';
    public static final String LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE = 'Internal_BT_Refinance';

    //Loan Contract Label
    public static final String LOAN_CONTRACT_TYPE_SALE_PURCHASE_LBL = 'Sale Purchase';
    public static final String LOAN_CONTRACT_TYPE_EXTERNAL_REFINANCE_LBL = 'External Refinance';
    public static final String LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE_LBL = 'Internal Balance Transfer / Refinance';

    //Loan Parent Contract Status
    public static final String CONTRACT_STATUS_LIVE = 'Live';
    public static final String CONTRACT_STATUS_CLOSED = 'Closed';
    public static final String PARENT_STRING = 'Parent';
    public static final String PARENT_STRING_SMALL = 'parent';
    public static final String CHILD_STRING = 'child';
    public static final String ELIGIBILITY_VALIDATION_FAILED = 'Eligibility Validation Failed';

    //POLICY EXPIRING RENEWEL OPTION
    public static final String POLICY_WITH_MIBL_INSURANCE = 'Proceed with MIBL Insurance';

    public static final String ADDITIONAL_VALIDATION_SECTION_NAME = 'Post Sanction Additional Validations';
	public static final String LOAN_ASSET = 'Loan_Asset__c';
    //Approval Action
    public static final String FORWARDED_FOR_DELEGATION = 'Forwarded For Delegation';

    //Permission Set
    public static final String DELEGATE_ADMIN = 'Delegate_Admin';

    //TVR API Constants
    public static final String TVR_API = 'Validate_TVR_API';
    public static final String LOS_ENVIRONMENT = 'SFDC';
    public static final String PURPOSE = 'AI-TVRQA';
    public static final String MODULE_CODE = '5';
    public static final String PERMANENT = 'Permanent';

    //DELETE Dedupe Match Results
	public static final Boolean TO_DELETE = false;

    public static final String LMS_API_FAILURE_MESSAGE = 'LMS Update API Failed!';
    public static final String REPAYMENT_API_FAILURE_MESSAGE = 'Repayment API Failed!';

    public static final String  PROCESS_OF_APPLICATION_CAT_C ='CAT C';
    public static final String  PROCESS_OF_APPLICATION_CAT_A ='CAT A';
    public static final String  PROCESS_OF_APPLICATION_CAT_B ='CAT B';

    public static final String CASH_HANDLING = 'CASH HANDLING CHARGES';

    public static final String POST_SANCTION_STAGE = 'Post Sanction';
    public static final String SV1_STAGE = 'System Verification 1';

    //FCU Status
    public static final String FCU_STATUS_SCREENED = 'FCU Screened';
    public static final String FCU_STATUS_SAMPLED = 'FCU Sampled';
    public static final String FCU_STATUS_APPROVAL_IN_PROGRESS = 'FCU Approval In Progress';
    public static final String FCU_STATUS_REJECTED = 'FCU Rejected';
    public static final String FCU_STATUS_APPROVED = 'FCU Approved';
    public static final String FCU_STATUS_SEND_BACK = 'FCU Send Back';
    public static final String FCU_STATUS_SEND_BACK_BY_APPROVER = 'FCU Send Back by Approver';
    public static final String FCU_STATUS_POSITIVE = 'FCU Positive';
    public static final String OPP_SUB_STAGE_DEVIATION = 'Deviation';
    public static final String FOS_NOTIFICATION_NOT_TRIGGERED = 'Not Triggered';

    public static final String FCU_SENDBACK_NOTIFICATION_SUCCESS = 'RCU sent back the application and notification triggered to FOS successfully. Please check in FOS app.';
    public static final String FCU_SENDBACK_NOTIFICATION_FAILURE = 'RCU sent back the application and notification to FOS failed. Please have support team to retry';
    public static final String FCU_REJECTED_NOTIFICATION_SUCCESS = 'RCU rejected the application and notification triggered to FOS successfully. Please check in FOS app.';
    public static final String FCU_REJECTED_NOTIFICATION_FAILURE = 'RCU rejected the application and notification to FOS failed. Please have support team to retry.';
    public static final String FCU_REJECTED_NOTIFICATION_NOT_TRIGGERED = 'RCU rejected the application. FOS notification is not yet triggered.';
    public static final String UNDERWRITER_APPROVAL_NOTIFICATION_SUCCESS = 'Underwriter approved the application and notification triggered to FOS successfully. Please check in FOS app.';
    public static final String UNDERWRITER_APPROVAL_NOTIFICATION_FAILURE ='Underwriter approved the application and notification to FOS failed. Please have support team to retry.';
    //Added by Yash for colending cases MT-19288
    public static final String SV1_APPROVAL_NOTIFICATION_SUCCESS = 'SV1 approved the application and notification triggered to SuperApp successfully. Please check in SuperApp.';
    public static final String SV1_APPROVAL_NOTIFICATION_FAILURE = 'SV1 approved the application and notification to SuperApp failed. Please have support team to retry.';
    public static final String UNDERWRITER_SENDBACK_NOTIFICATION_SUCCESS = 'Underwriter sent back the application and notification triggered to FOS successfully. Please check in FOS app.';
    public static final String UNDERWRITER_SENDBACK_NOTIFICATION_FAILURE = 'Underwriter sent back the application and notification to FOS failed. Please have support team to retry.';
    public static final String APPLICATION_PENDING_FOR_APPROVAL = 'Application is in Underwriter approval and pending with ';
    public static final String NO_UNDERWRITER_APPROVAL ='No Underwriter Approval for this Application.';
    public static final String APPLICATION_PENDING_FOR_CPC_APPROVAL = 'Application is in CPC review pending with ';
    public static final String APPLICATION_PENDING_FOR_QC_APPROVAL = 'Application is in QC review pending with';
    public static final String CPC_SENDBACK_NOTIFICATION_SUCCESS = 'CPC sent back the application and notification triggered to FOS successfully. Please check in FOS app.';
    public static final String CPC_SENDBACK_NOTIFICATION_FAILURE = 'CPC sent back the application and notification to FOS failed. Please have support team to retry';
    public static final String FOS_NOTIFICATION_NOT_YET_TRIGGERED = 'FOS Notification is not yet triggered.';
    public static final String CPC_APPROVAL_FOS_NOTIFICATION_SUCCESS = 'CPC approved the application and notification triggered to FOS successfully. Please check in FOS app.';
    public static final String CPC_APPROVAL_FOS_NOTIFICATION_FAILURE = 'CPC approved the application and notification to FOS failed. Please have support team to retry.';
    public static final String DO_ISSUED_MESSAGE ='DO is issued for this application!';
    public static final String DO_ISSUANCE_IN_PROGRESS ='DO Issuance in progress.';
    public static final String PENDING_WITH_FCU ='Application is pending with RCU to complete RCU action';
    public static final String UNABLE_TO_VALIDATE_ELIGIBILITY = 'Unable to validate eligibility';
    public static final String UNDERWRITER_REJECT_REVIEW_NOTIFICATION_SUCCESS = 'Underwriter Reject-Review the application and notification triggered to FOS successfully. Please check in FOS app.';
    public static final String UNDERWRITER_REJECT_REVIEW_NOTIFICATION_FAILURE ='Underwriter Reject-Review the application and notification to FOS failed. Please have support team to retry.';
    public static final String UNDERWRITER_REJECT_NOTIFICATION_SUCCESS = 'Underwriter Rejected the application and notification triggered to FOS successfully. Please check in FOS app.';
    public static final String UNDERWRITER_REJECT_NOTIFICATION_FAILURE ='Underwriter Rejected the application and notification to FOS failed. Please have support team to retry.';
    public static final String ELIGIBILITY_VALIDATION_ERROR ='Customer is not Eligible to proceed ahead with this application.';
    public static final String NO_ACTION_PENDING_FROM_SFDC ='No action Pending from SFDC.';
    public static final String FCU_SKIPPED_MANAGER_NOT_AVAILABLE = 'RCU Manager not available for current Branch. Hence RCU is Skipped.';
    public static final String HOLD_DISBURSEMENT_VALIDATION_ERROR = 'Hold Disbursement Validation Error';


    public static final String QC_SKIPPED = 'QC Skipped';
    public static final String FORCED_LOGOUT = 'Forced Logout';

    public static final String LOAN_APPLICATION_CURRENT_STATE_SUCCESS = 'Loan Application Current State fetched Successfully.';
    public static final String LOAN_APPLICATION_FAILURE_APP_ID_BLANK = 'Please enter Valid Loan Application Id';
    public static final String LOAN_APPLICATION_FAILURE_APP_NOT_AVAIL = 'Loan Application is not available.';

    public static final String SALE_PURCHASE_CONTRACT_TYPE_NUMBER = '4';
    public static final String EXTERNAL_REFINANCE_CONTRACT_TYPE_NUMBER = '2';
    public static final String INTERNAL_BT_REFINANCE_CONTRACT_TYPE_NUMBER = '3';
    public static final String NEW_CONTRACT_TYPE_NUMBER = '1';
    public static final String UNDERWRITER_UPLOADED_DOCUMENT_NAME = 'Underwriter Uploaded Document';
    public static final String  DEALER_RECOMMENDATION_LETTER = 'Dealer Recommendation letter';

    // Dealer Recommendation Frequency Constants
    public static final String FREQUENCY_MONTHLY = 'Monthly';
    public static final String FREQUENCY_QUARTERLY = 'Quarterly';
    public static final String FREQUENCY_ANNUALLY = 'Annually';

    public static final String CHILD_MINIMUM_INSTALMENT = 'CHILD_MINIMUM_INSTALMENT';
    public static final String CHILD_LOAN_FIN_AMOUNT = 'CHILD_LOAN_FIN_AMOUNT';
    public static final String Minimum_Instalment = 'Minimum_Instalment';
    public static final String FIN_AMOUNT = 'FIN_AMOUNT';
    public static final String SIGNED = 'signed';

    //NOC Status
    public static final String NOC_PRINT = 'Noc-Print';
    public static final String NOC_ENTRY = 'Noc-Entry';
    public static final String GOOD_ERROR_CODE = 'NOC031';

    //PAYOUT Types
    public static final String PAYOUT_TYPE_DEALER = 'Dealer';
    public static final String PAYOUT_TYPE_BROKER = 'Broker';
    public static final String PAYOUT_TYPE_BOTH = 'Both';
    public static final String CREDIT_USER_LEVELS ='C1,C2,C3,C4,C5,C6,C7';

    //Entity Type
    public static final String NON_INDIVIDUAL = 'Non-Individual';
    public static final String AUTHORISED_SIGNATORY = 'Authorised Signatory';
    public static final String BENEFEICARY_OWNER = 'Benefeciary Owner';
    public static final String AS_VALUE = 'AS';
    public static final String BO_VALUE = 'BO';
    public static final String OWNER = 'Owner';
    public static final String PARTNER ='Partner';

    //Constitution type
    public static final String SOLE_PROPRIETORSHIP = 'Sole Proprietor';
    public static final String TRUST = 'Trust';

    //Do Generation Status
    public static final String DO_NOT_STARTED = 'Not Started';
    public static final String DO_NUMBER_GENERATION_FAILED = 'Do Number Generation Failed';
    public static final String DO_DOCUMENT_GENERATION_FAILED = 'Do Document Generation Failed';
    public static final String DO_COMPLETED = 'Completed';

    public static final String ESIGN_ERROR_MSG_NON_INDIVIDUAL = 'Esign failed as customer is non-individual.';
    //Generic Values
    public static final String DEFAULT_VALUE = 'Default';
    //Party Relationship value
    public static final String OTHERS_NI_VALUE = 'Others_NI';
    public static final String PROPRIETOR = 'Proprietor';
    //Asset Size
    public static final Integer ASSET_SIZE = 5;

    // Application to Application Asset Dedupe - MT-14675
    public static final String STAGE_DDE = 'DDE';
    public static final String APP_TO_APP_DEDUPE_PIPELINE_ERROR_CODE = 'Another application in pipeline';
    public static final String APP_TO_APP_DEDUPE_DO_ISSUED_ERROR_CODE = 'Asset already part of DO Issued Application';
    public static final String APP_TO_APP_DEDUPE_SENDBACK_PICKLIST_VALUE = 'App-To-App Asset Dedupe Validation Error';
    public static final String APP_TO_APP_DEDUPE_PIPELINE_MESSAGE = 'another application "{0}" in pipeline created by "{1}", This application cannot be processed till application is withdrawn';
    public static final String APP_TO_APP_DEDUPE_DO_ISSUED_MESSAGE = 'another application "{0}" DO Issued created by "{1}". This application cannot be processed.';

    //Loan Discovery API MT-17364
    public static final String LOAN_DISCOVERY_API = 'LOAN_DISCOVERY_API';
    public static final String LOAN_DISCOVERY_DEVIATION_CODE = 'LOANDISCOVERY';
    public static final String LOAN_DISCOVERY_DEVIATION_TYPE = 'LOAN_DISCOVERY';
    public static final String LOAN_DISCOVERY_DECISION_BLOCKED = 'BLOCKED';
    public static final String LOAN_DISCOVERY_DECISION_WARNING = 'WARNING';
    public static final String LOAN_DISCOVERY_DECISION_ALLOWED = 'ALLOWED';
    public static final String LOAN_DISCOVERY_FAILED = 'FAILED';
    public static final String LOAN_DISCOVERY_SUCCESS = 'SUCCESS';
    public static final String LOAN_DISCOVERY_LDD = 'LDD';
    public static final String LOAN_DISCOVERY_DEVIATION_DETAILS = 'LDD ';
    public static final String LOAN_DISCOVERY_DEVIATION_WARNING = 'LDD WARNING';
    public static final String LOAN_DISCOVERY_API_FAILED = 'Loan Discovery API Failed';

    public static final String LOAN_DISCOVERY_APPLICANT_RECORD_MANDATORY = 'Applicant record is mandatory for Loan Discovery API';
    public static final String LOAN_DISCOVERY_MOBILE_NUMBER_MANDATORY = 'Mobile Number is mandatory for Loan Discovery API for Applicant';
    public static final String LOAN_DISCOVERY_IDENTIFIER_MANDATORY = 'At least one identifier (PAN, DL, Passport, Voter ID, Cluster ID) must be provided for Applicant';
    public static final String LOAN_DISCOVERY_RESPONSE_PARSE_FAILED = 'Unable to parse Loan Discovery API response';
    public static final String LOAN_DISCOVERY_NO_RESPONSE = 'No response received from Loan Discovery API';

    //Push PDD Api MT-17578
    public static final String PUSH_PDD_API_ERROR = 'Push PDD API Error';
    public static final String PUSH_PDD_API_SUCCESSFUL = 'Push PDD API Successful';
    public static final String PUSH_PDD_API_NOT_STARTED = 'Not Started';
    //MT-18388
    public static final String FCU_SHERLOCK_API = 'FCU_Sherlock_API';
    public static final String UDYAM = 'UDYAM'; //MT-18885 MT-19149
    public static final String SUB_STAGE_CPV_VALIDATION = 'CPV Validation'; // MT-19643
    
    public static final String SALPL_WEB_NOTIFICATION_MASTER = 'SALPLWebNotification'; //SN-12738
    public static final String SALPL_WEB_FCU_NOTIFICATION_MASTER = 'SALPLWebFCUNotification'; //SN-12738
    public static final String PL_PRODUCT_TYPE_EPL = 'EPL_Web'; // SN-12722
    public static final String PL_PRODUCT_TYPE_SALPL_WEB = 'SALPL_Web'; // SN-12722
    public static final String PL_CONTRACT_TYPE_EPL = 'EPL_Web'; // SN-12722
    public static final String PL_CONTRACT_TYPE_SALPL_WEB = 'SALPL_Web'; // SN-12722
    /********************************************************
* @description method for code coverage
* @return String
*/
    public String methodForCoverage(){
        return 'NULL';
    }
}