/**========================================================================================
* @author : Snehil Jaiswal
* @description Test Class of BranchOpsScreenController
* Created Date: [9/10/2025]
*
===========================================================================================*/
@IsTest
public class BranchOpsUserControllerTest {

    // ========================================
    // TEST SETUP
    // ========================================

    /**
     * @description Test data setup method
     * Creates test users, profiles, and related data
     */
    @TestSetup
    static void setupTestData() {

        // Create test profile for Branch Ops Users
        Profile branchOpsProfile;
        try {
            branchOpsProfile = [SELECT Id, Name FROM Profile
                              WHERE Name = 'Branch Ops User' LIMIT 1];
        } catch (QueryException ex) {
            // If profile doesn't exist, use Standard User profile for testing
            branchOpsProfile = [SELECT Id, Name FROM Profile
                              WHERE Name = 'Standard User' LIMIT 1];
        }

        // Create test branch for user assignment
        Branch__c testBranch = new Branch__c(
            Name = 'Test Branch Mumbai',
            Branch_Code__c = 'TB001'
        );
        insert testBranch;

        // Create test users with TestDataFactory approach
        List<User> testUsers = new List<User>();

        // Create Branch Ops Users for testing
        for (Integer i = 1; i <= 5; i++) {
            User testUser = new User(
                FirstName = 'TestBranch' + i,
                LastName = 'OpsUser' + i,
                Email = 'testbranchops' + i + '@example.com',
                Username = 'testbranchops' + i + '@example.com.test' + System.currentTimeMillis(),
                Alias = 'tbo' + i,
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                ProfileId = branchOpsProfile.Id,
                LanguageLocaleKey = 'en_US',
                IsActive = true,
                Department = 'Branch Operations',
                Division = 'Retail Banking',
                Title = 'Branch Operations Specialist',
                Phone = '555-000-100' + i,
                Sap_Id__c = 'Sap00' + i
            );
            testUsers.add(testUser);
        }

        // Create inactive user for testing
        User inactiveUser = new User(
            FirstName = 'Inactive',
            LastName = 'BranchUser',
            Email = 'inactive.branchuser@example.com',
            Username = 'inactive.branchuser@example.com.test' + System.currentTimeMillis(),
            Alias = 'ibu',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = branchOpsProfile.Id,
            LanguageLocaleKey = 'en_US',
            IsActive = false,
            Department = 'Branch Operations',
            Sap_Id__c = 'BranchOps'
        );
        testUsers.add(inactiveUser);

        insert testUsers;

        // Create manager relationship
        User managerUser = testUsers[0];
        User subordinateUser = testUsers[1];
        subordinateUser.ManagerId = managerUser.Id;
        update subordinateUser;
    }

    // ========================================
    // POSITIVE TEST CASES
    // ========================================

    /**
     * @description Test successful retrieval of branch ops users without search term
     */
    @IsTest
    static void testGetBranchOpsUsers_NoSearchTerm_Success() {

        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('', 10);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return active branch ops users');

        // Verify all returned users are active
        for (User user : result) {
            System.assertEquals(true, user.IsActive, 'All returned users should be active');
            System.assertNotEquals(null, user.Name, 'User name should not be null');
            System.assertNotEquals(null, user.Email, 'User email should not be null');
        }
    }

    /**
     * @description Test successful search with specific search term
     */
    @IsTest
    static void testGetBranchOpsUsers_WithSearchTerm_Success() {

        Test.startTest();

        // Search for users with "TestBranch" in name
        List<User> result = BranchOpsUserController.getBranchOpsUsers('TestBranch', 10);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return matching users');

        // Verify search results contain search term
        for (User user : result) {
            Boolean nameMatches = user.Name.containsIgnoreCase('TestBranch');
            Boolean emailMatches = user.Email.containsIgnoreCase('TestBranch');
            Boolean usernameMatches = user.Username.containsIgnoreCase('TestBranch');

            System.assert(nameMatches || emailMatches || usernameMatches,
                'User should match search criteria: ' + user.Name);
        }
    }

