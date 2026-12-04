/**
** @date          18/06/2023
** @description  This is test class
**/
@isTest
public class LogTest {

    /**
     * @description Method to test degub
     */
    public static TestMethod void debugTest(){
        Log_Settings__c setting = new Log_Settings__c();
        setting.Insert_Debug_Records__c = true;
        insert setting;
        Test.startTest();
        System.runas(new User(id = UserInfo.getUserId())){
            Log.debug(new GenericException('Exception'));
            Log.debug(new GenericException('Exception'), new List<String>{'Test'});
            Log.debug('Exception');
            //Log.debug('Exception', null);
            Log.debug('Exception', new List<String>{'Test'});
            
            Log.debug('Exception', 'Test', new List<String>{'Test'}, null);
            Log.saveLogs();
        }
        Test.stopTest();
        System.Assert([Select Id from Log__c].size() != 0);
    }

     /**
     * @description Method to test error log
     */
    public static TestMethod void errorTest(){
        Log_Settings__c setting = new Log_Settings__c();
        setting.Insert_Debug_Records__c = true;
        insert setting;
        Test.startTest();
        System.runas(new User(id = UserInfo.getUserId())){
            Log.error(new GenericException('Exception'), Log.SeverityType.High);
            Log.error(new GenericException('Exception'), new List<String>{'Test'}, Log.SeverityType.High);
            Log.error('Exception', Log.SeverityType.High);
            //Log.debug('Exception', null);
            Log.error('Exception', new List<String>{'Test'}, Log.SeverityType.High);
            Log.error('Exception',(ID)null, Log.SeverityType.High);
            Log.error('Exception', 'Test', new List<String>{'Test'}, null, Log.SeverityType.High);
            Log.saveLogs();
        }
        Test.stopTest();
        System.Assert([Select Id from Log__c].size() != 0);
    }
     /**
     * @description populateLocationTest method
     */
    public static TestMethod void populateLocationTest(){
         Log_Settings__c setting = new Log_Settings__c();
        setting.Insert_Debug_Records__c = true;
        insert setting;
        Test.startTest();
        System.runas(new User(id = UserInfo.getUserId())){
            Log.debug(new GenericException('Exception'));
            Log.debug(new GenericException('Exception'), new List<String>{'Test'});
            Log.debug('Exception');
            Log.debug('Exception', (ID)null);
            Log.debug('Exception', new List<String>{'Test'});
        
            Log.debug('Exception', 'Test', new List<String>{'Test'}, null);
            Log.saveLogs();
            Log__c objLog = [Select Id from Log__c LIMIT 1];
            Log.populateLocation(objLog);
        }
        Test.stopTest();
        System.Assert([Select Id from Log__c].size() != 0);
    }
    
    
}