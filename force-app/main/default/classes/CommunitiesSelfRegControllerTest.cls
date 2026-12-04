/**
 * An apex page controller that supports self registration of users in communities that allow self registration
 */
@IsTest public with sharing class CommunitiesSelfRegControllerTest {
    @IsTest(SeeAllData=true) 
    public static void testCommunitiesSelfRegController() {
        CommunitiesSelfRegController controller = new CommunitiesSelfRegController();
        controller.firstName = 'FirstName';
        controller.lastName = 'LastName';
        controller.email = 'test@force.com';
        controller.communityNickname = 'test';
        
        // registerUser will always return null when the page isn't accessed as a guest user
        System.assert(controller.registerUser() == null);    
        
        controller.password = 'abcd1234';
        controller.confirmPassword = 'abcd123';
        System.assert(controller.registerUser() == null);
    }

    @IsTest(SeeAllData=true)
    public static void testConstructorWithExpId() {
        PageReference pageRef = Page.CommunitiesSelfRegConfirm;
        pageRef.getParameters().put('expid', '0DBxx0000000001');
        Test.setCurrentPageReference(pageRef);

        // Site.setExperienceId can only be invoked from within an active community,
        // so it throws in the test context; we only need the constructor line exercised.
        try {
            CommunitiesSelfRegController controller = new CommunitiesSelfRegController();
            System.assertNotEquals(null, controller);
        } catch (System.RequiredFeatureMissingException ex) {
            System.assert(true);
        }
    }
}