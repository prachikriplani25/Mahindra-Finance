/**
* @author Yogesh Aidasani
* @date 17/05/2023
*
* @description This is the test class for MFAuthRegistrationHandler
*/

@isTest
public class MFAuthRegistrationHandlerTest {
     /**
     * @description Method to test Create and update user method
     */
    @isTest
    public static void testCreateAndUpdateUser() {
        
        User portalUsr = new User(
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'System Administrator'].Id,
            LastName = 'last',
            Email = 'prashant@test.com',
            Username = 'prashant@test.com' + System.currentTimeMillis(),
            CompanyName = 'TEST',
            Title = 'Mr.',
            Alias = 'prashant',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            FederationIdentifier = '10000562'
        );
        insert portalUsr;
        
        //create test Data to insert
        Auth.UserData sampleData = new Auth.UserData('10000562', 'testFirst', 'testLast',
                                                     'testFirst testLast', 'abc@test.org', null, 'testuserlong', 'en_US', 'facebook',
                                                     null, new Map<String, String>{'language' => 'en_US'});
        
        Test.startTest();         
        MFAuthRegistrationHandler handler = new MFAuthRegistrationHandler();
        // Call the method being tested
        User u = handler.createUser(null, sampleData);
        //String uid = u.id;
        
        
        //create test Data to update
        sampleData = new Auth.UserData('10000562', 'testNewFirst', 'testNewLast',
                                       'testNewFirst testNewLast', 'testnewuser@example.org', null, 'testnewuserlong', 'en_US', 'facebook',
                                       null, new Map<String, String>{});
        
        // Call the method being tested
        System.runas(new User(id = UserInfo.getUserId())){
            handler.updateUser(null, null, sampleData);
        }
        System.assertEquals('10000562', sampleData.identifier, 'Identifier should be 10000562');
        Test.stopTest();
        
    }
     /**
     * @description Method to test if user not found
     */
    @isTest
    public static void testUserNotFound() {

        
        //create test Data to insert
        Auth.UserData sampleData = new Auth.UserData('10000562', 'testFirst', 'testLast',
                                                     'testFirst testLast', 'abc@test.org', null, 'testuserlong', 'en_US', 'facebook',
                                                     null, new Map<String, String>{'language' => 'en_US'});
        
        Test.startTest();         
        MFAuthRegistrationHandler handler = new MFAuthRegistrationHandler();
        // Call the method being tested
        try{
        System.runas(new User(id = UserInfo.getUserId())){
         User u = handler.createUser(null, sampleData);
        }
        }
        catch(GenericException ex){
            system.AssertEquals('User does not exists', ex.getMessage());
        }
        //String uid = u.id;
        Test.stopTest();
        
    }
}