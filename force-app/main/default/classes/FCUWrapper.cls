/**
   * @description FCU Wrapper for Send Back
   */
public without sharing class FCUWrapper {
    
    public class custom_parameter{
        public string appName;
        
        public custom_parameter(string appName){
            if(String.isBlank(appName)){
                this.appName = '';
            }else{
                this.appName = appName;
            }
        }
    }
    
    public String applNo; 
    public String branch;
    public String applDt;
    public String fcuInitiatedDate;
    public String fcuStatus;
    public String fcuStatusReason;
    public String fcuSamplerId; 
    public String fcuSamplerDate;
    public String fcuSamplerRemarks;
    public String fcuVendorId;
    public String fcuVendorDate;
    public String fcuStatusRemarks;
    public String fcuAddlRemarks;
    public String fcuApprovedBy;
    public String fcuApprovedByLevel;
    public String fcuApprovalDate;
    public String fcuApprovalRemarks;
    public String finalFcuStatus;
    public String finalFcuRemarks;
    public String createdBy;
    public String createdDate;
    public String fcuDocId;
    public String applStatus;
    public String applRemarks;
    public String fcuSampledStatus;
    public String fcuActionDate;
    public custom_parameter custom_parameter;
    
    /**
     * @description Returns the parsed JSON
     * @param  json structure to parse
     * @return Request wrapper
     */
    public static FCUWrapper parse(String json) {
        return (FCUWrapper) System.JSON.deserialize(json, FCUWrapper.class);
    }
}