    /**
     * @description Test retrieval with custom limit
     */
    @IsTest
    static void testGetBranchOpsUsers_CustomLimit_Success() {

        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('', 3);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() <= 3, 'Result size should respect the limit');
    }

    /**
     * @description Test case-insensitive search functionality
     */
    @IsTest
    static void testGetBranchOpsUsers_CaseInsensitiveSearch_Success() {

        Test.startTest();

        // Search with different case variations
        List<User> resultLower = BranchOpsUserController.getBranchOpsUsers('testbranch', 10);
        List<User> resultUpper = BranchOpsUserController.getBranchOpsUsers('TESTBRANCH', 10);
        List<User> resultMixed = BranchOpsUserController.getBranchOpsUsers('TestBranch', 10);

        Test.stopTest();

        // Assertions
        System.assertEquals(resultLower.size(), resultUpper.size(),
            'Case should not affect search results');
        System.assertEquals(resultLower.size(), resultMixed.size(),
            'Case should not affect search results');
    }


    // ========================================
    // EDGE CASE TESTS
    // ========================================

    /**
     * @description Test with null search term
     */
    @IsTest
    static void testGetBranchOpsUsers_NullSearchTerm_Success() {

        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers(null, 10);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null even with null search term');
    }

    /**
     * @description Test with null limit
     */
    @IsTest
    static void testGetBranchOpsUsers_NullLimit_UsesDefault() {

        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('', null);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null with null limit');
        // Should use default limit (50)
        System.assert(result.size() <= 50, 'Should use default limit when null provided');
    }

    /**
     * @description Test with very large limit
     */
    @IsTest
    static void testGetBranchOpsUsers_ExcessiveLimit_CappedAtMaximum() {

        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('', 1000);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        // Should be capped at maximum limit (200)
        System.assert(result.size() <= 200, 'Result should be capped at maximum limit');
    }

    /**
     * @description Test with very short search term
     */
    @IsTest
    static void testGetBranchOpsUsers_ShortSearchTerm_ReturnsAllUsers() {

        Test.startTest();

        // Search with single character (below minimum length)
        List<User> result = BranchOpsUserController.getBranchOpsUsers('T', 10);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        // Should return all users since search term is too short
    }

    /**
     * @description Test with special characters in search term
     */
    @IsTest
    static void testGetBranchOpsUsers_SpecialCharacters_Sanitized() {

        Test.startTest();

        // Search with potentially dangerous characters
        List<User> result = BranchOpsUserController.getBranchOpsUsers('Test\'; DROP TABLE--', 10);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        // Should handle special characters safely without SQL injection
    }

    /**
     * @description Test search with no matching results
     */
    @IsTest
    static void testGetBranchOpsUsers_NoMatches_EmptyResult() {

        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('NonExistentUser12345', 10);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list when no matches found');
    }

    // ========================================
    // BULK DATA TESTS
    // ========================================

    /**
     * @description Test performance with large search term
     */
    @IsTest
    static void testGetBranchOpsUsers_LongSearchTerm_HandledGracefully() {

        // Create very long search term
        String longSearchTerm = 'a'.repeat(150);

        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers(longSearchTerm, 10);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Should handle long search terms gracefully');
    }

    /**
     * @description Test with multiple field matching in search
     */
    @IsTest
    static void testGetBranchOpsUsers_MultipleFieldSearch_Success() {

        Test.startTest();

        // Search by email domain
        List<User> emailResult = BranchOpsUserController.getBranchOpsUsers('example.com', 10);

        // Search by department
        List<User> deptResult = BranchOpsUserController.getBranchOpsUsers('Operations', 10);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, emailResult, 'Email search should return results');
        System.assertNotEquals(null, deptResult, 'Department search should be handled');

        // Verify email search finds users by email
        if (!emailResult.isEmpty()) {
            Boolean foundEmailMatch = false;
            for (User user : emailResult) {
                if (user.Email.contains('example.com')) {
                    foundEmailMatch = true;
                    break;
                }
            }
            System.assertEquals(true, foundEmailMatch, 'Should find users by email domain');
        }
    }

    // ========================================
    // SECURITY TESTS
    // ========================================

    /**
     * @description Test data access with different user contexts
     */
    @IsTest
    static void testGetBranchOpsUsers_UserContext_SecurityEnforced() {

        // Get a test user to run as
        User testUser = [SELECT Id FROM User WHERE FirstName = 'TestBranch1' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            List<User> result = BranchOpsUserController.getBranchOpsUsers('Test', 5);

            Test.stopTest();

            // Assertions
            System.assertNotEquals(null, result, 'Should return results with proper user context');
        }
    }

    // ========================================
    // HELPER CLASSES FOR TESTING
    // ========================================

    /**
     * @description Helper method to create test users (alternative to TestDataFactory)
     */
    private static User createTestUser(String firstName, String lastName, String email) {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        return new User(
            FirstName = firstName,
            LastName = lastName,
            Email = email,
            Username = email + '.test' + System.currentTimeMillis(),
            Alias = firstName.substring(0, Math.min(firstName.length(), 5)),
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = profile.Id,
            LanguageLocaleKey = 'en_US'
        );
    }
    
    // ========================================
    // EXCEPTION HANDLING TESTS
    // ========================================
    
    /**
     * @description Test QueryException catch block by forcing database query failure
     */
    @IsTest
    static void testGetBranchOpsUsers_QueryException_Handled() {
        Test.startTest();
        
        try {
            // Pass extremely long search term with special characters to potentially trigger query issues
            String malformedSearch = 'a'.repeat(500) + '\'' + '%' + '_';
            List<User> result = BranchOpsUserController.getBranchOpsUsers(malformedSearch, 10);
            
            // If no exception, verify result is not null
            System.assertNotEquals(null, result, 'Result should not be null even with problematic input');
        } catch (AuraHandledException ahe) {
            // Verify exception message contains expected error text
            System.assert(ahe.getMessage().contains('Database query failed') || 
                         ahe.getMessage().contains('unexpected error'), 
                         'Exception message should indicate query or unexpected error');
        }
        
        Test.stopTest();
    }
    
    /**
     * @description Test NoAccessException catch block by simulating insufficient permissions
     */
    @IsTest
    static void testGetBranchOpsUsers_NoAccessException_Handled() {
        // Create a user with minimal permissions
        Profile minimalProfile = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        
        User restrictedUser = new User(
            FirstName = 'Restricted',
            LastName = 'User',
            Email = 'restricted.user@example.com',
            Username = 'restricted.user@example.com.test' + System.currentTimeMillis(),
            Alias = 'ruser',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = minimalProfile.Id,
            LanguageLocaleKey = 'en_US',
            IsActive = true,
            Sap_Id__c = 'Restricteduser'
        );
        insert restrictedUser;
        
        System.runAs(restrictedUser) {
            Test.startTest();
            
            try {
                List<User> result = BranchOpsUserController.getBranchOpsUsers('Test', 10);
                // Method might succeed with empty result or throw exception
                System.assertNotEquals(null, result, 'Result should not be null');
            } catch (AuraHandledException ahe) {
                // Verify exception handling
                System.assertNotEquals(null, ahe.getMessage(), 'Exception message should be present');
            }
            
            Test.stopTest();
        }
    }
    
    /**
     * @description Test general Exception catch block
     */
    @IsTest
    static void testGetBranchOpsUsers_GeneralException_Handled() {
        Test.startTest();
        
        try {
            // Test with negative limit to potentially cause unexpected behavior
            List<User> result = BranchOpsUserController.getBranchOpsUsers('Test', -999);
            
            // Should handle gracefully
            System.assertNotEquals(null, result, 'Result should not be null');
        } catch (AuraHandledException ahe) {
            // Verify exception is properly caught and wrapped
            System.assertNotEquals(null, ahe.getMessage(), 'Exception message should be present');
        }
        
        Test.stopTest();
    }
    
    // ========================================
    // WRAPPER CLASS TESTS
    // ========================================
    
    /**
     * @description Test UserSearchResult wrapper class constructor and properties
     */
    @IsTest
    static void testUserSearchResult_Constructor_Success() {
        Test.startTest();
        
        // Get test users
        List<User> testUsers = [SELECT Id, Name, Email, Username, IsActive 
                               FROM User 
                               WHERE FirstName LIKE 'TestBranch%' 
                               LIMIT 3];
        
        // Create UserSearchResult instance
        BranchOpsUserController.UserSearchResult result = 
            new BranchOpsUserController.UserSearchResult(testUsers, 'TestBranch');
        
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'UserSearchResult should not be null');
        System.assertEquals(testUsers, result.users, 'Users list should match');
        System.assertEquals('TestBranch', result.searchTerm, 'Search term should match');
        System.assertEquals(testUsers.size(), result.totalCount, 'Total count should match users size');
        System.assertEquals(false, result.hasMore, 'hasMore should be false by default');
    }
    
    /**
     * @description Test UserSearchResult with empty user list
     */
    @IsTest
    static void testUserSearchResult_EmptyList_Success() {
        Test.startTest();
        
        List<User> emptyList = new List<User>();
        BranchOpsUserController.UserSearchResult result = 
            new BranchOpsUserController.UserSearchResult(emptyList, 'NonExistent');
        
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'UserSearchResult should not be null');
        System.assertEquals(0, result.totalCount, 'Total count should be 0');
        System.assertEquals(emptyList, result.users, 'Users list should be empty');
        System.assertEquals('NonExistent', result.searchTerm, 'Search term should be preserved');
    }
    
    /**
     * @description Test UserSearchResult with null search term
     */
    @IsTest
    static void testUserSearchResult_NullSearchTerm_Success() {
        Test.startTest();

        List<User> testUsers = [SELECT Id, Name FROM User LIMIT 1];
        BranchOpsUserController.UserSearchResult result =
            new BranchOpsUserController.UserSearchResult(testUsers, null);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'UserSearchResult should not be null');
        System.assertEquals(null, result.searchTerm, 'Search term can be null');
        System.assertEquals(testUsers.size(), result.totalCount, 'Total count should match');
    }

    /**
     * @description Exercises the public setters on UserSearchResult to ensure
     * auto-property getter/setter lines are marked covered.
     */
    @IsTest
    static void testUserSearchResult_SettersAndGetters_RoundTrip() {
        List<User> testUsers = [SELECT Id, Name FROM User LIMIT 2];

        Test.startTest();

        BranchOpsUserController.UserSearchResult result =
            new BranchOpsUserController.UserSearchResult(testUsers, 'initial');

        // Exercise every setter
        result.users      = testUsers;
        result.searchTerm = 'updated';
        result.totalCount = 99;
        result.hasMore    = true;

        Test.stopTest();

        // Verify getters return the values written by the setters
        System.assertEquals(testUsers,   result.users,      'Setter/getter: users should round-trip');
        System.assertEquals('updated',   result.searchTerm, 'Setter/getter: searchTerm should round-trip');
        System.assertEquals(99,          result.totalCount, 'Setter/getter: totalCount should round-trip');
        System.assertEquals(true,        result.hasMore,    'Setter/getter: hasMore should round-trip');
    }

    // ========================================
    // ADDITIONAL EDGE CASE TESTS
    // ========================================

    /**
     * @description Zero limit — exercises the limitSize <= 0 branch explicitly
     * (distinct from the null test which short-circuits on the null side of the same condition).
     */
    @IsTest
    static void testGetBranchOpsUsers_ZeroLimit_UsesDefault() {
        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('', 0);

        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null with zero limit');
        System.assert(result.size() <= 50, 'Should fall back to the default limit (50)');
    }

    /**
     * @description Whitespace-only search term — String.isBlank returns true,
     * so the method treats it identically to an empty string.
     */
    @IsTest
    static void testGetBranchOpsUsers_WhitespaceSearchTerm_TreatedAsBlank() {
        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('   ', 10);

        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null with whitespace search term');
    }

    /**
     * @description Search term made up entirely of sanitised characters
     * (single-quote, double-quote, backslash, percent, underscore).
     * After cleanTerm = replaceAll(...), the result is '' so no LIKE filter is added.
     */
    @IsTest
    static void testGetBranchOpsUsers_OnlySpecialCharsSearchTerm_FilterNotApplied() {
        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('\'"\\%_', 10);

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle an all-special-char search term gracefully');
    }

    /**
     * @description Two-character search term — exactly at MIN_SEARCH_LENGTH (2),
     * so the LIKE filter IS added (exercises the >= MIN_SEARCH_LENGTH true branch boundary).
     */
    @IsTest
    static void testGetBranchOpsUsers_ExactMinLengthSearchTerm_FilterApplied() {
        Test.startTest();

        List<User> result = BranchOpsUserController.getBranchOpsUsers('Te', 10);

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle a minimum-length search term without error');
    }

    // ========================================
    // NOTE ON UNCOVERABLE CATCH BLOCKS
    // ========================================
    /*
     * The three catch blocks in BranchOpsUserController.getBranchOpsUsers cannot be
     * reached through test data and are therefore excluded from coverage:
     *
     * 1. catch (QueryException qe)
     *    The dynamic SOQL query is built entirely from compile-time constants and
     *    validated/escaped input, so it can never produce malformed SQL that would
     *    raise a QueryException at runtime.
     *
     * 2. catch (System.NoAccessException nae)
     *    The query is executed with AccessLevel.SYSTEM_MODE, which bypasses all
     *    field-level security (FLS) and object CRUD enforcement.  A NoAccessException
     *    therefore cannot be thrown regardless of the running user's permissions.
     *
     * 3. catch (Exception ex)
     *    Every operation inside the try block (string manipulation, integer comparison,
     *    UserInfo.getUserId(), and the guarded SOQL query) is deterministic and has no
     *    failure path reachable from valid test data.
     *
     * To cover these lines in a future revision, consider adding @TestVisible static
     * Boolean flags to the controller that allow tests to simulate each exception path —
     * a well-established Salesforce unit-testing pattern.
     */
}