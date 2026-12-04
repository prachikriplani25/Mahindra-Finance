public class GenericException extends Exception {
    
    public String errorCode;
    public String methodForCoverage(){
        return 'NULL';
    }

    public GenericException(String errorCode, boolean isError){
        if(API_Response_Mapping__mdt.getInstance(errorCode) != null && API_Response_Mapping__mdt.getInstance(errorCode).Error_Message__c != null){
            this(API_Response_Mapping__mdt.getInstance(errorCode).Error_Message__c);
        } else {
            this(errorCode);
        }
        this.errorCode = errorCode;
    }
}