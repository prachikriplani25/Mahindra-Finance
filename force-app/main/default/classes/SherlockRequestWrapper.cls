public class SherlockRequestWrapper {

    // =========================================================
    // HEADER-SEGMENT
    // =========================================================
    public HeaderSegment HEADER_SEGMENT = new HeaderSegment();

    public List<Inquiry> INQUIRY = new List<Inquiry>();

    public class HeaderSegment {
        public String INQ_DT_TM;
        public String REQ_VOL_TYP;
        public String REQ_ACTN_TYP;
        public String TEST_FLG;

        //public String USER_ID;
        //public String PWD;

        public String AUTH_FLG;
        public String AUTH_TITLE;
        public String RES_FRMT;
        public String MEMBER_PRE_OVERRIDE;
        public String RES_FRMT_EMBD;

        public String LOS_NAME;
        public String LOS_VENDER;
        public Integer LOS_VERSION;
        public String REQ_SERVICE_TYPE;

        public MFI MFI = new MFI();
        public Consumer CONSUMER = new Consumer();

        public Boolean IOI;

        public Commercial COMMERCIAL = new Commercial();
    }

    public class MFI {
        public Boolean INDV;
        public Boolean SCORE;
        public Boolean GROUP_DATA;
    }

    public class Consumer {
        public Boolean INDV;
        public Boolean SCORE;
    }

    public class Commercial {
        public Boolean SCORE;
    }

    // =========================================================
    // INQUIRY
    // =========================================================
    public class Inquiry {
        public ApplicantSegment APPLICANT_SEGMENT =
            new ApplicantSegment();

        public ApplicationSegment APPLICATION_SEGMENT =
            new ApplicationSegment();
    }

    // =========================================================
    // APPLICANT-SEGMENT
    // =========================================================
    public class ApplicantSegment {
        public List<Applicant> APPLICANT =
            new List<Applicant>();
    }

    public class Applicant {
        public String APPLICANT_TYPE;

        public ApplicantName APPLICANT_NAME =
            new ApplicantName();

        public DOB DOB = new DOB();

        public Ids IDS = new Ids();

        public Relations RELATIONS = new Relations();

        //public KeyPerson KEY_PERSON = new KeyPerson();

        //public Nominee NOMINEE = new Nominee();

        public Phones PHONES = new Phones();

        public String GENDER;

        public Emails EMAILS = new Emails();

        public AddressSegment ADDRESS_SEGMENT =
            new AddressSegment();

       // public List<CompanyDetails> COMPANY_DETAILS = new List<CompanyDetails>();
    }

    // =========================================================
    // APPLICANT-NAME
    // =========================================================
    public class ApplicantName {
        public String NAME1;
        public String NAME2;
        public String NAME3;
    }

    // =========================================================
    // DOB
    // =========================================================
    public class DOB {
        public String DOB_DATE;
        //public Integer AGE;
        //public String AGE_AS_ON;
    }

    // =========================================================
    // IDS
    // =========================================================
    public class Ids {
        public List<IdWrapper> ID = new List<IdWrapper>();
    }

    public class IdWrapper {
        public String TYPE;
        public String VALUE;
    }

    // =========================================================
    // RELATIONS
    // =========================================================
    public class Relations {
        public List<Relation> RELATION =
            new List<Relation>();
    }

    public class Relation {
        public String TYPE;
        public String NAME;
    }

    // =========================================================
    // KEY-PERSON
    // =========================================================
    public class KeyPerson {
        public String TYPE;
        public String NAME;
    }

    // =========================================================
    // NOMINEE
    // =========================================================
    public class Nominee {
        public String TYPE;
        public String NAME;
    }

    // =========================================================
    // PHONES
    // =========================================================
    public class Phones {
        public List<Phone> PHONE = new List<Phone>();
    }

    public class Phone {
        public String TELE_NO_TYPE;
        public Long TELE_NO;
    }

    // =========================================================
    // EMAILS
    // =========================================================
    public class Emails {
        public List<String> EMAIL = new List<String>();
    }

    // =========================================================
    // ADDRESS-SEGMENT
    // =========================================================
    public class AddressSegment {
        public List<Address> ADDRESS = new List<Address>();
    }

    public class Address {
        public String TYPE;
        public String ADDRESS_1;
        public String CITY;
        public String STATE;
        public Integer PIN;
    }

    // =========================================================
    // COMPANY-DETAILS
    // =========================================================
    public class CompanyDetails {
        public CompanyDetail COMPANY_DETAIL =
            new CompanyDetail();
    }

    public class CompanyDetail {
        public String COMPANY_NAME;
        public String RELATIONSHIP_TYPE;
    }

    // =========================================================
    // APPLICATION-SEGMENT
    // =========================================================
    public class ApplicationSegment {
        public String INQUIRY_UNIQUE_REF_NO;
        //public String CREDT_RPT_ID;
        public String CREDT_REQ_TYP;
        //public String CREDT_RPT_TRN_ID;
        public String CREDT_INQ_PURPS_TYP;
        public String CREDT_INQ_PURPS_TYP_DESC;
        public String CREDIT_INQUIRY_STAGE;
        public String CREDT_RPT_TRN_DT_TM;
        //public String MBR_ID;
        //public String KENDRA_ID;
        public Integer BRANCH_ID;
        public String LOS_APP_ID;
        public Decimal LOAN_AMOUNT;
    }
}