/**
 * @description Response Wrapper for Customer Eligibility
 */
public with sharing class CustomerDetailsResponseWrapper {
    public String ResponseStatus;
    public String ResponseMessage;
    public String moreInformation;
    public List<CustomerDetails> CustomerDetails;
    /**
     * @description Returns the parsed JSON
     * @param  json structure to parse
     * @return response wrapper
     */
    public static CustomerDetailsResponseWrapper parse(String json) {
        return (CustomerDetailsResponseWrapper) System.JSON.deserialize(json, CustomerDetailsResponseWrapper.class);
    }
    
    /*******************************************************************************************************
    * @description CustomerDetails array
    */
    public class CustomerDetails{
        public String Agreement_No;
        public String Customer_ID;
        public String Top_Up_Flag;
        public String Top_Up_Eligible;
        public String Top_Up_Remarks;
        public String Closure_Value;
        public String Run_Date;
    }
}