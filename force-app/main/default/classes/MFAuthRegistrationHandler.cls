/**
* @author Yogesh Aidasani
* @date 17/05/2023
*
* @description This is the Custom Registration Handler class to verify if the user
* logged in from Mahindra SSO exist in salesforce or not
*/
global  without sharing class MFAuthRegistrationHandler implements Auth.RegistrationHandler{

    /**
     * @description Method to get the user details
     * @param data
     * @return List<User>
     */
    global List<User> getUser(Auth.UserData data) {
        //Checking if the user with Mahindra Id exist in the System
        
        List<User> userList = [Select ID from User where FederationIdentifier =: data.identifier WITH SYSTEM_MODE];
       	return userList;
    }
     /**
     * @description Method to create user
     * @param portalId
     * @param data
     * @return User
     */

    global User createUser(Id portalId, Auth.UserData data){
        List<User> userList = getUser(data);
        if(userList!=null && !userList.IsEmpty()) {
             //The user is authorized, so return the Salesforce user
            return userList[0]; 
        }
        else{
            //Throwing exception if the sso user is not present in the System
            throw new GenericException('User does not exists');
        }
               
    }
    /**
     * @description Method to update user details
     * @param userId
     * @param portalId
     * @param data
     */
    global void updateUser(Id userId, Id portalId, Auth.UserData data){
        List<User> userList = getUser(data);
         if(userList!=null && !userList.IsEmpty()) {
            //update as system (userList[0]);
        }
    }
}