/**
** @author        Gutha Yashwanth
** @date          30/04/2024
** @description   This is a controller class for Asset Inspection LWC Component
** Modification Log:
** Test class : AssetInspectionControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Yashwanth           	02/05/2024      Initial Version
**
*/
public with Sharing class AssetInspectionController {
    /**
    * @description
    * This method is used to send AssetWrapper with Asset Inspection Information
    * @param recordId
    * @return List of Wrapper
    **/
	@Auraenabled(cacheable=true)
    public static AssetInspectionWrapper getAssetDetails(String recordId){
        List<Query_Verification__c> qvList = [SELECT Asset_Name__c, Asset_Name__r.Name, Id,Engine_Number__c,Asset_Colour__c,Body_Condition__c,Serial_Number__c,Photographed_by_Name__c,Chassis_Number__c,Manufacturing_Year_Month__c,Vehicle_Registration_No__c,Inspection_Date__c,Installation_Completed__c,Meter_Reading_Hrs__c,Tyre_Condition__c,MMFSL_Executive_Name__c 
                                    FROM Query_Verification__c
                                    WHERE Asset_Name__r.Loan__c = :recordId 
                                    WITH SYSTEM_MODE order by CreatedDate Desc] ;
        AssetInspectionWrapper assetWrapper = New AssetInspectionWrapper();
        if(!qvList.isEmpty()){
            Query_Verification__c qv = qvList[0];
            assetWrapper.assetName = qv.Asset_Name__r.Name;
            assetWrapper.mfgYearAndMonth = qv.Manufacturing_Year_Month__c;
            assetWrapper.meterReading = qv.Meter_Reading_Hrs__c;
            assetWrapper.tyreCondition = qv.Tyre_Condition__c;
            assetWrapper.bodyCondition = qv.Body_Condition__c;
            assetWrapper.installationCompleted = qv.Installation_Completed__c;
            assetWrapper.inspectionDate = qv.Inspection_Date__c;
            assetWrapper.registrationNumber = qv.Vehicle_Registration_No__c;
            assetWrapper.mmfslExecutiveName = qv.MMFSL_Executive_Name__c;
            assetWrapper.queryVerificationId = qv.Id;
            assetWrapper.engineNumber = qv.Engine_Number__c;
            assetWrapper.chassisNumber = qv.Chassis_Number__c;
            assetWrapper.serialNumber = qv.Serial_Number__c;
            assetWrapper.colour = qv.Asset_Colour__c;
            assetWrapper.photographedByName = qv.Photographed_by_Name__c;
        }
        return assetWrapper;
    }
    /**
    ** @description   This is a wrapper class for AssetInspection
    ** @return AssetInspectionWrapper
    */
    public class AssetInspectionWrapper{
        /** @description Asset Name 
        ** @return String
        */
        @Auraenabled
        public String assetName {get; set;}
        /** @description manufacturing Year and Month 
        ** @return String
        */
        @Auraenabled
        public String mfgYearAndMonth {get; set;}
        /** @description Registration Number 
        ** @return String
        */
        @Auraenabled
        public String registrationNumber {get; set;}
        /** @description Engine Number 
        ** @return String
        */
        @Auraenabled
        public String engineNumber {get; set;}
        /** @description Chassis Number 
        ** @return String
        */
        @Auraenabled
        public String chassisNumber {get; set;}
        /** @description Serail Number
        ** @return String
        */
        @Auraenabled
        public String serialNumber {get; set;}
        /** @description Meter Reading 
        ** @return Decimal
        */
        @Auraenabled
        public Decimal meterReading {get; set;}
        /** @description Tyre Condition 
        ** @return String
        */
        @Auraenabled
        public String tyreCondition {get; set;}
        /** @description Body Condition
        ** @return String
        */
        @Auraenabled
        public String bodyCondition {get; set;}
        /** @description Colour 
        ** @return String
        */
        @Auraenabled
        public String colour {get; set;}
        /** @description Installation Completed 
        ** @return String
        */
        @Auraenabled
        public String installationCompleted {get; set;}
        /** @description Query Verification Id 
        ** @return String
        */
        @Auraenabled
        public String queryVerificationId {get; set;}
        /** @description Photographed by name
        ** @return String
        */
        @Auraenabled
        public String photographedByName {get; set;}
        /** @description Inspection Date
        ** @return Date
        */
        @Auraenabled
        public Date inspectionDate {get; set;}
        /** @description Executive Name 
        ** @return String
        */
        @Auraenabled
        public String mmfslExecutiveName  {get; set;}
    }
}