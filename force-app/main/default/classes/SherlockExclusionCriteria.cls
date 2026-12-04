/*******************************************************************************************
* @Name         SherlockExclusionCriteria
* @author       Khushboo Agrawal
* Ticket        PL-2183
* TestClass     SherlockAPIHandlerTest.testSherlockExclusionCriteria
* @description  This class used in flow (FCU LoanApplication: After Create)
*******************************************************************************************/
public class SherlockExclusionCriteria {

    @InvocableMethod(
        label='Sherlock Exclusion Criteria'
        description='Excluding opportunities for the specified criteria'
    )
    public static List<Boolean> isSherlockIntegrationExcluded(List<Opportunity> oppList) {

        List<Boolean> results = new List<Boolean>();
        // SN-12726: Create the SALPL Web report placeholder before async employment eligibility is evaluated.
        for (Opportunity application : oppList) {
            Boolean isExcluded = SherlockAPIHandler.isSalplWeb(application)
                ? false : SherlockAPIHandler.isSherlockIntegrationExcluded(application);
            results.add(isExcluded);
        }
        return results;
    }
}