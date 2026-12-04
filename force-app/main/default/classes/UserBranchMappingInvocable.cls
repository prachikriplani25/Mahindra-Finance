public without sharing class UserBranchMappingInvocable {

    @InvocableMethod(label='Get User Branch Mapping records')
    public static List<UserBrancMappingOutput> getUserMappingRecords(List<UserBrancMappingRequestInput> inputs) {

        List<User_Branch_Mapping__c> userBranchMappings = new List<User_Branch_Mapping__c>();
        UserBrancMappingRequestInput input = inputs[0]; 
       
        // Fetch user branch mappings based on the provided roles and type  
        userBranchMappings = [ SELECT Id, User__c,Role__c, User_Name__c 
                               FROM User_Branch_Mapping__c 
                               WHERE Role__c IN :input.roles
                               AND Type__c = :input.type
                               AND Is_Active__c = true
                               AND User__c != :input.currentApproverId
                               WITH SYSTEM_MODE 
                             ];
        List<User_Branch_Mapping__c> uniqueUserBranchMappings = new List<User_Branch_Mapping__c>();
        Set<String> uniqueUserMappings = new Set<String>();
        Set<String> uniqueMappings = new Set<String>();
        if (!userBranchMappings.isEmpty()) {
           for (User_Branch_Mapping__c mapping : userBranchMappings) {
                if (!uniqueMappings.contains(mapping.User__c)) {
                    uniqueMappings.add(mapping.User__c);
                    uniqueUserBranchMappings.add(mapping);
                }
           }
        }
        
        UserBrancMappingOutput output = new UserBrancMappingOutput();
        output.userBranchMappings = uniqueUserBranchMappings;
        List<UserBrancMappingOutput> outputList = new List<UserBrancMappingOutput>();
        outputList.add(output);
        return outputList;
    }

    public class UserBrancMappingRequestInput {

        @InvocableVariable(label='User Roles')
        public List<String>  roles;

        @InvocableVariable(label='Mapping Type')
        public String type;

        @InvocableVariable(label='Current Approver Id')
        public String currentApproverId;
    }

     public class UserBrancMappingOutput {
        @InvocableVariable
        public List<User_Branch_Mapping__c> userBranchMappings;
    }
}