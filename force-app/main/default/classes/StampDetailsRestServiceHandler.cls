/**
** @author        Abdul Hussain Shaik
** @date         
** @description  This class custom rest api to capture the stamp duty details on Loan Application
** Modification Log:
** Test class : StampDetailsRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer              			 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain Shaik             29/04/2024     	UDBTEY-11206	Initial Version
** [Developer]                     [Date]          MT-16107        Added surcharge support: Stamp_Duty__c = stamp duty + surcharge
**                                                                  for all applications. Surcharge is stored separately in Surcharge__c field.
*/
public without sharing class StampDetailsRestServiceHandler implements IIntegrationCallback{
    /*******************************************************************************************************
 * @description Returns Integration_Checklist__c
 * @param  request
 * @param  response
 * @param  callbackChecklist 
 * @return Integration_Checklist__c
 */
public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
  String requestBody = request.requestBody.toString();
  String applicationID = processStampDetailsResponse(requestBody, callbackChecklist);
  CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(applicationID, 'updatestampdetails');     
  CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo,'Successfully processed !', false);  
  response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, data).toString());
  return callbackChecklist;
}
//Processing the stamp duty details and updating on loan application
public static string processStampDetailsResponse(String stampDetailsResponse, Integration_Checklist__c callbackChecklist){
 
  StampDetailsResponsetWrapper responseData;
  try{
      System.debug('stampDetailsResponse'+ stampDetailsResponse);
      responseData = String.isNotBlank(stampDetailsResponse) ?(StampDetailsResponsetWrapper)JSON.deserialize(stampDetailsResponse,StampDetailsResponsetWrapper.class) : NULL;
      if(responseData != NULL && String.isBlank(responseData.applicationId)){
           throw new GenericException('ER0005', true);
      }
      List<Opportunity> oppList = utility.getLoanApplication(responseData.applicationId);
      if(responseData != NULL &&  oppList.size()==0){
          throw new GenericException('ER0058', true);
      }
      if(callbackChecklist != null){
          callbackChecklist.Loan__c = oppList[0].Id;
      }
  
      if(responseData != NULL){
          Opportunity opprt = new Opportunity();
          opprt.Id = oppList[0].Id;
          Variables variableDetails = responseData?.response?.StrategyOneResponse?.Body?.Application?.Variables;
          if(variableDetails != null){
              opprt.EStamp_Available__c = variableDetails.E_Stamp_Available;
              opprt.Stamp_Duty_Arbitration_Value__c = variableDetails.Stamp_Duty_Arbitration_Value;
              opprt.Stamp_Duty_Without_Arbitration__c = variableDetails.Stamp_Duty_WO_ARB;
              opprt.Stamp_Duty_State_Code__c = variableDetails.State_Code;

              Decimal baseStampDuty = variableDetails.Stamp_Duty_Fee_With_Arb_Roundoff != null ? Decimal.valueOf(variableDetails.Stamp_Duty_Fee_With_Arb_Roundoff) : 0;
              Decimal surchargeAmount = variableDetails.Surcharge != null ? Decimal.valueOf(variableDetails.Surcharge) : 0;

              opprt.Surcharge__c = surchargeAmount;
              opprt.Stamp_Duty__c = surchargeAmount > 0 ? baseStampDuty + surchargeAmount : baseStampDuty;

              UPDATE as System opprt;
          }else{
              throw new GenericException('ER0065', true);
          }
      }

  }catch(Exception ex){    
      Log.error(ex, Log.SeverityType.High);
      Log.saveLogs();
      throw ex; 
  }
  return responseData.applicationId;
}       

 /***
 * @description Wrapper class to parse the request
 */
  public class StampDetailsResponsetWrapper{
      public String applicationId;
      public Response response;
  }
  public class Response {
      public StrategyOneResponse StrategyOneResponse;
  }
  public class StrategyOneResponse {
      public Header Header;
      public Body Body;
  }
  public class Header {
      public String InquiryCode;	
      public String ProcessCode;
      public String OrganizationCode;	
      public Integer ProcessVersion;
      public Integer LayoutVersion;
  }
  public class Body {
      public Application Application;
  }
  public class Application {
      public Variables Variables;
  }
  public class Variables {
      public Integer Stamp_Duty_Arbitration_Value;
      public Integer Stamp_Duty_WO_ARB;	
      public Integer Stamp_Duty_Fee_With_Arb_Roundoff;
      public String E_Stamp_Available;
      public String State_Code;
      public Integer Surcharge;
  }
}