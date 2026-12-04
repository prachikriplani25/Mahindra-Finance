/**
** @author        Yogesh Aidasani
** @date          08/09/2023
** @description   This is a controller class for FI Report LWC Component
** Modification Log:
** Test class : FIReportControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Yogesh           	18/10/2023      Initial Version
**
*/
public without Sharing class FIReportController {
    
    private static List<String> applicantTypes = new List<String>{GlobalConstants.APPLICANT};
    
    /**
    * @description
    * This method is used to send ApplicantWrapper with FI Report Information
    * @param recordId
    * @return List of Wrapper
    **/
        
    @Auraenabled
    public static List<ApplicantWrapper> getApplicantDetails(String recordId){
        //Add Other type of applicant
        applicantTypes.add(GlobalConstants.CO_APPLICANT);
        applicantTypes.add(GlobalConstants.GUARANTOR);
        
        // Address Id, address instance Map
        Map<Id, Address__c> addressMap;
        
        // Return Applicant wrapper List
        List<ApplicantWrapper> applicantWrapperList = new List<ApplicantWrapper>();
        
        if(recordId != null){
            // query all applicants based on applicant type
            Map<Id, Applicant__c> applicantMap = new Map<Id, Applicant__c>([SELECT Id, Applicant_Full_Name__c , Applicant_Type__c, Mobile_Number__c,Entity_Type__c,Entity_Name__c,POA_Type__c,
                                                        (SELECT Id, Applicant__c,Geocodes__c, Geocodes__Latitude__s,
                                                            Geocodes__Longitude__s,BE_Live_location_Geocodes__Longitude__s,
                                                            BE_Live_location_Geocodes__Latitude__s,BE_Live_location_Geocodes__c,
                                                            Distance_From_Actual_Address__c, Applicant__r.Applicant_Full_Name__c,
                                                            Applicant__r.Mobile_Number__c, Applicant__r.Applicant_Type__c,
                                                            Applicant__r.Entity_Type__c,Applicant__r.Representative_Mobile_Number__c,Applicant__r.Constitution__c,
                                                            Address__c, Reference_Name_1__c, Reference_Mobile_Number_1__c, 
                                                            Relationship_with_Customer_1__c, Reference_Name_2__c, 
                                                            Reference_Mobile_Number_2__c, Relationship_with_Customer_2__c, 
                                                            FI_Outcome__c, Name_of_Person_met_during_FI__c,FI_Submission_Date__c,
                                                            Relationship_of_person_met_during_FI__c,FI_Remarks__c,
                                                            Borrower_Residing_in_Given_Address__c, Residence_Stability_Years__c, Residence_Stability_Months__c,
                                                            Is_Residence_Setup_Present__c, Family_Members_Seen__c,Third_Party_Reference_Taken__c,
                                                            Third_Party_Reference_Name__c, Third_Party_Reference_Remarks__c, Is_Given_Address_PA_of_Borrower__c,
                                                            PA_Owner__c,PA_Current_Resident__c, People_Working_Seen__c,Stock_Seen__c,Office_Setup_Also_Seen__c,
                                                         	Business_Nameboard_Present__c,Employer_or_Business_Name__c,Is_Business_Setup_Present__c,
                                                         	Nature_of_Business_or_Employment__c,FI_Done_by_Name__c
                                                            FROM Query_Verifications__r ORDER BY FI_Submission_Date__c DESC),
                                                        (SELECT Id,Applicant__c,Description__c,Approving_Authority_Level__c,BE_Remarks__c 
                                                        FROM Deviations_Conditions__r 
                                                            WHERE Type_of_Deviation__c = 'CPV_GEO_TAG' and Loan__c =: recordId)
                                                    FROM Applicant__c 
                                                    WHERE Applicant_Type__c in: applicantTypes and Loan__c =: recordId WITH SYSTEM_MODE ORDER BY Applicant_Type__c]);
            //Check applicant and process the data
            if(!applicantMap.isEmpty()){
                List<String> addressIds = new List<String>();
                Map<String, List<Document_Checklist__c>> qvrIdDocChecklistMap = new Map<String, List<Document_Checklist__c>>();
                for(Applicant__c applicantRec : applicantMap.values()){
                    if(applicantRec.Query_Verifications__r != null ){
                        for(Query_Verification__c qvr : applicantRec.Query_Verifications__r){
                            qvrIdDocChecklistMap.put(qvr.Id, new List<Document_Checklist__c>());
                            addressIds.add(qvr.Address__c);
                        }
                    }
                    
                }
                if(!qvrIdDocChecklistMap.isEmpty()){
                    qvrIdDocChecklistMap = getDocumentChecklistMap(qvrIdDocChecklistMap);
                }
                if(!addressIds.isEmpty()){
                    addressMap = new Map<Id, Address__c>([Select Id,Address_Line_1__c, Address_Line_2__c, Address_Line_3__c, City__c, District__c, Taluk__c, State__c,Applicant__c, Address_Type__c, 
                                                        Residence_Type__c, No_of_Years_in_Current_Address__c, Ownership__c, 
                                                        Zip_Code_Value__c, toLabel(Related_City__r.District__r.State__c),
                                                        Related_Taluk__r.Name
                                                    from Address__c 
                                                    where Id in: addressIds AND Is_Active__c = true WITH SYSTEM_MODE]);
            
                }
                
                for(Applicant__c applicantRec : applicantMap.values()){
                    ApplicantWrapper applicantWrapper = new ApplicantWrapper(applicantRec, addressMap, qvrIdDocChecklistMap);
                    applicantWrapper.applicantType = applicantRec.Applicant_Type__c+ '-'+applicantRec.Applicant_Full_Name__c;
                    if(!applicantWrapper.fiReportList.isEmpty()){
                        applicantWrapperList.add(applicantWrapper);
                    }
                }
            }
        }
        return applicantWrapperList;
    }

    /**
    * @description To Get Document Checklist map
    * @param qvrIdDocChecklistMap
    * @return Map<String, List<Document_Checklist__c>>
    **/ 
    public static  Map<String, List<Document_Checklist__c>> getDocumentChecklistMap(Map<String, List<Document_Checklist__c>> qvrIdDocChecklistMap){
        List<Document_Checklist__c> docChecklist = [SELECT Id, Document_Name__c, Query_Verification__c FROM Document_Checklist__c WHERE Query_Verification__c in: qvrIdDocChecklistMap.keySet()  WITH SYSTEM_MODE];
        if(!docChecklist.isEmpty()){
            for(Document_Checklist__c doc : docChecklist){
                qvrIdDocChecklistMap.get(doc.Query_Verification__c).add(doc);
            }
        }
        return qvrIdDocChecklistMap;
    }

    /**
    * @description To verify the FI Report details exists or not for the given loan applicationId
    * @param recordId
    * @return List<String>
    **/ 
    @AuraEnabled(cacheable=true)
    public static List<String> verityFIReportDetailsExists(String recordId){
        applicantTypes.add( GlobalConstants.CO_APPLICANT);
        applicantTypes.add( GlobalConstants.GUARANTOR);
        List<String> resultlist = new List<String>();
        List<Applicant__c> applicantList = [Select Id, Applicant_Full_Name__c , Applicant_Type__c, Mobile_Number__c,
                                             Representative_Mobile_Number__c, Entity_Type__c,Constitution__c,
                                             (Select Id From Addresses__r WHERE Is_Active__c= true)  
                                             from Applicant__c 
                                             where Applicant_Type__c in: applicantTypes 
                                             and Loan__c =: recordId 
                                             WITH SYSTEM_MODE];
        Map<Id,Set<Id>> applicantAddressIdMap = new Map<Id,Set<Id>>();
        
        if(applicantList!=null && !applicantList.isEmpty()){

            for(Applicant__c applicant : applicantList){
                if(applicant.Addresses__r.size() != 0){
                    Set<Id> addressIds = new Set<Id>();
                    for(Address__c address : applicant.Addresses__r){
                        addressIds.add(address.Id);
                    }
                    applicantAddressIdMap.put(applicant.Id,addressIds);
                }
            }   
            List<Query_Verification__c> queryVerificationList = [Select Id, Applicant__c, Address__c
                                                                from Query_Verification__c 
                                                                        where Applicant__c in: applicantList 
                                                                        WITH SYSTEM_MODE];
            if(queryVerificationList!=null && !queryVerificationList.isEmpty()){

                for(Query_Verification__c queryVerfication :queryVerificationList){
                     if((queryVerfication.Address__c == null) || (queryVerfication.Address__c != null && !(applicantAddressIdMap.containsKey(queryVerfication.Applicant__c) 
                     && applicantAddressIdMap.get(queryVerfication.Applicant__c).contains(queryVerfication.Address__c)))
                     ){
                        resultlist.add(Label.FI_Report_Query_Verification_Details_Error_Msg);
                        break;       
                     }
                }   
            }else{
                resultlist.add(Label.FI_Report_Query_Verification_Details_Error_Msg);
            }
        }else{
            resultlist.add(Label.FI_Report_Applicant_Details_Error_Msg);
        }
        return resultlist;
    } 
    /**
    ** @description   This is a wrapper class for applicant
    ** @return ApplicantWrapper
    */
    public class ApplicantWrapper{
        /** @description Unnique Id 
        ** @return String
        */
        @AuraEnabled
        public  string id {get;set;}
        /**
        * @description Applicant name
        * @return String 
        */   
        @AuraEnabled
        public  string applicantName {get;set;}
        /**
        * @description type of applicant
        * @return String 
        */  
        @Auraenabled
        public String applicantType {get; set;}
        /**
        * @description List of query verification
        * @return List<FIReportWrapper>  
        */  
        @Auraenabled
        public List<FIReportWrapper> fiReportList {get; set;}
        /**
        * @description List of address
        * @return List<AddressWrapper>  
        */ 
        @Auraenabled
        public List<AddressWrapper> addressWrapperList {get; set;}

        /**  
        * @description Boolean flag to check an applicant is individual or non-individual
        * @return Boolean
        **/
        @Auraenabled
        public Boolean isEntityIndividual {get; set;}
        /**  
        * @description entity name for an applicant
        * @return String
        **/
        @Auraenabled
        public String entityName {get; set;} 
        /**  
        * @description @description address proof type for an applicant
        * @return String
        **/
        @Auraenabled
        public String addressProofType {get; set;} 
        /**
        * @description Constructor to set the properties
        * @param applicantRec
        * @param addressMap
        * @param qvrIdDocChecklistMap
        **/ 
        public ApplicantWrapper(Applicant__c applicantRec, Map<Id, Address__c> addressMap,  Map<String, List<Document_Checklist__c>> qvrIdDocChecklistMap){
            applicantType = applicantRec.Applicant_Type__c+ '-'+applicantRec.Applicant_Full_Name__c;
            isEntityIndividual = applicantRec.Entity_Type__c =='Individual' ? true : false;
            addressProofType = applicantRec.POA_Type__c;
            entityName = applicantRec.Entity_Name__c;
            addressWrapperList = new List<AddressWrapper>();
            fiReportList = new List<FIReportWrapper>();
            if(applicantRec.Query_Verifications__r != null ){
                for(Query_Verification__c qvr : applicantRec.Query_Verifications__r){
                    if(addressMap.ContainsKey(qvr.Address__c)){
                        FIReportWrapper fiWrapper = new FIReportWrapper(qvr);
                        applicantName = fiWrapper.applicantName + '('+fiWrapper.entityName+')';
                        //Set address 
                        if(addressMap!=null && !addressMap.isEmpty() && qvr.Address__c!=null){
                            Address__c adr = addressMap.get(qvr.Address__c);
                            fiWrapper.AddressWrapper =  new AddressWrapper(adr);
                            fiWrapper.addressType = adr.Address_Type__c;
                            addressWrapperList.add(fiWrapper.AddressWrapper);
                        }
                        //Set Document Checklist 
                        if(!qvrIdDocChecklistMap.get(qvr.Id).isEmpty()){
                            fiWrapper.documentList = new List<Document_CheckList__c>();
                            fiWrapper.documentList.addAll(qvrIdDocChecklistMap.get(qvr.Id));
                        }
                        // Set Deviation
                        if(!applicantRec.Deviations_Conditions__r.isEmpty()){
                            fiWrapper.deviationList = new List<Deviations_Conditions__c>();
                            fiWrapper.deviationList.addAll(applicantRec.Deviations_Conditions__r);
                        }  
                        fiReportList.add(fiWrapper);
                    }
                }
            }
        }
    }

    /**
    ** @description   This is a wrapper class for fi report
    ** @return FIReportWrapper
    */
    public class FIReportWrapper{
        /**
        * @description Unique id to define section
        * @return String
        */ 
        @Auraenabled
        public String sectionId1 {get; set;} 
        /**
        *  @description Geocode location of be
        * @return String
        */ 
        @Auraenabled
        public String beGeocodes {get; set;} 
        /**
        * @description Gecode location
        * @return String
        */ 
        @Auraenabled
        public String geocodes  {get; set;}
         /**
        * @description Distance from location
        * @return Decimal
        */ 
        @Auraenabled
        public Decimal distanceFromLocation  {get; set;}
         /**
        * @description Name of query verification
        * @return String
        */ 
        @Auraenabled
        public String entityName {get; set;} 
         /**
        * @description Type of address
        * @return String
        */ 
        @Auraenabled
        public String addressType {get; set;} 
         /**
        * @description Applicant mobile number 
        * @return String
        */ 
        @Auraenabled
        public String mobileNumber {get; set;} 
         /**
        * @description  Applicant name
        * @return String
        */ 
        @Auraenabled
        public String applicantName {get; set;}
        /**
        * @description  Reference wrapper list
        * @return List<ReferenceWrapper>
        */ 
        @Auraenabled
        public List<ReferenceWrapper> referenceWrapperList {get; set;} 
        /**
        * @description Address related to query verification
        * @return AddressWrapper
        */ 
        @Auraenabled
        public AddressWrapper addressWrapper {get; set;}
        /**
        * @description Related document list
        * @return List<Document_CheckList__c>
        */ 
        @Auraenabled
        public List<Document_CheckList__c> documentList {get; set;}
        /**
        * @description Deviation list 
        * @return List<Deviations_Conditions__c>
        */ 
        @Auraenabled
        public List<Deviations_Conditions__c> deviationList {get; set;} 
        /**
        * @description outcome of query verification
        * @return String
        */ 
        @Auraenabled
        public String fiOutcome {get; set;}
        /**
        * @description remarks given by BE
        * @return String
        */ 
        @Auraenabled
        public String fiRemarks {get; set;} 
        /**
        * @description Name of the per who met during fi
        * @return String
        */ 
        @Auraenabled 
        public String nameofPersonMetDuringFI {get; set;}
        /**
        * @description FI submission date
        * @return String
        */ 
        @Auraenabled
        public DateTime submissionDate {get; set;}
        /**
        * @description Relation of person with applicant
        * @return String
        */ 
        @Auraenabled
        public String relationOfPersonMetDuringFI {get; set;} //  @description Relation of person with applicant
        
        @AuraEnabled public String borrowerResidingAtAddress {get; set;}
        @AuraEnabled public Decimal residenceStabilityYears {get; set;}
        @AuraEnabled public Decimal residenceStabilityMonths {get; set;}
        @AuraEnabled public String isResidenceSetupPresent {get; set;}
        @AuraEnabled public String familyMembersSeen {get; set;}
        @AuraEnabled public String thirdPartyReferenceTaken {get; set;}
        @AuraEnabled public String thirdPartyReferenceName {get; set;}
        @AuraEnabled public String thirdPartyReferenceRemarks {get; set;}
        @AuraEnabled public String isGivenAddressPA {get; set;}
        @AuraEnabled public String paOwner {get; set;}
        @AuraEnabled public String paCurrentResident {get; set;}
        @AuraEnabled public String employerOrBusinessName {get; set;}
        @AuraEnabled public String isBorrowerEmployedAtAddress {get; set;}
        @AuraEnabled public String natureOfBusiness {get; set;}
        @AuraEnabled public String bizStability {get; set;}
        @AuraEnabled public String isBizSetupPresent {get; set;}
        @AuraEnabled public String peopleWorkingSeen {get; set;}
        @AuraEnabled public String stockSeen {get; set;}
        @AuraEnabled public String nameBoardPresent {get; set;}
        @AuraEnabled public String officeSetupAlsoSeen {get; set;}
        @AuraEnabled public String natureOfBizEmployment {get; set;}
        @AuraEnabled public String FIDonebyName {get; set;}
        /**
        * @description Constructor to set the fi report properties
        * @param qvr
        **/ 
        public FIReportWrapper(Query_Verification__c qvr){
            referenceWrapperList = new List<ReferenceWrapper>();  
            sectionId1 = qvr.Id;
            entityName = qvr.Applicant__r.Applicant_Type__c+ '-'+qvr.Applicant__r.Applicant_Full_Name__c;
            applicantName = qvr.Applicant__r.Applicant_Full_Name__c;
            if(qvr.Applicant__r.Entity_Type__c == NULL || qvr.Applicant__r.Entity_Type__c == 'Individual' || 
               (qvr.Applicant__r.Entity_Type__c == 'Non-Individual' && qvr.Applicant__r.Constitution__c == 'PROPFERM')){
                mobileNumber = qvr.Applicant__r.Mobile_Number__c;
            } else {
                mobileNumber = qvr.Applicant__r.Representative_Mobile_Number__c;
            }
            fiOutcome = qvr.FI_Outcome__c;
            fiRemarks = qvr.FI_Remarks__c;
            distanceFromLocation = qvr.Distance_From_Actual_Address__c;
            geocodes = qvr.Geocodes__c != null ? qvr.Geocodes__Latitude__s +','+ qvr.Geocodes__Longitude__s: '';
            beGeocodes = qvr.BE_Live_location_Geocodes__c != null ? qvr.BE_Live_location_Geocodes__Latitude__s +','+ qvr.BE_Live_location_Geocodes__Longitude__s : 'Location Capture Failed';
            nameofPersonMetDuringFI = qvr.Name_of_Person_met_during_FI__c;
            submissionDate = qvr.FI_Submission_Date__c;
            relationOfPersonMetDuringFI = qvr.Relationship_of_person_met_during_FI__c;
			FIDonebyName=qvr.FI_Done_by_Name__c;
            borrowerResidingAtAddress = qvr.Borrower_Residing_in_Given_Address__c;
            residenceStabilityYears = qvr.Residence_Stability_Years__c;
            residenceStabilityMonths = qvr.Residence_Stability_Months__c;
            isResidenceSetupPresent = qvr.Is_Residence_Setup_Present__c;
            familyMembersSeen = qvr.Family_Members_Seen__c;
            thirdPartyReferenceTaken = qvr.Third_Party_Reference_Taken__c;
            thirdPartyReferenceName = qvr.Third_Party_Reference_Name__c;
            thirdPartyReferenceRemarks = qvr.Third_Party_Reference_Remarks__c;
            isGivenAddressPA = qvr.Is_Given_Address_PA_of_Borrower__c;
            paOwner = qvr.PA_Owner__c;
            paCurrentResident = qvr.PA_Current_Resident__c;
            employerOrBusinessName = qvr.Employer_or_Business_Name__c;
            isBizSetupPresent = qvr.Is_Business_Setup_Present__c;
            peopleWorkingSeen = qvr.People_Working_Seen__c;
            stockSeen = qvr.Stock_Seen__c;
            nameBoardPresent = qvr.Business_Nameboard_Present__c;
            officeSetupAlsoSeen = qvr.Office_Setup_Also_Seen__c;
            natureOfBizEmployment = qvr.Nature_of_Business_or_Employment__c;
            
            // Set Reference 
            ReferenceWrapper refWrapper1 = new ReferenceWrapper();
            refWrapper1.id = qvr.Reference_Name_1__c;
            refWrapper1.referenceName = qvr.Reference_Name_1__c;
            refWrapper1.referenceLabel = GlobalConstants.REFERENCE+' '+'1';
            refWrapper1.referenceMobileNumber = qvr.Reference_Mobile_Number_1__c;
            refWrapper1.relationship = qvr.Relationship_with_Customer_1__c;
            referenceWrapperList.add(refWrapper1);
            ReferenceWrapper refWrapper2 = new ReferenceWrapper();
            refWrapper2.id = qvr.Reference_Name_2__c;
            refWrapper2.referenceName = qvr.Reference_Name_2__c;
            refWrapper2.referenceLabel = GlobalConstants.REFERENCE+' '+'2';
            refWrapper2.referenceMobileNumber = qvr.Reference_Mobile_Number_2__c;
            refWrapper2.relationship = qvr.Relationship_with_Customer_2__c;
            referenceWrapperList.add(refWrapper2);                              
        }
    }
    /**
    ** @description   This is a wrapper class for address
    */
    public class AddressWrapper{
        /**
        * @description Unique Id
        * @return String
        */ 
        @AuraEnabled
        public  string id {get;set;}
        /**
        * @description Address line 1
        * @return String
        */ 
        @Auraenabled
        public String addressLine1 {get; set;}
        /**
        * @description Address line 2
        * @return String
        */ 
        @Auraenabled
        public String addressLine2 {get; set;} 
        /**
        * @description Address line 3
        * @return String
        */ 
        @Auraenabled
        public String addressLine3 {get; set;}
        /**
        * @description City of applicant
        * @return String
        */ 
        @Auraenabled
        public String city {get; set;}
        /**
        * @description State of applicant
        * @return String
        */ 
        @Auraenabled 
        public String state {get; set;}
        /**
        * @description Pincode of applicant
        * @return String
        */ 
        @Auraenabled
        public String pincode {get; set;}
        /**
        * @description District of applicant
        * @return String
        */ 
        @Auraenabled
        public String district {get; set;} 
        /**
        * @description Taluk of applicant
        * @return String
        */ 
        @Auraenabled
        public String taluk {get; set;}
        /**
        * @description Residence type of applicant
        * @return String
        */ 
        @Auraenabled
        public String residenceType {get; set;}
        /**
        * @description residance stability of applicant
        * @return String
        */ 
        @Auraenabled
        public String residenceStability {get; set;}
        /**
        * @description ownership of applicant
        * @return String
        */ 
        @Auraenabled
        public string residenceOwnership {get; set;}

        /**
        * @description Constructor to set the address properties
        * @param adr
        **/ 
        public AddressWrapper(Address__c adr){
            id = adr.Id;
            addressLine1 = adr.Address_Line_1__c;
            addressLine2 = adr.Address_Line_2__c;
            addressLine3 = adr.Address_Line_3__c;
            city = adr.City__c;
            state = adr.Related_City__r.District__r.State__c;
            pincode = adr.Zip_Code_Value__c;
            district = adr.District__c;
            taluk = adr.Related_Taluk__r.Name;
            residenceType = adr.Address_Type__c;
            residenceStability = adr.No_of_Years_in_Current_Address__c != null ? String.valueof(adr.No_of_Years_in_Current_Address__c) : GlobalConstants.NOT_AVAILABLE;
            residenceOwnership = adr.Ownership__c; 
        }

    }
    /**
    ** @description   This is a wrapper class for Reference
    */
    public class ReferenceWrapper{
        /**
        * @description unique id 
        * @return String
        */ 
        @AuraEnabled
        public  string id {get;set;} 
        /**
        * @description reference label
        * @return String
        */ 
        @Auraenabled
        public String referenceLabel {get; set;}
        /**
        * @description reference name 
        * @return String
        */ 
        @Auraenabled
        public String referenceName {get; set;}
        /**
        * @description mobile number of reference 
        * @return String
        */ 
        @Auraenabled
        public String referenceMobileNumber {get; set;}
        /**
        * @description relationshipo with applicant
        * @return String
        */ 
        @Auraenabled
        public String relationship {get; set;} //  @description relationshipo with applicant
    } 
}