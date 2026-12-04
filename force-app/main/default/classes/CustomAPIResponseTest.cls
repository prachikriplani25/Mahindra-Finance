@isTest
public class CustomAPIResponseTest {
@isTest
    static void testCustomAPIResponse()
    {   
        Object objContent;
        List<String> errorMessages=new List<String>();
        boolean sendNullsOrNot=CustomAPIResponse.sendNullsOrNot;
        CustomAPIResponse.custom_parameter custom_parameter=new CustomAPIResponse.custom_parameter('appName');
        CustomAPIResponse.custom_parameter custom_parameter1=new CustomAPIResponse.custom_parameter('');
        CustomAPIResponse.RequestInfo RequestInfo=new CustomAPIResponse.RequestInfo();
        CustomAPIResponse.RequestInfo RequestInfo0=new CustomAPIResponse.RequestInfo('applicantId', 'action');
        CustomAPIResponse.RequestInfo RequestInfo1=new CustomAPIResponse.RequestInfo('applicantId', 'bankDetailId', 'action');
        CustomAPIResponse.RequestInfo RequestInfo2=new CustomAPIResponse.RequestInfo('applicantId', 'bankDetailId', 'action', 'achMode');
        CustomAPIResponse.Data Data=new CustomAPIResponse.Data('message');
        CustomAPIResponse.Data Data0=new CustomAPIResponse.Data(RequestInfo, 'message');
        CustomAPIResponse.Data Data1=new CustomAPIResponse.Data(RequestInfo, 'message', objContent, true);      
        CustomAPIResponse.Data Data2=new CustomAPIResponse.Data(RequestInfo, objContent, false);  
        CustomAPIResponse.Data Data3=new CustomAPIResponse.Data(RequestInfo, 'message', objContent, false);      
        CustomAPIResponse.Data Data4=new CustomAPIResponse.Data(RequestInfo, objContent, true);   
        CustomAPIResponse.Data Data5=new CustomAPIResponse.Data(RequestInfo);
        CustomAPIResponse CustomAPIResponse=new CustomAPIResponse('status',Data);
        CustomAPIResponse CustomAPIResponse1=new CustomAPIResponse('status','errorCode',errorMessages); 
        CustomAPIResponse CustomAPIResponse2=new CustomAPIResponse('status','EM001',data);
        String str1 = CustomAPIResponse.toString();
        String str2 = Data.toString();
        
    }
}