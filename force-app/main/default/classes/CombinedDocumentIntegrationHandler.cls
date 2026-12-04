/**
** @author        Sayalee Kulkarni
** @date          29/11/2023
** @description   This class is used to trigger the Combined PDF Generation API
** Test class     CombinedDocumentIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      29/11/2023     UDBTEY-4625      Initial Version
**
*/
public without sharing class CombinedDocumentIntegrationHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    private static List<Repayment_Schedule__c> repaymentSchedulesToBeUpdated;
    
    /**
    *  @description To defer the DML operation
    */
    public static void deferDML(){
        skipDML = true;
    }
    
    /**
    * @description This 
    * @param applicationId
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper generateCombinedDocument(Id applicationId){
        IntegrationUtility.ResponseWrapper response;
        if(applicationId !=null){
            
        List<Loan_Asset__c> loanAssetRecords = Utility.getLoanAssetRecords(new Set<String>{applicationId});
        List<Opportunity>  loanApplicationList =  Utility.getLoanRecords(new Set<String>{applicationId});
        List<Applicant__c> primaryApplicantList = ApplicantService.getApplicant(applicationId,GlobalConstants.APPLICANT);
        List<Applicant__c> coApplicantList = ApplicantService.getApplicant(applicationId,GlobalConstants.CO_APPLICANT);
        List<Applicant__c> guarantorApplicantList = ApplicantService.getApplicant(applicationId,GlobalConstants.GUARANTOR);
        List<Viability_Template__c> viabilityTemplatePrimaryApplicantList = (!primaryApplicantList.isEmpty())
            ? [SELECT Id, Number_of_Dependents__c,Number_of_family_members__c, Number_of_earning_family_members__c FROM Viability_Template__c WHERE Applicant__c =: primaryApplicantList[0].Id WITH SYSTEM_MODE]
            : new List<Viability_Template__c>();
        
        utilityInstance = new IntegrationUtility(GlobalConstants.ESIGN_PDF_GENERATION_API);
            
        if(skipDML){
            utilityInstance.deferDML();
        }
        // Unique Reference Id to be passed in the request
        Uuid uuId = new Uuid(); 
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__c();
        integrationChecklist.Loan__c = applicationId;
        integrationChecklist.Reference_ID__c = uuId.getValue();

        CombinedDocumentIntegrationHandler handler = new CombinedDocumentIntegrationHandler();
        
        utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{
                                                                            loanApplicationList[0],
                                                                            primaryApplicantList[0],
                                                                            coApplicantList.size() > 0 ? coApplicantList[0] : NULL,
                                                                            guarantorApplicantList.size() > 0 ? guarantorApplicantList[0] : NULL,
                                                                            viabilityTemplatePrimaryApplicantList.size() > 0 ? viabilityTemplatePrimaryApplicantList[0] : NULL,
                                                                            loanAssetRecords,
                                                                            integrationChecklist
                                                            }).get(0);
        
        utilityInstance.requestInstance.checklistRecord = integrationChecklist;   
        response = utilityInstance.initiateCallout();
          
        }else{
            throw new GenericException('ER0005');
        }
        return response;
    }  
    
    /**  
	* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
	*/
	public List<Object> generateRequest(List<Object> recordList){
    
        List<Loan_Asset__c> loanAssetRecords;
        Opportunity loanApplication;
        Applicant__c primaryApplicant;
        Applicant__c coApplicant;
        Applicant__c guarantorApplicant;
        List<Query_Verification__c> reference;
        Viability_Template__c primaryApplicantViabilityTemplate;
        Integration_Checklist__c  intgChecklist;
        
        Schema.DescribeSObjectResult recordTypes = Applicant__c.SObjectType.getDescribe();
        Map<String,Id> applicantRecordTypes = new Map<String,Id>();
        
        for(Schema.RecordTypeInfo recordType : recordTypes.getRecordTypeInfos()){
            applicantRecordTypes.put(recordType.getName(),recordType.getRecordTypeId());
        }
        
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                 if (objParam instanceof List<Loan_Asset__c>) {
                    loanAssetRecords = (List<Loan_Asset__c>) objParam;
                }
                if (objParam instanceof Applicant__c) {
                    Applicant__c applicantRecord = (Applicant__c) objParam;
                    if(applicantRecord.RecordTypeId == applicantRecordTypes.get(GlobalConstants.APPLICANT)){
                        primaryApplicant = applicantRecord;
                    }else if(applicantRecord.RecordTypeId == applicantRecordTypes.get(GlobalConstants.CO_APPLICANT)){
                        coApplicant = applicantRecord;
                    }else if(applicantRecord.RecordTypeId == applicantRecordTypes.get(GlobalConstants.GUARANTOR)){
                        guarantorApplicant = applicantRecord;
                    }
                }
                if (objParam instanceof Opportunity) {
                    loanApplication = (Opportunity) objParam;
                }
                if (objParam instanceof Viability_Template__c) {
                    primaryApplicantViabilityTemplate = (Viability_Template__c) objParam;
                }
                if(objParam instanceof Integration_Checklist__c){
                    intgChecklist = (Integration_Checklist__c) objParam;
                }
            }
        }
        
        return new List<String>{
            dataGenerator(loanApplication,primaryApplicant,coApplicant,guarantorApplicant,primaryApplicantViabilityTemplate,loanAssetRecords,intgChecklist)
        };
     }
    
    /**
    * @description This method generated request body
    * @param  loanApplication
    * @param  primaryApplicant
    * @param  coApplicant
    * @param  guarantorApplicant
    * @param  primaryApplicantViabilityTemplate
    * @param  loanAssetRecords
    * @param  intgChecklist
    * @return String
    */
    public String dataGenerator(Opportunity loanApplication,
                                Applicant__c primaryApplicant,
                                Applicant__c coApplicant,
                                Applicant__c guarantorApplicant,
                                Viability_Template__c primaryApplicantViabilityTemplate,
                                List<Loan_Asset__c> loanAssetRecords,
                                Integration_Checklist__c intgChecklist){
            JSONGenerator jsonObj = JSON.createGenerator(true);    
            Set<Id> applicantIds = new Set<Id>();
            Map<String, Decimal> sanctionPayableAmountKey = new Map<String, Decimal>();
            applicantIds.add(primaryApplicant.Id);
            Boolean isPrimaryApplicantIndividual = primaryApplicant.Entity_Type__c != GlobalConstants.NON_INDIVIDUAL || primaryApplicant.Constitution__c == GlobalConstants.SOLE_PROPRIETORSHIP;
            Boolean isCoApplicantIndividual = false;
            Boolean isGuarantorIndividual = false;
            Boolean isPrimaryApplicantIndividualSoleProprietor = primaryApplicant.Constitution__c == GlobalConstants.SOLE_PROPRIETORSHIP;
            Boolean isCoApplicantIndividualSoleProprietor = false;
            Boolean isGuarantorIndividualSoleProprietor = false;
            if(coApplicant != NULL){
               applicantIds.add(coApplicant.Id);
               isCoApplicantIndividual = coApplicant.Entity_Type__c != GlobalConstants.NON_INDIVIDUAL || coApplicant.Constitution__c == GlobalConstants.SOLE_PROPRIETORSHIP;
               isCoApplicantIndividualSoleProprietor = coApplicant.Constitution__c == GlobalConstants.SOLE_PROPRIETORSHIP;
            }
            if(guarantorApplicant != NULL){
               applicantIds.add(guarantorApplicant.Id);
               isGuarantorIndividual = guarantorApplicant.Entity_Type__c != GlobalConstants.NON_INDIVIDUAL || guarantorApplicant.Constitution__c == GlobalConstants.SOLE_PROPRIETORSHIP;
               isGuarantorIndividualSoleProprietor = guarantorApplicant.Constitution__c == GlobalConstants.SOLE_PROPRIETORSHIP;
            } 
            system.debug('isGuarantorIndividual-->'+isGuarantorIndividual);
            List<Query_Verification__c> reference = [SELECT Id, Reference_Name_1__c, Reference_Name_2__c, Reference_Mobile_Number_1__c, Reference_Mobile_Number_2__c  FROM Query_Verification__c WHERE Applicant__c = :primaryApplicant.id WITH SYSTEM_MODE];

            Map<String,Map<String,Address__c>> applicantAddresses = getApplicantAddresses(applicantIds);
            Loan_Asset__c loanAsset = loanAssetRecords[0];
            List<BRE_Output__c> relatedBREOutput = [SELECT Id, Documentation_Charge__c,RC_Deposit_Charges__c,Sanctioned_Loan_Amount__c, Service_Charges__c,
                                                    Stamp_Duty__c, Processing_Fee__c, Rate__c FROM BRE_Output__c WHERE Final_BRE_Output__c = TRUE AND Loan__c =: loanApplication.Id WITH SYSTEM_MODE];    
            Map<String,String> combinedDocumentMetadata = new Map<String,String>();
            for(Document_Generation_Template_Constant__mdt testMetadata : [SELECT Id, Document_Template_Type__c, Value__c, Name__c, DeveloperName FROM Document_Generation_Template_Constant__mdt WHERE Document_Template_Type__c = 'Combined Document' WITH SYSTEM_MODE]){
                combinedDocumentMetadata.put(testMetadata.DeveloperName, testMetadata.Value__c);
            }
            List<Repayment_Detail__c> repaymentDetailRecord = [SELECT Id, Installment_Mode__c,First_EMI_Date__c,Rate__c,Cap_Amount__c,Installments__c,ToLabel(Repayment_Frequency__c), Total_Amount__c,Total_Interest__c, Tenure_in_months__c,Customer_AIR__c,APR_With_INS__c,APR_Without_INS__c FROM Repayment_Detail__c WHERE Loan_Application__c =: loanApplication.Id WITH SYSTEM_MODE];
            List<Loan_Charge__c> relatedLoanCharges = [SELECT Id, Name, Charge_Amount__c,Loan_Charge_Master__r.Charge_Code_Id__c,Loan_Charge_Master__r.Charge_Id__c FROM Loan_Charge__c WHERE Loan__c =: loanApplication.Id AND Is_Active__c =true WITH SYSTEM_MODE];
            List<Repayment_Schedule__c> repaymentSchedulesRecords = [SELECT Id, Outstanding_Principal__c, isAddedOnDocument__c, Installment_Number__c ,Amount__c, Principal_Amount__c, Interest_Amount__c FROM Repayment_Schedule__c WHERE Repayment_Detail__c =: repaymentDetailRecord[0].Id AND Is_Active__c =true WITH SYSTEM_MODE Order by Installment_Number__c];
            List<State_GST__c> stateGST = [SELECT Id, GST_Business_Address__c FROM State_GST__c WHERE State_Code__c=: loanApplication.Branch__r.Branch_State_Code__c WITH SYSTEM_MODE limit 1];
                      
            Map<String,String> documentCodeMap = new Map<String,String>();               
            Map<String,String> documentIssueingAuthorityMap = new Map<String,String>();
            for(Form60_Mapping__mdt form60Metadata :[SELECT Id, MasterLabel, Document_Code__c, DeveloperName, Issuing_Authority__c FROM Form60_Mapping__mdt WITH SYSTEM_MODE]){
                    documentCodeMap.put(form60Metadata.MasterLabel,form60Metadata.Document_Code__c);
                    documentIssueingAuthorityMap.put(form60Metadata.MasterLabel,form60Metadata.Issuing_Authority__c);
            }
           //Populate Loan Application Date 
           DateTime loanApplicationDateTime = loanApplication.DateTimeCreated__c;
           String loanApplicationDate =  loanApplicationDateTime != null ? loanApplicationDateTime.format('dd/MM/yyyy') : '';
          //Date loanApplicationDate = Date.newInstance(loanApplicationDateTime.year(), loanApplicationDateTime.month(), loanApplicationDateTime.day());
           //Populating addresses Once for all
           Address__c primaryApplicantPermanentAddr;
           Address__c primaryApplicantCurrentAddr;
           Address__c coApplicantPermanentAddr;
           Address__c coApplicantCurrentAddr;
           Address__c guarantorApplicantPermanentAddr;
           Address__c guarantorApplicantCurrentAddr;
           if(applicantAddresses != NULL){
                String primaryApplicantAddressType = isPrimaryApplicantIndividual ? 'Permanent': GlobalConstants.REGISTERED_OFFICE_ADDRESS_TYPE;
                String primaryApplicantCurrentAddressType = isPrimaryApplicantIndividual ? 'Current': GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE;
               
               if(applicantAddresses.get(primaryApplicant.Id+primaryApplicantAddressType) != NULL && applicantAddresses.get(primaryApplicant.Id+primaryApplicantAddressType).get(primaryApplicantAddressType) != NULL){
                   primaryApplicantPermanentAddr = new Address__c();
                   primaryApplicantPermanentAddr = applicantAddresses.get(primaryApplicant.Id+primaryApplicantAddressType).get(primaryApplicantAddressType);
               }
               if(applicantAddresses.get(primaryApplicant.Id+primaryApplicantCurrentAddressType) != NULL && applicantAddresses.get(primaryApplicant.Id+primaryApplicantCurrentAddressType).get(primaryApplicantCurrentAddressType) != NULL){
                    primaryApplicantCurrentAddr = new Address__c();
                    primaryApplicantCurrentAddr = applicantAddresses.get(primaryApplicant.Id+primaryApplicantCurrentAddressType).get(primaryApplicantCurrentAddressType);
                }
               if(coApplicant != null){
                    String coApplicantAddressType = isCoApplicantIndividual ? 'Permanent': GlobalConstants.REGISTERED_OFFICE_ADDRESS_TYPE;
                    String coApplicantCurrentAddressType = isCoApplicantIndividual ? 'Current': GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE;
            
                   if(applicantAddresses.get(coApplicant.Id+coApplicantAddressType) != NULL && applicantAddresses.get(coApplicant.Id+coApplicantAddressType).get(coApplicantAddressType) != NULL){
                       coApplicantPermanentAddr = new Address__c();
                       coApplicantPermanentAddr = applicantAddresses.get(coApplicant.Id+coApplicantAddressType).get(coApplicantAddressType);
                   }
                   if(applicantAddresses.get(coApplicant.Id+coApplicantCurrentAddressType) != NULL && applicantAddresses.get(coApplicant.Id+coApplicantCurrentAddressType).get(coApplicantCurrentAddressType) != NULL){
                       coApplicantCurrentAddr = new Address__c();
                       coApplicantCurrentAddr = applicantAddresses.get(coApplicant.Id+coApplicantCurrentAddressType).get(coApplicantCurrentAddressType);
                   }
               }
               if(guarantorApplicant != null){
                    String guarantorApplicantAddressType = isGuarantorIndividual ? 'Permanent': GlobalConstants.REGISTERED_OFFICE_ADDRESS_TYPE;
                    String guarantorApplicantCurrentAddressType = isGuarantorIndividual ? 'Current': GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE;
                    if(applicantAddresses.get(guarantorApplicant.Id+ guarantorApplicantAddressType) != NULL && applicantAddresses.get(guarantorApplicant.Id+ guarantorApplicantAddressType).get(guarantorApplicantAddressType) != NULL){
                        guarantorApplicantPermanentAddr = new Address__c();
                        guarantorApplicantPermanentAddr = applicantAddresses.get(guarantorApplicant.Id+guarantorApplicantAddressType).get(guarantorApplicantAddressType);
                    }
                    if(applicantAddresses.get(guarantorApplicant.Id+guarantorApplicantCurrentAddressType) != NULL && applicantAddresses.get(guarantorApplicant.Id+guarantorApplicantCurrentAddressType).get(guarantorApplicantCurrentAddressType) != NULL){
                        guarantorApplicantCurrentAddr = new Address__c();
                        guarantorApplicantCurrentAddr = applicantAddresses.get(guarantorApplicant.Id+guarantorApplicantCurrentAddressType).get(guarantorApplicantCurrentAddressType);
                    }
               }
           } 
            repaymentSchedulesToBeUpdated = new List<Repayment_Schedule__c>();                        
            for(Repayment_Schedule__c currentRepaymentSchedule : [SELECT Id, isAddedOnDocument__c, Installment_Number__c ,Amount__c,Principal_Amount__c, Interest_Amount__c FROM Repayment_Schedule__c WHERE Repayment_Detail__c =: repaymentDetailRecord[0].Id AND Is_Active__c = false AND isAddedOnDocument__c = TRUE WITH SYSTEM_MODE Order by Installment_Number__c]){
                    currentRepaymentSchedule.isAddedOnDocument__c = FALSE;
                    repaymentSchedulesToBeUpdated.add(currentRepaymentSchedule);       
            }
            //Starting JSON Writting                        
            jsonObj.writeStartObject();
            jsonObj.writeStringField('reference_id',intgChecklist.Reference_ID__c);
            jsonObj.writeFieldName('template_info');
            jsonObj.writeStartObject();
    
            jsonObj.writeFieldName('template_params');
            jsonObj.writeStartObject();
            //Loan Application Form Details                           
            jsonObj.writeStringField('application_no',loanApplication.Application_Id__c);
            if(loanApplicationDate != NULL){
            	jsonObj.writeStringField('application_date',loanApplicationDate);
            }     
            if(loanAsset.Name != NULL){
                jsonObj.writeStringField('loan_product',loanAsset.Name);      
            }                
            //If the field vertical/sector value - BAU, BLM, SOT - then this field value - 'New Funding'
            if(loanApplication.Contract_Type__c != NULL){
                jsonObj.writeStringField('loan_type',loanApplication.Contract_Type__c);      
            } 
            if(loanAsset.Asset_Usage__c != NULL){
                writeStringFieldSafe(jsonObj,'asset_usage',loanAsset.Asset_Usage__c);                   
			}
   			if(loanApplication.MMFSL_Executive_Name__c != NULL){
                writeStringFieldSafe(jsonObj,'mmfsl_executive_name',loanApplication.MMFSL_Executive_Name__c );    
            } 
            if(loanApplication.BE_Code__c != NULL){
                 writeStringFieldSafe(jsonObj,'be_code',loanApplication.BE_Code__c);
            } 
            if(loanApplication.Branch__c != NULL && loanApplication.Branch__r.Name != NULL){
                writeStringFieldSafe(jsonObj,'branch_name',loanApplication.Branch__r.Name);                   
			}
   			
            writeStringFieldSafe(jsonObj,'constitution',primaryApplicant.Constitution__c); 
            if(isPrimaryApplicantIndividual && !isPrimaryApplicantIndividualSoleProprietor){
                writeStringFieldSafe(jsonObj,'title',primaryApplicant.title__c);
                writeStringFieldSafe(jsonObj,'applicant_first_name',primaryApplicant.First_Name__c);
                if(!String.isBlank(primaryApplicant.Middle_Name__c)){
                    writeStringFieldSafe(jsonObj,'applicant_middle_name',primaryApplicant.Middle_Name__c);
                    writeStringFieldSafe(jsonObj,'applicant_last_name',primaryApplicant.Last_Name__c);
                }
                else{
                    writeStringFieldSafe(jsonObj,'applicant_middle_name',primaryApplicant.Last_Name__c);
                }
            }
            else{
               writeStringFieldSafe(jsonObj,'applicant_first_name',primaryApplicant.Applicant_Full_Name__c);                         
           }

            writeStringFieldSafe(jsonObj,'gender',isPrimaryApplicantIndividual && primaryApplicant.Gender__c != NULL ?primaryApplicant.Gender__c: 'NA');

            if(String.isNotBlank(String.valueOf(primaryApplicant.Date_of_Birth__c))){
            	writeStringFieldSafe(jsonObj,'date_of_birth',getFormattedDate(primaryApplicant.Date_of_Birth__c));
            }else if(String.isNotBlank(String.valueOf(primaryApplicant.Date_of_Incorporation__c))){
            	writeStringFieldSafe(jsonObj,'date_of_birth',getFormattedDate(primaryApplicant.Date_of_Incorporation__c));
            }
            writeStringFieldSafe(jsonObj,'age',isPrimaryApplicantIndividual &&String.isNotBlank(String.valueOf(primaryApplicant.Age__c)) ? String.valueOf(primaryApplicant.Age__c) : 'NA');
            writeStringFieldSafe(jsonObj,'marital_status',isPrimaryApplicantIndividual && String.isNotBlank(String.valueOf(primaryApplicant.Marital_Status__c))?primaryApplicant.Marital_Status__c: 'NA');
            writeStringFieldSafe(jsonObj,'politically_exposed_person',isPrimaryApplicantIndividual && primaryApplicant.Politically_Exposed_Person__c != NULL?primaryApplicant.Politically_Exposed_Person__c: 'NA');
            writeStringFieldSafe(jsonObj,'nationality',isPrimaryApplicantIndividual && primaryApplicant.Nationality__c != NULL?primaryApplicant.Nationality__c: 'NA');
            writeStringFieldSafe(jsonObj,'father_or_spouse_name',isPrimaryApplicantIndividual && primaryApplicant.Father_Name__c != NULL?primaryApplicant.Father_Name__c: 'NA');
            writeStringFieldSafe(jsonObj,'mothers_name',isPrimaryApplicantIndividual && primaryApplicant.Mother_Name__c != NULL?primaryApplicant.Mother_Name__c: 'NA');
           if(primaryApplicantPermanentAddr != NULL){
                writeStringFieldSafe(jsonObj,'address_line1',primaryApplicantPermanentAddr.Address_Line_1__c);
                String addressLine2 = primaryApplicantPermanentAddr.Address_Line_2__c;
                if(String.isNotBlank(primaryApplicantPermanentAddr.Address_Line_3__c)){
                    addressLine2 = addressLine2 + ', '+ primaryApplicantPermanentAddr.Address_Line_3__c;
                }                
                writeStringFieldSafe(jsonObj,'address_line2',addressLine2);
                if(primaryApplicantPermanentAddr.city__c != NULL){
                	writeStringFieldSafe(jsonObj,'city_or_town_village',primaryApplicantPermanentAddr.city__c);
                }
                if(primaryApplicantPermanentAddr.District__c != NULL){
                	writeStringFieldSafe(jsonObj,'district',primaryApplicantPermanentAddr.District__c);
                }
                if(primaryApplicantPermanentAddr.Related_City__r.District__r.State__c != NULL){
                	writeStringFieldSafe(jsonObj,'state',primaryApplicantPermanentAddr.Related_City__r.District__r.State__c);
                }
                if(primaryApplicantPermanentAddr.Zip_Code_Value__c != NULL){
                	writeStringFieldSafe(jsonObj,'pin',primaryApplicantPermanentAddr.Zip_Code_Value__c); 
                }
           }                           
            
           if(primaryApplicantCurrentAddr != NULL){
                writeStringFieldSafe(jsonObj,'address_line3',primaryApplicantCurrentAddr.Address_Line_1__c);
                String address_line4 = primaryApplicantCurrentAddr.Address_Line_2__c;
                if(String.isNotBlank(primaryApplicantCurrentAddr.Address_Line_3__c)){
                    address_line4 = address_line4 + ', '+ primaryApplicantCurrentAddr.Address_Line_3__c;
                }                
                writeStringFieldSafe(jsonObj,'address_line4',address_line4);
                if(primaryApplicantCurrentAddr.city__c != NULL){
                	writeStringFieldSafe(jsonObj,'city_or_town_village1',primaryApplicantCurrentAddr.city__c);
                }
                if(primaryApplicantCurrentAddr.District__c != NULL){
                	writeStringFieldSafe(jsonObj,'district1',primaryApplicantCurrentAddr.District__c);
                }
                if(primaryApplicantCurrentAddr.Related_City__r.District__r.State__c != NULL){
                	writeStringFieldSafe(jsonObj,'state1',primaryApplicantCurrentAddr.Related_City__r.District__r.State__c);
                }
                if(primaryApplicantCurrentAddr.Zip_Code_Value__c != NULL){
                	writeStringFieldSafe(jsonObj,'pin1',primaryApplicantCurrentAddr.Zip_Code_Value__c);
                }
                writeStringFieldSafe(jsonObj,'residence_ownership',isPrimaryApplicantIndividual && primaryApplicantCurrentAddr.Ownership__c != NULL ?primaryApplicantCurrentAddr.Ownership__c: 'NA');
                writeStringFieldSafe(jsonObj,'residence_type',isPrimaryApplicantIndividual && primaryApplicantCurrentAddr.Residence_Type__c != NULL ?primaryApplicantCurrentAddr.Residence_Type__c: 'NA');
                
                writeStringFieldSafe(jsonObj,'no_of_years_stayed_at_residence',isPrimaryApplicantIndividual && primaryApplicantCurrentAddr.No_of_Years_in_Current_Address__c != NULL ?String.valueOf(primaryApplicantCurrentAddr.No_of_Years_in_Current_Address__c): 'NA');
           }            
  
          
            writeStringFieldSafe(jsonObj,'mobile_no',primaryApplicant.Mobile_Number__c != null ? primaryApplicant.Mobile_Number__c : 'NA');
            writeStringFieldSafe(jsonObj,'telephone',primaryApplicant.Mobile_Number__c != null ? primaryApplicant.Mobile_Number__c : 'NA');
            if(primaryApplicant.Alternate_Mobile_Number__c != NULL){                       
            	writeStringFieldSafe(jsonObj,'alternate_mobile_no',primaryApplicant.Alternate_Mobile_Number__c);
            }
            if(primaryApplicant.Email_Id__c != NULL){                         
            	writeStringFieldSafe(jsonObj,'email_id',primaryApplicant.Email_Id__c);
                writeStringFieldSafe(jsonObj,'email',combinedDocumentMetadata.get('CD_Office_Email'));
            }
            if(primaryApplicant.PAN_ID__c != NULL){     
            	writeStringFieldSafe(jsonObj,'pan_card_no',primaryApplicant.Use_Form_60__c ? 'N/A':primaryApplicant.PAN_ID__c );
            }
            if(primaryApplicant.Use_Form_60__c != NULL){
            	writeStringFieldSafe(jsonObj,'form_60',primaryApplicant.Use_Form_60__c ? 'YES':'No');
            }       
            writeStringFieldSafe(jsonObj,'proof_of_identity',isPrimaryApplicantIndividual && primaryApplicant.POI_Type__c != NULL?primaryApplicant.POI_Type__c: 'NA');
            writeStringFieldSafe(jsonObj,'proof_of_identity_no', isPrimaryApplicantIndividual && primaryApplicant.POI_ID__c != NULL ?primaryApplicant.POI_ID__c: 'NA');
            writeStringFieldSafe(jsonObj,'proof_of_address', isPrimaryApplicantIndividual && primaryApplicant.POA_Type__c != NULL ?primaryApplicant.POA_Type__c: 'NA');
            writeStringFieldSafe(jsonObj,'proof_of_address_no', isPrimaryApplicantIndividual && primaryApplicant.POA_ID__c != NULL ?primaryApplicant.POA_ID__c: 'NA');
            // MT-17839: Agreed consent parameters for document generation.
            writeStringFieldSafe(jsonObj,'applicant_kyc_reference_number',primaryApplicant.KYC_Reference_Number__c);
            writeStringFieldSafe(jsonObj,'applicant_name_of_re',loanApplication.MMFSL_Executive_Name__c);
            writeStringFieldSafe(jsonObj,'applicant_aadhar',
                (primaryApplicant.POA_Type__c == GlobalConstants.AADHAR_CARD || primaryApplicant.POA_Type__c == 'Aadhaar Card') && String.isNotBlank(primaryApplicant.POA_ID__c) ? primaryApplicant.POA_ID__c :
                ((primaryApplicant.POI_Type__c == GlobalConstants.AADHAR_CARD || primaryApplicant.POI_Type__c == 'Aadhaar Card') && String.isNotBlank(primaryApplicant.POI_ID__c) ? primaryApplicant.POI_ID__c : ''));
            writeStringFieldSafe(jsonObj,'applicant_passport',
                primaryApplicant.POA_Type__c == GlobalConstants.PASSPORT && String.isNotBlank(primaryApplicant.POA_ID__c) ? primaryApplicant.POA_ID__c :
                (primaryApplicant.POI_Type__c == GlobalConstants.PASSPORT && String.isNotBlank(primaryApplicant.POI_ID__c) ? primaryApplicant.POI_ID__c : ''));
            writeStringFieldSafe(jsonObj,'applicant_dl_no',
                (primaryApplicant.POA_Type__c == GlobalConstants.DRIVING_LICENSE || primaryApplicant.POA_Type__c == 'Driving Licence') && String.isNotBlank(primaryApplicant.POA_ID__c) ? primaryApplicant.POA_ID__c :
                ((primaryApplicant.POI_Type__c == GlobalConstants.DRIVING_LICENSE || primaryApplicant.POI_Type__c == 'Driving Licence') && String.isNotBlank(primaryApplicant.POI_ID__c) ? primaryApplicant.POI_ID__c : ''));
            writeStringFieldSafe(jsonObj,'applicant_voter_id',
                primaryApplicant.POA_Type__c == GlobalConstants.VOTER_ID && String.isNotBlank(primaryApplicant.POA_ID__c) ? primaryApplicant.POA_ID__c :
                (primaryApplicant.POI_Type__c == GlobalConstants.VOTER_ID && String.isNotBlank(primaryApplicant.POI_ID__c) ? primaryApplicant.POI_ID__c : ''));
            if(primaryApplicant.Customer_Segment__c != NULL){
            	writeStringFieldSafe(jsonObj,'primary_profile',primaryApplicant.Customer_Segment__c);
            }
            if(primaryApplicant.Customer_Sub_Segment__c != NULL){
            	writeStringFieldSafe(jsonObj,'sub_profile',primaryApplicant.Customer_Sub_Segment__c);
            }  
            if(primaryApplicant.Declared_Annual_Gross_Income__c != NULL){                        
            	writeStringFieldSafe(jsonObj,'declared_annual_gross_income',getFormattedDecimalString(primaryApplicant.Declared_Annual_Gross_Income__c));
            }
            if(primaryApplicant.Total_Employment__c != NULL){                        
            	writeStringFieldSafe(jsonObj,'total_years_in_business_or_profession',String.valueOf(primaryApplicant.Total_Employment__c));
            }
            if(loanAsset.Name != NULL){                          
            	writeStringFieldSafe(jsonObj,'vehicle_or_asset_name',loanAsset.Name);
            }
            if(!loanAssetRecords.isEmpty() && loanApplication.Assets_to_be_Disbursed__c != NULL){                            
            	writeStringFieldSafe(jsonObj,'no_of_assets',String.valueOf(loanApplication.Assets_to_be_Disbursed__c));
            }
                               
            writeStringFieldSafe(jsonObj,'ckyc_number_1', primaryApplicant.cKYC_Number__c != NULL ? primaryApplicant.cKYC_Number__c : 'NA' );
            writeStringFieldSafe(jsonObj,'ckyc_number_2', coApplicant != null && coApplicant.cKYC_Number__c != NULL ? coApplicant.cKYC_Number__c : 'NA' );
            writeStringFieldSafe(jsonObj,'ckyc_number_3',  guarantorApplicant != null && guarantorApplicant.cKYC_Number__c != NULL ? guarantorApplicant.cKYC_Number__c : 'NA' );
            if(loanAsset.Dealer_Broker_Name__c != NULL && loanAsset.Dealer_Broker_Name__r.Name != NULL){
            	writeStringFieldSafe(jsonObj,'dealer_or_broker_name',loanAsset.Dealer_Broker_Name__r.Name);
                writeStringFieldSafe(jsonObj,'dealer_name_and_dealer_code',loanAsset.Dealer_Broker_Name__r.Name+'_'+ loanAsset.Dealer_Broker_Code__c);
            }                           
            writeStringFieldSafe(jsonObj,'asset_cost',getFormattedDecimalString(loanAsset.Asset_Cost__c));
           	if(loanAsset.Asset_Finance_Amount__c != null){
            	writeStringFieldSafe(jsonObj,'asset_finance_amount',getFormattedDecimalString(loanAsset.Asset_Finance_Amount__c));
           	}
            if(loanAsset.Variant__r != null){
                if(loanAsset.Variant__r.Asset_Type__c != null){
                    writeStringFieldSafe(jsonObj,'Vehicle_model', loanAsset.Variant__r.Asset_Type__c);
                }
                if(loanAsset.Variant__r.Variant_Name__c != null){
                    writeStringFieldSafe(jsonObj,'vehicle_variant', loanAsset.Variant__r.Variant_Name__c);
                }
			}
            if(loanApplication.EMI_Frequency__c != null){
            	writeStringFieldSafe(jsonObj,'emi_frequency',loanApplication.EMI_Frequency__c);
            }
            if(loanApplication.Gross_Finance_Amount__c != null){
            	writeStringFieldSafe(jsonObj,'gross_finance_amount',getFormattedDecimalString(loanApplication.Gross_Finance_Amount__c));
            }
            if(loanApplication.Repayment_Mode__c != null){                        
            	writeStringFieldSafe(jsonObj,'repayment_mode',loanApplication.Repayment_Mode__c);
            }                            
                                     
            if(primaryApplicantViabilityTemplate!=null && primaryApplicantViabilityTemplate.Number_of_family_members__c != NULL){
                writeStringFieldSafe(jsonObj,'number_of_family_members',isPrimaryApplicantIndividual ?primaryApplicantViabilityTemplate.Number_of_family_members__c: 'NA');
            } else {
                writeStringFieldSafe(jsonObj,'number_of_family_members', 'NA');
            }

                writeStringFieldSafe(jsonObj,'no_of_earning_members',isPrimaryApplicantIndividual && primaryApplicant.No_of_Earning_Members__c != null ?primaryApplicant.No_of_Earning_Members__c.toString(): 'NA');
                writeStringFieldSafe(jsonObj,'no_of_dependents',isPrimaryApplicantIndividual && primaryApplicant.Number_of_Dependents__c != null ?String.valueOf(primaryApplicant.Number_of_Dependents__c.toString()): 'NA');  
            writeStringFieldSafe(jsonObj,'religion',isPrimaryApplicantIndividual && primaryApplicant.Religion__c != null ?primaryApplicant.Religion__c: 'NA');
            writeStringFieldSafe(jsonObj,'category', isPrimaryApplicantIndividual && primaryApplicant.Category__c != null ?primaryApplicant.Category__c: 'NA');  
            
                                        
            //Co-Applicant Details.
            if(coApplicant != NULL){
               		writeStringFieldSafe(jsonObj,'constitution1',coApplicant.Constitution__c);
                    writeStringFieldSafe(jsonObj,'co_applicant_title', isCoapplicantIndividual && !isCoApplicantIndividualSoleProprietor? coApplicant.Title__c: '');
                    if(!String.isBlank(coApplicant.Middle_Name__c)){
                        writeStringFieldSafe(jsonObj,'co_applicant_middle_name',coApplicant.Middle_Name__c);
                        writeStringFieldSafe(jsonObj,'co_applicant_last_name',coApplicant.Last_Name__c);
                    }
                    else{
                        writeStringFieldSafe(jsonObj,'co_applicant_middle_name',coApplicant.Last_Name__c);
                    }
                    writeStringFieldSafe(jsonObj,'co_applicant_first_name',isCoapplicantIndividual && !isCoApplicantIndividualSoleProprietor ? coApplicant.First_Name__c : coApplicant.Applicant_Full_Name__c);
                    writeStringFieldSafe(jsonObj,'co_applicant_gender',isCoApplicantIndividual && coApplicant.Gender__c != NULL ?coApplicant.Gender__c: 'NA');
                	if(isCoapplicantIndividual && coApplicant.Date_of_Birth__c != NULL){
                    	writeStringFieldSafe(jsonObj,'co_applicant_date_of_birth',getFormattedDate(coApplicant.Date_of_Birth__c));
                    }
                	else if(coApplicant.Date_of_Incorporation__c != NULL){
                    	writeStringFieldSafe(jsonObj,'co_applicant_date_of_birth',getFormattedDate(coApplicant.Date_of_Incorporation__c));
                    }
                    writeStringFieldSafe(jsonObj,'co_applicant_age',isCoApplicantIndividual && coApplicant.Age__c != null ? String.valueOf(coApplicant.Age__c) : 'NA');
                    writeStringFieldSafe(jsonObj,'co_aplicant_marital_status',isCoApplicantIndividual && coApplicant.Marital_Status__c != null ?coApplicant.Marital_Status__c: 'NA');
                	
                	if(coApplicant.Politically_Exposed_Person__c != NULL){
                    	writeStringFieldSafe(jsonObj,'politically_exposed_person1',isCoApplicantIndividual ?coApplicant.Politically_Exposed_Person__c: 'NA');
                    }
                    writeStringFieldSafe(jsonObj,'co_applicant_father_or_spouse_name',isCoApplicantIndividual && coApplicant.Father_Name__c != NULL ?coApplicant.Father_Name__c: 'NA');
                    writeStringFieldSafe(jsonObj,'co_applicant_mother_name',isCoApplicantIndividual && coApplicant.Mother_Name__c != NULL ?coApplicant.Mother_Name__c: 'NA');
                    if(coApplicantPermanentAddr != NULL){
                        writeStringFieldSafe(jsonObj,'co_pplicant_address_line1',coApplicantPermanentAddr.Address_Line_1__c);
                        String address_line2 = coApplicantPermanentAddr.Address_Line_2__c;
                        if(String.isNotBlank(coApplicantPermanentAddr.Address_Line_3__c)){
                            address_line2 = address_line2 + ', '+ coApplicantPermanentAddr.Address_Line_3__c;
                        }         
                        writeStringFieldSafe(jsonObj,'co_pplicant_address_line2',address_line2);
                        if(coApplicantPermanentAddr.City__c != NULL){
                            writeStringFieldSafe(jsonObj,'city_or_town_village2',coApplicantPermanentAddr.City__c);
                        }
                        if(coApplicantPermanentAddr.District__c != NULL){
                        	writeStringFieldSafe(jsonObj,'district2',coApplicantPermanentAddr.District__c);
                        }
                        if(coApplicantPermanentAddr.Related_City__r.District__r.State__c != NULL){
                        	writeStringFieldSafe(jsonObj,'state2',coApplicantPermanentAddr.Related_City__r.District__r.State__c);
                        }
                        if(coApplicantPermanentAddr.Zip_Code_Value__c != NULL){
                        	writeStringFieldSafe(jsonObj,'pin2',coApplicantPermanentAddr.Zip_Code_Value__c);
                        }
                    }
                
                	if(coApplicantCurrentAddr != NULL){
                        writeStringFieldSafe(jsonObj,'co_applicant_address_line3',coApplicantCurrentAddr.Address_Line_1__c);
                        String co_applicant_address_line4 = coApplicantCurrentAddr.Address_Line_2__c;
                        if(String.isNotBlank(coApplicantCurrentAddr.Address_Line_3__c)){
                            co_applicant_address_line4 = co_applicant_address_line4 + ', '+ coApplicantCurrentAddr.Address_Line_3__c;
                        }         
                        writeStringFieldSafe(jsonObj,'co_applicant_address_line4',co_applicant_address_line4);
                        if(coApplicantCurrentAddr.City__c != NULL){
                        	writeStringFieldSafe(jsonObj,'city_or_town_village3',coApplicantCurrentAddr.City__c); 
                        }
                        if(coApplicantCurrentAddr.District__c != NULL){
                        	writeStringFieldSafe(jsonObj,'district3',coApplicantCurrentAddr.District__c);
                        }
                        if(coApplicantCurrentAddr.Related_City__r.District__r.State__c != NULL){
                        	writeStringFieldSafe(jsonObj,'state3',coApplicantCurrentAddr.Related_City__r.District__r.State__c);
                        }
                        if(coApplicantCurrentAddr.Zip_Code_Value__c != NULL){
                        	writeStringFieldSafe(jsonObj,'pin3',coApplicantCurrentAddr.Zip_Code_Value__c);
                        }
                    }
                    
                    writeStringFieldSafe(jsonObj,'mobile_no1',coApplicant.Mobile_Number__c);
                    // MT-17839: Agreed consent parameters for document generation.
                    writeStringFieldSafe(jsonObj,'co_applicant_kyc_reference_number',coApplicant.KYC_Reference_Number__c);
                    writeStringFieldSafe(jsonObj,'co_applicant_name_of_re',loanApplication.MMFSL_Executive_Name__c);
                    writeStringFieldSafe(jsonObj,'co_applicant_aadhar',
                        (coApplicant.POA_Type__c == GlobalConstants.AADHAR_CARD || coApplicant.POA_Type__c == 'Aadhaar Card') && String.isNotBlank(coApplicant.POA_ID__c) ? coApplicant.POA_ID__c :
                        ((coApplicant.POI_Type__c == GlobalConstants.AADHAR_CARD || coApplicant.POI_Type__c == 'Aadhaar Card') && String.isNotBlank(coApplicant.POI_ID__c) ? coApplicant.POI_ID__c : ''));
                    writeStringFieldSafe(jsonObj,'co_applicant_passport',
                        coApplicant.POA_Type__c == GlobalConstants.PASSPORT && String.isNotBlank(coApplicant.POA_ID__c) ? coApplicant.POA_ID__c :
                        (coApplicant.POI_Type__c == GlobalConstants.PASSPORT && String.isNotBlank(coApplicant.POI_ID__c) ? coApplicant.POI_ID__c : ''));
                    writeStringFieldSafe(jsonObj,'co_applicant_dl_no',
                        (coApplicant.POA_Type__c == GlobalConstants.DRIVING_LICENSE || coApplicant.POA_Type__c == 'Driving Licence') && String.isNotBlank(coApplicant.POA_ID__c) ? coApplicant.POA_ID__c :
                        ((coApplicant.POI_Type__c == GlobalConstants.DRIVING_LICENSE || coApplicant.POI_Type__c == 'Driving Licence') && String.isNotBlank(coApplicant.POI_ID__c) ? coApplicant.POI_ID__c : ''));
                    writeStringFieldSafe(jsonObj,'co_applicant_voter_id',
                        coApplicant.POA_Type__c == GlobalConstants.VOTER_ID && String.isNotBlank(coApplicant.POA_ID__c) ? coApplicant.POA_ID__c :
                        (coApplicant.POI_Type__c == GlobalConstants.VOTER_ID && String.isNotBlank(coApplicant.POI_ID__c) ? coApplicant.POI_ID__c : ''));
                	if(coApplicant.Alternate_Mobile_Number__c != NULL){
                    	writeStringFieldSafe(jsonObj,'alternate_mobile_no1',coApplicant.Alternate_Mobile_Number__c);
            		}
                	if(coApplicant.Email_Id__c != NULL){
                    	writeStringFieldSafe(jsonObj,'email_id1',coApplicant.Email_Id__c);
                    }
                	if(coApplicant.PAN_ID__c != NULL){
                    	writeStringFieldSafe(jsonObj,'co_applicant_pan_card_no',coApplicant.Use_Form_60__c ? 'N/A':coApplicant.PAN_ID__c);
                    }
                	if(coApplicant.Use_Form_60__c != NULL){
                    	writeStringFieldSafe(jsonObj,'co_applicant_form_60',coApplicant.Use_Form_60__c ? 'YES':'No');
                    }
            }
            
                                        
            //Guarantor Details.
           if(guarantorApplicant != NULL){
                    writeStringFieldSafe(jsonObj,'constitution3',guarantorApplicant.Constitution__c);
                    writeStringFieldSafe(jsonObj,'Guarantor_title',isGuarantorIndividual && !isGuarantorIndividualSoleProprietor? guarantorApplicant.Title__c: '');

                    if(isGuarantorIndividual && !isGuarantorIndividualSoleProprietor){
                        writeStringFieldSafe(jsonObj,'guarantor_first_name',guarantorApplicant.First_Name__c);
                        if(!String.isBlank(guarantorApplicant.Middle_Name__c)){
                            writeStringFieldSafe(jsonObj,'guarantor_middle_name',guarantorApplicant.Middle_Name__c);
                            writeStringFieldSafe(jsonObj,'guarantor_last_name',guarantorApplicant.Last_Name__c);
                        }
                        else{
                            writeStringFieldSafe(jsonObj,'guarantor_middle_name',guarantorApplicant.Last_Name__c);
                        }
                    } else{
                            writeStringFieldSafe(jsonObj,'guarantor_first_name',guarantorApplicant.Applicant_Full_Name__c);
                    }
               		if(isGuarantorIndividual && guarantorApplicant.Date_of_Birth__c != NULL){
                    	writeStringFieldSafe(jsonObj,'gurantor_date_of_birth',getFormattedDate(guarantorApplicant.Date_of_Birth__c));
           			} else if(!isGuarantorIndividual && guarantorApplicant.Date_of_Incorporation__c != NULL){
                        writeStringFieldSafe(jsonObj,'gurantor_date_of_birth',getFormattedDate(guarantorApplicant.Date_of_Incorporation__c));
                    }                            
                    writeStringFieldSafe(jsonObj,'guarantor_age',isGuarantorIndividual && guarantorApplicant.Age__c != null ? String.valueOf(guarantorApplicant.Age__c): 'NA');
                    writeStringFieldSafe(jsonObj,'guarantor_marital_status',isGuarantorIndividual ?guarantorApplicant.Marital_Status__c: 'NA');
                    if(guarantorApplicant.Politically_Exposed_Person__c != NULL){               
                    	writeStringFieldSafe(jsonObj,'politically_exposed_person2',isGuarantorIndividual ?guarantorApplicant.Politically_Exposed_Person__c: 'NA');
                    }
                    writeStringFieldSafe(jsonObj,'guarantor_father_or_spouse_name',isGuarantorIndividual  && guarantorApplicant.Father_Name__c != NULL?guarantorApplicant.Father_Name__c: 'NA');
                    writeStringFieldSafe(jsonObj,'guarantor_mother_name',isGuarantorIndividual && guarantorApplicant.Mother_Name__c != NULL?guarantorApplicant.Mother_Name__c: 'NA');
                    writeStringFieldSafe(jsonObj,'guarantor_gender',isGuarantorIndividual && guarantorApplicant.Gender__c != NULL ?guarantorApplicant.Gender__c: 'NA');
                    if(guarantorApplicantPermanentAddr != NULL){
                        writeStringFieldSafe(jsonObj,'guarantor_address_line1',guarantorApplicantPermanentAddr.Address_Line_1__c);
                        String guarantor_address_line2 = guarantorApplicantPermanentAddr.Address_Line_2__c;
                        if(String.isNotBlank(guarantorApplicantPermanentAddr.Address_Line_3__c)){
                            guarantor_address_line2 = guarantor_address_line2 + ', '+ guarantorApplicantPermanentAddr.Address_Line_3__c;
                        }    
                        writeStringFieldSafe(jsonObj,'guarantor_address_line2',guarantor_address_line2);
                        if(guarantorApplicantPermanentAddr.City__c != NULL){
                            writeStringFieldSafe(jsonObj,'city_or_town_village4',guarantorApplicantPermanentAddr.City__c);
                        }
                        if(guarantorApplicantPermanentAddr.District__c != NULL){
                        	writeStringFieldSafe(jsonObj,'district4',guarantorApplicantPermanentAddr.District__c);
                        }
                        if(guarantorApplicantPermanentAddr.Related_City__r.District__r.State__c != NULL){
                        	writeStringFieldSafe(jsonObj,'state4',guarantorApplicantPermanentAddr.Related_City__r.District__r.State__c);
                        }
                        if(guarantorApplicantPermanentAddr.Zip_Code_Value__c != NULL){
                        	writeStringFieldSafe(jsonObj,'pin4',guarantorApplicantPermanentAddr.Zip_Code_Value__c);
                        }
                    }
               
               		if(guarantorApplicantCurrentAddr != NULL){
                        String guarantor_adress_line4 = guarantorApplicantCurrentAddr.Address_Line_2__c;
                        if(String.isNotBlank(guarantorApplicantCurrentAddr.Address_Line_3__c)){
                            guarantor_adress_line4 = guarantor_adress_line4 + ', '+ guarantorApplicantCurrentAddr.Address_Line_3__c;
                        } 
						writeStringFieldSafe(jsonObj,'guarantor_adress_line4',guarantor_adress_line4);
                    	writeStringFieldSafe(jsonObj,'guarantor_adress_line3', guarantorApplicantCurrentAddr.Address_Line_1__c);
                        if(guarantorApplicantCurrentAddr.City__c != NULL){
                            writeStringFieldSafe(jsonObj,'city_or_town_village5',guarantorApplicantCurrentAddr.City__c);
                        }
                        if(guarantorApplicantCurrentAddr.District__c != NULL){
                        	writeStringFieldSafe(jsonObj,'district5',guarantorApplicantCurrentAddr.District__c);
                        }
                        if(guarantorApplicantCurrentAddr.Related_City__r.District__r.State__c != NULL){
                        	writeStringFieldSafe(jsonObj,'state5',guarantorApplicantCurrentAddr.Related_City__r.District__r.State__c);
                        }
                        if(guarantorApplicantCurrentAddr.Zip_Code_Value__c != NULL){
                        	writeStringFieldSafe(jsonObj,'pin5',guarantorApplicantCurrentAddr.Zip_Code_Value__c);
                        }
                    }
                    
                    writeStringFieldSafe(jsonObj,'mobile_no2',guarantorApplicant.Mobile_Number__c);
                    // MT-17839: Agreed consent parameters for document generation.
                    writeStringFieldSafe(jsonObj,'guarantor_kyc_reference_number',guarantorApplicant.KYC_Reference_Number__c);
                    writeStringFieldSafe(jsonObj,'guarantor_name_of_re',loanApplication.MMFSL_Executive_Name__c);
                    writeStringFieldSafe(jsonObj,'guarantor_aadhar',
                        (guarantorApplicant.POA_Type__c == GlobalConstants.AADHAR_CARD || guarantorApplicant.POA_Type__c == 'Aadhaar Card') && String.isNotBlank(guarantorApplicant.POA_ID__c) ? guarantorApplicant.POA_ID__c :
                        ((guarantorApplicant.POI_Type__c == GlobalConstants.AADHAR_CARD || guarantorApplicant.POI_Type__c == 'Aadhaar Card') && String.isNotBlank(guarantorApplicant.POI_ID__c) ? guarantorApplicant.POI_ID__c : ''));
                    writeStringFieldSafe(jsonObj,'guarantor_passport',
                        guarantorApplicant.POA_Type__c == GlobalConstants.PASSPORT && String.isNotBlank(guarantorApplicant.POA_ID__c) ? guarantorApplicant.POA_ID__c :
                        (guarantorApplicant.POI_Type__c == GlobalConstants.PASSPORT && String.isNotBlank(guarantorApplicant.POI_ID__c) ? guarantorApplicant.POI_ID__c : ''));
                    writeStringFieldSafe(jsonObj,'guarantor_dl_no',
                        (guarantorApplicant.POA_Type__c == GlobalConstants.DRIVING_LICENSE || guarantorApplicant.POA_Type__c == 'Driving Licence') && String.isNotBlank(guarantorApplicant.POA_ID__c) ? guarantorApplicant.POA_ID__c :
                        ((guarantorApplicant.POI_Type__c == GlobalConstants.DRIVING_LICENSE || guarantorApplicant.POI_Type__c == 'Driving Licence') && String.isNotBlank(guarantorApplicant.POI_ID__c) ? guarantorApplicant.POI_ID__c : ''));
                    writeStringFieldSafe(jsonObj,'guarantor_voter_id',
                        guarantorApplicant.POA_Type__c == GlobalConstants.VOTER_ID && String.isNotBlank(guarantorApplicant.POA_ID__c) ? guarantorApplicant.POA_ID__c :
                        (guarantorApplicant.POI_Type__c == GlobalConstants.VOTER_ID && String.isNotBlank(guarantorApplicant.POI_ID__c) ? guarantorApplicant.POI_ID__c : ''));
               		if(guarantorApplicant.Alternate_Mobile_Number__c != NULL){
                    	writeStringFieldSafe(jsonObj,'alternate_mobile_no2', guarantorApplicant.Alternate_Mobile_Number__c);
           			}
               		if(guarantorApplicant.Email_Id__c != NULL){
                    	writeStringFieldSafe(jsonObj,'email_id2', guarantorApplicant.Email_Id__c);
                    }              
               		if(guarantorApplicant.PAN_ID__c != NULL){
                    	writeStringFieldSafe(jsonObj,'gurantor_pan_card_no',guarantorApplicant.Use_Form_60__c ? 'N/A':guarantorApplicant.PAN_ID__c);
                    }
               		if(guarantorApplicant.Use_Form_60__c != NULL){
                    	writeStringFieldSafe(jsonObj,'gurantor_form_60',guarantorApplicant.Use_Form_60__c ? 'YES':'');
                    }
           }
            
             if(primaryApplicant.PSL_Category__c != NULL){
               String customerProfile;
              if(primaryApplicant.PSL_Category__c == GlobalConstants.PSL_CATEGORY_AGRICULTURE_WITH_LANDHOLDING){
              		customerProfile = primaryApplicant.Landholding__c;
               }
               else if(primaryApplicant.PSL_Category__c == GlobalConstants.PSL_CATEGORY_DISTRESS){
                    customerProfile = GlobalConstants.OTHERS_VALUE;
               }
               else if(primaryApplicant.PSL_Category__c == GlobalConstants.PSL_CATEGORY_NON_PSL){
                    customerProfile = GlobalConstants.PSL_CATEGORY_NON_PSL;
               }
               if(!String.isBlank(customerProfile)){
               		writeStringFieldSafe(jsonObj,'customer_profile',customerProfile);   
               }
             }
            if(primaryApplicant.Purpose_of_Loan__c != NULL){   
            	writeStringFieldSafe(jsonObj,'purpose',primaryApplicant.Purpose_of_Loan__c);
            }else{
                writeStringFieldSafe(jsonObj,'purpose','');
            }
           if(!reference.isEmpty()){
                if(reference[0].Reference_Name_1__c != null){
                    writeStringFieldSafe(jsonObj,'reference_name_1',reference[0].Reference_Name_1__c );
                }
                if(reference[0].Reference_Mobile_Number_1__c != null){
                    writeStringFieldSafe(jsonObj,'reference_mobile_no1',reference[0].Reference_Mobile_Number_1__c );
                }
                if(reference[0].Reference_Name_2__c != null){
                        writeStringFieldSafe(jsonObj,'reference_name_2',reference[0].Reference_Name_2__c );
                }
                if(reference[0].Reference_Mobile_Number_2__c != null){
                        writeStringFieldSafe(jsonObj,'reference_mobile_no2',reference[0].Reference_Mobile_Number_2__c );
                }
           }
        
            writeStringFieldSafe(jsonObj,'date1',loanApplicationDate); 
            writeStringFieldSafe(jsonObj,'date2',(coApplicant != null) ? loanApplicationDate : ''); 
            writeStringFieldSafe(jsonObj,'date3',(guarantorApplicant != null) ? loanApplicationDate : '');
            
            if(loanApplication.Branch__r.Branch_City__c != NULL){
                String branchCity = loanApplication.Branch__r.Branch_City__c;
                writeStringFieldSafe(jsonObj,'place1',branchCity);   
                writeStringFieldSafe(jsonObj,'place2',(coApplicant != null) ? branchCity : '');
                writeStringFieldSafe(jsonObj,'place3',(guarantorApplicant != null) ? branchCity : '');
            }
                                        
            
            writeStringFieldSafe(jsonObj,'date_of_application',loanApplicationDate);
            writeStringFieldSafe(jsonObj,'stamp_or_signature','');
   
            writeStringFieldSafe(jsonObj,'cin',combinedDocumentMetadata.get('CD_CIN'));
            writeStringFieldSafe(jsonObj,'registered_office',combinedDocumentMetadata.get('CD_Registered_Address'));
            writeStringFieldSafe(jsonObj,'corporate_office',combinedDocumentMetadata.get('CD_Corporate_Office_Address'));
            writeStringFieldSafe(jsonObj,'website',combinedDocumentMetadata.get('CD_Website'));
            writeStringFieldSafe(jsonObj,'phone',combinedDocumentMetadata.get('CD_Phone'));
            writeStringFieldSafe(jsonObj,'fax',combinedDocumentMetadata.get('CD_fax'));                           
            writeStringFieldSafe(jsonObj,'educational_qualification',isPrimaryApplicantIndividual && primaryApplicant.Education_Qualification__c != null ?primaryApplicant.Education_Qualification__c: 'NA');
            if(loanApplication.Total_Add_On_Finance_Amount__c != NULL || loanApplication.Insurance_Premium__c != NULL){                 
            	writeStringFieldSafe(jsonObj,'total_add_on_finance_amount',getFormattedDecimalString(loanApplication.Total_Add_On_Finance_Amount__c + loanApplication.Insurance_Premium__c ));
                writeStringFieldSafe(jsonObj,'total_add_on',getFormattedDecimalString(loanApplication.Total_Add_On_Finance_Amount__c + loanApplication.Insurance_Premium__c));
            }
            if(loanApplication.Gross_Finance_Amount__c != null){
                writeStringFieldSafe(jsonObj,'gross_sanctioned_amount',getFormattedDecimalString(loanApplication.Gross_Finance_Amount__c));
            }
            if(loanApplication.Add_On_Products__r.size() > 0){    
                jsonObj.writeFieldName('add_on_products');
                jsonObj.writeStartArray();
                    Integer totalAddOnProducts = loanApplication.Add_On_Products__r.size();
                    for(Integer i=0; i < totalAddOnProducts; i++){
                        Add_On_Product__c testAddOn = loanApplication.Add_On_Products__r[i];
                        if(testAddOn.Add_to_Loan__c == GlobalConstants.YES){
                            jsonObj.writeStartObject();
                            //Add_On_Product__c testAddOn = loanApplication.Add_On_Products__r[i];
                            writeStringFieldSafe(jsonObj,'Asset_Type',(i+1)+'. '+testAddOn.Name);
                            if(testAddOn.Add_On_Product_Type__c == GlobalConstants.INSURANCE){
                                if(testAddOn.Premium__c != NULL){
                                    writeStringFieldSafe(jsonObj,'Finance_Amount', getFormattedDecimalString(testAddOn.Premium__c));
                                }else{
                                    writeStringFieldSafe(jsonObj,'Finance_Amount', '');
                                }
                            }else{
                                if(testAddOn.Add_on_Funding_Amount__c != NULL){
                                    writeStringFieldSafe(jsonObj,'Finance_Amount', getFormattedDecimalString(testAddOn.Add_on_Funding_Amount__c));
                                }else{
                                    writeStringFieldSafe(jsonObj,'Finance_Amount', '');
                                }
                            }
                            jsonObj.writeEndObject();
                        }
                    }
                jsonObj.writeEndArray();
             }
                                        
            //Sanction Letter
    		
            if(loanApplication.Loan_Sanction_Date__c !=NULL){
                String sanctionLetterApplicationDate;
                DateTime sanctionDateTime = loanApplication.Loan_Sanction_Date__c;
                Integer year = sanctionDateTime.yearGmt();
                Integer month = sanctionDateTime.monthGmt();
                Integer day = sanctionDateTime.dayGmt();
                sanctionLetterApplicationDate = DateTime.newInstance(year,month,day).format('dd/MM/yyyy');
                writeStringFieldSafe(jsonObj,'date',sanctionLetterApplicationDate);
            }
            
            writeStringFieldSafe(jsonObj,'salutation_of_applicant',isPrimaryApplicantIndividual && primaryApplicant.Title__c != null && !isPrimaryApplicantIndividualSoleProprietor ? primaryApplicant.Title__c : '');
        
            writeStringFieldSafe(jsonObj,'application_id',loanApplication.Application_Id__c);
            writeStringFieldSafe(jsonObj,'loan_proposal_account_no',loanApplication.Application_Id__c);
            writeStringFieldSafe(jsonObj,'disbursement_in_stages_or_100_upfront','100%');
            
            if(primaryApplicantCurrentAddr != NULL){
                if(primaryApplicantCurrentAddr.Related_City__c != NULL || primaryApplicantCurrentAddr.Related_Taluk__r != NULL){
                    writeStringFieldSafe(jsonObj,'applicant_city_or_village_or_location', primaryApplicantCurrentAddr.Address_Line_1__c +', ' + primaryApplicantCurrentAddr.Address_Line_2__c +', ' +((primaryApplicantCurrentAddr.Address_Line_3__c != NULL) ? (primaryApplicantCurrentAddr.Address_Line_3__c +', ') : '')+ primaryApplicantCurrentAddr.Related_City__r.Name + ', '+  primaryApplicantCurrentAddr.Related_Taluk__r.Name + ', ' );
                }
                if(primaryApplicantCurrentAddr.District__c != NULL){
                	writeStringFieldSafe(jsonObj,'applicant_district',primaryApplicantCurrentAddr.District__c + ', ');
                }
                if(primaryApplicantCurrentAddr.Related_City__r.District__r.State__c != NULL){
                	writeStringFieldSafe(jsonObj,'applicant_state',primaryApplicantCurrentAddr.Related_City__r.District__r.State__c + ', ');
                }
                if(primaryApplicantCurrentAddr.Zip_Code_Value__c != NULL){
                	writeStringFieldSafe(jsonObj,'applicant_pincode',primaryApplicantCurrentAddr.Zip_Code_Value__c);
                }
            }
           
            if(isCoApplicantIndividual && coApplicant != NULL){
                    writeStringFieldSafe(jsonObj,'salutation_of_co_applicant', isCoApplicantIndividualSoleProprietor ? '' : coApplicant.Title__c);
                   	if(coApplicantCurrentAddr != NULL){
                		if(coApplicantCurrentAddr.Related_City__c != NULL || coApplicantCurrentAddr.Related_Taluk__r != NULL){
                            writeStringFieldSafe(jsonObj,'co_applicant_city_or_village_or_location',coApplicantCurrentAddr.Address_Line_1__c +', ' + coApplicantCurrentAddr.Address_Line_2__c +', ' +((coApplicantCurrentAddr.Address_Line_3__c != NULL) ? (coApplicantCurrentAddr.Address_Line_3__c +', ') : '')+ coApplicantCurrentAddr.Related_City__r.Name + ', '+  coApplicantCurrentAddr.Related_Taluk__r.Name + ', ' );
                        }
                        if(coApplicantCurrentAddr.District__c != NULL){
                        	writeStringFieldSafe(jsonObj,'co_applicant_district',coApplicantCurrentAddr.District__c+ ', ');
                        }
                        if(coApplicantCurrentAddr.Related_City__r.District__r.State__c != NULL){
                        	writeStringFieldSafe(jsonObj,'co_applicant_state',coApplicantCurrentAddr.Related_City__r.District__r.State__c+ ', ');
                        }
                        if(coApplicantCurrentAddr.Zip_Code_Value__c != NULL){
                        	writeStringFieldSafe(jsonObj,'co_applicant_pincode',coApplicantCurrentAddr.Zip_Code_Value__c);
                        }
                   }
                   
            }
            if(isGuarantorIndividual && guarantorApplicant != NULL){
                writeStringFieldSafe(jsonObj,'salutation_of_guarantor',isGuarantorIndividualSoleProprietor ? '' : guarantorApplicant.Title__c);
               	if(guarantorApplicantCurrentAddr != NULL){
                		if(guarantorApplicantCurrentAddr.Related_City__c != NULL || guarantorApplicantCurrentAddr.Related_Taluk__r != NULL){
                        	writeStringFieldSafe(jsonObj,'guarantor_city_or_village_or_location',guarantorApplicantCurrentAddr.Address_Line_1__c +', ' + guarantorApplicantCurrentAddr.Address_Line_2__c +', ' +((guarantorApplicantCurrentAddr.Address_Line_3__c != NULL) ? (guarantorApplicantCurrentAddr.Address_Line_3__c +', ') : '')+ guarantorApplicantCurrentAddr.Related_City__r.Name + ', '+  guarantorApplicantCurrentAddr.Related_Taluk__r.Name + ', ' );
                        }
                    	if(guarantorApplicantCurrentAddr.District__c != NULL){
                        	writeStringFieldSafe(jsonObj,'guarantor_district',guarantorApplicantCurrentAddr.District__c+ ', ');
                        }
                    	if(guarantorApplicantCurrentAddr.Related_City__r.District__r.State__c != NULL){
                        	writeStringFieldSafe(jsonObj,'guarantor_state',guarantorApplicantCurrentAddr.Related_City__r.District__r.State__c+ ', ');
                        }
                    	if(guarantorApplicantCurrentAddr.Zip_Code_Value__c != NULL){
                        	writeStringFieldSafe(jsonObj,'guarantor_pincode',guarantorApplicantCurrentAddr.Zip_Code_Value__c);
                        }
                   }
            }
            
            if(stateGST.size() > 0 ){
                writeStringFieldSafe(jsonObj,'registered_place_of_business_for_gst', stateGST[0].GST_Business_Address__c);
            }
            else{
                  writeStringFieldSafe(jsonObj,'registered_place_of_business_for_gst','');            
            }
            if(loanAsset.Dealer_Broker_Name__c != NULL && loanAsset.Dealer_Broker_Name__r.Name != NULL){
               writeStringFieldSafe(jsonObj,'dealer_name_or_broker_name',loanAsset.Dealer_Broker_Name__r.Name);
               writeStringFieldSafe(jsonObj,'seller_name_and_address',loanAsset.Dealer_Broker_Name__r.Name); 
            }                        
            if(loanAsset.Dealer_Broker_Name__c != NULL && loanAsset.Dealer_Broker_Name__r.Dealer_Code__c != NULL){
            	writeStringFieldSafe(jsonObj,'dealer_or_broker_code',loanAsset.Dealer_Broker_Name__r.Dealer_Code__c);  
            }                            
            
            writeStringFieldSafe(jsonObj,'asset_name',loanAsset.Name);
            if(loanAsset.Asset_Cost__c != NULL){                       
            	writeStringFieldSafe(jsonObj,'invoice_value',getFormattedDecimalString(loanAsset.Asset_Cost__c));
            }
            if(loanApplication.Margin_Amount__c != NULL){  
                writeStringFieldSafe(jsonObj,'margin_money',getFormattedDecimalString(loanApplication.Margin_Amount__c));                       
            	writeStringFieldSafe(jsonObj,'down_payment_or_margin_amount',getFormattedDecimalString(loanApplication.Margin_Amount__c));
            }
            if(loanAsset.Asset_Finance_Amount__c != NULL){   
            	writeStringFieldSafe(jsonObj,'net_finance_amount_on_product_financed',getFormattedDecimalString(loanAsset.Asset_Finance_Amount__c));
            }   
            String healthStr =  '&#9744;';
            String lifeStr = '&#9744;';                       
            //if(loanAsset.Add_on_Asset_Requirement__c != NULL && loanAsset.Add_on_Asset_Requirement__c == 'Yes'){
            if(!loanApplication.Add_On_Products__r.isEmpty()){
                Integer addOnProductCount = 1;
                writeStringFieldSafe(jsonObj,'add_on_details','');//Just a header as per sheet
                for(Add_On_Product__c addonProd: loanApplication.Add_On_Products__r){
                    if(addOnProductCount <= 3 && addonProd.Add_to_Loan__c == GlobalConstants.YES){
                        if(addonProd.Add_on_Funding_Amount__c != NULL || addonProd.Premium__c != NULL){
                            String amount = addonProd.Add_On_Product_Type__c == 'Insurance' ? getFormattedDecimalString(addonProd.Premium__c) : getFormattedDecimalString(addonProd.Add_on_Funding_Amount__c);
                        	writeStringFieldSafe(jsonObj,'add_on_'+addOnProductCount,String.valueOf(addonProd.Name) + ' : ' + amount);
                    	}
                        addOnProductCount++;
                    }
                    if( addonProd.Add_On_Product_Type__c == 'Insurance'){
                          String amount = String.valueOf(addonProd.Premium__c);
                          if(amount != null && addonProd.Name == GlobalConstants.MAHINDRA_AROGYA_SURAKSHA){
                            healthStr = '&#9745;';
                            if(addonProd.Add_to_Loan__c == GlobalConstants.YES){
                                writeStringFieldSafe(jsonObj,'mas_premium2',String.valueOf(amount));
                                sanctionPayableAmountKey.put('mas_premium2',addonProd.Premium__c);
                            }
                          }
                          else if(amount != null && addonProd.Name == GlobalConstants.MAHINDRA_LOAN_SURAKSHA){
                            lifeStr = '&#9745;';
                            if(addonProd.Add_to_Loan__c == GlobalConstants.YES){ 
                                writeStringFieldSafe(jsonObj,'mls_premium2',String.valueOf(amount));
                                sanctionPayableAmountKey.put('mls_premium2',addonProd.Premium__c);
                            }
                         }     
                     }
               }
                
            }else{
                writeStringFieldSafe(jsonObj,'add_on_details','N/A');
                writeStringFieldSafe(jsonObj,'add_on_1','');
                writeStringFieldSafe(jsonObj,'add_on_2','');
                writeStringFieldSafe(jsonObj,'add_on_3','');
            }
    		if(loanApplication.Gross_Finance_Amount__c != NULL){
            	writeStringFieldSafe(jsonObj,'gross_finance_amounts',getFormattedDecimalString(loanApplication.Gross_Finance_Amount__c));
			} 
           Boolean isMotorInsuranceChargeAvailable = false;
           if(!relatedLoanCharges.isEmpty()){
               List<String> masChargeIds = combinedDocumentMetadata.get('CD_MAS_Charge_Code').split(',');
               List<String> mlsChargeIds = combinedDocumentMetadata.get('CD_MLS_Charge_Code').split(',');
              	for(Loan_Charge__c testLoanCharge : relatedLoanCharges){
                    String key = '';
                    if(testLoanCharge.Name == GlobalConstants.ADVANCE_EMI && testLoanCharge.Charge_Amount__c != NULL){
                        key = 'advance_emi_amount';
                    }
                    else if(masChargeIds.contains(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c) && testLoanCharge.Charge_Amount__c != NULL){
                        key = 'mas_premium2';
                    }
                    else if(mlsChargeIds.contains(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c)  && testLoanCharge.Charge_Amount__c != NULL){
                        key = 'mls_premium2';
                    }
                    else if(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c == combinedDocumentMetadata.get('CD_Vehicle_Charge_Code')  && testLoanCharge.Charge_Amount__c != NULL){
                        key = 'vehicle_insurance_charges2';
                        isMotorInsuranceChargeAvailable = true;
                    }
                    else if(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c == combinedDocumentMetadata.get('CD_Service_Charge_Code')  && testLoanCharge.Charge_Amount__c != NULL){
                    key = 'service_charges1';
                    }
                    else if(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c == combinedDocumentMetadata.get('CD_Stamp_Duty_Charge_Code')  && testLoanCharge.Charge_Amount__c != NULL){
                        key = 'stamp_duty_charges2';
                    }
                    else if(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c == combinedDocumentMetadata.get('CD_Document_Charge_Code')  && testLoanCharge.Charge_Amount__c != NULL){
                        key = 'document_charges1';
                    }
                    else if(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c == combinedDocumentMetadata.get('CD_Processing_Fee_Code')  && testLoanCharge.Charge_Amount__c != NULL){
                        key = 'processing_fees1';
                    }
                    //Removed in unified prod as per confirmation from Nandini on 23-Apr-2025
                    // else if(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c != combinedDocumentMetadata.get('CD_Margin_Amount_Code')  && testLoanCharge.Charge_Amount__c != NULL){ 
                    //     key = 'any_other2';
                    // }
                    else if(testLoanCharge.Loan_Charge_Master__r.Charge_Id__c == combinedDocumentMetadata.get('CD_Valuation_Charge_Code')  && testLoanCharge.Charge_Amount__c != NULL){ 
                        key = 'valuation_fees2';
                    }
                    if(key != ''){
                        sanctionPayableAmountKey.put(key, testLoanCharge.Charge_Amount__c);
                        writeStringFieldSafe(jsonObj,key,getFormattedDecimalString(testLoanCharge.Charge_Amount__c));
                    }
            	} 
               
           }
           //DN-1549 Motor, life and health attribute 
           writeStringFieldSafe(jsonObj,'life',lifeStr);
           writeStringFieldSafe(jsonObj,'health',healthStr);
           writeStringFieldSafe(jsonObj,'motor', getInsuranceStatusByContractAndVertical(loanApplication,loanAsset, isMotorInsuranceChargeAvailable));                                                                     
           if(!repaymentDetailRecord.isEmpty()){   
                Repayment_Detail__c  repaymentDetailRec =  repaymentDetailRecord[0];    
               	Decimal totalAmount = repaymentDetailRec.Total_Amount__c;
               	Decimal totalInterest = repaymentDetailRec.Total_Interest__c;
                String loanTerm = repaymentDetailRec.Tenure_in_months__c.toString();
                String loanInstallments = repaymentDetailRec.Installments__c.toString();
                String interestRate = repaymentDetailRec.Customer_AIR__c != null ? repaymentDetailRec.Customer_AIR__c.toString(): '';
                String firstEmiDate = getFormattedDate(repaymentDetailRec.First_EMI_Date__c);
				writeStringFieldSafe(jsonObj,'total_amount_to_be_repaid_by_the_borrower',getFormattedDecimalString(totalAmount));
                writeStringFieldSafe(jsonObj,'total_amount_to_be_paid_by_the_borrower',getFormattedDecimalString(totalAmount));
                writeStringFieldSafe(jsonObj,'total_interest_to_be_charged_during_the_tenor_of_the_loan',getFormattedDecimalString(totalInterest));
                writeStringFieldSafe(jsonObj,'rate_of_interest',interestRate + '%');
                writeStringFieldSafe(jsonObj,'interest_rate_and_type',interestRate + '% Fixed');
                writeStringFieldSafe(jsonObj,'annualised_interest_rate',interestRate);
                writeStringFieldSafe(jsonObj,'repayment_frequency',repaymentDetailRec.Repayment_Frequency__c);
                writeStringFieldSafe(jsonObj,'no_of_instalments_for_repayment',loanInstallments);
                writeStringFieldSafe(jsonObj,'loan_term',loanTerm + ' months');
                writeStringFieldSafe(jsonObj,'commencement_of_repayments',firstEmiDate);
                Repayment_Schedule__c selectedEmiSchedule = repaymentSchedulesRecords.size() == 1 ? repaymentSchedulesRecords[0] : repaymentSchedulesRecords[1];
                writeStringFieldSafe(jsonObj,'epi',getFormattedDecimalString(selectedEmiSchedule.Amount__c));
                writeStringFieldSafe(jsonObj,'type_of_instalments',repaymentDetailRec.Repayment_Frequency__c);
                writeStringFieldSafe(jsonObj,'number_of_epis',loanInstallments);
                writeStringFieldSafe(jsonObj,'type_of_epi',repaymentDetailRec.Repayment_Frequency__c+'/'+getFormattedDecimalString(selectedEmiSchedule.Amount__c)+'/'+loanInstallments);
                writeStringFieldSafe(jsonObj,'commencement_of_repayment_post_sanction' , firstEmiDate);
                writeStringFieldSafe(jsonObj,'due_date_of_payment_of_instalment_and_interest' , firstEmiDate);
                writeStringFieldSafe(jsonObj,'no_of_instalments_for_payment_of_principal',loanInstallments);
                writeStringFieldSafe(jsonObj,'total_interest_amount_to_be_charged_during_the_entire_tenor_of_the_loan_as_per_the_rate_prevailing_on_the_sanction_date',getFormattedDecimalString(totalInterest));
                writeStringFieldSafe(jsonObj,'no_of_instalments_for_payment_of_capitalised_interest',GlobalConstants.NOT_APPLICABLE);
   
           }
            if(!relatedBREOutput.isEmpty() && relatedBREOutput[0].RC_Deposit_Charges__c != null){
                writeStringFieldSafe(jsonObj,'rc_deposit', getFormattedDecimalString(relatedBREOutput[0].RC_Deposit_Charges__c));
            }
            
 /*          if(!relatedBREOutput.isEmpty()){
                writeStringFieldSafe(jsonObj,'upfront_charges','Upfront non refundable Charges (in Rupees)'); //Just a Header
                sanctionPayableAmountKey.put('processing_fees1', relatedBREOutput[0].Processing_Fee__c);
                sanctionPayableAmountKey.put('document_charges1', relatedBREOutput[0].Documentation_Charge__c);
                sanctionPayableAmountKey.put('stamp_duty_charges2', relatedBREOutput[0].Stamp_Duty__c);
                sanctionPayableAmountKey.put('service_charges1', relatedBREOutput[0].Service_Charges__c);
                writeStringFieldSafe(jsonObj,'processing_fees1',getFormattedDecimalString(relatedBREOutput[0].Processing_Fee__c));
                writeStringFieldSafe(jsonObj,'document_charges1',getFormattedDecimalString(relatedBREOutput[0].Documentation_Charge__c));
                writeStringFieldSafe(jsonObj,'stamp_duty_charges2',getFormattedDecimalString(relatedBREOutput[0].Stamp_Duty__c));
                writeStringFieldSafe(jsonObj,'service_charges1',getFormattedDecimalString(relatedBREOutput[0].Service_Charges__c));
            }*/
            App_Constants__mdt payableToMMFSLKey = App_Constants__mdt.getInstance('payable_to_mmfsl');
            App_Constants__mdt payableToThirdPartyKey = App_Constants__mdt.getInstance('payable_to_third_party_routed_through_mm');
            Decimal amount = 0;
            for(String key : payableToMMFSLKey.Value_Long__c.split(',')){
                if(sanctionPayableAmountKey.containsKey(key)) {
                    amount += sanctionPayableAmountKey.get(key);
                }
            }
            writeStringFieldSafe(jsonObj,'payable_to_mmfsl',getFormattedDecimalString(amount));
            writeStringFieldSafe(jsonObj,'total_payable_to_the_mmfsl',getFormattedDecimalString(amount));
            Decimal thirdPartyAmount = 0;
            for(String key : payableToThirdPartyKey.Value_Long__c.split(',')){
                if(sanctionPayableAmountKey.containsKey(key)) {
                    thirdPartyAmount += sanctionPayableAmountKey.get(key);
                }
            }
            writeStringFieldSafe(jsonObj,'payable_to_third_party_routed_through_mmfsl',getFormattedDecimalString(thirdPartyAmount));
            writeStringFieldSafe(jsonObj,'total_payable_to_a_third_party_through_mmfsl',getFormattedDecimalString(thirdPartyAmount));
            writeStringFieldSafe(jsonObj,'fee_or_charges_payable', getFormattedDecimalString(amount+thirdPartyAmount));                          
            //The Vehicle Insurance details are not captired as part of the journey  
            writeStringFieldSafe(jsonObj,'including_insurance_premium', String.valueOf(repaymentDetailRecord[0]?.APR_With_INS__c) + '%');                          
            writeStringFieldSafe(jsonObj,'excluding_insurance_premium', String.valueOf(repaymentDetailRecord[0]?.APR_Without_INS__c) + '%');     
            
            //if(loanApplication.Disbursement_To__c != NULL && (loanApplication.Disbursement_To__c == GlobalConstants.OEM || loanApplication.Disbursement_To__c == GlobalConstants.DEALER)){
                writeStringFieldSafe(jsonObj,'net_disbursement', getFormattedDecimalString(loanApplication.Net_Disbursement_Amount__c));
                writeStringFieldSafe(jsonObj,'net_disbursed_amount', getFormattedDecimalString(loanApplication.Sanctioned_Loan_Amount__c - (amount+thirdPartyAmount))); 
                writeStringFieldSafe(jsonObj,'delivery_order_do_value', getFormattedDecimalString(loanApplication.Net_Disbursement_Amount__c));         
            //}
            writeStringFieldSafe(jsonObj,'schedule_of_disbursement_as_per_terms_and_conditions','100% upfront');
            writeStringFieldSafe(jsonObj,'kfs_serial_number',loanApplication.Application_Id__c);
            writeStringFieldSafe(jsonObj,'loan_application_no',loanApplication.Application_Id__c);                          
            if(!repaymentSchedulesRecords.isEmpty()){
                for(Repayment_Schedule__c currentSchedule : repaymentSchedulesRecords){
                   currentSchedule.isAddedOnDocument__c = TRUE;
                   repaymentSchedulesToBeUpdated.add(currentSchedule);
               	}
                
                jsonObj.writeFieldName('installment_structure');
                jsonObj.writeStartArray();
                    Integer installmantNumber = 1;
                    for(Integer i = 0;i < repaymentSchedulesRecords.size();i++){
                        jsonObj.writeStartObject();
                        writeStringFieldSafe(jsonObj,'Installment_No',repaymentSchedulesRecords[i].Installment_Number__c.toString());
            			writeStringFieldSafe(jsonObj,'Instalment', getFormattedDecimalString(repaymentSchedulesRecords[i].Amount__c));
                        writeStringFieldSafe(jsonObj,'Principal', getFormattedDecimalString(repaymentSchedulesRecords[i].Principal_Amount__c));
                        writeStringFieldSafe(jsonObj,'Interest', getFormattedDecimalString(repaymentSchedulesRecords[i].Interest_Amount__c));
                        writeStringFieldSafe(jsonObj,'Outstanding_Principal', getFormattedDecimalString(repaymentSchedulesRecords[i].Outstanding_Principal__c));
                        jsonObj.writeEndObject();
                    }
                jsonObj.writeEndArray();

             }          
                       
            writeStringFieldSafe(jsonObj,'cheque_ecs_nach_bounce_charges',combinedDocumentMetadata.get('CD_Cheque_Bounce_Charges'));           
            writeStringFieldSafe(jsonObj,'repayment_instrument_swap_charges',combinedDocumentMetadata.get('CD_Repayment_Instrument_Swap_Charges'));           
            writeStringFieldSafe(jsonObj,'statement_of_account',combinedDocumentMetadata.get('CD_Statement_of_Account_SOA'));
            writeStringFieldSafe(jsonObj,'collection_visit',combinedDocumentMetadata.get('CD_Collection_Visit'));           
            writeStringFieldSafe(jsonObj,'rate_of_additional_interest',combinedDocumentMetadata.get('CD_Additional_Rate'));
            writeStringFieldSafe(jsonObj,'toll_free_number',combinedDocumentMetadata.get('CD_Toll_Free_Number'));
     
            //Loan Agreement
        
            writeStringFieldSafe(jsonObj,'amount_of_each_instalment',combinedDocumentMetadata.get('CD_Each_Installment_Amount'));    
            writeStringFieldSafe(jsonObj,'title_or_salutation_of_applicant',isPrimaryApplicantIndividual && primaryApplicant.Title__c != null && !isPrimaryApplicantIndividualSoleProprietor ? primaryApplicant.Title__c : '');           
            writeStringFieldSafe(jsonObj,'first_name_of_applicant',isPrimaryApplicantIndividual && !isPrimaryApplicantIndividualSoleProprietor ? (primaryApplicant.First_Name__c != null ? primaryApplicant.First_Name__c : '') : primaryApplicant.Applicant_Full_Name__c); 
            if(isPrimaryApplicantIndividual && !isPrimaryApplicantIndividualSoleProprietor){
            if(!String.isBlank(primaryApplicant.Middle_Name__c))  {  
                writeStringFieldSafe(jsonObj,'middle_name_of_applicant',primaryApplicant.Middle_Name__c);
                writeStringFieldSafe(jsonObj,'last_name_of_applicant',primaryApplicant.Last_Name__c); 
            }
            else{
                writeStringFieldSafe(jsonObj,'middle_name_of_applicant',primaryApplicant.Last_Name__c);
               	}    
            }             
    		if(loanApplication.Loan_Account_Number__c != NULL){
                List<String> loanAccountNumber = loanApplication.Loan_Account_Number__c.split(',');
                List<Related_Loan_Application__c> relatedLoanList = [Select Loan_Account_NUmber__c 
                                                                 from Related_Loan_Application__c 
                                                                 where Parent_Loan_Application__c =: loanApplication.Id];
            	writeStringFieldSafe(jsonObj,'loan_account_no',loanAccountNumber[0]);  
                //DN-1549 Array of loan account will be sent
                jsonObj.writeFieldName('annexure_table');
                jsonObj.writeStartArray();
                Integer count = 1;
                jsonObj.writeStartObject();
                    writeStringFieldSafe(jsonObj,'s_no',(count++).toString());
                    writeStringFieldSafe(jsonObj,'loan_agreement_number',loanApplication.Loan_Account_NUmber__c);
                    jsonObj.writeEndObject();
                for(Integer i = 0;i < relatedLoanList.size();i++){
                    jsonObj.writeStartObject();
                    writeStringFieldSafe(jsonObj,'s_no',(count++).toString());
                    writeStringFieldSafe(jsonObj,'loan_agreement_number',relatedLoanList[i].Loan_Account_NUmber__c);
                    jsonObj.writeEndObject();
                }
                jsonObj.writeEndArray();

            }                           
            writeStringFieldSafe(jsonObj,'branch',loanApplication.Branch__r.Name);    
            if(loanApplication.Branch__r.Branch_Pincode__c != NULL){
                 writeStringFieldSafe(jsonObj,'pin_code',loanApplication.Branch__r.Branch_Pincode__c);
            }
            if(loanApplication.MMFSL_Executive_Name__c != NULL){          
            	writeStringFieldSafe(jsonObj,'executive_name',loanApplication.MMFSL_Executive_Name__c); 
            }
    		if(loanApplication.Application_Id__c != NULL){
            	writeStringFieldSafe(jsonObj,'loan_application_number',loanApplication.Application_Id__c);  
            }
            // Get the current date
			DateTime currentDate = System.today();
            //added newly as part of UDBTEY-11648 story
            writeStringFieldSafe(jsonObj,'preseent_date', getFormattedDate(Date.today()));  
			// Get the month as text
			String monthText =  currentDate.format('MMMM');
            String yearTwoDigit =  currentDate.format('yy');
            writeStringFieldSafe(jsonObj,'day',String.valueOf(Date.today().day()));  
            writeStringFieldSafe(jsonObj,'month',monthText);           
            writeStringFieldSafe(jsonObj,'year',yearTwoDigit);
            if(isPrimaryApplicantIndividual && !isPrimaryApplicantIndividualSoleProprietor){                                           
                writeStringFieldSafe(jsonObj,'title_or_salutation_of_borrower', primaryApplicant.Title__c);           
                writeStringFieldSafe(jsonObj,'first_name_of_borrower',primaryApplicant.First_Name__c);
            
                if(!String.isBlank(primaryApplicant.Middle_Name__c))  {         
                    writeStringFieldSafe(jsonObj,'middle_name_of_borrower',primaryApplicant.Middle_Name__c);
                    writeStringFieldSafe(jsonObj,'last_name_of_borrower',primaryApplicant.Last_Name__c);
                }
                else{
                    writeStringFieldSafe(jsonObj,'middle_name_of_borrower',primaryApplicant.Last_Name__c);   
                    }
            } else {
                writeStringFieldSafe(jsonObj,'first_name_of_borrower',primaryApplicant.Applicant_Full_Name__c);
            }
            if(coApplicant != NULL){
                if(isCoApplicantIndividual && !isCoApplicantIndividualSoleProprietor){
                    writeStringFieldSafe(jsonObj,'title_or_salutation_of_co_borrower',coApplicant.Title__c);  
                    writeStringFieldSafe(jsonObj,'first_name_of_co_borrower',coApplicant.First_Name__c);           
                    writeStringFieldSafe(jsonObj,'last_name_of_co_borrower',coApplicant.Last_Name__c);  
                } else {
                    writeStringFieldSafe(jsonObj,'first_name_of_co_borrower',coApplicant.Applicant_Full_Name__c);           
                }  
            } 
            
            if(guarantorApplicant != NULL){
                if(isGuarantorIndividual && !isGuarantorIndividualSoleProprietor){
                    writeStringFieldSafe(jsonObj,'title_or_salutation_of_guarantor',guarantorApplicant.Title__c);           
                    writeStringFieldSafe(jsonObj,'first_name_of_guarantor',guarantorApplicant.First_Name__c);  
                    if(!String.isBlank(guarantorApplicant.Middle_Name__c))  {         
                        writeStringFieldSafe(jsonObj,'middle_name_of_guarantor',guarantorApplicant.Middle_Name__c);
                        writeStringFieldSafe(jsonObj,'last_name_of_guarantor',guarantorApplicant.Last_Name__c);
                    }
                    else{
                        writeStringFieldSafe(jsonObj,'middle_name_of_guarantor',guarantorApplicant.Last_Name__c);
                    }
                } else{
                    writeStringFieldSafe(jsonObj,'first_name_of_guarantor',guarantorApplicant.Applicant_Full_Name__c);
                } 
            }                         
                      
            writeStringFieldSafe(jsonObj,'landline_number',combinedDocumentMetadata.get('CD_Landline_Number')); 
                                        
            //Form 60
            writeStringFieldSafe(jsonObj,'applicant_surname',!String.isBlank(primaryApplicant.Last_Name__c ) && isPrimaryApplicantIndividual? primaryApplicant.Last_Name__c : '');
            if(primaryApplicant.Date_of_Birth__c != NULL || primaryApplicant.Date_of_Incorporation__c != NULL){
                writeStringFieldSafe(jsonObj,'dob_or_incorporation_of_declarant', primaryApplicant.Date_of_Birth__c != NULL ? getFormattedDate(primaryApplicant.Date_of_Birth__c) : getFormattedDate(primaryApplicant.Date_of_Incorporation__c));
            }
           
        	List<String> fatherName;
           	if(!String.isBlank(primaryApplicant.Father_Name__c) && isPrimaryApplicantIndividual){
                fatherName = primaryApplicant.Father_Name__c.Split(' ');
            	writeStringFieldSafe(jsonObj,'father_first_name',fatherName[0]); 
                if(fatherName.size() >= 3){
                    String middleName = primaryApplicant.Father_Name__c.removeStart(fatherName[0]);
                    middleName = middleName.removeEnd(fatherName[fatherName.size() - 1]);
                    writeStringFieldSafe(jsonObj,'father_middle_name', middleName); 
                }
                if(fatherName.size() >= 2){
                    writeStringFieldSafe(jsonObj,'father_surname',fatherName[fatherName.size() - 1]); 
                }
                 
            }
                                    
                                   
            
            //Assuming Current Address of Primary Applicant
            if(primaryApplicantCurrentAddr != NULL){
                
                writeStringFieldSafe(jsonObj,'flat_or_room_no',primaryApplicantCurrentAddr.Address_Line_1__c);           
                writeStringFieldSafe(jsonObj,'floor_no',primaryApplicantCurrentAddr.Address_Line_2__c); 
                if(String.isNotBlank(primaryApplicantCurrentAddr.Address_Line_3__c)){
                	writeStringFieldSafe(jsonObj,'name_of_premises',primaryApplicantCurrentAddr.Address_Line_3__c);     
                }
                writeStringFieldSafe(jsonObj,'block_name_or_no','');  
                                            
                writeStringFieldSafe(jsonObj,'road_or_street_or_lane','');           
                writeStringFieldSafe(jsonObj,'area_or_locality','');  
                if(primaryApplicantCurrentAddr.City__c != NULL){
                     writeStringFieldSafe(jsonObj,'town_or_city',primaryApplicantCurrentAddr.City__c); 
                }    
                if(primaryApplicantCurrentAddr.Zip_Code_Value__c != NULL){
                	writeStringFieldSafe(jsonObj,'pin_code1',primaryApplicantCurrentAddr.Zip_Code_Value__c);
                }
            }
    		if(primaryApplicant.Alternate_Mobile_Number__c != NULL){
                writeStringFieldSafe(jsonObj,'telephone_number',primaryApplicant.Alternate_Mobile_Number__c);
            }       
            writeStringFieldSafe(jsonObj,'mobile_number',isPrimaryApplicantIndividual && primaryApplicant.Mobile_Number__c != null ? primaryApplicant.Mobile_Number__c : 'NA');   
            // if(!relatedBREOutput.isEmpty() && relatedBREOutput[0].Sanctioned_Loan_Amount__c != NULL){
            //     writeStringFieldSafe(jsonObj,'amount_of_transaction',String.valueOf(relatedBREOutput[0].Sanctioned_Loan_Amount__c));
            // }
            if(loanApplication.Sanctioned_Loan_Amount__c != NULL){
                writeStringFieldSafe(jsonObj,'amount_of_transaction',getFormattedDecimalString(loanApplication.Sanctioned_Loan_Amount__c));
                writeStringFieldSafe(jsonObj,'sanctioned_loan_amount',getFormattedDecimalString(loanApplication.Sanctioned_Loan_Amount__c));
            }
            if(loanApplication.Asset_finance_Amount__c != NULL){
                writeStringFieldSafe(jsonObj,'net_sanction_amount',getFormattedDecimalString(loanApplication.Asset_finance_Amount__c));
            }
            if(loanApplication.Cumulative_Sanctioned_Loan_Amount__c != NULL){
                writeStringFieldSafe(jsonObj,'total_sanction_amount',getFormattedDecimalString(loanApplication.Cumulative_Sanctioned_Loan_Amount__c));
            }
            Date todaysDate = Date.today();                                          
            writeStringFieldSafe(jsonObj,'date_of_transaction',getFormattedDate(todaysDate));           
            writeStringFieldSafe(jsonObj,'in_case_of_transaction_in_joint_names_number_of_persons_involved_in_the_transaction',''); 
    
            if(primaryApplicant.POA_Type__c != NULL && primaryApplicant.POA_Type__c == GlobalConstants.AADHAR_CARD && primaryApplicant.POA_ID__c != NULL){
                writeStringFieldSafe(jsonObj,'aadhaar_number_issued_by_uidai',primaryApplicant.POA_ID__c);                            
            }else if(primaryApplicant.POI_Type__c != NULL && primaryApplicant.POI_Type__c == GlobalConstants.AADHAR_CARD && primaryApplicant.POI_ID__c != NULL){
                writeStringFieldSafe(jsonObj,'aadhaar_number_issued_by_uidai',primaryApplicant.POI_ID__c);   
            }      
    
            writeStringFieldSafe(jsonObj,'date_of_application_and_acknowledgement_number','');    
            if(primaryApplicant.Customer_Segment__c != NULL && primaryApplicant.Customer_Segment__c == GlobalConstants.AGR_SEGMENT){
                 writeStringFieldSafe(jsonObj,'agricultural_income',getFormattedDecimalString(primaryApplicant.Declared_Annual_Gross_Income__c));                   
            } 
            if(primaryApplicant.Customer_Segment__c != NULL && primaryApplicant.Customer_Segment__c != GlobalConstants.AGR_SEGMENT){
                 writeStringFieldSafe(jsonObj,'other_than_agricultural_income',getFormattedDecimalString(primaryApplicant.Declared_Annual_Gross_Income__c));                   
            } 
            if(primaryApplicant.POI_Type__c != NULL && documentCodeMap.get(primaryApplicant.POI_Type__c) != NULL){
                 writeStringFieldSafe(jsonObj,'document_code',documentCodeMap.get(primaryApplicant.POI_Type__c));                        
            }                           
            if(primaryApplicant.POI_ID__c != NULL){ 
            	writeStringFieldSafe(jsonObj,'document_identification_number',primaryApplicant.POI_ID__c); 
            }                           
            if(primaryApplicant.POI_Type__c != NULL && documentIssueingAuthorityMap.get(primaryApplicant.POI_Type__c) != NULL){
                 writeStringFieldSafe(jsonObj,'name_and_address_of_the_authority_issuing_the_document',documentIssueingAuthorityMap.get(primaryApplicant.POI_Type__c));                         
            }
            if(primaryApplicant.POA_Type__c != NULL && documentCodeMap.get(primaryApplicant.POA_Type__c) !=  NULL){
          		 writeStringFieldSafe(jsonObj,'document_code1',documentCodeMap.get(primaryApplicant.POA_Type__c)); 
            }
            if(primaryApplicant.POA_ID__c != NULL){
            	writeStringFieldSafe(jsonObj,'document_identification_number1',primaryApplicant.POA_ID__c);   
            }
            if(primaryApplicant.POA_Type__c != NULL && documentIssueingAuthorityMap.get(primaryApplicant.POA_Type__c) != NULL){                        
            	writeStringFieldSafe(jsonObj,'name_and_address_of_the_authority_issuing_the_document1',documentIssueingAuthorityMap.get(primaryApplicant.POA_Type__c));
            }
            writeStringFieldSafe(jsonObj,'applicant_name',primaryApplicant.Applicant_Full_Name__c);
            writeStringFieldSafe(jsonObj,'verified_date',getFormattedDate(Date.today())); 
            if(loanApplication.Branch__r.Branch_City__c != NULL){
                 writeStringFieldSafe(jsonObj,'place',loanApplication.Branch__r.Branch_City__c);                         
            }                       
           
           
            if(primaryApplicantCurrentAddr != NULL){
               
                String primaryApplicantCurrentAddress = '';
                if(String.isNotBlank(primaryApplicantCurrentAddr.Address_Line_1__c)){
                     primaryApplicantCurrentAddress = primaryApplicantCurrentAddress + primaryApplicantCurrentAddr.Address_Line_1__c;                        
                }
                if(String.isNotBlank(primaryApplicantCurrentAddr.Address_Line_2__c)){
                     primaryApplicantCurrentAddress = primaryApplicantCurrentAddress + ',' +primaryApplicantCurrentAddr.Address_Line_2__c;                        
                }
                if(String.isNotBlank(primaryApplicantCurrentAddr.Address_Line_3__c)){
                     primaryApplicantCurrentAddress = primaryApplicantCurrentAddress + ',' +primaryApplicantCurrentAddr.Address_Line_3__c;                        
                }
                if(String.isNotBlank(primaryApplicantCurrentAddr.City__c)){
                     primaryApplicantCurrentAddress = primaryApplicantCurrentAddress + ',' +primaryApplicantCurrentAddr.City__c;                        
                }
                if(String.isNotBlank(primaryApplicantCurrentAddr.District__c)){
                     primaryApplicantCurrentAddress = primaryApplicantCurrentAddress + ',' +primaryApplicantCurrentAddr.District__c;                        
                }
                if(String.isNotBlank(primaryApplicantCurrentAddr.Related_City__r.District__r.State__c)){
                     primaryApplicantCurrentAddress = primaryApplicantCurrentAddress + ',' +primaryApplicantCurrentAddr.Related_City__r.District__r.State__c;                        
                }
                if(String.isNotBlank(primaryApplicantCurrentAddr.Zip_Code_Value__c)){
                     primaryApplicantCurrentAddress = primaryApplicantCurrentAddress + ',' +primaryApplicantCurrentAddr.Zip_Code_Value__c;                        
                }
                writeStringFieldSafe(jsonObj,'current_adress',primaryApplicantCurrentAddress);
            }
            
            // In Query we will get picklist label value so using AADHAR_CARD constant
            if(String.isNotBlank(primaryApplicant.Name_as_per_POI__c) && primaryApplicant.POI_Type__c == GlobalConstants.AADHAR_CARD){
                    writeStringFieldSafe(jsonObj,'name_as_per_aadar_card',primaryApplicant.Name_as_per_POI__c);                      
            }
            if(String.isNotBlank(primaryApplicant.Name_as_per_POI__c)){
                    writeStringFieldSafe(jsonObj,'name_as_per_poi',primaryApplicant.Name_as_per_POI__c);                      
            }
            if(String.isNotBlank(primaryApplicant.Name_as_per_POA__c)){
                    writeStringFieldSafe(jsonObj,'name_as_per_poa',primaryApplicant.Name_as_per_POA__c);                      
            }
            writeStringFieldSafe(jsonObj,'fathers_name_or_spouse_name',isPrimaryApplicantIndividual && primaryApplicant.Father_Name__c != null ?primaryApplicant.Father_Name__c: 'NA');   
            // if(loanApplication.Branch__r.Name != NULL && loanApplication.Branch__r.Branch_Code__c != NULL){ 
            // 	writeStringFieldSafe(jsonObj,'branch_address',loanApplication.Branch__r.Name + '-' + loanApplication.Branch__r.Branch_Code__c);
            // }
            String branchCity = loanApplication.Branch__r.Branch_City__c;
           if(String.isNotBlank(branchCity)){
           List<Zip_Code__c> branchZipCodes = [
           SELECT Area_Description__c
           FROM Zip_Code__c
           WHERE Area_Code__c = :branchCity
           WITH SYSTEM_MODE
          LIMIT 1
    ];
         if(!branchZipCodes.isEmpty()
         && String.isNotBlank(branchZipCodes[0].Area_Description__c)){
        branchCity = branchZipCodes[0].Area_Description__c;
    }
}
            String branchAddress = '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Flat__c) ? loanApplication.Branch__r.Branch_Flat__c : '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Address_Line_2__c) ?  ' ' + loanApplication.Branch__r.Branch_Address_Line_2__c : '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Address_Line_3__c) ?  ' ' + loanApplication.Branch__r.Branch_Address_Line_3__c : '';
            branchAddress += String.isNotBlank(branchCity) ? ' ' + branchCity : '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Pincode__c) ?  '-' + loanApplication.Branch__r.Branch_Pincode__c : '';
            writeStringFieldSafe(jsonObj,'branch_address',branchAddress);

            writeStringFieldSafe(jsonObj,'i_or_we',combinedDocumentMetadata.get('CD_I_Or_We'));
            writeStringFieldSafe(jsonObj,'mr_or_mrs_or_ms',isPrimaryApplicantIndividual && primaryApplicant.Title__c != null && !isPrimaryApplicantIndividualSoleProprietor ? primaryApplicant.Title__c : '');           
            writeStringFieldSafe(jsonObj,'my_or_our',combinedDocumentMetadata.get('CD_My_Or_Our')); 
            writeStringFieldSafe(jsonObj,'our',combinedDocumentMetadata.get('CD_our'));
            writeStringFieldSafe(jsonObj,'mine_ours',combinedDocumentMetadata.get('CD_mine_ours'));           
            writeStringFieldSafe(jsonObj,'me_or_us',combinedDocumentMetadata.get('CD_me_or_us')); 
            writeStringFieldSafe(jsonObj,'am_or_are',combinedDocumentMetadata.get('CD_am_or_are')); 
            jsonObj.writeEndObject();
            /*if(primaryApplicant.Use_Form_60__c && primaryApplicant.Name_Address_Undertaking__c) {
                 writeStringFieldSafe(jsonObj,'template_id',combinedDocumentMetadata.get('CD_Template_Id'));                       
            }else if(primaryApplicant.Use_Form_60__c && !primaryApplicant.Name_Address_Undertaking__c){
                writeStringFieldSafe(jsonObj,'template_id',combinedDocumentMetadata.get('CD_Template_Id_Without_Undertaking'));
            }else if(primaryApplicant.Name_Address_Undertaking__c && !primaryApplicant.Use_Form_60__c){
                writeStringFieldSafe(jsonObj,'template_id',combinedDocumentMetadata.get('CD_Template_Id_Without_Form_60'));
            }else{
                writeStringFieldSafe(jsonObj,'template_id',combinedDocumentMetadata.get('CD_Template_Id_Without_Form_Undertaking'));
            }*/
            //MT-17959 templateId for WL_Product_Type__c Changes 
            String templateId;
            DocumentTemplateId__mdt template; //MT-17839
            if(loanApplication.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE_LBL
                && (loanApplication.WL_Product_Type__c == GlobalConstants.WL_PRODUCT_TYPE_PAIBT
                    || loanApplication.WL_Product_Type__c == GlobalConstants.WL_PRODUCT_TYPE_PAIBTWA)) {
                template = DocumentTemplateId__mdt.getInstance('Combined_Document_PAIBT'); //MT-17839
            }else{
                DocumentService ds = new DocumentService();
                template = ds.getDocumentTemplateId(loanApplication, primaryApplicant,'Combined Document'); //MT-17839
            }
            //MT-17839: Select the persona ID, then the family default, then English fallback.
            List<DocumentTemplateId__mdt> templateOptions = new List<DocumentTemplateId__mdt>{
                template, DocumentTemplateId__mdt.getInstance('Combined_Document_English')
            };
            for(DocumentTemplateId__mdt templateOption : templateOptions){
                templateId = templateOption?.Template_Id__c;
                if(templateOption?.Use_Persona_Variants__c == true){
                    if(coApplicant != null && guarantorApplicant != null){
                        templateId = templateOption.All_Personas_Template_Id__c;
                    }else if(coApplicant != null){
                        templateId = templateOption.Applicant_CoApplicant_Template_Id__c;
                    }else if(guarantorApplicant != null){
                        templateId = templateOption.Applicant_Guarantor_Template_Id__c;
                    }else{
                        templateId = templateOption.Applicant_Template_Id__c;
                    }
                    if(String.isBlank(templateId)){
                        templateId = templateOption.Template_Id__c;
                    }
                }
                if(String.isNotBlank(templateId)){
                    break;
                }
            }
            System.debug('Template Id Found:: '+ templateId);
            //MT-17839
            writeStringFieldSafe(jsonObj,'template_id',templateId); 
            
            jsonObj.writeEndObject();
            jsonObj.writeEndObject();
                                       
       
       return jsonObj.getAsString(); 
    }
    /**
    *  @description Storing applicants' current and Permanent address in Map
    */
    public Map<String,Map<String,Address__c>> getApplicantAddresses(Set<Id> applicantIds){
        Map<String,Map<String,Address__c>> applicantAddressMainMap = new Map<String,Map<String,Address__c>>();
        
        for(Address__c testAddress : [SELECT Address_Line_1__c, Address_Line_2__c, Address_Line_3__c, City__c, District__c,Related_City__r.Name, Related_Taluk__r.Name, 
                                      	     toLabel(Related_City__r.District__r.State__c),Zip_Code_Value__c ,Address_Type__c, Applicant__c, Ownership__c, Residence_Type__c, No_of_Years_in_Current_Address__c FROM Address__c WHERE Applicant__c IN : applicantIds AND Is_Active__c =true WITH SYSTEM_MODE]){
            if(applicantAddressMainMap.keySet().contains(testAddress.Applicant__c+testAddress.Address_Type__c)){
                applicantAddressMainMap.get(testAddress.Applicant__c+testAddress.Address_Type__c).put(testAddress.Address_Type__c, testAddress);
            }else{
                Map<String,Address__c> addresses = new Map<String,Address__c>();
                addresses.put(testAddress.Address_Type__c, testAddress);
                applicantAddressMainMap.put(testAddress.Applicant__c+testAddress.Address_Type__c,addresses);
            }
        
        }
        return applicantAddressMainMap;
    }
    /*******************************************************************************************************
    * @description Returns insurance-related string based on contract type and vertical conditions.
    * For Contract Type = New with Vertical BAU, BLM, FES or DMT: returns 'Motor Insurance' if the loan has Motor Insurance charge.
    * For Contract Type != New: returns 'MMFSL Endorsement Required' when Valuation Insurance has Insurance_Available = No and MMFSL_endorsement_in_Insurance = Yes.
    * @param loanApplication  Opportunity (Loan Application) record with Contract_Type__c and Sector__c populated
    * @param loanAsset  Loan_Asset__c record; for non-New contracts, must include Valuations_Insurances__r subquery (Insurance_Available__c, MMFSL_endorsement_in_Insurance__c)
    * @return String  Result string based on the applicable condition, or empty string when no condition applies
    *******************************************************************************************************/
    public static String getInsuranceStatusByContractAndVertical(Opportunity loanApplication, Loan_Asset__c loanAsset, Boolean motorInsuranceChargeId) {
        if (loanApplication == null || loanAsset == null) {
            return '&#9744;';
        }
        Set<String> newContractVerticals = new Set<String>{
            GlobalConstants.BAU_SECTOR,
            GlobalConstants.BLM_SECTOR,
            GlobalConstants.FES_SECTOR,
            GlobalConstants.DIRECT_MARKETING
        };
        if (loanApplication.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW){
            if(newContractVerticals.contains(loanApplication.Sector__c) && motorInsuranceChargeId){
                return '&#9745;';
            }
        } else {
            List<Valuation_Insurance__c> valuationInsurances = new List<Valuation_Insurance__c>();
            if (loanAsset.Valuations_Insurances__r != null && !loanAsset.Valuations_Insurances__r.isEmpty()) {
                valuationInsurances = loanAsset.Valuations_Insurances__r;
                for (Valuation_Insurance__c valuationInsurance : valuationInsurances) {
                    if (valuationInsurance.Insuarance_Available__c == 'No'
                        && valuationInsurance.MMFSL_endorsement_in_Insurance__c == 'Yes') {
                        return '&#9745;';
                    }
                }
            } 
        }
        return '&#9744;';
    }

	
    /**
    *  @description To perform the DML operation
    */
     public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
        }
        if(!repaymentSchedulesToBeUpdated.isEmpty()){
            update AS SYSTEM repaymentSchedulesToBeUpdated; 
        }
    }
    /**
    * @description This method used to return String format dd/mm/YYYY for the provided decimal
    * @param  decValue
    * @return String
    */
    public String getFormattedDecimalString(Decimal decValue){
        return decValue == null ? '0.00' : String.valueOf(((Decimal)decValue.round()).setscale(2));
    }
    /**
    * @description This method used to return date format dd/mm/YYYY for the provided date
    * @param  dt
    * @return String
    */
    public String getFormattedDate(Date dt){
        String formattedDate = DateTime.newInstance(dt.year(),dt.month(),dt.day()).format('dd/MM/yyyy');
        return formattedDate;
    }
 /**
    * @description Safely writes a string field to JSON, defaulting null to empty string
    */
    private void writeStringFieldSafe(JSONGenerator gen, String fieldName, String value){
        gen.writeStringField(fieldName, value == null ? '' : value);
    }
}