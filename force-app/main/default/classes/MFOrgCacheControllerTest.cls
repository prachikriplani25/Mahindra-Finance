@isTest
public class MFOrgCacheControllerTest {

    @isTest
    static void testCacheOperations() {
        // Test data
        String testClusterId = 'testClusterKey';
        String testResult = 'testContractDetails';

        // 1. Test Constructor coverage
        MFOrgCacheController controller = new MFOrgCacheController();
        System.assert(controller != null, 'Controller instance should not be null');

        // 2. Test addContractDetails (Put)
        Test.startTest();
        MFOrgCacheController.addContractDetails(testClusterId, testResult);
        
        // 3. Test getContractDetails (Get)
        Object retrievedResult = MFOrgCacheController.getContractDetails(testClusterId);
        System.assertEquals(testResult, retrievedResult, 'Retrieved value should match the put value');

        // 4. Test removeContractDetails (Remove)
        MFOrgCacheController.removeContractDetails(testClusterId);
        
        // 5. Verify removal
        Object removedResult = MFOrgCacheController.getContractDetails(testClusterId);
        System.assertEquals(null, removedResult, 'Value should be null after removal');
        Test.stopTest();
    }
}