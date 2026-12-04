/**
* @description       : Mock Class written to test Integration classes
* @author            : Bhavesh Sharma
* @group             : 
* @last modified on  : 24-04-2023
* @last modified by  : Bhavesh Sharma
**/
@isTest
public class MockHttpResponseGenerator implements HttpCalloutMock {

	IntegrationUtility.ResponseWrapper responseWrapper;
     /*******************************************************************************************************
    * @description Constructor method
    * @param response
    */
    public MockHttpResponseGenerator(IntegrationUtility.ResponseWrapper response) {
        responseWrapper = response;
    }
     /*******************************************************************************************************
    * @description The respond method
    * @param req
    * @return HTTPResponse
    */
    public HTTPResponse respond(HTTPRequest req) {
        // Create a fake response
        HttpResponse res = new HttpResponse();
        res.setHeader('Content-Type', 'application/json');
        res.setStatus('Success');
        res.setBody(responseWrapper.response);
        res.setStatusCode(responseWrapper.statusCode);
        return res;
    }
}