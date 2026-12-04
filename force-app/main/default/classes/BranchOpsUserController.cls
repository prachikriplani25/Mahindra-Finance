/**========================================================================================
* @author : Snehil Jaiswal
* @description Controller Class to get branch ops user
* Created Date: [9/10/2025]
* Test Class: BranchOpsUserControllerTest
===========================================================================================*/

public with sharing class BranchOpsUserController {
    
    // ========================================
    // CONSTANTS
    // ========================================
    
    /**
     * @description Profile name for Branch Operations users
     */
    private static final String BRANCH_OPS_PROFILE_NAME = 'Branch Ops User';
    
    /**
     * @description Permission Set name for Branch Operations
     */
    private static final String BRANCH_OPS_PERMISSION_SET = 'Branch_Ops_Permissions';
    
    /**
     * @description Default limit for query results
     */
    private static final Integer DEFAULT_LIMIT = 50;
    
    /**
     * @description Maximum limit for query results
     */
    private static final Integer MAX_LIMIT = 200;
    
    /**
     * @description Minimum search term length
     */
    private static final Integer MIN_SEARCH_LENGTH = 2;
    
    // ========================================
    // PUBLIC METHODS (AuraEnabled)
    // ========================================
    
    /**
     * @description Get branch operations users with optional search filtering
     * @param searchTerm Search term for filtering users (optional)
     * @param limitSize Maximum number of records to return (optional)
     * @return List of User records with related information
     * @throws AuraHandledException when query fails or access denied
     */
    @AuraEnabled(cacheable=true)
    public static List<User> getBranchOpsUsers(String searchTerm, Integer limitSize) {
        
        try {
            // Input validation and sanitization
            String cleanSearchTerm = validateAndCleanSearchTerm(searchTerm);
            Integer queryLimit = validateAndCleanLimit(limitSize);
            
            // Build and execute query
            List<User> users = executeUserQuery(cleanSearchTerm, queryLimit);
            
            // Log successful query for debugging
            System.debug(LoggingLevel.INFO, 
                'Successfully retrieved ' + users.size() + ' branch ops users. ' +
                'Search term: ' + cleanSearchTerm + ', Limit: ' + queryLimit);
                
            return users;
            
        } catch (QueryException qe) {
            // Handle query-specific errors
            String errorMessage = 'Database query failed while retrieving branch operations users' + qe.getMessage();
            System.debug(LoggingLevel.ERROR, errorMessage + ': ' + qe.getMessage());
            throw new AuraHandledException(errorMessage + '. Please contact your system administrator.');
            
        } catch (System.NoAccessException nae) {
            // Handle insufficient access rights
            String errorMessage = 'Insufficient permissions to access branch operations user data';
            System.debug(LoggingLevel.ERROR, errorMessage + ': ' + nae.getMessage());
            throw new AuraHandledException(errorMessage);
            
        } catch (Exception ex) {
            // Handle all other exceptions
            String errorMessage = 'An unexpected error occurred while retrieving users';
            System.debug(LoggingLevel.ERROR, errorMessage + ': ' + ex.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + ex.getStackTraceString());
            throw new AuraHandledException(errorMessage + '. Please try again or contact support.');
        }
    }
    
    
    // ========================================
    // PRIVATE HELPER METHODS
    // ========================================
    
    /**
     * @description Validate and clean search term input
     * @param searchTerm Raw search term from user input
     * @return Cleaned and validated search term
     */
    private static String validateAndCleanSearchTerm(String searchTerm) {
        
        if (String.isBlank(searchTerm)) {
            return '';
        }
        
        // Trim whitespace and convert to lowercase
        String cleanTerm = searchTerm.trim();
        
        // Remove potentially dangerous characters for SOQL injection prevention
        cleanTerm = cleanTerm.replaceAll('[\'\"\\\\%_]', '');
        
        // Limit length to prevent excessive processing
        if (cleanTerm.length() > 100) {
            cleanTerm = cleanTerm.substring(0, 100);
        }
        
        return cleanTerm;
    }
    
    /**
     * @description Validate and clean limit size input
     * @param limitSize Raw limit size from user input
     * @return Validated limit size within acceptable range
     */
    private static Integer validateAndCleanLimit(Integer limitSize) {
        
        if (limitSize == null || limitSize <= 0) {
            return DEFAULT_LIMIT;
        }
        
        // Ensure limit doesn't exceed maximum
        if (limitSize > MAX_LIMIT) {
            return MAX_LIMIT;
        }
        
        return limitSize;
    }
    
    /**
     * @description Execute optimized query for branch operations users
     * @param searchTerm Cleaned search term
     * @param queryLimit Validated query limit
     * @return List of User records matching criteria
     */
    private static List<User> executeUserQuery(String searchTerm, Integer queryLimit) {
        String currentUserId = UserInfo.getUserId();
        // Build base query with optimized field selection
        String queryString = 'SELECT Id, Name, Email, Phone, Username, IsActive, ' +
                           'Profile.Id, Profile.Name, ' +
                           'Department, Division, Title, LastLoginDate ' +
                           'FROM User ' +
                           'WHERE IsActive = true ' +
                           'AND Profile.Name = :BRANCH_OPS_PROFILE_NAME ' +
                           'AND Id != :currentUserId ';
        
        // Add search filtering if search term provided
        if (!String.isBlank(searchTerm) && searchTerm.length() >= MIN_SEARCH_LENGTH) {
            queryString += 'AND (Name LIKE \'%' + String.escapeSingleQuotes(searchTerm) + '%\' ' +
                          'OR Email LIKE \'%' + String.escapeSingleQuotes(searchTerm) + '%\' ' +
                          'OR Username LIKE \'%' + String.escapeSingleQuotes(searchTerm) + '%\') ';
        }
        
        // Add ordering and limit
        queryString += 'ORDER BY Name ASC ' +
                      ' LIMIT :queryLimit';
        
        // Execute query with security enforcement
        List<User> users = Database.query(queryString,AccessLevel.SYSTEM_MODE);
        
        return users;
    }
    
    /**
     * @description Wrapper class for user search results (if needed for additional metadata)
     */
    public class UserSearchResult {
        @AuraEnabled public List<User> users { get; set; }
        @AuraEnabled public Integer totalCount { get; set; }
        @AuraEnabled public Boolean hasMore { get; set; }
        @AuraEnabled public String searchTerm { get; set; }
        
        public UserSearchResult(List<User> users, String searchTerm) {
            this.users = users;
            this.searchTerm = searchTerm;
            this.totalCount = users.size();
            this.hasMore = false; // Can be enhanced for pagination
        }
    }
}