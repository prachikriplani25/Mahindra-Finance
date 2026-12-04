/**
** @author        
** @date          08/05/2023
** @description   This class is used for applicant object
** Test class : 
**
*/
public without sharing class ApplicantService {

        /**
        * @description This method return list of applicants with current address
        * @param applicantIds set of applicant ids  
        * @return List of applicants
        */
    public static List<Applicant__c> getApplicants(Set<Id> applicantIds){
        return [SELECT Id, First_Name__c, Applicant_Id__c,Applicant_Full_Name__c, Last_Name__c,Loan__r.Cumulative_Stamp_Duty__c,
                Loan__c,Loan__r.Offer_EMI__c,Mobile_Number__c ,Email_Id__c ,Risk_Rating__c, KYC_Review_Date__c, Loan__r.Total_No_of_Units__c,Loan__r.Assets_to_be_Disbursed__c,
                Loan__r.eSignature_Type__c,CIF_Number__c, Constitution__c, Loan__r.Sector__c, Customer_Segment__c, KYC_Mode__c,Loan__r.Stamp_Duty_State_Code__c,
                Nature_of_Business__c, Name, UAM_Number__c, Age__c, Declared_Annual_Gross_Income__c, Politically_Exposed_Person__c, 
                Loan__r.Loan_Asset__r.Variant__r.Manufacturer_Code__c, Entity_Type__c, Entity_Name__c, Date_of_Incorporation__c,Loan__r.Application_Id__c,
                Posidex_Output__c, Loan__r.Contract_Type__c,
                (SELECT Address_Line_1__c, Address_Line_2__c, State__c, City__c, Address_Type__c 
                 FROM Addresses__r 
                 WHERE Address_Type__c =: GlobalConstants.CURRENT_ADDRESS_TYPE OR Address_Type__c =: GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE)
                FROM Applicant__c 
                WHERE Id in: applicantIds WITH SYSTEM_MODE];
    }

        /**
        * @description This method return list of applicants with current address
        * @param applicantIds set of applicant ids  
        * @return List of applicants
        */
        public static List<Applicant__c> getApplicantsWithIncomeDetails(Set<Id> applicantIds){
                return [SELECT Id, First_Name__c, Applicant_Id__c,Applicant_Full_Name__c, Last_Name__c,Loan__r.Cumulative_Stamp_Duty__c,
                                Loan__c,Loan__r.PL_Product_Type__c, Loan__r.Offer_EMI__c,Mobile_Number__c ,Email_Id__c ,Risk_Rating__c, KYC_Review_Date__c, Loan__r.Total_No_of_Units__c,Loan__r.Assets_to_be_Disbursed__c,
                                Loan__r.eSignature_Type__c,CIF_Number__c, Constitution__c, Loan__r.Sector__c, Customer_Segment__c, KYC_Mode__c, Posidex_Entity_Code__c, 
                                Nature_of_Business__c, Name, UAM_Number__c, Age__c, Declared_Annual_Gross_Income__c, Politically_Exposed_Person__c, 
                        	    Loan__r.Loan_Asset__r.Variant__r.Manufacturer_Code__c, Entity_Type__c, Entity_Name__c, Date_of_Incorporation__c,
                                IA_TotalNetIncome__c, Business_Turnover__c, Total_Monthly_Income__c,Customer_Sub_Segment__c, //added Customer_Sub_Segment__c for MT-17142
                                (SELECT Address_Line_1__c, Address_Line_2__c, State__c, City__c, Address_Type__c 
                                    FROM Addresses__r 
                                    WHERE Address_Type__c =: GlobalConstants.CURRENT_ADDRESS_TYPE OR Address_Type__c =: GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE), 
                                		  Loan__r.Application_Id__c, Applicant_Type__c, Loan__r.BRE_Trigger__c, (SELECT Id, NetIncome__c FROM Viability_Templates__r WHERE Is_Active__c = true),
                                (SELECT Id, Annual_Turnover__c,Latest_Month_salary__c, ABB__c  FROM Applicant_Financials__r WHERE IS_Active__c = true)
                        FROM Applicant__c 
                        WHERE Id in: applicantIds WITH SYSTEM_MODE];
        }
        
        /**
        * @description This method return list of applicants with current address
        * @param loanId opportunity record id
        * @param applicantType applicant type
        * @return List of applicants
        */
        public static List<Applicant__c> getApplicant(Id loanId, String applicantType){
                return [SELECT Id, First_Name__c,Applicant_Full_Name__c, Last_Name__c, Loan__c,Loan__r.Application_Id__c,Loan__r.Loan_Account_Number__c,toLabel(Constitution__c),
                                Loan__r.Sanctioned_Loan_Amount__c, Loan__r.Cumulative_Sanctioned_Loan_Amount__c, Loan__r.Stamp_Duty__c, Mobile_Number__c ,Email_Id__c ,Loan__r.Cumulative_Stamp_Duty__c, Company_Salutation__c,Loan__r.Stamp_Duty_State_Code__c ,
                                toLabel(Title__c),Middle_Name__c,Loan__r.eSignature_Type__c,Gender__c, Date_of_Birth__c, Age__c,Entity_Name__c,Entity_Type__c,Business_Turnover__c,cKYC_Number__c,
                                Marital_Status__c, Politically_Exposed_Person__c,Nationality__c, Father_Name__c, Mother_Name__c, Alternate_Mobile_Number__c,Loan__r.Total_No_of_Units__c,Loan__r.Assets_to_be_Disbursed__c,Loan__r.Surcharge__c,
                                PAN_ID__c, Use_Form_60__c, toLabel(POI_Type__c), POI_ID__c, toLabel(POA_Type__c), POA_ID__c, toLabel(Customer_Segment__c), toLabel(Customer_Sub_Segment__c), Declared_Annual_Gross_Income__c,
                                Total_Employment__c, Religion__c, Category__c, PSL_Category__c, Landholding__c, Agriculture_Category__c, Purpose_of_Loan__c, Education_Qualification__c,
                                Date_of_Incorporation__c,Name_as_per_POI__c,Name_as_per_POA__c,RecordTypeId,Name_Address_Undertaking__c,Consent_Language_Preference__c,No_of_Earning_Members__c,Number_of_Dependents__c,Asset_Segment__c, 
                                KYC_Reference_Number__c,
                                (SELECT Address_Line_1__c, Address_Line_2__c,Address_Line_3__c,District__c,
                                        State__c, City__c,Zip_Code_Value__c,Address_Type__c,
                                 		Related_Taluk__r.Name,
                                        toLabel(Related_City__r.District__r.State__c),
                                 		toLabel(Related_Taluk__r.District__r.State__c)
                                FROM Addresses__r 
                                WHERE Address_Type__c =: GlobalConstants.CURRENT_ADDRESS_TYPE OR Address_Type__c =: GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE
                                )
                        FROM Applicant__c 
                        WHERE Loan__c =: loanId AND
                                Applicant_Type__c =: applicantType WITH SYSTEM_MODE];
        }
        
        /**
        * @description Created this method to return multiple types of applicants under loan application.
        * @author Rohit Goel | 05-16-2023 
        * @param loanId 
        * @param applicantType 
        * @return List<Applicant__c> 
        **/
        public static List<Applicant__c> getApplicants(Id loanId, List<String> applicantType){
                return [SELECT Id,CIF_Number__c,Applicant_Id__c, First_Name__c,Applicant_Full_Name__c, Last_Name__c, 
                        Loan__c,Mobile_Number__c ,Email_Id__c,Applicant_Type__c,Loan__r.eSignature_Type__c,
                        Loan__r.Loan_Asset__r.Variant__r.Manufacturer_Code__c,Entity_Type__c, Constitution__c, Loan__r.Total_No_of_Units__c,Loan__r.Assets_to_be_Disbursed__c
                        FROM Applicant__c
                        WHERE Loan__c =: loanId AND
                              Applicant_Type__c IN : applicantType 
                              WITH SYSTEM_MODE
                       Order By Applicant_Type__c]; 
        }
    
        /**
        * @description Created this method to return multiple types of applicants under loan application.
        * @author Rohit Goel | 05-16-2023
        * @param applicantId 
        * @return List<Applicant__c> 
        **/
        public static List<Applicant__c> getApplicantsByIdForSelectiveEsign(Id applicantId){
                return [SELECT Id,Applicant_Id__c, First_Name__c,Applicant_Full_Name__c, Last_Name__c, 
                                Loan__c,Mobile_Number__c ,Email_Id__c,Applicant_Type__c,Loan__r.eSignature_Type__c,
                        	Loan__r.Loan_Asset__r.Variant__r.Manufacturer_Code__c, Entity_Type__c, Constitution__c, Loan__r.Total_No_of_Units__c,Loan__r.Assets_to_be_Disbursed__c
                        FROM Applicant__c 
                        WHERE Id =: applicantId 
                        WITH SYSTEM_MODE]; 
        }

        /**
        * @description Returns Party_Relationship__c records of type Authorised Signatory for the given
        * Non-Individual applicant IDs. Used by ESignService to include AS parties as eSign signers
        * when the primary loan party is a Non-Individual entity.
        * @param nonIndividualApplicantIds Set of Non-Individual Applicant__c record IDs
        * @return List<Party_Relationship__c> with Related_Party__r and parent Loan details populated
        **/
        public static List<Party_Relationship__c> getAuthorisedSignatories(Set<Id> nonIndividualApplicantIds) {
            return [
                SELECT Id, Applicant__c,
                       Applicant__r.Applicant_Type__c,
                       Related_Party__r.Id,
                       Related_Party__r.Applicant_Id__c,
                       Related_Party__r.Applicant_Full_Name__c,
                       Related_Party__r.Mobile_Number__c,
                       Related_Party__r.Email_Id__c,
                       Applicant__r.Loan__r.eSignature_Type__c,
                       Applicant__r.Loan__r.Loan_Asset__r.Variant__r.Manufacturer_Code__c
                FROM Party_Relationship__c
                WHERE Applicant__c IN :nonIndividualApplicantIds
                AND Type__c = :GlobalConstants.AUTHORISED_SIGNATORY
                AND Is_Active__c = true
                WITH SYSTEM_MODE
                ORDER BY Applicant__c
            ];
        }

        /**
        * @description Created this method to return multiple types of applicants under document for resend invitation.
        * @author Snehil Jaiswal | 01-08-2024
        * @param documentId 
        * @return List<Applicant__c> 
        **/
        public static List<Applicant__c> getApplicantsForResendEsign(String documentId){
                return [SELECT Id,Applicant_Id__c, First_Name__c,Applicant_Full_Name__c, Last_Name__c, 
                                Loan__c,Mobile_Number__c ,Email_Id__c,Applicant_Type__c,Loan__r.eSignature_Type__c
                        FROM Applicant__c 
                        WHERE Id in (SELECT Applicant__c FROM Signer_Status__c WHERE Document_Checklist__c =: documentId and eSign_Status__c !=: GlobalConstants.COMPLETED)
                        WITH SYSTEM_MODE]; 
        }
    
    
        /**
        * @description Created a function to get data for applicant to be used in LMS integration
        * @author Rohit Goel | 06-02-2023 
        * @param loanId 
        * @return List<Applicant__c> 
        **/
        public static List<Applicant__c> getApplicantLMS(Id loanId){
                // RG Removed Resident_Type__c
                // RG 17/10 Removed Employer_Code__c
                return [SELECT Id,Name,Applicant_Id__c,Posidex_Entity_Code__c, First_Name__c,Applicant_Full_Name__c, Last_Name__c, Loan__c,Mobile_Number__c ,Email_Id__c,Applicant_Type__c,
                        Total_Experience__c,Gender__c,Title__c,Middle_Name__c,Date_of_Birth__c,Marital_Status__c,Constitution__c,Category__c,Customer_Segment__c,Religion__c, cKYC_Id__c, Loan__r.DateTimeCreated__c, 
                        POI_Type__c, POI_ID__c ,Employee_Code__c,Employment_Type__c,Nature_of_Employment__c,CIF_Number__c,LMS_Customer_Number__c,Declared_Annual_Gross_Income__c,Aadhar_Card_Vault_Reference__c,
                        Party_Relationship__c,Industry__c,Customer_Sub_Segment__c,Entity_Name__c,Date_of_Incorporation__c,Proof_Of_Business_1__c,Proof_Of_Business_2__c,UAM_Number__c,Certificate_Number__c,
                        Nature_of_Business__c,Business_Turnover__c,Business_Category__c, Loan__r.PL_Product_Type__c, 
                        Tax_Registration_Number__c,GSTIN_Number__c,POB_CIN__c,TAN__c,Consumer_Number__c,IE_Code__c,Consent_Language_Preference__c, POA_Type__c, POA_ID__c, POA_Expiry_Date__c,PAN_ID__c,PSL_Category__c,Purpose_of_Loan__c,
                        Allied_Activity_Details__c,Agriculture_Category__c, Mother_Name__c, Father_Name__c, Alternate_Mobile_Number__c ,Spouse_Name__c, Reference_Name_1__c, Reference_Name_2__c, Reference_Mobile_Number_1__c,
                        Entity_Type__c,Company_Email_ID__c,Representative_Mobile_Number__c,   
                        Reference_Mobile_Number_2__c, Relationship_with_Customer_1__c, Relationship_with_Customer_2__c, POI_Expiry_Date__c, KYC_Review_Date__c, Risk_Rating__c, KYC_Date_of_Declaration__c,
                        Verification_Date_as_per_CKYC__c, KYC_Mode__c, Residential_Status__c, Loan__r.DO_Issuance_Date__c, Customer_Type__c, Designation__c, Education_Qualification__c, Nationality__c, Type_of_Organisation__c,
                        POB_Document_Number_1__c,POB_Document_Number_2__c,POB_Document_1__c,POB_Document_2__c, Politically_Exposed_Person__c,
                        Total_Monthly_Income__c,Darpan_ID__c,LEI_code__c, LEI_Expiry_Date__c, Is_LEI_available__c, UDYAM_Registration_Number__c, 
                        (SELECT Id, IFSC_Code__c, Applicant__r.Applicant_Type__c, Applicant__r.LMS_Customer_Number__c, Bank_Branch_Master__r.IFSC_Code__c, UMRN_Number__c, Account_Holders_Name__c, Account_Number__c, 
                                Account_Type__c, Bank_Branch_Master__r.Bank_Code__c, 
                                Bank_Branch_Master__r.Bank_Group__c,Bank_Branch_Master__r.Branch_Code__c, Bank_Branch_Master__r.MICR_Code__c, Mode_for_ACH_Mandate__c
                                from Banking_Details__r LIMIT 1), 
                        (SELECT Id, Address_Type__c, Address_Proof_Type__c FROM Addresses__r), cKYC_EKYC_OTP_Based__c, cKYC_Mode_Of_Aadhaar_Verification__c, cKYC_Mode_Of_EKYC__c, cKYC_Aadhaar_Verified_From_Digilocker__c, ckyc_BO_CKYC_Ref_ID__c, POB_Registration_Number__c, PAN_ID_DV__c, Loan__r.cKYC_Employee_CKYC_ID__c, Loan__r.cKYC_Employee_Designation__c, ReKYC_Required__c, Re_KYC_Due_Date__c, KYC_Updated_Date__c,
                        (SELECT Id, Third_Party_Reference_Taken__c , FI_Outcome__c from Query_Verifications__r ORDER BY CreatedDate DESC)
                        FROM Applicant__c 
                        WHERE Loan__c =: loanId AND Is_Active__c=true AND // MT-14377 LMS Integration Changes for mapping Non-Individual, AS & BO
                        Applicant_Type__c IN (:GlobalConstants.APPLICANT, : GlobalConstants.CO_APPLICANT, : GlobalConstants.GUARANTOR, :GlobalConstants.OTHERS) WITH SYSTEM_MODE]; 
        }
        
        /**
        * @description This method return list of applicants by their External Id's
        * @param applicantIds set of applicant ids  
        * @return List of applicants
        */
        public static List<Applicant__c> getApplicantsbyExtIds(Set<String> applicantIds){
                return [SELECT Id
                        FROM Applicant__c 
                        WHERE Applicant_Id__c IN: applicantIds WITH SYSTEM_MODE];
        }    
    
    	/**
        * @description This method return list of applicants by their External Id's
        * @param applicantIds set of applicant ids  
        * @return List of applicants
        */
        public static List<Applicant__c> getApplicants(Id loanApplicationId){
                return [SELECT Id,Age__c,Customer_Segment__c, Party_Relationship__c,Name,Applicant_Type__c, 
                        Declared_Annual_Gross_Income__c,Declared_Annual_Gross_Obligations__c,IA_TotalNetIncome__c,
                        Entity_Type__c,Constitution__c,FOIR__c,Total_Monthly_Obligation__c,Customer_Sub_Segment__c,Education_Qualification__c,
                        Total_Obligation__c
                        FROM Applicant__c
                        WHERE Loan__c =: loanApplicationId
                        AND Is_Active__c = TRUE WITH SYSTEM_MODE ORDER BY Applicant_Type__c ASC];
        } 
    
    	/**
        * @description This method will return Map of Applicant's External Customer Id and all associated Party Relationships
        * @param loanApplicationId 
        * @return Map<String,List<Party_Relationship__c>>
        */
        public static Map<String,List<Party_Relationship__c>> getApplicantsAndPartyRelationships(Id loanApplicationId){
                Map<String,List<Party_Relationship__c>> applicantWithRelatedPartyRelationships = new Map<String,List<Party_Relationship__c>>();
                for(Applicant__c tempApplicant : [SELECT Id,External_Customer_Id__c ,(Select Id,Applicant__r.External_Customer_Id__c,Related_Party__c,Is_Primary__c,Type__c FROM Party_Relationships1__r WHERE Is_Active__c = TRUE)
                        							FROM Applicant__c 
                        							WHERE Loan__r.Id =: loanApplicationId 
                        							AND Is_Active__c = TRUE  
                                                  	AND Applicant_Type__c =: GlobalConstants.OTHERS 
                                                    WITH SYSTEM_MODE]){
                                                      
                       applicantWithRelatedPartyRelationships.put(tempApplicant.External_Customer_Id__c , tempApplicant.Party_Relationships1__r);                               
                }
     
            return applicantWithRelatedPartyRelationships;
        } 
    }