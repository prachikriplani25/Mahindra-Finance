@IsTest
public class CustomerDetailsResponseWrapperTest {
    @IsTest
    static void testParse() {
        String json = '{' +
            '\"ResponseStatus\": \"Success\",' +
            '\"ResponseMessage\": \"Data fetched\",' +
            '\"moreInformation\": \"None\",' +
            '\"CustomerDetails\": [{' +
                '\"Agreement_No\": \"AGR123\",' +
                '\"Customer_ID\": \"CUST001\",' +
                '\"Top_Up_Flag\": \"Y\",' +
                '\"Top_Up_Eligible\": \"1000\",' +
                '\"Top_Up_Remarks\": \"Eligible\",' +
                '\"Closure_Value\": \"500\",' +
                '\"Run_Date\": \"2023-10-27\"' +
            '}]' +
        '}';
        
        Test.startTest();
        CustomerDetailsResponseWrapper obj = CustomerDetailsResponseWrapper.parse(json);
        Test.stopTest();
        
        System.assertNotEquals(null, obj, 'Parsed object should not be null');
        System.assertEquals('Success', obj.ResponseStatus, 'ResponseStatus should match');
        System.assertEquals('Data fetched', obj.ResponseMessage, 'ResponseMessage should match');
        System.assertEquals('None', obj.moreInformation, 'moreInformation should match');
        System.assertNotEquals(null, obj.CustomerDetails, 'CustomerDetails list should not be null');
        System.assertEquals(1, obj.CustomerDetails.size(), 'There should be 1 customer detail record');
        
        CustomerDetailsResponseWrapper.CustomerDetails detail = obj.CustomerDetails[0];
        System.assertEquals('AGR123', detail.Agreement_No, 'Agreement_No should match');
        System.assertEquals('CUST001', detail.Customer_ID, 'Customer_ID should match');
        System.assertEquals('Y', detail.Top_Up_Flag, 'Top_Up_Flag should match');
        System.assertEquals('1000', detail.Top_Up_Eligible, 'Top_Up_Eligible should match');
        System.assertEquals('Eligible', detail.Top_Up_Remarks, 'Top_Up_Remarks should match');
        System.assertEquals('500', detail.Closure_Value, 'Closure_Value should match');
        System.assertEquals('2023-10-27', detail.Run_Date, 'Run_Date should match');
    }
}