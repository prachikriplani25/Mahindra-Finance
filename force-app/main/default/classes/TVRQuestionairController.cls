/**
** @author        Abdul
** @date          19/09/2023
** @description   Configurable TVRQuestionairController
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Yogesh Aidasani          19/09/2023     UDBTEY-2781      Initial Version
*/
public with sharing class TVRQuestionairController {
	
  	private static Map<String, String> multiSectionObjNameMap = new Map<String, String>{
                                                                GlobalConstants.CO_APPLICANT => 'Applicant__c',
                                                                GlobalConstants.GUARANTOR => 'Applicant__c'};
                
    private Static String referenceApplicantType = 'Reference'; 

    /**
    * @description
    * This method is used to get details for Call History button
    * @param recordId
    * @return Map<String, String>
    **/
    @AuraEnabled
    public static Map<String, String> getCallHistoryDetails(Id recordId){
        Map<String, String> result = new Map<String, String>();
        
        App_Constants__mdt tvrCallHistoryUrl = App_Constants__mdt.getInstance('Dialer_Form_Call_History_Url');
        App_Constants__mdt tvrModuleCode = App_Constants__mdt.getInstance('Dialer_Form_Module_Code');
        // Current User SAP Code
        User u = [SELECT Id,SAP_ID__c FROM User WHERE Id = :UserInfo.getUserId()];
        result.put('SAPCode', u.SAP_ID__c);
        
        // Opportunity Details
        Opportunity opp = [SELECT Application_Id__c, Branch__r.Branch_Code__c FROM Opportunity WHERE Id = :recordId];
        result.put('ApplicationNo', opp.Application_Id__c);
        result.put('BranchCode', opp.Branch__r.Branch_Code__c);
        
        result.put('CallHistoryUrl', tvrCallHistoryUrl.Value__c);
        result.put('ModuleCode', tvrModuleCode.Value__c);
        return result;
    }
    
    /**
    * @description
    * This method is used to send existing TvrData or generating the configurable component
    * @param recordId
    * @return List of Wrapper
    **/
    @AuraEnabled(cacheable=false)
    public Static List<SectionWrapper> getTVRData(Id recordId){ 
        
        List<SectionWrapper> sectionWrapperList = new List<SectionWrapper>();
        Opportunity loanApp = [Select TVR_Data__c, Margin_Collectible__c   from Opportunity where Id =: recordId WITH USER_MODE ];
        if(loanApp!=null && String.isNotBlank(loanApp.TVR_Data__c)){
            sectionWrapperList = (List<SectionWrapper>) JSON.deserialize(loanApp.TVR_Data__c, List<SectionWrapper>.class);
        }else{
            
            List<TVR_Screen__mdt> tvrMetaDataList = [Select  Object_API_Name__c, Field_API_Name__c,Parent_API_Name__c, 
                                                     Section_Name__c, Order__c, Field_Label__c, Constitution__c,Entity_Type__c 
                                                     from TVR_Screen__mdt 
                                                     where is_Active__c = true 
                                                     with SYSTEM_MODE
                                                     order by Order__c];
            
            Map<String,Set<String>> objAPINameToFieldList = new Map<String, Set<String>>();
            Map<String,List<TVR_Screen__mdt>> sectionToMetadataList = new Map<String, List<TVR_Screen__mdt>>();
            
            Map<String,List<sObject>> objNameToSobjectMap = new Map<String,List<sObject>>();
            Map<String,Set<String>> sectionToFieldList = new Map<String,Set<String>>();
            Map<String,String> objNameToParentAPINameMap = new Map<String,String>();
            // Create map of section name and list of metadata 
            if(!tvrMetaDataList.isEmpty()){
                For(TVR_Screen__mdt tvr : tvrMetaDataList){
                    Set<String> fieldsForObject = new Set<String>();
                    Set<String> fieldsForSection = new Set<String>();
                    list<TVR_Screen__mdt> metadataList = new List<TVR_Screen__mdt>();
                    
                    if(tvr.Field_API_Name__c != GlobalConstants.PERMANENT_ADDRESS && tvr.Field_API_Name__c != 'Registered_Office'){
                        objNameToParentAPINameMap.put(tvr.Object_API_Name__c,tvr.Parent_API_Name__c);
                        
                        
                        if(objAPINameToFieldList.containsKey(tvr.Object_API_Name__c)){
                            fieldsForObject = objAPINameToFieldList.get(tvr.Object_API_Name__c);
                        }
                        fieldsForObject.add(tvr.Field_API_Name__c);
                        
                        objAPINameToFieldList.put(tvr.Object_API_Name__c,fieldsForObject);
                    }
                    if(sectionToMetadataList.containsKey(tvr.Section_Name__c)){
                        metadataList = sectionToMetadataList.get(tvr.Section_Name__c);
                    }
                    else{
                        sectionToMetadataList.put(tvr.Section_Name__c,metadataList);
                    }
                    metadataList.add(tvr);
                    
                    if(sectionToFieldList.containsKey(tvr.Section_Name__c)){
                        fieldsForSection = sectionToFieldList.get(tvr.Section_Name__c);
                    }
                    fieldsForSection.add(tvr.Field_API_Name__c);
                    sectionToFieldList.put(tvr.Section_Name__c,fieldsForSection);
                }
                if(objAPINameToFieldList!=null && !objAPINameToFieldList.isEmpty()){
                    For(String objName : objAPINameToFieldList.KeySet()){
                        String queryTemplate = 'SELECT {0} FROM {1} Where {2}';
                        List<String> parameters = new List<String>();
                        
                        String fields = '';
                        
                        
                        // Ensure mandatory fields for filtering are queried for Applicant
                        if(objName == GlobalConstants.APPLICANT_OBJECT){
                             Set<String> fieldsSet = objAPINameToFieldList.get(objName);

                            fieldsSet.add('Constitution__c');
                             fieldsSet.add('Entity_Type__c');
                            fieldsSet.add('First_Name__c');
                            fieldsSet.add('Last_Name__c');
                            fieldsSet.remove('SoleProp_Name');
                        }
                        
                        // Ensure Assets_to_be_Disbursed__c is queried for Opportunity
                        system.debug('--objName-- '+objName);
                        if(objName == 'Opportunity'){
                             Set<String> fieldsSet = objAPINameToFieldList.get(objName);
                             system.debug('--objName-- '+fieldsSet);
                             if(fieldsSet != null) {
                                 fieldsSet.add('Assets_to_be_Disbursed__c');
                             }
                        }

                        For(String field : objAPINameToFieldList.get(objName)){
                            fields+= field + ', ';
                        }
                        if(objName == GlobalConstants.APPLICANT_OBJECT){
                             fields+= GlobalConstants.APPLICANT_TYPE + ', ' + GlobalConstants.APPLICANT_Id+', ' + GlobalConstants.APPLICANT_ID_C + ', (Select Id , Address_Line_1__c, Address_Line_2__c, Address_Line_3__c, City__c, State__c,Address_Type__c from Addresses__r where Address_Type__c IN (\'Permanent\',\'Registered Office Address\') )' ;  
                        }
                        
                        else{
                            fields = fields.substring(0, fields.lastIndexof(','));
                        }
                        parameters.add(fields);
                        parameters.add(objName);
                        
                        String whereClause =  objNameToParentAPINameMap.get(objName) + '  =: recordId';
                        if(objName == GlobalConstants.APPLICANT_OBJECT){
                            whereClause += ' and Applicant_Type__c != :referenceApplicantType order by Applicant_Type__c asc'  ;  
                        }
                        parameters.add(whereClause);
                        List<sObject> sObjList = Database.Query(String.format(queryTemplate, parameters), AccessLevel.SYSTEM_MODE);
                        objNameToSobjectMap.put(objName,sObjList);                    
                    }
                    system.debug('--objNameToSobjectMap-- '+objNameToSobjectMap);
                }
                
                SectionWrapper ihmsectionWrapper;
                List<DetailWrapper> ihmdetailWrapperList = new List<DetailWrapper>();
                List<IHMWrapper> ihmWrapperList = new List<IHMWrapper>();
                IHMWrapper ihmWrapper;
                DetailWrapper ihmdetailWrapper;
                String address = '';
                Boolean addressAdded = false;
                List<Loan_Charge__c> loanChargeList = [Select Name, Charge_Amount__c 
                                                       from Loan_Charge__c 
                                                       where Loan__c =: recordId AND Is_Active__c = true AND Is_Primary__c = true WITH USER_MODE];
                /*List<Add_On_Product__c> addOnProductList = [Select Name, Premium__c  
                                                            from Add_On_Product__c 
                                                            where Add_On_Product_Type__c =: GlobalConstants.INSURANCE and 
                                                            Loan__c =: recordId AND Is_Active__c =false WITH USER_MODE];
                *///Commenting above soql as 4th point in UDBTEY-9192
                for(String sectionName : sectionToMetadataList.KeySet()){
                    sectionWrapperList.addall(createSectionWrapper(sectionName, sectionToMetadataList.get(sectionName), objNameToSobjectMap));
                }
                
                if(loanChargeList!=null && !loanChargeList.isEmpty()){
                    
                        ihmdetailWrapper = new DetailWrapper();
                        ihmdetailWrapper.Label = System.Label.IHM_Breakup;
                        ihmdetailWrapper.tvrVerified = '';
                    
                    For(Loan_Charge__c lc : loanChargeList){
                        
                        if(lc.name.tolowercase().contains('margin')){
                            if(loanApp.Margin_Collectible__c == 'Yes'){
                                ihmWrapper = new IHMWrapper();
                                ihmWrapper.Name = lc.Name;
                                ihmWrapper.Amount = lc.Charge_Amount__c;
                                ihmWrapperList.add(ihmWrapper);
                            }
                        }
                        else{
                            ihmWrapper = new IHMWrapper();
                            ihmWrapper.Name = lc.Name;
                            ihmWrapper.Amount = lc.Charge_Amount__c;
                            ihmWrapperList.add(ihmWrapper);
                        }
                        
                    }
                }
                 
               /* if(addOnProductList!=null && !addOnProductList.isEmpty()){
                    For(Add_On_Product__c ap : addOnProductList){
                        ihmWrapper = new IHMWrapper();
                        ihmWrapper.Name = ap.Name;
                        ihmWrapper.Amount = String.Valueof(ap.Premium__c);
                        ihmWrapperList.add(ihmWrapper);
                    }
                } *///Commenting above code as 4th point in UDBTEY-9192
                
                
                
                if(ihmdetailWrapper!=null){
                    ihmdetailWrapper.ihmList = ihmWrapperList;
                    for(SectionWrapper sw : sectionWrapperList)
                    {
                        if(sw.sectionName == GlobalConstants.ASSETLOANDETAILS){
                            sw.detailWrapperList.add(ihmdetailWrapper);
                        }
                    }
                }				                
            } 
        }
        return sectionWrapperList;
    }
    
    /**
    * @description
    * This method is used to create instance of DetailWrapper Class
    * @param sObj
    * @param metadata
    * @return instance of Wrapper
    **/
    private static DetailWrapper createDetailWrapper(Sobject sObj, TVR_Screen__mdt metadata){
        DetailWrapper detailWrapper = new DetailWrapper();
        detailWrapper.APIName = metaData.Field_API_Name__c;
        Schema.SObjectField  sobjField = getFieldDescribe(metaData.Object_API_Name__c,metaData.Field_API_Name__c);
        if(sobjField != null){
            Schema.DescribeFieldResult fieldDescribe = sobjField.getDescribe();
            if(fieldDescribe.getType() == Schema.DisplayType.DATE){
                if(sObj.get(metaData.Field_API_Name__c)!=null){
                    Date tempDate = Date.valueOf(sObj.get(metaData.Field_API_Name__c));
                    Date dt = Date.newInstance(tempDate.year(),tempDate.month(),tempDate.day());
                    detailWrapper.Value = dt.format();
                    
                }else{
                    detailWrapper.Value = ''; 
                }
            }
            else{
                detailWrapper.Value = String.valueOf(sObj.get(metaData.Field_API_Name__c)); 
                
            }
            detailWrapper.Label = fieldDescribe.getLabel();
        }
        if(metaData.Object_API_Name__c == 'Applicant__c' && metaData.Field_API_Name__c == 'SoleProp_Name'){
            Object firstName = sObj.get('First_Name__c');
            Object lastName = sObj.get('Last_Name__c');
            detailWrapper.Value = (firstName != null ? String.valueOf(firstName):'')+' '+(lastName != null ? String.valueOf(lastName):''); 
        }
        if(String.IsNotBlank(metadata.Field_Label__c)){
            detailWrapper.Label = metadata.Field_Label__c;
        }
        detailWrapper.tvrVerified = '';
        return detailWrapper;
    }
    
             
    /**
    * @description
    * This method is used to create instance of SectionWrapper Class
    * @param sectionName
    * @param settingPerSection
    * @param objectResultMap
    * @return List of Wrapper
    **/
    private static List<SectionWrapper> createSectionWrapper(String sectionName, List<TVR_Screen__mdt> settingPerSection, Map<String, List<Sobject>> objectResultMap){
        List<SectionWrapper> sectionResult = new List<SectionWrapper>();
        List<Sobject> sobjResultList = new List<Sobject>();
        List<SObject> sobjList = new List<Sobject>();
        if(multiSectionObjNameMap.containsKey(sectionName)){   
            for(Sobject multiSecObj: objectResultMap.get(multiSectionObjNameMap.get(sectionName))){
                if(sectionName == String.ValueOf(multiSecObj.get(GlobalConstants.APPLICANT_TYPE))){
                    sobjList.add(multiSecObj);
                }
            }
            integer counter = 0;
            for(Sobject sobj: sobjList){
                counter+=1;
                List<DetailWrapper> result = new List<DetailWrapper>();
                for(TVR_Screen__mdt metaData : settingPerSection){
                    system.debug('metadata.Field_API_Name__c'+metadata.Field_API_Name__c);
                    system.debug('isMetadataApplicable'+isMetadataApplicable(sobj, metaData));
                    if(!isMetadataApplicable(sobj, metaData)) {
                        continue; 
                    }
                    if(metadata.Field_API_Name__c == GlobalConstants.PERMANENT_ADDRESS || metadata.Field_API_Name__c == 'Registered_Office'){
                        List<Address__c> addressList = (List<Address__c>)sobj.getSobjects('Addresses__r');
                        if(addressList != null && addressList.size() > 0){
                            String targetAddressType = (metadata.Field_API_Name__c == 'Registered_Office') ? GlobalConstants.REGISTERED_OFFICE_ADDRESS_TYPE : 'Permanent';
                            for(Address__c addr : addressList){
                                if(addr.Address_Type__c == targetAddressType){
                                    DetailWrapper detailWrapper = new DetailWrapper();
                                    detailWrapper.Value =  addr.Address_Line_1__c + ', '+ addr.Address_Line_2__c + ', ' + addr.Address_Line_3__c + ', ' + addr.City__c + ', ' + addr.State__c ;
                                    detailWrapper.Label = metadata.Field_Label__c;
                                    detailWrapper.tvrVerified = '';
                                    result.add(detailWrapper);
                                    break;
                                }
                            }
                        }
                    }
                    else{                     
                        result.add(createDetailWrapper(sobj, metaData)); 
                    }
                }
                SectionWrapper sectionWrapper = new SectionWrapper();
                sectionWrapper.sectionName = sectionName+' '+counter;
                sectionWrapper.detailWrapperList = result;
                sectionWrapper.applicantId = String.valueOf(sobj.get('Applicant_Id__c'));
                sectionResult.add(sectionWrapper);
            }
        }
        else{
            List<DetailWrapper> result = new List<DetailWrapper>();
            for(TVR_Screen__mdt metaData : settingPerSection){
                
                sobjResultList = objectResultMap.get(metaData.Object_API_Name__c);
                if(sobjResultList != null && sobjResultList.size() > 0){
                     system.debug('metadata.Field_API_Name__c'+metadata.Field_API_Name__c);
                    system.debug('isMetadataApplicable'+isMetadataApplicable(sobjResultList[0], metaData));
                    system.debug('sobjResultList.sobjResultList'+sobjResultList[0]);
                    if(!isMetadataApplicable(sobjResultList[0], metaData)) {
                        continue; 
                    }
                    
                    // Filter Asset & Loan Details based on Assets_to_be_Disbursed__c
                    if(sectionName == GlobalConstants.ASSETLOANDETAILS && 
                       (metadata.Field_API_Name__c == 'Cumulative_Total_Finance_Cost__c' || 
                        metadata.Field_API_Name__c == 'Cumulative_IHM_Amount__c' || 
                        metadata.Field_API_Name__c == 'Assets_to_be_Disbursed__c')) {
                        
                        // DEBUGGING
                        System.debug('DEBUG: Checking Asset Filter for Field: ' + metadata.Field_API_Name__c);
                        
                        try {
                            Decimal assetsToBeDisbursed = 0;
                            List<SObject> oppList = objectResultMap.get('Opportunity');
                            if(oppList != null && !oppList.isEmpty()) {
                                assetsToBeDisbursed = (Decimal)oppList[0].get('Assets_to_be_Disbursed__c');
                            }
                            System.debug('DEBUG: Assets_to_be_Disbursed__c Value from Opportunity: ' + assetsToBeDisbursed);
                            
                            if(assetsToBeDisbursed == null || assetsToBeDisbursed <= 1) {
                                System.debug('DEBUG: Hiding field because value <= 1 or null');
                                continue;
                            }
                        } catch(Exception e) {
                             System.debug('DEBUG: Error retrieving Assets_to_be_Disbursed__c: ' + e.getMessage());
                        }
                    }

                    if(metadata.Field_API_Name__c != 'PERMANENT_ADDRESS' && metadata.Field_API_Name__c != 'Registered_Office'){
                        result.add(createDetailWrapper(sobjResultList[0], metaData));
                    }
                    
                    else{
                        
                        List<Address__c> addressList = (List<Address__c>)sobjResultList[0].getSobjects('Addresses__r');
                        if(addressList != null && addressList.size() > 0){
                           String targetAddressType = (metadata.Field_API_Name__c == 'Registered_Office') ? GlobalConstants.REGISTERED_OFFICE_ADDRESS_TYPE : 'Permanent';
                           for(Address__c addr : addressList){
                                if(addr.Address_Type__c == targetAddressType){
                                    DetailWrapper detailWrapper = new DetailWrapper();
                                    detailWrapper.Value =  addr.Address_Line_1__c + ', '+ addr.Address_Line_2__c + ', ' + addr.Address_Line_3__c + ', ' + addr.City__c + ', ' + addr.State__c ;
                                    detailWrapper.Label = metadata.Field_Label__c;
                                    detailWrapper.tvrVerified = '';
                                    result.add(detailWrapper);
                                    break;
                                }
                            }
                        }     
                    }
                }
            }
            SectionWrapper sectionWrapper = new SectionWrapper();
            sectionWrapper.sectionName = sectionName;
            if(sectionName==GlobalConstants.APPLICANT){
                sectionWrapper.applicantId = String.Valueof(sobjResultList[0].get('Applicant_Id__c'));
            }
            sectionWrapper.detailWrapperList = result;
            sectionResult.add(sectionWrapper);
        }
        return sectionResult;        
    }

    /**
    * @description
    * This method is used to check if metadata is applicable for the record
    * @param sObj
    * @param metadata
    * @return Boolean
    **/
    private static Boolean isMetadataApplicable(SObject sObj, TVR_Screen__mdt metadata) {
        if (metadata.Object_API_Name__c == GlobalConstants.APPLICANT_OBJECT) {
            
            String appConstitution = (String)sObj.get('Constitution__c');

            // Exception for Sole Proprietorship:
            // 1. Permanent Address should always be applicable (effectively treated as Individual for address purposes)
            // 2. Registered Office should NEVER be applicable
            if (appConstitution == GlobalConstants.SOLE_PROPRIETOR) {
                if (metadata.Field_API_Name__c == 'Registered_Office') {
                    return false;
                }

            }

            // Allow comma separated values in metadata for Constitution
            if (String.isNotBlank(metadata.Constitution__c)) {
                List<String> constitutionList = new List<String>();
                for(String s : metadata.Constitution__c.split(',')) {
                    constitutionList.add(s.trim()); 
                }
                
                system.debug('appConstitution'+appConstitution);
                if (!constitutionList.contains(appConstitution)) {
                    return false; 
                }
            }
            
            // Entity Type Logic (Exact Match)
            if (String.isNotBlank(metadata.Entity_Type__c)) {
                String appEntityType = (String)sObj.get('Entity_Type__c');
                if (appEntityType != metadata.Entity_Type__c) {
                    return false;
                }
            }
        }
        return true;
    }
    
    /**
    * @description
    * This method is used to get Applicants related to loan Application
    * @param recordId
    * @return List of Wrapper
    **/
    @Auraenabled(cacheable=true)
    public Static List<ApplicantWrapper> getApplicantData(Id recordId){
        if(recordId!=null){
            List<ApplicantWrapper> applicantWrapperList = new List<ApplicantWrapper>();
            ApplicantWrapper applicantWrapper;
            List<Applicant__c> applicantList = [Select Applicant_Id__c,Applicant_Type__c,Entity_Type__c,Entity_Name__c,Representative_Mobile_Number__c, Mobile_Number__c,Applicant_Full_Name__c,Loan__r.Application_Id__c, Constitution__c 
                                                from Applicant__c 
                                                where Loan__c =: recordId and 
                                                Applicant_Type__c != :referenceApplicantType 
                                                with System_mode order by Applicant_Type__c ];
            if(applicantList!=null && !applicantList.isEmpty()){
                for(Applicant__c applicant : applicantList){
                    applicantWrapper = new ApplicantWrapper();
                    applicantWrapper.applicantFullName = applicant.Applicant_Full_Name__c;
                    if((applicant.Entity_Type__c == GlobalConstants.ENTITY_TYPE_INDIVIDUAL || (applicant.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && applicant.Constitution__c == GlobalConstants.SOLE_PROPRIETOR))){
                        applicantWrapper.mobileNumber = applicant.Mobile_Number__c;
                    }else{
                        applicantWrapper.mobileNumber = applicant.Representative_Mobile_Number__c;
                    }
                    applicantWrapper.applicantType = applicant.Applicant_Type__c;
                    applicantWrapper.applicationId = applicant.Loan__r.Application_Id__c;
                    applicantWrapper.constitution = applicant.Constitution__c;
                    applicantWrapper.entityType = applicant.Entity_Type__c;
                    applicantWrapperList.add(applicantWrapper);
                }
            }
            return applicantWrapperList;
        }else{
            return null;
        }
    }
    
    private static Map<String, Map<String,Schema.SObjectField>> fieldDescribeMap = new Map<String, Map<String,Schema.SObjectField>> ();

    /**
    * @description
    * This method is used to get the field label using object API name and field API name
    * @param objectAPIName
    * @param fiedlAPIName
    * @return String
    **/
    private static Schema.SObjectField getFieldDescribe(String objectAPIName, String fieldAPIName){
        Map<String,Schema.SObjectField> mfields;
        if(!fieldDescribeMap.containsKey(objectAPIName)){
            Schema.SObjectType objectType =((SObject)Type.forName(objectAPIName).newInstance()).getSObjectType();
            
            mfields = objectType.getDescribe().fields.getMap();
            fieldDescribeMap.put(objectAPIName, mfields);
        }
        else{
            mfields = fieldDescribeMap.get(objectAPIName);
        }
        return mfields.get(fieldAPIName);
    }
    
    /**
    * @description
    * This method is used to save tvr data for the loan Application
    * @param recordId
    * @param tvrData
    * @param tvrStatus
    * @param tvrHoldReason
    * @param sendBackRemarks
    * @return String - MT-18911: reason TVR cannot be completed (nothing saved), or null when saved
    **/
    @Auraenabled
    public static String saveTvrData(String recordId, String tvrData, String tvrStatus,List<String> tvrHoldReason,String sendBackRemarks ,String caseRecId, String tvrHoldRemarks){
        try{
            if(recordId!=null && String.isNotBlank(caseRecId)){
                // MT-18911: completion checks run before any DML (they may make a callout)
                if(tvrStatus == GlobalConstants.COMPLETED){
                    String strBlockReason = getCompletionBlockReason(recordId, caseRecId, sendBackRemarks);
                    if(strBlockReason != null){
                        return strBlockReason; // returned, not thrown, so the integration log is kept
                    }
                }
                Opportunity application = [Select TVR_Data__c,CPC_TVR_Task_Status__c,TVR_Hold_Reason__c,TVR_Comments__c 
                                           from Opportunity 
                                           where Id =: recordId with USER_MODE];
                if(application!=null){
                    String holdReason = '';
                    if(tvrHoldReason!=null && !tvrHoldReason.isEmpty()) {          
                        holdReason = String.join(tvrHoldReason,';');
                    }
                    application.TVR_Data__c = tvrData;

                    if(tvrStatus != GlobalCOnstants.ON_HOLD_ACTION){
                        application.CPC_TVR_Task_Status__c = tvrStatus;
                    }
                    if(String.isNotBlank(holdReason)){
                     	application.TVR_Hold_Reason__c = holdReason;   
                    }else{
                       application.TVR_Hold_Reason__c = ''; 
                    }
                    if(String.isNotBlank(tvrHoldRemarks)){
                        application.TVR_Hold_Remarks__c =tvrHoldRemarks;
                    }
                    else{
                        application.TVR_Hold_Remarks__c ='';
                    }
                    application.TVR_Comments__c = sendBackRemarks;
                    update as system application;
                    Case caseRecToUpdate =new Case();
                    caseRecToUpdate.Id= Id.valueOf(caseRecId);
                    if(tvrStatus==GlobalConstants.SEND_BACK_ACTION){
                        caseRecToUpdate.Status =GlobalConstants.SENT_BACK_ACTION;
                    }// in case of hold to trigger notification calcualting the reminder time
                    else if(tvrStatus == GlobalConstants.ON_HOLD_ACTION){
                        caseRecToUpdate.Status = GlobalConstants.ON_HOLD_ACTION;
                        System.debug(' saveTvrData caseRecToUpdate d :'+caseRecToUpdate.Status +' and caseRecToUpdate.Id :'+ caseRecToUpdate.Id);
                        // to update case reminder using  platform events as self mentions wont show notifications
                        List<Action_Event__e> actionEvents = new List<Action_Event__e>();
                        actionEvents.add(new Action_Event__e(Action__c= GlobalConstants.CASE_REMINDER_TIME_UPDATE_ACTION, 
                                                             Case_Id__c=caseRecToUpdate.Id,
                                                            Application_Id__c =recordId));
                        // Call method to publish events
                        List<Database.SaveResult> results = EventBus.publish(actionEvents);      
                       // caseRecToUpdate.Next_Unhold_Reminder_Time__c = getCaseReminderTime(caseRecToUpdate.Id,recordId);
                    }
                    else{
                        caseRecToUpdate.Status =tvrStatus;
                    }
                    update as system caseRecToUpdate;
                }
            }
            return null;
        }
        catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
    * @description MT-18911: checks TVR Remarks and the mandatory connected call before completion.
    * Both checks are controlled by App_Constants__mdt switches (missing = OFF).
    * @param strOppId Loan Application Id
    * @param strCaseId current TVR Case Id
    * @param strRemarks TVR Remarks entered on the screen
    * @return String error message when completion is not allowed, else null
    **/
    private static String getCompletionBlockReason(String strOppId, String strCaseId, String strRemarks){
        if(TVRCallHistoryHandler.isEnabled(TVRCallHistoryHandler.REMARKS_MANDATORY_ON_COMPLETE) && String.isBlank(strRemarks)){
            return new GenericException('ER0093', true).getMessage();
        }
        if(!TVRCallHistoryHandler.isEnabled(TVRCallHistoryHandler.CALL_VALIDATION_ENABLED)){
            return null;
        }
        Case objTvrCase = [SELECT CreatedDate FROM Case WHERE Id = :strCaseId WITH SYSTEM_MODE];
        TVRCallHistoryHandler.CallHistoryRequest objRequest =
            new TVRCallHistoryHandler.CallHistoryRequest(getCallHistoryDetails(Id.valueOf(strOppId)));
        TVRCallHistoryHandler.Outcome enumResult =
            TVRCallHistoryHandler.checkQualifyingCall(strOppId, objRequest, objTvrCase.CreatedDate);
        if(enumResult == TVRCallHistoryHandler.Outcome.QUALIFIED){
            return null;
        }
        String strErrorCode = (enumResult == TVRCallHistoryHandler.Outcome.UNAVAILABLE) ? 'ER0095' : 'ER0094';
        return new GenericException(strErrorCode, true).getMessage();
    }

    /**
    * @description
    * This method is used to sget the reminder time in business hours
    * @param caseRecId
    * @param loanApplicationId
    * @return DateTime
    **/
    public static DateTime getCaseReminderTime(Id caseRecId,Id loanApplicationId){

        List <Opportunity> opportunityList = [SELECT Id,Branch__c,Branch__r.Branch_State__c
                                                     From Opportunity where Id =:loanApplicationId
                                                     WITH SYSTEM_MODE
                                              ];
        DateTime reminderTime;
        if(OpportunityList!=null && !OpportunityList.isEmpty()){
            Opportunity loanApplication = opportunityList[0];
    
            OpportunitySLACalculationHelper.InputVariables  inputVariable = new OpportunitySLACalculationHelper.InputVariables();
            inputVariable.branchId = loanApplication.Branch__c;
            inputVariable.branchSate = loanApplication.Branch__r?.Branch_State__c;
    
            App_Constants__mdt tvrReminderMtd = App_Constants__mdt.getInstance('TVR_Case_Hold_Reminder_Hours');
            
            Double reminderTimeInMinutes = (tvrReminderMtd!=null && tvrReminderMtd.value__c!=null) ?
                                             (Decimal.valueoF(tvrReminderMtd.value__c) * 60)  : 0;
            inputVariable.slaInMinutes = reminderTimeInMinutes;
    
            List<Datetime> outputVariable = OpportunitySLACalculationHelper.getSLADateTime(new List<OpportunitySLACalculationHelper.InputVariables>{inputVariable});
            if(outputVariable!=null && !outputVariable.isEmpty()){
                reminderTime = outputVariable[0];
            }
        }
        return reminderTime;
    }
    /**
    * @description
    * This method is used to get the existing Case records for the Application
    * @param ownerId
    * @param loanApplicationId
    * @return Case
    **/
    @AuraEnabled
    public static List<Case> getRelatedCaseRecord(String ownerId, String loanApplicationId){
        List<Case> cases =new List<Case>();
        Case caseRec =new Case();
        Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        Case tvrLatestCase =caseService.getApplicationRelatedLatestCase(loanApplicationId,caseRecordTypeId,new Set<String>(),'TVR');
        if(tvrLatestCase !=null){
            // updating case status as part of MT-8366 story
            if(tvrLatestCase.Status == GlobalConstants.CASE_ASSIGNED && tvrLatestCase.OwnerId == UserInfo.getUserId()){
                tvrLatestCase.Status = GlobalConstants.CASE_IN_Progress;
                Update as system tvrLatestCase;
            }
            cases.add(tvrLatestCase);
        }
        return cases;
    }
    
     /**
    * @description
    * This method is used to updateCaseStatusInProgress
    * @param caseId
    **/
    @AuraEnabled
    public static void updateCaseStatusInProgress( Id caseId ){  // US 5759
        Case cs = [SELECT Id, Status FROM Case WHERE Id =: caseId WITH USER_MODE];
        cs.Status = GlobalConstants.CASE_IN_Progress; // In Progress
        System.debug('Case cs 420 :'+cs);
        if(cs != null ){
            update as User cs;
        }
    }
    
    /**
     * @description Assign TVR case to a regional branch operations user
     * @param caseToUpdate The caseRecord
     * @return String success message
     **/
    @AuraEnabled
    public static String assignTvrToRegionalUser(Case caseToUpdate, String branchOpsEmail) {
        Savepoint sp = Database.setSavepoint();
        try {
            
            if (caseToUpdate == null || String.isBlank(caseToUpdate.Id)) {
                throw new AuraHandledException('Case not found or access denied');
            }
            
            Case caseRec = new Case(Id = caseToUpdate.Id, OwnerId = caseToUpdate.OwnerId);
            caseRec.Status = 'In Progress'; // Set status to In Progress when assigned
            
            Opportunity opportunityRec = new Opportunity(Id = caseToUpdate.Loan_Application__c, Regional_TVR_User__c = caseToUpdate.OwnerId);
            
            // Update the case and opportunity
            update as User caseRec;
            update as User opportunityRec;
            
            // Send email notification using email template
            sendTvrAssignmentEmailTemplate(caseToUpdate, branchOpsEmail);
            
            Database.releaseSavepoint(sp);
            return 'TVR successfully assigned';
            
        } catch (Exception e) {
            String errorMessage = 'Unexpected error during TVR assignment: ' + e.getMessage();
            System.debug(LoggingLevel.ERROR, errorMessage);
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            Database.rollback(sp);
            Database.releaseSavepoint(sp);
            throw new AuraHandledException(errorMessage);
        }
    }
    
    /**
     * @description Send email notification using email template for TVR case assignment
     * @param caseId The case ID being assigned
     * @param assignedUserId The user ID to whom case is assigned
     **/
    private static void sendTvrAssignmentEmailTemplate(Case caseRec, String branchOpsEmail) {
            // Query the email template
            List<EmailTemplate> emailTemplates = [
                SELECT Id, Subject, Body 
                FROM EmailTemplate 
                WHERE DeveloperName = 'TVR_Case_Assignment_Notification' 
                AND IsActive = true 
                WITH USER_MODE 
                LIMIT 1
            ];
            
            if (emailTemplates.isEmpty()) {
                System.debug(LoggingLevel.WARN, 'TVR Case Assignment email template not found');
                return;
            }
            
            EmailTemplate template = emailTemplates[0];
            // Create and send email using template
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTargetObjectId(caseRec.OwnerId);
            email.setUseSignature(false);
            email.setBccSender(false);
            email.setSaveAsActivity(false);
            email.setTemplateID(template.Id);
            email.setWhatId(caseRec.Loan_Application__c);
            email.setTreatTargetObjectAsRecipient(false);
            email.setOrgWideEmailAddressId(Utility.getOrgWideEmailId()); 
            email.toAddresses = new String[] {branchOpsEmail};  
            System.debug('email: ' + email);
            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>{email};
            List<Messaging.SendEmailResult> emailResults = Messaging.sendEmail(emailsToSend);
            System.debug('emailResults: ' + emailResults);
            // Log email result
            if (emailResults[0].isSuccess()) {
                System.debug(LoggingLevel.INFO, 'TVR assignment email sent successfully for case: ' + caseRec.Id);
            } else {
                List<Messaging.SendEmailError> errors = emailResults[0].getErrors();
                for (Messaging.SendEmailError error : errors) {
                    System.debug(LoggingLevel.ERROR, 'Email template send error: ' + error.getMessage());
                }
            }
    }
    
    public class DetailWrapper {
        @Auraenabled
        public String APIName {get; set;}
        @Auraenabled
        public String Value {get; set;}
        @Auraenabled
        public String Label {get; set;}
        @Auraenabled
        public String tvrVerified {get; set;}
        @Auraenabled
        public List<IHMWrapper> ihmList {get;set;}
    }
    
    
    public class SectionWrapper{
        @Auraenabled
        public String sectionName{get; set;}
        @Auraenabled
        public String applicantId {get; set;}
        @Auraenabled
        public List<DetailWrapper> detailWrapperList{get; set;}
        
    }
    
    public class ApplicantWrapper{
        @Auraenabled
        public String applicantType{get; set;}
        @Auraenabled
        public String mobileNumber{get; set;}
        @Auraenabled
        public String applicantFullName{get; set;}
        @Auraenabled
        public String applicationId{get; set;}
        @Auraenabled
        public String constitution{get; set;}
        @Auraenabled
        public String entityType{get; set;}
    }
    
    public class IHMWrapper{
        @Auraenabled
        public String Name{get; set;}
        @Auraenabled
        public Decimal Amount{get; set;}
    }
    
}