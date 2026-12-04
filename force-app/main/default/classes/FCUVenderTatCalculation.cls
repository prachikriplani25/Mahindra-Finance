/**
* @author Mukund
* @date 08/08/2024
* @description Class written to calculate vendor tat
* @testClass FCUVenderTatCalculationTest
**/
public without sharing class FCUVenderTatCalculation {
    
    /**
    * @description Used to recall the record
    * @param recordId
    */
    @InvocableMethod(callout=true label='FCU Vendor TAT' description='FCU Vendor TAT calculation')
    public static void calculateVendorTAT(List<string> recordId){
        // Get the Business Hours record (assuming you have only one defined)
        BusinessHours bh = [Select Id, SundayStartTime, MondayStartTime, TuesdayStartTime,
            				WednesdayStartTime, ThursdayStartTime, FridayStartTime, SaturdayStartTime, 
                            SundayEndTime, MondayEndTime, TuesdayEndTime,
           				 	WednesdayEndTime, ThursdayEndTime, FridayEndTime, SaturdayEndTime
            				From BusinessHours Where Name = 'Vendor Business Hours' WITH SYSTEM_MODE LIMIT 1];
        List<time> businessHourEndTime = new time[8];
        businessHourEndTime[1] = bh.MondayEndTime;
        businessHourEndTime[2] = bh.TuesdayEndTime;
        businessHourEndTime[3] = bh.WednesdayEndTime;
        businessHourEndTime[4] = bh.ThursdayEndTime;
        businessHourEndTime[5] = bh.FridayEndTime;
        businessHourEndTime[6] = bh.SaturdayEndTime;
        businessHourEndTime[7] = bh.SundayEndTime;
        List<time> businessHourStartTime = new time[8];
        businessHourStartTime[1] = bh.MondayStartTime;
        businessHourStartTime[2] = bh.TuesdayStartTime;
        businessHourStartTime[3] = bh.WednesdayStartTime;
        businessHourStartTime[4] = bh.ThursdayStartTime;
        businessHourStartTime[5] = bh.FridayStartTime;
        businessHourStartTime[6] = bh.SaturdayStartTime;
        businessHourStartTime[7] = bh.SundayStartTime;
        List<Boolean> businessDay = new Boolean[8];
        businessDay[1] = (bh.MondayStartTime != null);
        businessDay[2] = (bh.TuesdayStartTime != null);
        businessDay[3] = (bh.WednesdayStartTime != null);
        businessDay[4] = (bh.ThursdayStartTime != null);
        businessDay[5] = (bh.FridayStartTime != null);
        businessDay[6] = (bh.SaturdayStartTime != null);
        businessDay[7] = (bh.SundayStartTime != null);
        
     	Opportunity opp=[SELECT Id,Branch__r.Branch_State__c,Name,FCU_Vendor__c,FCU_Vendor__r.Name,FCU_Manager__c,Profile_Check__c, FUC_TAT_for_Vendor__c,FCU_Resubmission_Flag__c,FCU_Resubmission_Date_Time__c FROM Opportunity WHERE Id =:recordId[0] WITH SYSTEM_MODE];
        string branchState=opp.Branch__r.Branch_State__c;
        datetime startDate;
        if (opp.FCU_Resubmission_Flag__c) {
            // Calculate the difference in milliseconds considering business hours
            startDate=opp.FCU_Resubmission_Date_Time__c;
        }else{
            OpportunityFieldHistory get_Record_History_For_FCU_Vendor=[SELECT id,CreatedDate FROM OpportunityFieldHistory WHERE Field='FCU_Vendor__c' AND OpportunityId=:recordId[0] WITH SYSTEM_MODE ORDER BY CreatedDate DESC LIMIT 1 ];
            startDate=get_Record_History_For_FCU_Vendor.CreatedDate;
        }
        if (startDate.time()>businessHourEndTime[Integer.valueOf(startDate.format('u'))]){
            startDate=startDate.addDays(1);
        }
        if(startDate.time()<businessHourStartTime[Integer.valueOf(startDate.format('u'))] || startDate.time()>businessHourEndTime[Integer.valueOf(startDate.format('u'))]){
            startDate = DateTime.newInstance(date.valueOf(startDate), businessHourStartTime[Integer.valueOf(startDate.format('u'))]);
        }
        Long tatInMilliseconds  = BusinessHours.diff(bh.Id, startDate, system.now());
        Integer daysVal = getNoOfBusinessDaysBetweenDates(date.valueOf(startDate), system.today(), businessDay,branchState)-1;
        // Convert milliseconds to hours or minutes as needed
        Decimal tatInMin = tatInMilliseconds / 60000;
        Decimal tatInHrs = tatInMin / 60;
        
        // Store the TAT in a custom field, e.g., TAT__c
        opp.FUC_TAT_for_Vendor__c = string.valueof(tatInHrs.setscale(3));
        String vendorTatValue;
        if(daysVal >= 0 && daysVal <= 2){
            vendorTatValue = 'T+' + daysVal;
        } else if (daysVal > 2){
            vendorTatValue = 'Beyond T+2';
        }
        opp.FCU_Vendor_TAT__c = vendorTatValue;
        // Get the current time
        DateTime currentDateTime = DateTime.now();
        // Extract the hour from the current time (0-23 format)
        Integer currentHour = currentDateTime.hour();
        if((((vendorTatValue=='T+1' && !opp.Profile_Check__c) || (vendorTatValue=='T+2' && opp.Profile_Check__c)) && currentHour >= 20 )||(vendorTatValue=='T+2' && !opp.Profile_Check__c)||(vendorTatValue=='Beyond T+2')){
            opp.Vendor_TAT_Burst__c=true;
            sendChatterNotificationToManager(opp);
        }
        UPDATE AS SYSTEM opp;
    }
    
    /**
    * @description Used get Nunmber Of Business Days Between Dates
    * @param startDate
    * @param endDate
    * @param businessDay
    */
    public static Integer getNoOfBusinessDaysBetweenDates(Date startDate, Date endDate, List<Boolean> businessDay,string branchState){
        Integer count = 0;
        while(startDate <= endDate){
            list<Holiday_Calendar__c> holidayCalender=[SELECT Id,Name FROM Holiday_Calendar__c WHERE Holiday_Date__c =: startDate AND State__c =:branchState];
            if(isBusinessDay(startDate, businessDay) && holidayCalender.isEmpty()){
                count++;
            }
            startDate = startDate.addDays(1);
        }
        return count;
    }

    /**
    * @description Used Check if today is a business day
    * @param inputDate
    * @param businessDay
    */
    public static Boolean isBusinessDay(DateTime inputDate, List<Boolean> businessDay) {
        DateTime myDateTime = (DateTime) inputDate;
        String dayOfWeek = myDateTime.format('u');
        return (businessDay[Integer.valueOf(dayOfWeek)]);
    }
    /**
    * @description Used Check if today is a business day
    * @param inputDate
    * @param businessDay
    */
    public static void sendChatterNotificationToManager(Opportunity opp) {
        // Get the Id for our custom notification type
        CustomNotificationType notificationType = 
            [SELECT Id, DeveloperName 
             FROM CustomNotificationType 
             WHERE DeveloperName='Custom_Notification'];
        
        // Create a new custom notification
        Messaging.CustomNotification notification = new Messaging.CustomNotification();
        
        // Set the contents for the notification
        notification.setTitle('There is a Vendor TAT burst');
        notification.setBody(opp.FCU_Vendor__r.Name +' has bursted this TAT on Loan Application - '+opp.Name);
        
        // Set the notification type and target
        notification.setNotificationTypeId(notificationType.Id);
        notification.setTargetId(opp.Id);
        set<string> recipientsIds=new set<string>();
        recipientsIds.add(opp.FCU_Manager__c);
        // Actually send the notification
        notification.send(recipientsIds);
    }
}