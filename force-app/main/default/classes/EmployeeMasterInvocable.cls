/*
** @author        Abdul Hussain
** @date          06/03/2024
** @description   This class is used to update Employer details asynchronously
** Test class : EmployeeMasterInvocableTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**  Abdul Hussain         06/03/2024         Initial Version
**
*/
public without sharing class EmployeeMasterInvocable {

    /**
    * @description To update employee master details
    * @param inputVariables 
    **/
    @InvocableMethod (label='Update Employee Master' 
    description='To update Employee Master' category='Employee Master')
    public static void updateemployeeMaster(List<InputVariables> inputVariables) {
        try{   
            if(inputVariables!=null && !inputVariables.isEmpty()){
                List<User_Branch__c> userBranchList = new List<User_Branch__c>();
                for(InputVariables inpVar : inputVariables){
                    userBranchList.add(inpVar.employeeMaster);
                }
                updateEmployeeDetails(JSON.serialize(userBranchList));
            }else{
                throw new GenericException('Input variables not exists');
            }
        }catch(Exception ex){Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
        
    }

    /**
    * @description To update employee master details
    * @param employeeMasterRecord 
    **/
    @future
    public static void updateEmployeeDetails(String employeeMasterRecords) {
        try{
            List<User_Branch__c> employeeMasterList  = (List<User_Branch__c>) JSON.deserialize(employeeMasterRecords,List<User_Branch__c>.class);
            update as system employeeMasterList;
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }

    /** @description wrapper for output variable to flow */
     public class InputVariables{
        @InvocableVariable public User_Branch__c employeeMaster;
    }
}